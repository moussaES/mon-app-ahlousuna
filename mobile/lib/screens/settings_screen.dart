import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';

class SettingsScreen extends StatefulWidget {
  final VoidCallback onLogout;
  const SettingsScreen({super.key, required this.onLogout});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _loading = true;
  String _dbDriver = '';
  List<Map<String, dynamic>> _logs = [];

  final _orgCtrl = TextEditingController();
  final _tresorierCtrl = TextEditingController();
  final _presidentCtrl = TextEditingController();
  final _oldPwdCtrl = TextEditingController();
  final _newPwdCtrl = TextEditingController();
  final _serverCtrl = TextEditingController(text: ApiService.instance.baseUrl);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        ApiService.instance.get('auth/me'),
        ApiService.instance.get('journal', {'limit': '30'}),
      ]);
      final me = results[0]['data'] as Map<String, dynamic>;
      final settings = me['settings'] as Map<String, dynamic>;
      _orgCtrl.text = (settings['association_nom'] ?? 'Ahlou Suna').toString();
      _tresorierCtrl.text = (settings['nom_tresorier'] ?? '').toString();
      _presidentCtrl.text = (settings['nom_president'] ?? '').toString();
      _dbDriver = (me['db_driver'] ?? '').toString();
      _logs = ((results[1]['data']['journal'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveSettings() async {
    try {
      await ApiService.instance.post('settings', {
        'association_nom': _orgCtrl.text.trim(),
        'nom_tresorier': _tresorierCtrl.text.trim(),
        'nom_president': _presidentCtrl.text.trim(),
      });
      if (mounted) showAppSnack(context, 'Paramètres PDF enregistrés.');
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _changePwd() async {
    try {
      await ApiService.instance.post('auth/change-password', {
        'ancien_mot_de_passe': _oldPwdCtrl.text,
        'nouveau_mot_de_passe': _newPwdCtrl.text,
      });
      _oldPwdCtrl.clear();
      _newPwdCtrl.clear();
      if (mounted) showAppSnack(context, 'Mot de passe mis à jour.');
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _downloadBackup(String format) async {
    final uri = ApiService.instance.buildAuthorizedUri('backup/download', {'format': format});
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil & Paramètres')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                _SectionCard(
                  title: 'Compte trésorier',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Moteur de base actif : ${_dbDriver.toUpperCase()}', style: const TextStyle(color: AppColors.muted)),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: const BorderSide(color: Color(0xFFE8B5B0))),
                        onPressed: () async {
                          final navigator = Navigator.of(context);
                          try {
                            await ApiService.instance.post('auth/logout');
                          } catch (_) {}
                          await ApiService.instance.clearSession();
                          if (mounted) {
                            navigator.popUntil((r) => r.isFirst);
                            widget.onLogout();
                          }
                        },
                        child: const Text('Se déconnecter'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _SectionCard(
                  title: 'Serveur backend PHP',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(controller: _serverCtrl, decoration: const InputDecoration(labelText: 'URL API')),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          await ApiService.instance.setBaseUrl(_serverCtrl.text.trim());
                          if (mounted) {
                            messenger.showSnackBar(
                              SnackBar(
                                content: const Text('URL enregistrée.', style: TextStyle(fontWeight: FontWeight.w600)),
                                backgroundColor: AppColors.primary,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            );
                          }
                        },
                        child: const Text('Mettre à jour l’URL'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _SectionCard(
                  title: 'En-tête & signatures PDF',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(controller: _orgCtrl, decoration: const InputDecoration(labelText: 'Nom de l’association')),
                      const SizedBox(height: 10),
                      TextField(controller: _tresorierCtrl, decoration: const InputDecoration(labelText: 'Nom du Trésorier')),
                      const SizedBox(height: 10),
                      TextField(controller: _presidentCtrl, decoration: const InputDecoration(labelText: 'Nom de l’Amiir')),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _saveSettings, child: const Text('Enregistrer')),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _SectionCard(
                  title: 'Changer le mot de passe',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(controller: _oldPwdCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Ancien mot de passe')),
                      const SizedBox(height: 10),
                      TextField(controller: _newPwdCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Nouveau mot de passe')),
                      const SizedBox(height: 12),
                      OutlinedButton(onPressed: _changePwd, child: const Text('Mettre à jour')),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _SectionCard(
                  title: 'Sauvegarde de la base',
                  child: Row(
                    children: [
                      Expanded(child: ElevatedButton(onPressed: () => _downloadBackup('sql'), child: const Text('Export SQL'))),
                      const SizedBox(width: 10),
                      Expanded(child: OutlinedButton(onPressed: () => _downloadBackup('json'), child: const Text('Export JSON'))),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _SectionCard(
                  title: 'Journal d’audit (${_logs.length})',
                  child: Column(
                    children: _logs.map((l) {
                      final dt = (l['created_at'] ?? '').toString();
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text((l['resume'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                            Text(
                              '${l['action']} · ${l['entite']} · ${formatDateFr(dt)}',
                              style: const TextStyle(fontSize: 12, color: AppColors.muted),
                            ),
                            const Divider(height: 12, color: Color(0xFFF0EDE4)),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
