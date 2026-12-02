import 'package:sigh_domaine/sigh_domaine.dart';

/// Une ligne de signature d'une pièce. Le NOM n'est jamais écrit dans le code : une signature qui porte une [qualite] (`PaiQualite`) et pas de nom reçoit,
/// à l'aperçu et au PDF (`afficherApercu`), le nom de l'agent qui porte cette qualité au dossier du personnel ; sans titulaire, la pièce imprime une
/// ligne de signature sans nom, que l'on signe à la main.
class Signature {
  /// Le libellé de la signature de la direction ADMINISTRATIVE sur toute pièce (Direction de CNT, 30/11/2026 : « DIRECTRICE ADMINISTRATIVE », qui remplace « La Direction » du 27/11/2026).
  /// Une seule source : un appelant qui écrit encore l'ancien libellé de la direction (sans qualité, ou de qualité [PaiQualite.daf]) obtient celui-ci ; les signatures de la direction
  /// médicale ou générale (qualité [PaiQualite.directeurMedical] ou [PaiQualite.direction]) gardent « La Direction ». Le NOM du titulaire n'est jamais écrit ici : il est lu au dossier du personnel.
  static const String libelleDirectriceAdministrative = 'La Directrice Administrative';
  static const String _libelleDirectionHistorique = 'La Direction';

  const Signature(String role, {this.nom, this.mention = 'Signature', this.qualite, this.nomFige = false})
      : role = role == _libelleDirectionHistorique && (qualite == null || qualite == PaiQualite.daf) ? libelleDirectriceAdministrative : role;
  final String role;
  final String? nom;
  final String mention;
  final PaiQualite? qualite;

  /// Le [nom] est celui du signataire ENREGISTRÉ sur la pièce (l'opérateur, le laborantin, celui qui a dispensé) : l'organigramme ne porte que le titulaire ACTUEL, il ne
  /// remplace donc JAMAIS ce nom, même vide (un signataire d'époque ne se devine pas : la ligne reste sans nom, à signer à la main). La [qualite] ne sert alors qu'à lire l'intitulé.
  final bool nomFige;

  /// La même signature, avec le nom lu au personnel.
  Signature avecNom(String? n) => Signature(role, nom: n, mention: mention, qualite: qualite, nomFige: nomFige);

  /// La même signature, avec l'INTITULÉ du poste lu à l'organigramme : [role] n'est alors que le repli écrit à l'appelant, remplacé par ce que l'organigramme nomme.
  Signature avecIntitule(String i) => Signature(i, nom: nom, mention: mention, qualite: qualite, nomFige: nomFige);

  /// Reste-t-il à lire le nom de cette signature au personnel ?
  bool get aResoudre => qualite != null && !nomFige && (nom == null || nom!.isEmpty);
}

/// Pièce A4 (`P.etat`) : en-tête légal UNIQUE (jamais passé par l'appelant), titre, filtres en force, contenu tabulaire dont le total est
/// calculé, lieu et date, signatures, pied normalisé (utilisateur, date/heure, identifiant). Une seule description pour l'aperçu ET le PDF.
/// Un bloc de contenu d'une pièce, dans l'ordre d'impression : le même ordre sert l'aperçu et le PDF.
sealed class BlocPiece {
  const BlocPiece();
}

class BlocTableau extends BlocPiece {
  const BlocTableau(this.tableau, {this.titre, this.alerte = false});
  final TableauEtat tableau;

  /// Intertitre (« Prestations réglées », « Reste à régler ») ; `alerte` le met en rouge.
  final String? titre;
  final bool alerte;
}

/// L'organigramme de la clinique (lot ORG2) : un diagramme de boîtes et de connecteurs, mis en page par le domaine (`orgMiseEnPage`, les mêmes mesures que
/// `P.organigramme` de la maquette). Sert l'aperçu ET le PDF, en A4 paysage.
class BlocOrganigramme extends BlocPiece {
  const BlocOrganigramme(this.miseEnPage);
  final OrgMiseEnPage miseEnPage;
}

