import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';

class CotisationFormScreen extends StatefulWidget {
  final int? initialCollecteId;
  const CotisationFormScreen({super.key, this.initialCollecteId});

  @override
  State<CotisationFormScreen> createState() => _CotisationFormScreenState();
}

class _CotisationFormScreenState extends State<CotisationFormScreen> {
  bool _loading = true;
  bool _saving = false;
  bool _didSaveAny = false;

  List<CollecteSummary> _collectes = [];
  List<MembreModel> _membres = [];

  int? _collecteId;
  MembreModel? _membre;
  String _mode = 'wave';
  final _montantCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  final _dateCtrl = TextEditingController(text: todayIso());

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        ApiService.instance.get('collectes'),
        ApiService.instance.get('membres', {'statut': 'actif'}),
      ]);
      final cols = (results[0]['data']['collectes'] as List)
          .map((e) => CollecteSummary.fromJson(e as Map<String, dynamic>))
          .where((c) => c.isOuverte)
          .toList();
      final mems = (results[1]['data']['membres'] as List)
          .map((e) => MembreModel.fromJson(e as Map<String, dynamic>))
          .toList();

      setState(() {
        _collectes = cols;
        _membres = mems;
        if (cols.isNotEmpty) {
          _collecteId = cols.any((c) => c.id == widget.initialCollecteId)
              ? widget.initialCollecteId
              : cols.first.id;
        }
        if (mems.isNotEmpty) _membre = mems.first;
      });
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickMembre() async {
    final searchCtrl = TextEditingController();
    final picked = await showModalBottomSheet<MembreModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final q = searchCtrl.text.trim().toLowerCase();
          final filtered = q.isEmpty
              ? _membres
              : _membres.where((m) => m.nomComplet.toLowerCase().contains(q) || m.telephone.contains(q)).toList();
          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.72,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text('Choisir un membre', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: searchCtrl,
                    onChanged: (_) => setSheetState(() {}),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Rechercher un membre…',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final m = filtered[i];
                        return ListTile(
                          title: Text(m.nomComplet, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(m.telephone.isNotEmpty ? m.telephone : m.quartier),
                          onTap: () => Navigator.pop(ctx, m),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (picked != null) setState(() => _membre = picked);
  }

  Future<void> _save({required bool stayOnPage}) async {
    final montant = int.tryParse(_montantCtrl.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
    if (_collecteId == null || _membre == null) {
      showAppSnack(context, 'Sélectionnez une collecte et un membre.', isError: true);
      return;
    }
    if (montant <= 0) {
      showAppSnack(context, 'Saisissez un montant valide en FCFA.', isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await ApiService.instance.post('cotisations', {
        'collecte_id': _collecteId,
        'membre_id': _membre!.id,
        'montant_fcfa': montant,
        'mode_paiement': _mode,
        'reference_transaction': _refCtrl.text.trim(),
        'date_versement': _dateCtrl.text.trim(),
      });
      _didSaveAny = true;
      if (!mounted) return;
      showAppSnack(context, 'Cotisation enregistrée !');
      if (stayOnPage) {
        _montantCtrl.clear();
        _refCtrl.clear();
      } else {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _didSaveAny);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context, _didSaveAny),
          ),
          title: const Text('Nouvelle cotisation'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : _collectes.isEmpty
                ? const Center(child: Text('Aucune collecte ouverte.', style: TextStyle(color: AppColors.muted)))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                    children: [
                      const Text('Collecte', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<int>(
                        initialValue: _collecteId,
                        decoration: const InputDecoration(),
                        items: _collectes
                            .map((c) => DropdownMenuItem(value: c.id, child: Text(c.nom)))
                            .toList(),
                        onChanged: (v) => setState(() => _collecteId = v),
                      ),
                      const SizedBox(height: 16),

                      const Text('Membre', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: _pickMembre,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border, width: 1.4),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _membre?.nomComplet ?? 'Choisir un membre',
                                style: const TextStyle(fontSize: 15.5, color: AppColors.ink),
                              ),
                              const Icon(Icons.search, color: AppColors.muted, size: 20),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      const Text('Montant (FCFA)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _montantCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.ink),
                        decoration: InputDecoration(
                          hintText: '25 000',
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: AppColors.primary, width: 1.9),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: AppColors.primary, width: 2.2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      const Text('Mode de paiement', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      const SizedBox(height: 8),
                      PaymentModeSelector(
                        value: _mode,
                        onChanged: (v) => setState(() => _mode = v),
                      ),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            flex: 6,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Référence de transaction', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: _refCtrl,
                                  decoration: const InputDecoration(hintText: 'T-48213907'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 4,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Date', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: _dateCtrl,
                                  decoration: const InputDecoration(hintText: 'AAAA-MM-JJ'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 36),

                      ElevatedButton(
                        onPressed: _saving ? null : () => _save(stayOnPage: false),
                        child: _saving
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                            : const Text('Enregistrer la cotisation'),
                      ),
                      const SizedBox(height: 6),
                      Center(
                        child: TextButton(
                          onPressed: _saving ? null : () => _save(stayOnPage: true),
                          child: const Text(
                            'Enregistrer et en saisir une autre',
                            style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 15),
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
