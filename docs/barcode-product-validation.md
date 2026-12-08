# Scanner de código de barras e validação de produtos

## Objetivo

Permitir que o usuário registre alimentos industrializados pelo código de barras. O catálogo oficial só deve conter dados considerados validados pelo NutrIA.

## Fluxo do usuário

1. Usuário abre **Escanear produto** na Home ou no registro de refeição.
2. O app lê o EAN/GTIN pela câmera ou aceita a digitação manual do código, validando formato e dígito verificador.
3. O NutrIA procura o código no catálogo próprio, somente entre produtos `validated`.
4. Se houver produto validado, seus dados são exibidos para confirmação. O usuário informa a quantidade consumida e o app calcula calorias e nutrientes proporcionalmente à porção de referência.
5. Se não houver produto validado, o app abre o cadastro manual com o código pré-preenchido e solicita uma foto clara da tabela nutricional da embalagem.
6. O usuário confere os dados informados e envia a submissão.
7. A submissão fica `pending` e não altera o catálogo oficial.
8. Um administrador revisa a foto e os dados no painel web.
9. O administrador pode corrigir os campos, adicionar observações, aprovar ou rejeitar.
10. Somente após aprovação o produto entra no catálogo compartilhado como `validated`.

OCR/IA para extrair automaticamente os campos da foto e validações automáticas de consistência ainda são etapas futuras.

## Separação entre submissão e catálogo

`product_submissions` é a área de evidência e revisão. Ela contém o EAN, a foto da tabela, os dados extraídos e o estado da análise.

`product_catalog` representa o catálogo oficial consumido pelo aplicativo. Dados enviados por usuários não devem ser tratados como oficiais até a aprovação administrativa.

## Estados

- `pending`: aguardando revisão;
- `validated`: aprovado e disponível para o catálogo;
- `rejected`: recusado;
- o produto pode ser posteriormente revisado ou atualizado pelo fluxo administrativo.

## Painel administrativo

O painel web é separado do aplicativo mobile. Operadores autorizados poderão:

- visualizar submissões pendentes;
- ampliar e conferir a foto da tabela nutricional;
- revisar os dados extraídos pela IA/OCR;
- editar valores e unidades;
- registrar observações;
- aprovar ou rejeitar;
- pesquisar produtos por EAN, nome e marca;
- consultar o catálogo validado;
- acompanhar histórico e estatísticas de submissões.

A autorização administrativa usa `profiles.is_admin` e as políticas RLS do Supabase. O navegador nunca deve receber `service_role` ou outra chave secreta.

## Evidência e qualidade

A foto da tabela nutricional é a evidência principal para novos produtos. A IA serve para acelerar a leitura e estruturação, mas não é a autoridade final. A aprovação humana é responsável por confirmar os dados que entrarão no catálogo oficial.

## Integração com o diário alimentar

O código de barras identifica o produto, mas não substitui o motor de análise do NutrIA. Um produto industrializado pode ser combinado com alimentos e pratos do catálogo e participar da análise completa da refeição.

Exemplo:

`iogurte escaneado + banana + aveia -> refeição -> análise nutricional NutrIA`

## Estado técnico

Implementado:

- leitor EAN/GTIN pela câmera, lanterna e entrada manual;
- validação de GTIN-8/12/13/14 e dígito verificador;
- consulta ao `product_catalog` somente com `validation_status = validated`;
- tela de resultado com quantidade consumida e cálculo proporcional;
- salvamento no diário com origem `barcode` e dados do produto no JSON de ingredientes;
- cadastro de produto não encontrado com código pré-preenchido e foto da tabela;
- upload privado da evidência para Supabase Storage;
- painel administrativo web com aprovação/rejeição e publicação no catálogo.

## Próximas etapas técnicas

1. Criar Edge Function para OCR/estruturação dos dados da tabela.
2. Implementar validações automáticas de consistência.
3. Integrar uma base externa de produtos para ampliar a cobertura, sem substituir o catálogo validado do NutrIA.
4. Adicionar cache local de produtos consultados.