/// Un TEXTE RICHE (introduction, conclusion d'un rapport, 23/11/2026) : les lignes typées rendues par le domaine (`texteRicheLignes`) : titres, puces, numéros, citations, gras / italique / souligné,
/// alignement. Le PDF et l'aperçu partent de la même description, sur le papier à en-tête officiel (aucune police, couleur ou taille libre : le gabarit règle la mise en forme).
class BlocRiche extends BlocPiece {
  const BlocRiche(this.lignes);
  final List<LigneRiche> lignes;
}

/// Un code QR (lot SAT : l'affiche A4 de la satisfaction en ligne), dessiné en vectoriel par l'aperçu ET par le PDF depuis la même matrice de modules (aucune requête réseau).
/// [legende] se lit sous le code ; [matrice] est `modules[ligne][colonne]` (vrai : module noir), zone de silence non comprise.
class BlocQr extends BlocPiece {
  const BlocQr(this.matrice, {this.legende, this.cote = 220});
  final List<List<bool>> matrice;
  final String? legende;

  /// Côté du carré imprimé, en points (A4 : 595 de large).
  final double cote;
}

class BlocTexte extends BlocPiece {
  const BlocTexte(this.texte, {this.gras = false, this.italique = false, this.solidaire = false});
  final String texte;
  final bool gras;
  final bool italique;

  /// Vrai : intertitre ou libellé qui reste SUR LA MÊME PAGE que le bloc qui le suit (au PDF, jamais seul en bas de page) ; ignoré par l'aperçu, qui ne se coupe pas en pages.
  final bool solidaire;
}

/// LE BLOC FISCAL d'une facture normalisée (Direction, 27/11/2026, d'après l'exemple du dispositif e-MECeF) : un cadre en pointillés, centré : titre, lignes (NIM, code
/// MECeF/DGI), le QR, le contenu du QR en clair, la date de normalisation. [echantillon] : un exemplaire de présentation, filigrané « ÉCHANTILLON, SANS VALEUR FISCALE ».
class BlocCadreFiscal extends BlocPiece {
  const BlocCadreFiscal({required this.titre, required this.lignes, required this.qr, this.contenuQr, this.pied, this.echantillon = false});
  final String titre;
  final List<String> lignes;
  final String qr;
  final String? contenuQr;
  final String? pied;
  final bool echantillon;
}

/// LE FORMULAIRE IMPRIMÉ (Direction, 27/11/2026 : « le format exact » des formulaires officiels fournis) : une grille de cellules bordées, chacune portant des lignes de
/// morceaux (texte, case à cocher, valeur ou pointillés à remplir). Un groupe pose, à droite de plusieurs rangées, une cellule haute (le cadre « Observations »).
/// UNE description pour l'aperçu et le PDF.
sealed class PartForm {
  const PartForm();
}

/// Un texte (gras, italique, centré selon la cellule).
class TxtForm extends PartForm {
  const TxtForm(this.texte, {this.gras = false, this.italique = false});
  final String texte;
  final bool gras, italique;
}

/// Une case à cocher avec son libellé (avant la case, ou après si [apres]) ; [cochee] la marque d'une croix.
class CaseForm extends PartForm {
  const CaseForm(this.libelle, {this.cochee = false, this.apres = false});
  final String libelle;
  final bool cochee, apres;
}

/// Une valeur à remplir : la valeur saisie (soulignée) ou, vide, des pointillés de [largeurMm].
class PointsForm extends PartForm {
  const PointsForm(this.valeur, {this.largeurMm = 40});
  final String valeur;
  final double largeurMm;
}

/// Des pointillés de [largeurMm], coupés par des espaces (un mot trop long ne se coupe pas : il dépasserait la cellule).
String pointillesForm(double largeurMm) => List.filled((largeurMm / 9).ceil().clamp(1, 40), '..........').join(' ');

