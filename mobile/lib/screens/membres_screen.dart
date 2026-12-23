import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';

class MembresScreen extends StatefulWidget {
  const MembresScreen({super.key});

  @override
  State<MembresScreen> createState() => _MembresScreenState();
}

class _MembresScreenState extends State<MembresScreen> {
  bool _loading = true;
  String _statut = 'actif';
  String _typeFilter = '';
  final _searchCtrl = TextEditingController();
  List<MembreModel> _membres = [];
  int _actifs = 0;
  int _archives = 0;
  int _bureau = 0;
  int _simple = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.instance.get('membres', {
        'statut': _statut,
        'type': _typeFilter,
        'q': _searchCtrl.text.trim(),
      });
      final data = res['data'] as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          _membres = (data['membres'] as List)
              .map((e) => MembreModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _actifs = ((data['counts']?['actifs'] ?? 0) as num).toInt();
          _archives = ((data['counts']?['archives'] ?? 0) as num).toInt();
          _bureau = ((data['counts']?['bureau'] ?? 0) as num).toInt();
          _simple = ((data['counts']?['simple'] ?? 0) as num).toInt();
        });
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm([MembreModel? m]) async {
    final isEdit = m != null;
    final nomCtrl = TextEditingController(text: m?.nomComplet ?? '');
    final telCtrl = TextEditingController(text: m?.telephone ?? '');
    final quartierCtrl = TextEditingController(text: m?.quartier ?? '');
    final roleCtrl = TextEditingController(text: m?.roleBureau ?? '');
    String typeMembre = m?.typeMembre ?? 'simple';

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
                Text(isEdit ? 'Modifier le membre' : 'Nouveau membre', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                TextField(controller: nomCtrl, decoration: const InputDecoration(labelText: 'Nom complet')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: typeMembre,
                  decoration: const InputDecoration(labelText: 'Type de membre'),
                  items: const [
                    DropdownMenuItem(value: 'simple', child: Text('Membre simple')),
                    DropdownMenuItem(value: 'bureau', child: Text('Membre du bureau')),
                  ],
                  onChanged: (v) => setSheetState(() => typeMembre = v ?? 'simple'),
                ),
                if (typeMembre == 'bureau') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: roleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Rôle dans le bureau',
                      hintText: 'Ex : Amiir, Da’hwa et Pédagogie, Commission sociale…',
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(controller: telCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Téléphone')),
                const SizedBox(height: 12),
                TextField(controller: quartierCtrl, decoration: const InputDecoration(labelText: 'Quartier / Section')),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setSheetState(() => saving = true);
                          try {
                            final body = {
                              'nom_complet': nomCtrl.text.trim(),
                              'type_membre': typeMembre,
                              'role_bureau': typeMembre == 'bureau' ? roleCtrl.text.trim() : null,
                              'telephone': telCtrl.text.trim(),
                              'quartier': quartierCtrl.text.trim(),
                            };
                            if (isEdit) {
                              await ApiService.instance.put('membres/${m.id}', body);
                            } else {
                              await ApiService.instance.post('membres', body);
                            }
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
                      : Text(isEdit ? 'Enregistrer' : 'Ajouter le membre'),
                ),
                if (isEdit) ...[
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: saving
                        ? null
                        : () async {
                            setSheetState(() => saving = true);
                            try {
                              await ApiService.instance.post('membres/${m.id}/toggle-archive');
                              if (ctx.mounted) Navigator.pop(ctx, true);
                            } catch (e) {
                              if (ctx.mounted) {
                                setSheetState(() => saving = false);
                                showAppSnack(ctx, e.toString(), isError: true);
                              }
                            }
                          },
                    child: Text(m.statut == 'actif' ? 'Archiver ce membre' : 'Réactiver ce membre'),
                  ),
                ],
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
        title: const Text('Membres'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add, size: 19),
              label: const Text('Ajouter', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: Text('Actifs ($_actifs)'),
                    selected: _statut == 'actif' && _typeFilter.isEmpty,
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: (_statut == 'actif' && _typeFilter.isEmpty) ? Colors.white : AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _statut = 'actif';
                        _typeFilter = '';
                      });
                      _load();
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('Bureau ($_bureau)'),
                    selected: _statut == 'actif' && _typeFilter == 'bureau',
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: (_statut == 'actif' && _typeFilter == 'bureau') ? Colors.white : AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _statut = 'actif';
                        _typeFilter = 'bureau';
                      });
                      _load();
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('Simples ($_simple)'),
                    selected: _statut == 'actif' && _typeFilter == 'simple',
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: (_statut == 'actif' && _typeFilter == 'simple') ? Colors.white : AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _statut = 'actif';
                        _typeFilter = 'simple';
                      });
                      _load();
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('Archivés ($_archives)'),
                    selected: _statut == 'archive',
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: _statut == 'archive' ? Colors.white : AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _statut = 'archive';
                        _typeFilter = '';
                      });
                      _load();
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchCtrl,
              onChanged: (_) => _load(),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search, color: AppColors.muted),
                hintText: 'Rechercher par nom, téléphone ou quartier…',
              ),
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
              )
            else if (_membres.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('Aucun membre trouvé.', style: TextStyle(color: AppColors.muted))),
              )
            else
              GroupedListCard(
                children: _membres.map((m) {
                  return InkWell(
                    onTap: () => _openForm(m),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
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
                                        m.nomComplet,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    StatusBadge(
                                      label: m.isBureau
                                          ? ((m.roleBureau != null && m.roleBureau!.isNotEmpty)
                                              ? 'Bureau · ${m.roleBureau}'
                                              : 'Bureau')
                                          : 'Simple',
                                      isSand: m.isBureau,
                                      isOpen: false,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${m.telephone.isEmpty ? 'Sans téléphone' : m.telephone}${m.quartier.isNotEmpty ? ' · ${m.quartier}' : ''}',
                                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('${formatFcfa(m.totalCotiseFcfa)} F', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                              Text('${m.nbCotisations} cotis.', style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                            ],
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
