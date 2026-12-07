import 'package:flutter/material.dart';

import '../supabase_config.dart';
import 'home_page.dart';
import 'onboarding.dart';

class ProfileGate extends StatefulWidget {
  const ProfileGate({super.key});

  @override
  State<ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<ProfileGate> {
  late Future<bool> _profileReady;

  @override
  void initState() {
    super.initState();
    _profileReady = _checkProfile();
  }

  Future<bool> _checkProfile() async {
    final user = supabase.auth.currentUser;
    if (user == null) return false;
    final row = await supabase
        .from('profiles')
        .select('height_cm,weight_kg,goal')
        .eq('id', user.id)
        .maybeSingle();
    return row != null &&
        row['height_cm'] != null &&
        row['weight_kg'] != null &&
        row['goal'] != null;
  }

  void _retry() {
    setState(() => _profileReady = _checkProfile());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _profileReady,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off_outlined, size: 42),
                      const SizedBox(height: 14),
                      Text(
                        'Não foi possível carregar seu perfil.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Verifique sua conexão e tente novamente.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _retry,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        return snapshot.data == true
            ? const HomePage()
            : const OnboardingPage();
      },
    );
  }
}