class CelluleForm {
  const CelluleForm(this.lignes, {this.flex = 1, this.hauteurMm = 0, this.centre = false, this.taille});
  final List<List<PartForm>> lignes;
  final int flex;
  final double hauteurMm;
  final bool centre;

  /// Corps du texte de la cellule (points) ; vide : le corps du formulaire.
  final double? taille;
}

sealed class LigneFormulaire {
  const LigneFormulaire();
}

class RangeeForm extends LigneFormulaire {
  const RangeeForm(this.cellules);
  final List<CelluleForm> cellules;
}

class GroupeForm extends LigneFormulaire {
  const GroupeForm(this.gauche, this.droite, {this.flexGauche = 10, this.flexDroite = 3});
  final List<RangeeForm> gauche;
  final CelluleForm droite;
  final int flexGauche, flexDroite;
}

/// UN DESSIN VECTORIEL imprimé (la grille du partogramme) : des primitives en millimètres, rendues à l'identique à l'aperçu et au PDF.
sealed class PrimDessin {
  const PrimDessin();
}

class TraitD extends PrimDessin {
  const TraitD(this.x1, this.y1, this.x2, this.y2, {this.epaisseur = 0.2, this.gris = 0, this.tirets = false});
  final double x1, y1, x2, y2, epaisseur, gris;
  final bool tirets;
}

class RectD extends PrimDessin {
  const RectD(this.x, this.y, this.l, this.h, {this.epaisseur = 0.2, this.remplissage});
  final double x, y, l, h, epaisseur;

  /// 0 (noir) à 1 (blanc) ; null : pas de remplissage.
  final double? remplissage;
}

class CercleD extends PrimDessin {
  const CercleD(this.x, this.y, this.r, {this.plein = false, this.epaisseur = 0.3});
  final double x, y, r, epaisseur;
  final bool plein;
}

class CroixD extends PrimDessin {
  const CroixD(this.x, this.y, this.t, {this.epaisseur = 0.35});
  final double x, y, t, epaisseur;
}

class TexteD extends PrimDessin {
  const TexteD(this.x, this.y, this.texte, {this.taille = 6, this.gras = false, this.centre = false});
  final double x, y, taille;
  final String texte;
  final bool gras, centre;
}

class BlocDessin extends BlocPiece {
  const BlocDessin(this.largeurMm, this.hauteurMm, this.primitives);
  final double largeurMm, hauteurMm;
  final List<PrimDessin> primitives;
}

/// Un saut de page (une pièce de plusieurs fiches : chacune commence sa page) ; à l'aperçu, un simple intervalle.
class SautDePage extends BlocPiece {
  const SautDePage();
}

class BlocFormulaire extends BlocPiece {
  const BlocFormulaire(this.lignes, {this.serre = false});
  final List<LigneFormulaire> lignes;

  /// Vrai : marges verticales des cellules réduites (grille longue qui doit tenir sur la page du formulaire papier).
  final bool serre;

  Iterable<CelluleForm> get cellules sync* {
    for (final l in lignes) {
      switch (l) {
        case RangeeForm(:final cellules):
          yield* cellules;
        case GroupeForm(:final gauche, :final droite):
          for (final r in gauche) {
            yield* r.cellules;
          }
          yield droite;
      }
    }
  }

  List<String> get textes => [
        for (final c in cellules)
          for (final l in c.lignes)
            for (final p in l)
              switch (p) {
                TxtForm(:final texte) => texte,
                CaseForm(:final libelle) => libelle,
                PointsForm(:final valeur) => valeur,
              }
      ];
}

/// L'EN-TÊTE DE LA LIASSE FISCALE (Direction, 27/11/2026 : les états financiers s'impriment comme les pages de la liasse déposée à la Direction Générale des Impôts) : les trois blocs du
/// formulaire (ministère, cabinet, QR du code de dépôt) puis la date de dépôt, la dénomination sociale et l'IFU. Une pièce qui le porte n'imprime pas l'en-tête de la clinique.
class EnteteLiasse {
  const EnteteLiasse({required this.code, required this.dateDepot, required this.denomination, required this.ifu});
  final String code, dateDepot, denomination, ifu;

