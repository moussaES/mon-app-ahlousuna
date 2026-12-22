class UserModel {
  final int id;
  final String identifiant;
  final String nomComplet;
  final String role;

  UserModel({
    required this.id,
    required this.identifiant,
    required this.nomComplet,
    required this.role,
  });

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        id: (j['id'] as num).toInt(),
        identifiant: (j['identifiant'] ?? '').toString(),
        nomComplet: (j['nom_complet'] ?? '').toString(),
        role: (j['role'] ?? 'tresorier').toString(),
      );
}

class MembreModel {
  final int id;
  final String nomComplet;
  final String telephone;
  final String quartier;
  final String typeMembre;
  final String? roleBureau;
  final String dateInscription;
  final String statut;
  final int totalCotiseFcfa;
  final int nbCotisations;
  final String whatsappPhone;

  bool get isBureau => typeMembre == 'bureau';

  MembreModel({
    required this.id,
    required this.nomComplet,
    required this.telephone,
    required this.quartier,
    this.typeMembre = 'simple',
    this.roleBureau,
    required this.dateInscription,
    required this.statut,
    this.totalCotiseFcfa = 0,
    this.nbCotisations = 0,
    this.whatsappPhone = '',
  });

  factory MembreModel.fromJson(Map<String, dynamic> j) => MembreModel(
        id: (j['id'] as num).toInt(),
        nomComplet: (j['nom_complet'] ?? '').toString(),
        telephone: (j['telephone'] ?? '').toString(),
        quartier: (j['quartier'] ?? '').toString(),
        typeMembre: (j['type_membre'] ?? 'simple').toString() == 'bureau' ? 'bureau' : 'simple',
        roleBureau: j['role_bureau']?.toString(),
        dateInscription: (j['date_inscription'] ?? '').toString(),
        statut: (j['statut'] ?? 'actif').toString(),
        totalCotiseFcfa: ((j['total_cotise_fcfa'] ?? 0) as num).toInt(),
        nbCotisations: ((j['nb_cotisations'] ?? 0) as num).toInt(),
        whatsappPhone: (j['whatsapp_phone'] ?? '').toString(),
      );
}

class CollecteSummary {
  final int id;
  final String nom;
  final String dateDebut;
  final String dateFin;
  final String statut;
  final int totalFcfa;
  final int nbCotisations;
  final int nbMembres;

  bool get isOuverte => statut == 'ouverte';

  CollecteSummary({
    required this.id,
    required this.nom,
    required this.dateDebut,
    required this.dateFin,
    required this.statut,
    required this.totalFcfa,
    required this.nbCotisations,
    required this.nbMembres,
  });

  factory CollecteSummary.fromJson(Map<String, dynamic> j) => CollecteSummary(
        id: (j['id'] as num).toInt(),
        nom: (j['nom'] ?? '').toString(),
        dateDebut: (j['date_debut'] ?? '').toString(),
        dateFin: (j['date_fin'] ?? '').toString(),
        statut: (j['statut'] ?? 'ouverte').toString(),
        totalFcfa: ((j['total_fcfa'] ?? 0) as num).toInt(),
        nbCotisations: ((j['nb_cotisations'] ?? 0) as num).toInt(),
        nbMembres: ((j['nb_membres'] ?? j['nb_membres_cotisants'] ?? 0) as num).toInt(),
      );
}

class EvenementSummary {
  final int id;
  final String nom;
  final String dateEvenement;
  final String lieu;
  final String statut;
  final int totalArgentFcfa;
  final int nbSoutiens;
  final int nbArgent;
  final int nbNature;

  bool get isOuvert => statut == 'ouvert';

  EvenementSummary({
    required this.id,
    required this.nom,
    required this.dateEvenement,
    required this.lieu,
    required this.statut,
    required this.totalArgentFcfa,
    required this.nbSoutiens,
    this.nbArgent = 0,
    this.nbNature = 0,
  });

