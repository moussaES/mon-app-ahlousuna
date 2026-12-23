import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';
import 'collecte_detail_screen.dart';
import 'cotisation_form_screen.dart';
import 'evenement_detail_screen.dart';
import 'settings_screen.dart';
import 'soutien_form_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onLogout;
  final ValueChanged<int> onSwitchTab;

  const HomeScreen({super.key, required this.onLogout, required this.onSwitchTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loading = true;
  String? _error;
  String _orgName = 'Ahlou Suna';
  CollecteSummary? _collecte;
  EvenementSummary? _evenement;
  List<CollecteSummary> _collectes = [];
  List<EvenementSummary> _evenements = [];
  int _collecteIndex = 0;
  int _evenementIndex = 0;
  List<Map<String, dynamic>> _derniers = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiService.instance.get('dashboard'),
        ApiService.instance.get('collectes'),
        ApiService.instance.get('evenements'),
      ]);
      final data = results[0]['data'] as Map<String, dynamic>;
      final settings = data['settings'] as Map<String, dynamic>?;
      final colData = results[1]['data'];
      final evtData = results[2]['data'];
      final rawCols = colData is List ? colData : ((colData is Map ? colData['collectes'] : null) as List? ?? []);
      final rawEvts = evtData is List ? evtData : ((evtData is Map ? evtData['evenements'] : null) as List? ?? []);
      final allCols = rawCols
          .map((e) => CollecteSummary.fromJson(e as Map<String, dynamic>))
          .where((c) => c.statut == 'ouverte')
          .toList();
      final allEvts = rawEvts
          .map((e) => EvenementSummary.fromJson(e as Map<String, dynamic>))
          .where((e) => e.statut == 'ouvert')
          .toList();

      setState(() {
        _orgName = (settings?['association_nom'] ?? 'Ahlou Suna').toString();
        _collectes = allCols;
        _evenements = allEvts;
        _collecte = allCols.isNotEmpty
            ? allCols[_collecteIndex.clamp(0, allCols.length - 1)]
            : (data['collecte_en_cours'] != null
                ? CollecteSummary.fromJson(data['collecte_en_cours'] as Map<String, dynamic>)
                : null);
        _evenement = allEvts.isNotEmpty
            ? allEvts[_evenementIndex.clamp(0, allEvts.length - 1)]
            : (data['evenement_en_cours'] != null
                ? EvenementSummary.fromJson(data['evenement_en_cours'] as Map<String, dynamic>)
                : null);
        _derniers = ((data['derniers_versements'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      });
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await ApiService.instance.clearSession();
        widget.onLogout();
        return;
      }
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadCollecteDerniers(int collecteId) async {
    try {
      final res = await ApiService.instance.get('collectes/$collecteId');
      final data = res['data'] as Map<String, dynamic>;
      final raw = (data['cotisations'] as List?) ?? [];
      final mapped = raw.take(6).map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        return <String, dynamic>{
          'nom': m['membre_nom'] ?? m['nom_complet'] ?? '',
          'mode_label': m['mode_label'] ?? m['mode_paiement'] ?? '',
          'heure': m['heure_versement'] ?? '',
          'date': m['date_versement'] ?? '',
          'montant_fcfa': m['montant_fcfa'] ?? 0,
        };
      }).toList();
      if (mounted && _collecte?.id == collecteId) {
        setState(() => _derniers = mapped);
      }
    } catch (_) {}
  }

  Future<void> _openCotisationForm() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CotisationFormScreen(initialCollecteId: _collecte?.id),
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _openSoutienForm() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SoutienFormScreen(initialEvenementId: _evenement?.id),
      ),
    );
    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              // En-tête : Logo + Association / Ahlou Suna + bouton profil
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      ClipOval(
                        child: Image.asset(
                          'assets/images/logo.jpg',
                          width: 46,
                          height: 46,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Association',
                            style: TextStyle(fontSize: 13.5, color: AppColors.muted, fontWeight: FontWeight.w500),
                          ),
                          Text(
                            _orgName,
                            style: const TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => SettingsScreen(onLogout: widget.onLogout)),
                    ),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Icon(Icons.person_outline, color: AppColors.ink, size: 22),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              if (_loading && _collecte == null && _error == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                )
              else if (_error != null)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.danger)),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _load, child: const Text('Réessayer')),
                    ],
                  ),
                )
              else ...[
                // Carte verte : Collectes en cours (basculement horizontal)
                if (_collectes.length <= 1)
                  _buildHeroCollecteCard(_collectes.isNotEmpty ? _collectes.first : _collecte)
                else ...[
                  SizedBox(
                    height: 290,
                    child: PageView.builder(
                      itemCount: _collectes.length,
                      onPageChanged: (i) {
                        setState(() {
                          _collecteIndex = i;
                          _collecte = _collectes[i];
                        });
                        _loadCollecteDerniers(_collectes[i].id);
                      },
                      itemBuilder: (_, i) => Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: _buildHeroCollecteCard(_collectes[i]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildDots(_collectes.length, _collecteIndex),
                ],
                const SizedBox(height: 16),

                // Carte crème : Événements en cours (basculement horizontal)
                if (_evenements.length <= 1)
                  _buildEvenementCard(_evenements.isNotEmpty ? _evenements.first : _evenement)
                else ...[
                  SizedBox(
                    height: 185,
                    child: PageView.builder(
                      itemCount: _evenements.length,
                      onPageChanged: (i) => setState(() {
                        _evenementIndex = i;
                        _evenement = _evenements[i];
                      }),
                      itemBuilder: (_, i) => Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: _buildEvenementCard(_evenements[i]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildDots(_evenements.length, _evenementIndex),
                ],
                const SizedBox(height: 22),

                // Section : Derniers versements
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Derniers versements',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink),
                    ),
                    if (_collecte != null)
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => CollecteDetailScreen(collecteId: _collecte!.id)),
                        ).then((_) => _load()),
                        child: const Text(
                          'Tout voir',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_derniers.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Center(
                      child: Text('Aucun versement récent.', style: TextStyle(color: AppColors.muted)),
                    ),
                  )
                else
                  GroupedListCard(
                    children: _derniers.map((v) {
                      final heure = (v['heure'] ?? '').toString();
                      final sub = '${v['mode_label']} · ${heure.isNotEmpty ? heure : formatDateFr(v['date']?.toString(), withYear: false)}';
                      return InkWell(
                        onTap: _collecte == null
                            ? null
                            : () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => CollecteDetailScreen(collecteId: _collecte!.id)),
                                ).then((_) => _load()),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (v['nom'] ?? '').toString(),
                                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(sub, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                                  ],
                                ),
                              ),
                              RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: formatFcfa((v['montant_fcfa'] ?? 0) as num),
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
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDots(int count, int activeIndex) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final active = i == activeIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: active ? 18 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: active ? AppColors.primary : AppColors.border,
            borderRadius: BorderRadius.circular(99),
          ),
        );
      }),
    );
  }

  Widget _buildHeroCollecteCard(CollecteSummary? c) {
    if (c == null) {
      return Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primaryLight, AppColors.primaryDark],
          ),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Aucune collecte ouverte', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.primary),
              onPressed: () => widget.onSwitchTab(1),
              child: const Text('Gérer les collectes'),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryLight, Color(0xFF17543B)],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F3D2A),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Collecte en cours',
                  style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                c.isOuverte ? 'Ouverte' : 'Clôturée',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            c.nom,
            style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.3),
          ),
          const SizedBox(height: 2),
          Text(
            'Du ${formatDateFr(c.dateDebut, withYear: false)} au ${formatDateFr(c.dateFin, withYear: false)}',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13.5),
          ),
          const SizedBox(height: 14),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: formatFcfa(c.totalFcfa),
                  style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800, letterSpacing: -1),
                ),
                const TextSpan(
                  text: ' FCFA',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${c.nbCotisations} cotisations · ${c.nbMembres} membres',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 14),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                    minimumSize: const Size(0, 46),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _openCotisationForm,
                  child: const Text('+ Cotisation', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.55), width: 1.5),
                    minimumSize: const Size(0, 46),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => CollecteDetailScreen(collecteId: c.id)),
                  ).then((_) => _load()),
                  child: const Text('Voir la collecte', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEvenementCard(EvenementSummary? e) {
    if (e == null) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusBadge(label: 'Événement', isSand: true),
                  SizedBox(height: 8),
                  Text('Aucun événement actif', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                ],
              ),
            ),
            OutlinedButton(
              onPressed: () => widget.onSwitchTab(2),
              child: const Text('Créer'),
            ),
          ],
        ),
      );
    }

    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => EvenementDetailScreen(evenementId: e.id)),
      ).then((_) => _load()),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const StatusBadge(label: 'Événement', isSand: true),
                  const SizedBox(height: 9),
                  Text(
                    '${e.nom} · ${formatDateFr(e.dateEvenement, withYear: false)}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink),
                  ),
                  const SizedBox(height: 2),
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: formatFcfa(e.totalArgentFcfa),
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink),
                        ),
                        const TextSpan(
                          text: ' FCFA',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.inkSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${e.nbSoutiens} soutiens reçus',
                    style: const TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 46),
                padding: const EdgeInsets.symmetric(horizontal: 18),
              ),
              onPressed: _openSoutienForm,
              child: const Text('+ Soutien'),
            ),
          ],
        ),
      ),
    );
  }
}
