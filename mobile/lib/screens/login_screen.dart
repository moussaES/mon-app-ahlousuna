import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onLoggedIn;
  const LoginScreen({super.key, required this.onLoggedIn});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _identCtrl = TextEditingController(text: 'tresorier');
  final _pwdCtrl = TextEditingController();
  bool _loading = false;
  bool _obscure = true;

  Future<void> _submit() async {
    final ident = _identCtrl.text.trim();
    final pwd = _pwdCtrl.text;
    if (ident.isEmpty || pwd.isEmpty) {
      showAppSnack(context, 'Renseignez l’identifiant et le mot de passe.', isError: true);
      return;
    }
    setState(() => _loading = true);
    try {
      final res = await ApiService.instance.post('auth/login', {
        'identifiant': ident,
        'mot_de_passe': pwd,
        'device': 'Application Mobile Flutter',
      });
      final data = res['data'] as Map<String, dynamic>;
      await ApiService.instance.setToken(data['token'].toString());
      if (mounted) widget.onLoggedIn();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _editServerUrl() async {
    final ctrl = TextEditingController(text: ApiService.instance.baseUrl);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Adresse du serveur PHP'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'URL API',
            hintText: 'http://10.0.2.2/ahlou%20suna/backend/api.php',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Enregistrer')),
        ],
      ),
    );
    if (saved == true && ctrl.text.trim().isNotEmpty) {
      await ApiService.instance.setBaseUrl(ctrl.text.trim());
      if (mounted) showAppSnack(context, 'URL du serveur mise à jour.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Container(
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ClipOval(
                          child: Image.asset(
                            'assets/images/logo.jpg',
                            width: 72,
                            height: 72,
                            fit: BoxFit.cover,
                          ),
                        ),
                        IconButton(
                          onPressed: _editServerUrl,
                          icon: const Icon(Icons.dns_outlined, color: AppColors.muted),
                          tooltip: 'Configurer le serveur PHP',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'ASSOCIATION',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.muted, letterSpacing: 1),
                    ),
                    const Text(
                      'Ahlou Suna',
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.ink, letterSpacing: -0.5),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Espace réservé au trésorier pour gérer les collectes, cotisations et soutiens.',
                      style: TextStyle(fontSize: 14, color: AppColors.muted),
                    ),
                    const SizedBox(height: 22),
                    const Text('Identifiant', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _identCtrl,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(hintText: 'tresorier'),
                    ),
                    const SizedBox(height: 14),
                    const Text('Mot de passe', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _pwdCtrl,
                      obscureText: _obscure,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        hintText: '••••••••',
                        suffixIcon: IconButton(
                          icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    ElevatedButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                            )
                          : const Text('Se connecter'),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Compte initial : tresorier / AhlouSuna2026!\nModifiable ensuite dans Profil & Paramètres.',
                        style: TextStyle(fontSize: 12.5, color: AppColors.inkSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
