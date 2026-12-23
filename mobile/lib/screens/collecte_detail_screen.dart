import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';
import 'cotisation_form_screen.dart';

class CollecteDetailScreen extends StatefulWidget {
  final int collecteId;
  const CollecteDetailScreen({super.key, required this.collecteId});

  @override
  State<CollecteDetailScreen> createState() => _CollecteDetailScreenState();
}

class _CollecteDetailScreenState extends State<CollecteDetailScreen> {
  bool _loading = true;
  int _tab = 0; // 0 = versements, 1 = non cotisants
  final _searchCtrl = TextEditingController();

  Map<String, dynamic>? _collecte;
  Map<String, dynamic>? _stats;
  List<CotisationItem> _cotisations = [];
  List<MembreModel> _nonCotisants = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.instance.get(
        'collectes/${widget.collecteId}',
        {'q': _searchCtrl.text.trim()},
      );
      final data = res['data'] as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          _collecte = data['collecte'] as Map<String, dynamic>;
          _stats = data['stats'] as Map<String, dynamic>;
          _cotisations = (data['cotisations'] as List)
              .map((e) => CotisationItem.fromJson(e as Map<String, dynamic>))
              .toList();
          _nonCotisants = (data['non_cotisants'] as List)
              .map((e) => MembreModel.fromJson(e as Map<String, dynamic>))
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
    final uri = ApiService.instance.buildAuthorizedUri('reports/collectes/${widget.collecteId}/$kind');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _toggleCloture(bool isClosed) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isClosed ? 'Rouvrir la collecte ?' : 'Clôturer la collecte ?'),
        content: Text(
          isClosed
              ? 'La collecte redeviendra modifiable. Cette action sera journalisée.'
              : 'Elle n’acceptera plus de saisie et le rapport de clôture PDF sera figé.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(isClosed ? 'Rouvrir' : 'Clôturer')),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ApiService.instance.post('collectes/${widget.collecteId}/${isClosed ? 'reouvrir' : 'cloturer'}');
      if (mounted) showAppSnack(context, isClosed ? 'Collecte rouverte.' : 'Collecte clôturée.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _cancelCotisation(CotisationItem c) async {
    final motifCtrl = TextEditingController(text: 'Erreur de saisie');
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Annuler le versement de ${c.membreNom} ?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${formatFcfa(c.montantFcfa)} FCFA · ${c.modeLabel}'),
            const SizedBox(height: 12),
            TextField(controller: motifCtrl, decoration: const InputDecoration(labelText: 'Motif')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Retour')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Annuler (tracé)'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ApiService.instance.post('cotisations/${c.id}/annuler', {'motif': motifCtrl.text.trim()});
      if (mounted) showAppSnack(context, 'Cotisation annulée et conservée dans le journal.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _editCollecte() async {
    if (_collecte == null) return;
    final nomCtrl = TextEditingController(text: (_collecte!['nom'] ?? '').toString());
    final debutCtrl = TextEditingController(text: (_collecte!['date_debut'] ?? '').toString());
    final finCtrl = TextEditingController(text: (_collecte!['date_fin'] ?? '').toString());
    final objCtrl = TextEditingController(text: (_collecte!['objectif_fcfa'] ?? '').toString());
    final noteCtrl = TextEditingController(text: (_collecte!['note'] ?? '').toString());

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        bool saving = false;
        return StatefulBuilder(
          builder: (ctx, setDlgState) => AlertDialog(
            title: const Text('Modifier la collecte'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nomCtrl, decoration: const InputDecoration(labelText: 'Nom')),
                  const SizedBox(height: 10),
                  TextField(controller: debutCtrl, decoration: const InputDecoration(labelText: 'Début (AAAA-MM-JJ)')),
                  const SizedBox(height: 10),
                  TextField(controller: finCtrl, decoration: const InputDecoration(labelText: 'Fin (AAAA-MM-JJ)')),
                  const SizedBox(height: 10),
                  TextField(controller: objCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Objectif FCFA')),
                  const SizedBox(height: 10),
                  TextField(controller: noteCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Note')),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
              ElevatedButton(
                onPressed: saving
                    ? null
                    : () async {
                        setDlgState(() => saving = true);
                        try {
                          await ApiService.instance.put('collectes/${widget.collecteId}', {
                            'nom': nomCtrl.text.trim(),
                            'date_debut': debutCtrl.text.trim(),
                            'date_fin': finCtrl.text.trim(),
                            'objectif_fcfa': objCtrl.text.trim(),
                            'note': noteCtrl.text.trim(),
                          });
                          if (ctx.mounted) Navigator.pop(ctx, true);
                        } catch (e) {
                          if (ctx.mounted) {
                            setDlgState(() => saving = false);
                            showAppSnack(ctx, e.toString(), isError: true);
                          }
                        }
                      },
                child: const Text('Enregistrer'),
              ),
            ],
          ),
        );
      },
    );
    if (saved == true) {
      if (mounted) showAppSnack(context, 'Collecte modifiée.');
      _load();
    }
  }

  Future<void> _deleteCollecte() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer cette collecte ?'),
        content: const Text('Cette action supprimera aussi toutes les cotisations liées. Elle est irréversible.'),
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
      await ApiService.instance.delete('collectes/${widget.collecteId}');
      if (mounted) {
        showAppSnack(context, 'Collecte supprimée.');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isClosed = _collecte?['statut'] == 'cloturee';
    final parMode = (_stats?['par_mode'] as Map<String, dynamic>?) ?? {};
    final esp = ((parMode['especes']?['montant'] ?? 0) as num).toInt();
    final wave = ((parMode['wave']?['montant'] ?? 0) as num).toInt();
    final om = ((parMode['orange_money']?['montant'] ?? 0) as num).toInt();
    final total = ((_stats?['total_fcfa'] ?? 0) as num).toInt();
    final nb = ((_stats?['nb_cotisations'] ?? 0) as num).toInt();

    return Scaffold(
      appBar: AppBar(
        title: Text((_collecte?['nom'] ?? 'Collecte').toString()),
        actions: [
          if (_collecte != null)
            StatusBadge(label: isClosed ? 'Clôturée' : 'Ouverte', isOpen: !isClosed),
          if (_collecte != null)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (v) {
                if (v == 'edit') _editCollecte();
                if (v == 'delete') _deleteCollecte();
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
      floatingActionButton: (!isClosed && _collecte != null)
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () async {
                final ok = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => CotisationFormScreen(initialCollecteId: widget.collecteId)),
                );
                if (ok == true) _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('Cotisation', style: TextStyle(fontWeight: FontWeight.w700)),
            )
          : null,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _load,
        child: _loading && _collecte == null
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
                children: [
                  // Panneau résumé + 3 modes (conforme maquette Détail d'une collecte)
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
                        Text('Total collecté · $nb cotisations', style: const TextStyle(color: AppColors.muted, fontSize: 13.5)),
                        const SizedBox(height: 4),
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: formatFcfa(total),
                                style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: AppColors.ink, letterSpacing: -0.8),
                              ),
                              const TextSpan(
                                text: ' FCFA',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.inkSecondary),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _ModeTile(label: 'Espèces', value: formatFcfa(esp)),
                            const SizedBox(width: 8),
                            _ModeTile(label: 'Wave', value: formatFcfa(wave)),
                            const SizedBox(width: 8),
                            _ModeTile(label: 'Orange Money', value: formatFcfa(om)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Onglets Versements / Non cotisants
                  Row(
                    children: [
                      _TabChip(label: 'Versements ($nb)', active: _tab == 0, onTap: () => setState(() => _tab = 0)),
                      const SizedBox(width: 8),
                      _TabChip(
                        label: 'Non cotisants (${_nonCotisants.length})',
                        active: _tab == 1,
                        onTap: () => setState(() => _tab = 1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (_tab == 0) ...[
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => _load(),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search, color: AppColors.muted),
                        hintText: 'Rechercher un membre',
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_cotisations.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(28),
                        child: Center(child: Text('Aucune cotisation trouvée.', style: TextStyle(color: AppColors.muted))),
                      )
                    else
                      GroupedListCard(
                        children: _cotisations.map((c) {
                          return InkWell(
                            onTap: isClosed || c.annulee ? null : () => _cancelCotisation(c),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(c.membreNom, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${c.modeLabel} · ${formatDateFr(c.dateVersement, withYear: false)}',
                                          style: const TextStyle(fontSize: 13, color: AppColors.muted),
                                        ),
                                      ],
                                    ),
                                  ),
                                  RichText(
                                    text: TextSpan(
                                      children: [
                                        TextSpan(
                                          text: formatFcfa(c.montantFcfa),
                                          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.ink),
                                        ),
                                        const TextSpan(
                                          text: ' FCFA',
                                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.inkSecondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                  ] else ...[
                    if (_nonCotisants.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(28),
                        child: Center(child: Text('Tous les membres actifs ont cotisé !', style: TextStyle(color: AppColors.muted))),
                      )
                    else
                      GroupedListCard(
                        children: _nonCotisants.map((m) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(m.nomComplet, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                      Text(m.telephone.isEmpty ? m.quartier : m.telephone, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                                    ],
                                  ),
                                ),
                                if (m.telephone.isNotEmpty)
                                  IconButton(
                                    icon: const Icon(Icons.call_outlined, color: AppColors.primary),
                                    onPressed: () => launchUrl(Uri.parse('tel:${m.telephone.replaceAll(' ', '')}')),
                                  ),
                                if (m.whatsappPhone.isNotEmpty)
                                  IconButton(
                                    icon: const Icon(Icons.chat_outlined, color: AppColors.primary),
                                    onPressed: () {
                                      final txt = Uri.encodeComponent(
                                        'Assalamou Aleykoum ${m.nomComplet}, rappel amical pour la ${_collecte?['nom']} de Ahlou Suna.',
                                      );
                                      launchUrl(
                                        Uri.parse('https://wa.me/${m.whatsappPhone}?text=$txt'),
                                        mode: LaunchMode.externalApplication,
                                      );
                                    },
                                  ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                  ],

                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _openPdf('fiche'),
                          child: const Text('Fiche PDF'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: isClosed ? () => _openPdf('rapport') : () => _toggleCloture(false),
                          child: Text(isClosed ? 'Rapport PDF' : 'Clôturer'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: TextButton(
                      onPressed: isClosed ? () => _toggleCloture(true) : () => _openPdf('rapport'),
                      child: Text(
                        isClosed ? 'Rouvrir cette collecte en cas d’erreur' : 'Aperçu du rapport de clôture PDF',
                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  final String label;
  final String value;
  const _ModeTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.muted), overflow: TextOverflow.ellipsis),
            const SizedBox(height: 3),
            Text(value, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.ink)),
          ],
        ),
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _TabChip({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? AppColors.primary : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : AppColors.inkSecondary,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ),
    );
  }
}
