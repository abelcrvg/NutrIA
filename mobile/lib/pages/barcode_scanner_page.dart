import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../models/catalog_product.dart';
import '../supabase_config.dart';
import '../theme.dart';
import 'barcode_product_page.dart';
import 'product_submission_page.dart';

enum _LookupState { idle, loading, notFound, error }

class BarcodeScannerPage extends StatefulWidget {
  const BarcodeScannerPage({super.key});

  @override
  State<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<BarcodeScannerPage>
    with WidgetsBindingObserver {
  final MobileScannerController _scannerController = MobileScannerController(
    formats: const [
      BarcodeFormat.ean8,
      BarcodeFormat.ean13,
      BarcodeFormat.upcA,
      BarcodeFormat.itf,
    ],
  );
  final TextEditingController _manualController = TextEditingController();

  _LookupState _lookupState = _LookupState.idle;
  String? _currentBarcode;
  String? _message;
  bool _processing = false;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _manualController.dispose();
    unawaited(_scannerController.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_navigating) return;
    switch (state) {
      case AppLifecycleState.resumed:
        unawaited(_startScanner());
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        unawaited(_stopScanner());
    }
  }

  Future<void> _startScanner() async {
    try {
      await _scannerController.start();
    } catch (_) {
      // O errorBuilder da prévia apresenta o estado da câmera ao usuário.
    }
  }

  Future<void> _stopScanner() async {
    try {
      await _scannerController.stop();
    } catch (_) {
      // A câmera pode ainda não ter sido inicializada.
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_processing || _navigating) return;

    for (final barcode in capture.barcodes) {
      final rawValue = barcode.rawValue;
      if (rawValue == null || rawValue.trim().isEmpty) continue;

      final normalized = normalizeBarcode(rawValue);
      if (normalized == null || !isValidGtin(normalized)) {
        if (_currentBarcode != rawValue) {
          setState(() {
            _currentBarcode = rawValue;
            _lookupState = _LookupState.idle;
            _message =
                'Este código não é um GTIN/EAN válido. Aponte para outro código ou digite manualmente.';
          });
        }
        return;
      }

      unawaited(_lookup(normalized));
      return;
    }
  }

