import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';
import 'soutien_form_screen.dart';

class EvenementDetailScreen extends StatefulWidget {
  final int evenementId;
  const EvenementDetailScreen({super.key, required this.evenementId});

  @override
  State<EvenementDetailScreen> createState() => _EvenementDetailScreenState();
}

class _EvenementDetailScreenState extends State<EvenementDetailScreen> {
  bool _loading = true;
  int _tab = 0; // 0 = argent, 1 = nature
  Map<String, dynamic>? _evt;
  Map<String, dynamic>? _stats;
  List<SoutienItem> _argent = [];
  List<SoutienItem> _nature = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.instance.get('evenements/${widget.evenementId}');
      final data = res['data'] as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          _evt = data['evenement'] as Map<String, dynamic>;
          _stats = data['stats'] as Map<String, dynamic>;
          _argent = (data['soutiens_argent'] as List)
              .map((e) => SoutienItem.fromJson(e as Map<String, dynamic>))
              .toList();
          _nature = (data['soutiens_nature'] as List)
              .map((e) => SoutienItem.fromJson(e as Map<String, dynamic>))
              .toList();
        });
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openPdf(String kind) async {
    final uri = ApiService.instance.buildAuthorizedUri('reports/evenements/${widget.evenementId}/$kind');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _toggleCloture(bool isClosed) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isClosed ? 'Rouvrir l’événement ?' : 'Clôturer l’événement ?'),
        content: Text(isClosed ? 'Les saisies redeviendront possibles.' : 'Aucune nouvelle saisie ne sera acceptée.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(isClosed ? 'Rouvrir' : 'Clôturer')),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ApiService.instance.post('evenements/${widget.evenementId}/${isClosed ? 'reouvrir' : 'cloturer'}');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _editEvenement() async {
    if (_evt == null) return;
    final nomCtrl = TextEditingController(text: (_evt!['nom'] ?? '').toString());
    final dateCtrl = TextEditingController(text: (_evt!['date_evenement'] ?? '').toString());
    final lieuCtrl = TextEditingController(text: (_evt!['lieu'] ?? '').toString());
    final noteCtrl = TextEditingController(text: (_evt!['note'] ?? '').toString());

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Modifier l’événement'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nomCtrl, decoration: const InputDecoration(labelText: 'Nom')),
              const SizedBox(height: 10),
              TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Date (AAAA-MM-JJ)')),
              const SizedBox(height: 10),
              TextField(controller: lieuCtrl, decoration: const InputDecoration(labelText: 'Lieu')),
              const SizedBox(height: 10),
              TextField(controller: noteCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Note')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              try {
                await ApiService.instance.put('evenements/${widget.evenementId}', {
                  'nom': nomCtrl.text.trim(),
                  'date_evenement': dateCtrl.text.trim(),
                  'lieu': lieuCtrl.text.trim(),
                  'note': noteCtrl.text.trim(),
                });
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) showAppSnack(ctx, e.toString(), isError: true);
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    if (saved == true) {
      if (mounted) showAppSnack(context, 'Événement modifié.');
      _load();
    }
  }

  Future<void> _deleteEvenement() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer cet événement ?'),
        content: const Text('Cette action supprimera aussi tous les soutiens liés. Elle est irréversible.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ApiService.instance.delete('evenements/${widget.evenementId}');
      if (mounted) {
        showAppSnack(context, 'Événement supprimé.');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isClosed = _evt?['statut'] == 'cloture';
    final total = ((_stats?['total_argent_fcfa'] ?? 0) as num).toInt();

    return Scaffold(
      appBar: AppBar(
        title: Text((_evt?['nom'] ?? 'Événement').toString()),
        actions: [
          if (_evt != null)
            StatusBadge(label: isClosed ? 'Clôturé' : 'Ouvert', isOpen: !isClosed),
          if (_evt != null)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (v) {
                if (v == 'edit') _editEvenement();
                if (v == 'delete') _deleteEvenement();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 8),
                      Text('Modifier'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                      SizedBox(width: 8),
                      Text('Supprimer', style: TextStyle(color: AppColors.danger)),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      floatingActionButton: (!isClosed && _evt != null)
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () async {
                final ok = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => SoutienFormScreen(initialEvenementId: widget.evenementId)),
                );
                if (ok == true) _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('Soutien', style: TextStyle(fontWeight: FontWeight.w700)),
            )
          : null,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _load,
        child: _loading && _evt == null
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${formatDateFr(_evt?['date_evenement']?.toString())} · ${_evt?['lieu'] ?? ''}',
                          style: const TextStyle(color: AppColors.muted, fontSize: 13.5),
                        ),
                        const SizedBox(height: 6),
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: formatFcfa(total),
                                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.ink),
                              ),
                              const TextSpan(
                                text: ' FCFA',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.inkSecondary),
                              ),
                            ],
                          ),
                        ),
                        if (_nature.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              '${_nature.length} don(s) en nature listé(s) à part (hors total FCFA)',
                              style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _tab == 0 ? AppColors.primary : AppColors.surface,
                            foregroundColor: _tab == 0 ? Colors.white : AppColors.inkSecondary,
                            minimumSize: const Size(0, 42),
                            side: BorderSide(color: _tab == 0 ? AppColors.primary : AppColors.border),
                          ),
                          onPressed: () => setState(() => _tab = 0),
                          child: Text('En argent (${_argent.length})'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _tab == 1 ? AppColors.primary : AppColors.surface,
                            foregroundColor: _tab == 1 ? Colors.white : AppColors.inkSecondary,
                            minimumSize: const Size(0, 42),
                            side: BorderSide(color: _tab == 1 ? AppColors.primary : AppColors.border),
                          ),
                          onPressed: () => setState(() => _tab = 1),
                          child: Text('En nature (${_nature.length})'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (_tab == 0)
                    _argent.isEmpty
                        ? const Padding(padding: EdgeInsets.all(28), child: Center(child: Text('Aucun soutien en argent.', style: TextStyle(color: AppColors.muted))))
                        : GroupedListCard(
                            children: _argent.map((s) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(s.nomDonateur, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                                          Text(
                                            '${s.estMembre ? 'Membre' : 'Non-membre'} · ${s.modeLabel ?? ''}',
                                            style: const TextStyle(fontSize: 13, color: AppColors.muted),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text('${formatFcfa(s.montantFcfa ?? 0)} FCFA', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                  ],
                                ),
                              );
                            }).toList(),
                          )
                  else
                    _nature.isEmpty
                        ? const Padding(padding: EdgeInsets.all(28), child: Center(child: Text('Aucun don en nature.', style: TextStyle(color: AppColors.muted))))
                        : GroupedListCard(
                            children: _nature.map((s) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(s.natureDon ?? '', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                                          Text('${s.nomDonateur} · ${s.quantite ?? ''}', style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                                        ],
                                      ),
                                    ),
                                    StatusBadge(
                                      label: s.valeurEstimeeFcfa != null ? '≈ ${formatFcfa(s.valeurEstimeeFcfa!)} F' : 'En nature',
                                      isSand: true,
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),

                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: OutlinedButton(onPressed: () => _openPdf('fiche'), child: const Text('Fiche PDF'))),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: isClosed ? () => _openPdf('rapport') : () => _toggleCloture(false),
                          child: Text(isClosed ? 'Rapport PDF' : 'Clôturer'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