  static const ministere = ['MINISTÈRE DE L’ÉCONOMIE', 'ET DES FINANCES', 'RÉPUBLIQUE DU BÉNIN'];
  static const cabinet = ['Cabinet', 'Secrétariat Général', 'Direction Générale des Impôts'];
  static const pied = 'Direction Générale des Impôts, Boulevard de la Marina, Cotonou, République du Bénin';

  List<(String, String)> get lignes => [('Date de dépôt :', dateDepot), ('Dénomination sociale :', denomination), ('IFU :', ifu)];
}

/// Le bloc d'un champ passé à l'éditeur riche avec `stockageTexte` (audit du 25/11/2026) : le document `<nom>Riche` rendu en lignes typées quand la fiche le porte, sinon le texte brut d'avant
/// ([vide] quand il manque). Une fiche écrite avant l'éditeur riche s'imprime donc comme avant.
BlocPiece blocTexteOuRiche(Map<String, Object?> fiche, String nom, {String vide = '—'}) {
  final riche = '${fiche['${nom}Riche'] ?? ''}';
  if (riche.trim().isNotEmpty && !texteRicheVide(riche)) return BlocRiche(texteRicheLignes(riche));
  final t = '${fiche[nom] ?? ''}'.trim();
  return BlocTexte(t.isEmpty ? vide : t);
}

class PieceA4 {
  PieceA4({
    required this.titre,
    required this.reference,
    required this.utilisateur,
    required this.edite,
    this.sousTitre,
    List<TableauEtat> tableaux = const [],
    List<BlocPiece> blocs = const [],
    this.cartouche = const [],
    this.filtres = const [],
    this.signatures = const [],
    this.lieuDate = true,
    this.filigrane,
    this.identite,
    this.paysage = false,
    this.liasse,
  }) : blocs = [...blocs, for (final t in tableaux) BlocTableau(t)];

  /// Les TEXTES que la pièce imprime (titre, sous-titre, cartouche, filtres, blocs de texte, tableaux, signatures) : ce que les tests relisent.
  List<String> get textesImprimes => [
        titre,
        if (sousTitre != null) sousTitre!,
        for (final (l, v) in [...cartouche, ...filtres]) ...[l, v],
        for (final b in blocs)
          ...switch (b) {
            BlocTexte(:final texte) => [texte],
            BlocRiche(:final lignes) => [for (final l in lignes) l.texte],
            BlocQr(:final legende) => [if (legende != null) legende],
            BlocFormulaire() => b.textes,
            SautDePage() => const <String>[],
            BlocOrganigramme() => const <String>[],
            BlocDessin(:final primitives) => [for (final p in primitives) if (p is TexteD) p.texte],
            BlocCadreFiscal(:final titre, :final lignes, :final contenuQr, :final pied) => [titre, ...lignes, if (contenuQr != null) contenuQr, if (pied != null) pied],
            BlocTableau(:final tableau, :final titre) => [
                if (titre != null) titre,
                for (final c in tableau.colonnes) c.libelle,
                for (final r in tableau.lignes)
                  for (final c in tableau.colonnes) '${c.valeur(r) ?? ''}',
              ],
          },
        for (final s in signatures) ...[s.role, s.nom ?? '', s.mention],
        if (liasse != null) ...[...EnteteLiasse.ministere, ...EnteteLiasse.cabinet, EnteteLiasse.pied, for (final (l, v) in liasse!.lignes) ...[l, v]],
      ];

  /// Non nul : la pièce porte l'en-tête et le pied de la liasse fiscale, pas ceux de la clinique.
  final EnteteLiasse? liasse;