  factory EvenementSummary.fromJson(Map<String, dynamic> j) => EvenementSummary(
        id: (j['id'] as num).toInt(),
        nom: (j['nom'] ?? '').toString(),
        dateEvenement: (j['date_evenement'] ?? '').toString(),
        lieu: (j['lieu'] ?? '').toString(),
        statut: (j['statut'] ?? 'ouvert').toString(),
        totalArgentFcfa: ((j['total_argent_fcfa'] ?? 0) as num).toInt(),
        nbSoutiens: ((j['nb_soutiens'] ?? 0) as num).toInt(),
        nbArgent: ((j['nb_argent'] ?? 0) as num).toInt(),
        nbNature: ((j['nb_nature'] ?? 0) as num).toInt(),
      );
}

class CotisationItem {
  final int id;
  final int collecteId;
  final int membreId;
  final String membreNom;
  final String membreTelephone;
  final int montantFcfa;
  final String modePaiement;
  final String modeLabel;
  final String? referenceTransaction;
  final String dateVersement;
  final bool annulee;
  final String? motifAnnulation;

  CotisationItem({
    required this.id,
    required this.collecteId,
    required this.membreId,
    required this.membreNom,
    required this.membreTelephone,
    required this.montantFcfa,
    required this.modePaiement,
    required this.modeLabel,
    required this.referenceTransaction,
    required this.dateVersement,
    required this.annulee,
    this.motifAnnulation,
  });

  factory CotisationItem.fromJson(Map<String, dynamic> j) => CotisationItem(
        id: (j['id'] as num).toInt(),
        collecteId: ((j['collecte_id'] ?? 0) as num).toInt(),
        membreId: ((j['membre_id'] ?? 0) as num).toInt(),
        membreNom: (j['membre_nom'] ?? '').toString(),
        membreTelephone: (j['membre_telephone'] ?? '').toString(),
        montantFcfa: ((j['montant_fcfa'] ?? 0) as num).toInt(),
        modePaiement: (j['mode_paiement'] ?? '').toString(),
        modeLabel: (j['mode_label'] ?? '').toString(),
        referenceTransaction: j['reference_transaction']?.toString(),
        dateVersement: (j['date_versement'] ?? '').toString(),
        annulee: j['annulee'] == true || j['annulee'] == 1,
        motifAnnulation: j['motif_annulation']?.toString(),
      );
}

class SoutienItem {
  final int id;
  final int evenementId;
  final String nomDonateur;
  final bool anonyme;
  final bool estMembre;
  final String? telephone;
  final String typeSoutien;
  final int? montantFcfa;
  final String? natureDon;
  final String? quantite;
  final int? valeurEstimeeFcfa;
  final String? modePaiement;
  final String? modeLabel;
  final String? referenceTransaction;
  final String dateSoutien;
  final bool annule;

  SoutienItem({
    required this.id,
    required this.evenementId,
    required this.nomDonateur,
    required this.anonyme,
    required this.estMembre,
    this.telephone,
    required this.typeSoutien,
    this.montantFcfa,
    this.natureDon,
    this.quantite,
    this.valeurEstimeeFcfa,
    this.modePaiement,
    this.modeLabel,
    this.referenceTransaction,
    required this.dateSoutien,
    required this.annule,
  });

  factory SoutienItem.fromJson(Map<String, dynamic> j) => SoutienItem(
        id: (j['id'] as num).toInt(),
        evenementId: ((j['evenement_id'] ?? 0) as num).toInt(),
        nomDonateur: (j['nom_donateur'] ?? '').toString(),
        anonyme: j['anonyme'] == true || j['anonyme'] == 1,
        estMembre: j['est_membre'] == true || j['est_membre'] == 1,
        telephone: j['telephone']?.toString(),
        typeSoutien: (j['type_soutien'] ?? 'argent').toString(),
        montantFcfa: (j['montant_fcfa'] as num?)?.toInt(),
        natureDon: j['nature_don']?.toString(),
        quantite: j['quantite']?.toString(),
        valeurEstimeeFcfa: (j['valeur_estimee_fcfa'] as num?)?.toInt(),
        modePaiement: j['mode_paiement']?.toString(),
        modeLabel: j['mode_label']?.toString(),
        referenceTransaction: j['reference_transaction']?.toString(),
        dateSoutien: (j['date_soutien'] ?? '').toString(),
        annule: j['annule'] == true || j['annule'] == 1,
      );
}
