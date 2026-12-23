import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';
import 'evenement_detail_screen.dart';

class EvenementsScreen extends StatefulWidget {
  const EvenementsScreen({super.key});

  @override
  State<EvenementsScreen> createState() => _EvenementsScreenState();
}

class _EvenementsScreenState extends State<EvenementsScreen> {
  bool _loading = true;
  List<EvenementSummary> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.instance.get('evenements');
      final list = (res['data']['evenements'] as List)
          .map((e) => EvenementSummary.fromJson(e as Map<String, dynamic>))
          .toList();
      if (mounted) setState(() => _items = list);
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createEvent() async {
    final nomCtrl = TextEditingController();
    final dateCtrl = TextEditingController(text: todayIso());
    final lieuCtrl = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        bool saving = false;
        return StatefulBuilder(
          builder: (ctx, setSheetState) => Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Nouvel événement', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                TextField(controller: nomCtrl, decoration: const InputDecoration(labelText: 'Nom (ex: Ziar annuel)')),
                const SizedBox(height: 12),
                TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Date (AAAA-MM-JJ)')),
                const SizedBox(height: 12),
                TextField(controller: lieuCtrl, decoration: const InputDecoration(labelText: 'Lieu')),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setSheetState(() => saving = true);
                          try {
                            await ApiService.instance.post('evenements', {
                              'nom': nomCtrl.text.trim(),
                              'date_evenement': dateCtrl.text.trim(),
                              'lieu': lieuCtrl.text.trim(),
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
                      : const Text('Créer l’événement'),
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
        title: const Text('Événements'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _createEvent,
              icon: const Icon(Icons.add, size: 19),
              label: const Text('Nouveau', style: TextStyle(fontWeight: FontWeight.w700)),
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
                        child: Center(child: Text('Aucun événement enregistré.', style: TextStyle(color: AppColors.muted))),
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      GroupedListCard(
                        children: _items.map((e) {
                          return InkWell(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => EvenementDetailScreen(evenementId: e.id)),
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
                                              child: Text(e.nom, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                                            ),
                                            const SizedBox(width: 8),
                                            StatusBadge(label: e.isOuvert ? 'Ouvert' : 'Clôturé', isOpen: e.isOuvert),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${formatDateFr(e.dateEvenement)} · ${e.nbSoutiens} soutiens${e.nbNature > 0 ? ' (${e.nbNature} nature)' : ''}',
                                          style: const TextStyle(fontSize: 13, color: AppColors.muted),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    '${formatFcfa(e.totalArgentFcfa)}\nFCFA',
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