  /// L'IDENTITÉ LÉGALE que la pièce imprime (en-tête et pied) : la version en force À LA DATE DE LA PIÈCE (`P.etat({date})`, Direction 06/11/2026). Une
  /// facture, un avoir ou un reçu la fixent à leur date ; `null` : l'aperçu la résout à la date d'édition depuis le magasin (sans magasin, la semence).
  final IdentiteImprimee? identite;

  /// La même pièce, avec son identité fixée.
  PieceA4 avecIdentite(IdentiteImprimee i) => PieceA4(
      titre: titre,
      reference: reference,
      utilisateur: utilisateur,
      edite: edite,
      sousTitre: sousTitre,
      blocs: blocs,
      cartouche: cartouche,
      filtres: filtres,
      signatures: signatures,
      lieuDate: lieuDate,
      filigrane: filigrane,
      identite: i,
      paysage: paysage,
      liasse: liasse);

  /// La même pièce, avec ses signatures lues au dossier du personnel et à l'organigramme (voir [Signature.qualite]) : le NOM d'un signataire vient du dossier du personnel
  /// (le titulaire courant), son INTITULÉ du poste de l'organigramme ([postes], collection `postes`) quand celui-ci en nomme un, jamais du code. L'organigramme ne porte que le
  /// titulaire ACTUEL : une pièce rééditée plus tard porte l'intitulé en vigueur, jamais un signataire d'époque deviné. Sans poste lisible, l'intitulé écrit à l'appelant reste le repli.
  PieceA4 avecSignatures(Iterable<Map<String, Object?>> personnel, {Iterable<Map<String, Object?>> postes = const []}) => !signatures.any((s) => s.qualite != null)
      ? this
      : PieceA4(
          titre: titre,
          reference: reference,
          utilisateur: utilisateur,
          edite: edite,
          sousTitre: sousTitre,
          blocs: blocs,
          cartouche: cartouche,
          filtres: filtres,
          signatures: [
            for (final s in signatures)
              () {
                if (s.qualite == null) return s;
                // La signature de la direction administrative s'écrit « La Directrice Administrative » sur toute pièce (Direction, 30/11/2026) : l'intitulé du poste ne la remplace pas, le NOM du titulaire reste lu au dossier.
                final intitule = postes.isEmpty || s.qualite == PaiQualite.daf ? null : paiIntituleSignataire(postes, s.qualite!);
                final avecIntitule = intitule == null ? s : s.avecIntitule(intitule);
                return avecIntitule.aResoudre ? avecIntitule.avecNom(paiSignataire(personnel, s.qualite!)) : avecIntitule;
              }()
          ],
          lieuDate: lieuDate,
          filigrane: filigrane,
          identite: identite,
          paysage: paysage,
          liasse: liasse);

  /// L'identité effectivement imprimée : celle fixée, sinon la semence.
  IdentiteImprimee get identiteImprimee => identite ?? IdentiteImprimee.semence;

  final String titre;
  final String? sousTitre;
  final List<BlocPiece> blocs;

  /// Cartouche d'en-tête de pièce : (libellé, valeur), sur deux colonnes.
  final List<(String, String)> cartouche;

  /// Filtres appliqués à l'état, (libellé, valeur) : un état tiré d'un écran filtré ne montre qu'une PARTIE des données, et doit le dire.
  final List<(String, String)> filtres;
  final List<Signature> signatures;
  final bool lieuDate;

  /// A4 en PAYSAGE (297 × 210 mm) : l'organigramme. Portrait par défaut, aucun état existant ne change.
  final bool paysage;
  final String? filigrane;
  final String reference;
  final String utilisateur;
  final DateTime edite;

  /// Référence `CNT-AAAAMMJJ-NNNN` (`compteur` s'incrémente à chaque édition, comme la maquette).
  static String reference_(DateTime d, int compteur) =>
      'CNT-${iso(d).replaceAll('-', '')}-${compteur.toString().padLeft(4, '0')}';
}