  Future<void> _submitManualCode() async {
    final normalized = normalizeBarcode(_manualController.text);
    if (normalized == null || !isValidGtin(normalized)) {
      setState(() {
        _lookupState = _LookupState.idle;
        _message =
            'Código inválido. Confira os dígitos e o dígito verificador do EAN/GTIN.';
      });
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await _lookup(normalized);
  }

  Future<void> _lookup(String barcode) async {
    if (_processing || _navigating) return;

    setState(() {
      _processing = true;
      _currentBarcode = barcode;
      _lookupState = _LookupState.loading;
      _message = null;
    });

    try {
      final row = await supabase
          .from('product_catalog')
          .select(
            'barcode,product_name,brand,serving_size,serving_unit,calories,'
            'carbohydrates,sugars_total,sugars_added,protein,total_fat,'
            'saturated_fat,fiber,sodium,ingredients,source,validation_status',
          )
          .eq('barcode', barcode)
          .eq('validation_status', 'validated')
          .maybeSingle();

      if (!mounted) return;
      if (row == null) {
        setState(() {
          _lookupState = _LookupState.notFound;
          _message =
              'Produto $barcode ainda não está no catálogo validado do NutrIA.';
        });
        return;
      }

      final product = CatalogProduct.fromMap(
        Map<String, dynamic>.from(row),
      );
      _navigating = true;
      await _stopScanner();
      if (!mounted) return;

      final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => BarcodeProductPage(product: product),
        ),
      );
      _navigating = false;
      if (!mounted) return;
      if (saved == true) {
        Navigator.pop(context, true);
        return;
      }

      setState(() {
        _lookupState = _LookupState.idle;
        _currentBarcode = null;
        _message = null;
      });
      await _startScanner();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _lookupState = _LookupState.error;
        _message =
            'Não foi possível consultar o catálogo agora. Isso pode ser conexão ou permissão de acesso; o produto não foi marcado como inexistente.';
      });
    } finally {
      _navigating = false;
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _registerUnknownProduct() async {
    final barcode = _currentBarcode;
    if (barcode == null || _navigating) return;

    _navigating = true;
    await _stopScanner();
    if (!mounted) return;
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductSubmissionPage(
          initialName: '',
          initialBarcode: barcode,
        ),
      ),
    );
    _navigating = false;
    if (!mounted) return;
    setState(() {
      _lookupState = _LookupState.idle;
      _currentBarcode = null;
      _message = null;
    });
    await _startScanner();
  }

  void _scanAnother() {
    setState(() {
      _lookupState = _LookupState.idle;
      _currentBarcode = null;
      _message = null;
      _manualController.clear();
    });
  }

  Future<void> _toggleTorch() async {
    try {
      await _scannerController.toggleTorch();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A lanterna não está disponível neste aparelho.'),
        ),
      );
    }
  }

  Widget _cameraError(BuildContext context, MobileScannerException error) {
    final permissionDenied =
        error.errorCode == MobileScannerErrorCode.permissionDenied;
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                color: Colors.white,
                size: 44,
              ),
              const SizedBox(height: 14),
              Text(
                permissionDenied
                    ? 'Permissão da câmera negada'
                    : 'Câmera indisponível',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                permissionDenied
                    ? 'Autorize a câmera nas configurações do aparelho ou digite o código abaixo.'
                    : 'Não foi possível iniciar a câmera. Você ainda pode digitar o código abaixo.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusPanel() {
    if (_lookupState == _LookupState.loading) {
      return const Padding(
        padding: EdgeInsets.only(top: 14),
        child: Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Expanded(child: Text('Consultando o catálogo validado...')),
          ],
        ),
      );
    }

    if (_message == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: NutrIACard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _lookupState == _LookupState.error
                      ? Icons.cloud_off_outlined
                      : Icons.info_outline,
                  color: _lookupState == _LookupState.error
                      ? Colors.orange
                      : NutriTheme.green,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(_message!)),
              ],
            ),
            if (_lookupState == _LookupState.notFound) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _registerUnknownProduct,
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Cadastrar produto para avaliação'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _scanAnother,
                icon: const Icon(Icons.qr_code_scanner_outlined),
                label: const Text('Escanear outro código'),
              ),
            ],
            if (_lookupState == _LookupState.error &&
                _currentBarcode != null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _processing
                    ? null
                    : () => _lookup(_currentBarcode!),
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar novamente'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _scanAnother,
                icon: const Icon(Icons.qr_code_scanner_outlined),
                label: const Text('Escanear outro código'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Escanear produto'),
        actions: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _scannerController,
            builder: (context, state, child) {
              final torchOn = state.torchState == TorchState.on;
              return IconButton(
                tooltip: torchOn ? 'Desligar lanterna' : 'Ligar lanterna',
                onPressed: state.torchState == TorchState.unavailable
                    ? null
                    : _toggleTorch,
                icon: Icon(
                  torchOn ? Icons.flashlight_on : Icons.flashlight_off,
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MobileScanner(
                    controller: _scannerController,
                    onDetect: _onDetect,
                    errorBuilder: _cameraError,
                    placeholderBuilder: (context) => const ColoredBox(
                      color: Colors.black,
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: Center(
                      child: Container(
                        width: 280,
                        height: 170,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white, width: 3),
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                  const Positioned(
                    left: 20,
                    right: 20,
                    bottom: 18,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.all(Radius.circular(14)),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Text(
                          'Aponte a câmera para o código de barras da embalagem.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _manualController,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => _submitManualCode(),
                          decoration: const InputDecoration(
                            labelText: 'Ou digite o EAN/GTIN',
                            hintText: 'Ex.: 7891234567895',
                            prefixIcon: Icon(Icons.barcode_reader),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 56,
                        child: FilledButton(
                          onPressed: _processing ? null : _submitManualCode,
                          child: const Text('Buscar'),
                        ),
                      ),
                    ],
                  ),
                  _statusPanel(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
