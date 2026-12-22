import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';

class SoutienFormScreen extends StatefulWidget {
  final int? initialEvenementId;
  const SoutienFormScreen({super.key, this.initialEvenementId});

  @override
  State<SoutienFormScreen> createState() => _SoutienFormScreenState();
}

class _SoutienFormScreenState extends State<SoutienFormScreen> {
  bool _loading = true;
  bool _saving = false;
  bool _didSaveAny = false;

  List<EvenementSummary> _evts = [];
  int? _evtId;
  String _type = 'argent'; // 'argent' | 'nature'
  String _mode = 'especes';
  bool _estMembre = false;
  bool _anonyme = false;

  final _nomCtrl = TextEditingController();
  final _montantCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  final _natureCtrl = TextEditingController();
  final _qteCtrl = TextEditingController();
  final _valEstCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await ApiService.instance.get('evenements');
      final list = (res['data']['evenements'] as List)
          .map((e) => EvenementSummary.fromJson(e as Map<String, dynamic>))
          .where((e) => e.isOuvert)
          .toList();
      setState(() {
        _evts = list;
        if (list.isNotEmpty) {
          _evtId = list.any((e) => e.id == widget.initialEvenementId)
              ? widget.initialEvenementId
              : list.first.id;
        }
      });
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save({required bool stayOnPage}) async {
    if (_evtId == null) return;
    if (!_anonyme && _nomCtrl.text.trim().isEmpty) {
      showAppSnack(context, 'Renseignez le nom ou cochez « Donateur anonyme ».', isError: true);
      return;
    }

    final payload = <String, dynamic>{
      'evenement_id': _evtId,
      'type_soutien': _type,
      'anonyme': _anonyme,
      'est_membre': _estMembre,
      'nom_donateur': _anonyme ? '' : _nomCtrl.text.trim(),
      'date_soutien': todayIso(),
    };

    if (_type == 'argent') {
      final m = int.tryParse(_montantCtrl.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
      if (m <= 0) {
        showAppSnack(context, 'Saisissez un montant valide.', isError: true);
        return;
      }
      payload['montant_fcfa'] = m;
      payload['mode_paiement'] = _mode;
      payload['reference_transaction'] = _refCtrl.text.trim();
    } else {
      if (_natureCtrl.text.trim().isEmpty) {
        showAppSnack(context, 'Décrivez la nature du don.', isError: true);
        return;
      }
      payload['nature_don'] = _natureCtrl.text.trim();
      payload['quantite'] = _qteCtrl.text.trim();
      payload['valeur_estimee_fcfa'] = _valEstCtrl.text.trim();
    }

    setState(() => _saving = true);
    try {
      await ApiService.instance.post('soutiens', payload);
      _didSaveAny = true;
      if (!mounted) return;
      showAppSnack(context, 'Soutien enregistré !');
      if (stayOnPage) {
        _nomCtrl.clear();
        _montantCtrl.clear();
        _refCtrl.clear();
        _natureCtrl.clear();
        _qteCtrl.clear();
        _valEstCtrl.clear();
        await _load();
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
    final current = _evts.where((e) => e.id == _evtId).firstOrNull;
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
          title: const Text('Nouveau soutien'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : current == null
                ? const Center(child: Text('Aucun événement ouvert.', style: TextStyle(color: AppColors.muted)))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    children: [
                      // Bandeau crème conforme à Saisir un soutien@1x.png
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSand,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Total de l’événement', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.sandText)),
                                const SizedBox(height: 2),
                                Text(
                                  '${formatFcfa(current.totalArgentFcfa)} FCFA',
                                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: AppColors.sandText),
                                ),
                              ],
                            ),
                            Text(
                              '${current.nbSoutiens} soutiens\ndéjà saisis',
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.sandText),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Toggle En argent / En nature
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8E5DA),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            _SegBtn(
                              label: 'En argent',
                              active: _type == 'argent',
                              onTap: () => setState(() => _type = 'argent'),
                            ),
                            _SegBtn(
                              label: 'En nature',
                              active: _type == 'nature',
                              onTap: () => setState(() => _type = 'nature'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      const Text('Événement', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<int>(
                        initialValue: _evtId,
                        items: _evts
                            .map((e) => DropdownMenuItem(
                                  value: e.id,
                                  child: Text('${e.nom} · ${formatDateFr(e.dateEvenement, withYear: false)}'),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _evtId = v),
                      ),
                      const SizedBox(height: 14),

                      const Text('Nom du donateur', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _nomCtrl,
                        enabled: !_anonyme,
                        decoration: const InputDecoration(hintText: 'Cheikh Gueye'),
                      ),
                      const SizedBox(height: 8),

                      CheckboxListTile(
                        value: _estMembre,
                        onChanged: (v) => setState(() => _estMembre = v ?? false),
                        title: const Text('Membre de l’association', style: TextStyle(fontSize: 15)),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        activeColor: AppColors.primary,
                      ),
                      CheckboxListTile(
                        value: _anonyme,
                        onChanged: (v) => setState(() => _anonyme = v ?? false),
                        title: const Text('Donateur anonyme', style: TextStyle(fontSize: 15)),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        activeColor: AppColors.primary,
                      ),
                      const SizedBox(height: 10),

                      if (_type == 'argent') ...[
                        const Text('Montant (FCFA)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _montantCtrl,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                          decoration: InputDecoration(
                            hintText: '5 000',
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
                        const SizedBox(height: 14),
                        TextField(
                          controller: _refCtrl,
                          decoration: const InputDecoration(labelText: 'Référence transaction (facultatif)'),
                        ),
                      ] else ...[
                        TextField(
                          controller: _natureCtrl,
                          decoration: const InputDecoration(labelText: 'Nature du don (riz, mouton, chaises…)'),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(child: TextField(controller: _qteCtrl, decoration: const InputDecoration(labelText: 'Quantité'))),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _valEstCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'Valeur estimée (F)'),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 26),

                      ElevatedButton(
                        onPressed: _saving ? null : () => _save(stayOnPage: false),
                        child: _saving
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                            : const Text('Enregistrer le soutien'),
                      ),
                      const SizedBox(height: 6),
                      Center(
                        child: TextButton(
                          onPressed: _saving ? null : () => _save(stayOnPage: true),
                          child: const Text(
                            'Enregistrer et en saisir un autre',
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

class _SegBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _SegBtn({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 38,
          decoration: BoxDecoration(
            color: active ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: active
                ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 5, offset: const Offset(0, 2))]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: active ? AppColors.primary : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}
