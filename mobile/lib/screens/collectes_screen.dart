import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';
import 'collecte_detail_screen.dart';

class CollectesScreen extends StatefulWidget {
  const CollectesScreen({super.key});

  @override
  State<CollectesScreen> createState() => _CollectesScreenState();
}

class _CollectesScreenState extends State<CollectesScreen> {
  bool _loading = true;
  List<CollecteSummary> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.instance.get('collectes');
      final list = (res['data']['collectes'] as List)
          .map((e) => CollecteSummary.fromJson(e as Map<String, dynamic>))
          .toList();
      if (mounted) setState(() => _items = list);
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createCollecte() async {
    final nomCtrl = TextEditingController();
    final debutCtrl = TextEditingController(text: todayIso());
    final finCtrl = TextEditingController(text: todayIso());
    final objCtrl = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        bool saving = false;
        return StatefulBuilder(
          builder: (ctx, setSheetState) => Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Nouvelle collecte', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                TextField(controller: nomCtrl, decoration: const InputDecoration(labelText: 'Nom de la collecte')),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextField(controller: debutCtrl, decoration: const InputDecoration(labelText: 'Début (AAAA-MM-JJ)'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: finCtrl, decoration: const InputDecoration(labelText: 'Fin (AAAA-MM-JJ)'))),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: objCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Objectif FCFA (facultatif)'),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setSheetState(() => saving = true);
                          try {
                            await ApiService.instance.post('collectes', {
                              'nom': nomCtrl.text.trim(),
                              'date_debut': debutCtrl.text.trim(),
                              'date_fin': finCtrl.text.trim(),
                              'objectif_fcfa': objCtrl.text.trim(),
                            });
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } catch (e) {
                            if (ctx.mounted) {
                              setSheetState(() => saving = false);
                              showAppSnack(ctx, e.toString(), isError: true);
                            }
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Créer la collecte'),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Collectes'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _createCollecte,
              icon: const Icon(Icons.add, size: 19),
              label: const Text('Nouvelle', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : _items.isEmpty
                ? ListView(
                    children: const [
                      Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: Text('Aucune collecte enregistrée.', style: TextStyle(color: AppColors.muted))),
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      GroupedListCard(
                        children: _items.map((c) {
                          return InkWell(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => CollecteDetailScreen(collecteId: c.id)),
                            ).then((_) => _load()),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                c.nom,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            StatusBadge(
                                              label: c.isOuverte ? 'Ouverte' : 'Clôturée',
                                              isOpen: c.isOuverte,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Du ${formatDateFr(c.dateDebut, withYear: false)} au ${formatDateFr(c.dateFin)} · ${c.nbCotisations} cotis.',
                                          style: const TextStyle(fontSize: 13, color: AppColors.muted),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    '${formatFcfa(c.totalFcfa)}\nFCFA',
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, height: 1.2),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
      ),
    );
  }
}
