import '../format/format_fr.dart';
import 'identite.dart';

/// Une ligne du ticket 80 mm : texte seul, ou paire gauche/droite (`paire()` de `print.js`).
class LigneTicket {
  const LigneTicket.texte(this.gauche, {this.style = StyleLigne.normal})
      : droite = null,
        gras = false,
        cellules = null;
  const LigneTicket.paire(this.gauche, String this.droite, {this.gras = false})
      : style = StyleLigne.normal,
        cellules = null;

  /// Une ligne de TABLEAU : désignation, quantité, prix unitaire, montant (le ticket de caisse de la clinique).
  const LigneTicket.colonnes(List<String> this.cellules, {this.gras = false})
      : gauche = '',
        droite = null,
        style = StyleLigne.normal;

  final String gauche;
  final String? droite;
  final bool gras;
  final StyleLigne style;
  final List<String>? cellules;

  bool get estTableau => cellules != null;

  bool get estPaire => droite != null;

  /// Forme du vecteur de la maquette : « gauche|droite » ou texte seul.
  String get brut => estTableau ? cellules!.join('|') : (estPaire ? '$gauche|$droite' : gauche);
}

enum StyleLigne { normal, titre, centre, centreGras, lettres, separateur, fin, cadreTitre, cadre, entete, fiscal }

class LigneArticle {
  const LigneArticle(
      {required this.designation,
      required this.quantite,
      required this.prixUnitaire,
      required this.montant});
  final String designation;
  final num quantite;
  final num prixUnitaire;
  final num montant;
}

class BlocMecef {
  const BlocMecef({this.nim, this.code, this.compteurs, this.heure});
  final String? nim;
  final String? code;
  final String? compteurs;
  final String? heure;
}

/// Entrée de `P.ticket(o)`. Toutes les parts sont celles que la caisse a CALCULÉES (`repartir`) ; le ticket n'en recalcule aucune,
/// sauf le total dû (reste après versement), comme la maquette.
class EntreeTicket {
  const EntreeTicket({
    required this.operateur,
    required this.numero,
    required this.date,
    this.typeVente = 'COMPTANT',
    this.assureur,
    this.assure,
    this.dossier,
    this.lignes = const [],
    this.total = 0,
    this.remise,
    this.partAssureur,
    this.partNonAssuree,
    this.partPatient = 0,
    this.regle,
    this.rendu,
    this.reste,
    this.baseMecef,
    this.mecef,
    this.service,
    this.patient,
    this.fonctionOperateur,
  });

  final String operateur;
  final String numero;
  final DateTime date;
  final String typeVente;
  final String? assureur;
  final String? assure;
  final String? dossier;
  final List<LigneArticle> lignes;
  final num total;
  final num? remise;
  final num? partAssureur;
  final num? partNonAssuree;
  final num partPatient;
  final num? regle;
  final num? rendu;
  final num? reste;
  final num? baseMecef;
  final BlocMecef? mecef;

  /// Le ticket de caisse de la clinique : le service où l'acte a été fait, le nom du patient (toujours, même au comptant) et la fonction de l'agent qui encaisse.
  final String? service;
  final String? patient;
  final String? fonctionOperateur;
}

const _sep = '--------------------------------';

bool _vrai(num? v) => v != null && v != 0;

/// Suite des lignes du rouleau de caisse, dans l'ordre exact de `P.ticket` (print.js) — vérifiée contre les vecteurs de la maquette.
/// [identite] est l'identité EN FORCE À LA DATE DE LA PIÈCE (`cfbIdentiteALaDate` sur la collection `identiteLegale`, relue par
/// [IdentiteImprimee.depuisFiche]) ; sans magasin, la semence. Le ticket ne lit aucune constante lui-même.
List<LigneTicket> lignesTicket(EntreeTicket o, {IdentiteImprimee identite = IdentiteImprimee.semence}) {
  const sep = LigneTicket.texte(_sep, style: StyleLigne.separateur);
  final l = <LigneTicket>[
    LigneTicket.texte(identite.nomCourt, style: StyleLigne.titre),
    LigneTicket.texte(identite.bp, style: StyleLigne.centre),
    LigneTicket.texte('TÉL. ${identite.telephones.join(' / ')}',
        style: StyleLigne.centre),
    LigneTicket.texte('IFU ${identite.ifu}',
        style: StyleLigne.centre),
    LigneTicket.texte('RCCM ${identite.rccm}',
        style: StyleLigne.centre),
    sep,
  ];
  final m = o.mecef;
  if (m != null) {
    l.addAll([
      LigneTicket.texte('NIM : ${m.nim ?? '—'}'),
      LigneTicket.texte('CODE DGI : ${m.code ?? '—'}'),
      LigneTicket.texte('CPT : ${m.compteurs ?? '—'}'),
      LigneTicket.texte('HEURE : ${m.heure ?? heure(o.date)}'),
      sep,
    ]);
  }
  l.add(LigneTicket.paire('OPÉRATEUR', o.operateur));
  l.add(LigneTicket.paire('TYPE VENTE', o.typeVente));
  if (o.assureur != null) l.add(LigneTicket.paire('ASSUREUR', o.assureur!));
  if (o.assure != null) l.add(LigneTicket.paire('ASSURÉ', o.assure!));
  // Une vente au comptoir n'oblige pas à ouvrir un dossier : la pièce le dit plutôt que de laisser une ligne vide.
  l.add(LigneTicket.paire(
      'DOSSIER', o.dossier ?? 'VENTE AU COMPTOIR — sans dossier'));
  l.add(LigneTicket.paire('N° PIÈCE', o.numero));
  l.add(LigneTicket.paire('DATE', '${dateFR(o.date)} ${heure(o.date)}'));
  l.add(sep);
  for (final a in o.lignes) {
    l.add(LigneTicket.texte(a.designation));
    l.add(LigneTicket.paire(
        '  ${nombre(a.quantite)} x ${money(a.prixUnitaire, avecDevise: false)}',
        money(a.montant, avecDevise: false)));
  }
  l.add(sep);
  l.add(LigneTicket.paire('MONTANT TOTAL', money(o.total, avecDevise: false),
      gras: true));
  if (_vrai(o.remise))
    l.add(
        LigneTicket.paire('REMISE', '- ${money(o.remise, avecDevise: false)}'));
  if (_vrai(o.partAssureur))
    l.add(LigneTicket.paire(
        'PART ASSUREUR', money(o.partAssureur, avecDevise: false)));
  // La part NON assurée porte les lignes qu'AUCUNE compagnie ne couvre : elle explique au guichet pourquoi un assuré règle tout.
  if (_vrai(o.partNonAssuree))
    l.add(LigneTicket.paire(
        'DONT PART NON ASSURÉE', money(o.partNonAssuree, avecDevise: false)));
  l.add(LigneTicket.paire(o.assureur != null ? 'PART ASSURÉ' : 'NET À PAYER',
      money(o.partPatient, avecDevise: false),
      gras: true));
  if (o.regle != null)
    l.add(LigneTicket.paire('RÉGLÉ', money(o.regle, avecDevise: false)));
  if (_vrai(o.rendu))
    l.add(LigneTicket.paire('RENDU', money(o.rendu, avecDevise: false)));
  // Le TOTAL DÛ : sur un règlement partiel, son absence laissait le patient repartir sans savoir ce qu'il devait encore.
  final due = o.reste ??
      (o.regle != null
          ? (o.partPatient - o.regle!).clamp(0, double.infinity)
          : null);
  if (due != null)
    l.add(LigneTicket.paire('TOTAL DÛ', money(due, avecDevise: false),
        gras: true));
  // La base MECeF ne porte que la part réglée par le patient : l'imprimer permet de le vérifier sans ouvrir le logiciel.
  if (o.baseMecef != null)
    l.add(
        LigneTicket.paire('BASE MECeF', money(o.baseMecef, avecDevise: false)));
  l.add(sep);
  l.add(LigneTicket.texte('${identite.formuleArrete} :'));
  l.add(LigneTicket.texte(montantEnLettres(o.partPatient),
      style: StyleLigne.lettres));
  l.add(sep);
  l.add(LigneTicket.texte(identite.formulePolitesse,
      style: StyleLigne.centreGras));
  return l;
}

String _deux(int n) => n.toString().padLeft(2, '0');

/// LE TICKET DE CAISSE DE LA CLINIQUE (Direction, 27/11/2026, d'après le ticket du système existant) : cadre d'identité, « Ticket N° », date et heure à la seconde, service,
/// prise en charge, patient, tableau DÉSIGNATION · QTÉ · P.U. · MONTANT, total, prise en charge, montant à payer, payé, monnaie rendue, formule de politesse, fonction de
/// l'agent. Un ticket NORMALISÉ ajoute, sous le tableau, le bloc fiscal (NIM, code MECeF/DGI, compteurs, heure). Chaque champ vide n'imprime ni sa ligne ni son libellé.
List<LigneTicket> lignesTicketCaisse(EntreeTicket o, {IdentiteImprimee identite = IdentiteImprimee.semence}) {
  final tel = identite.telephones.isEmpty ? '' : 'Tel ${identite.telephones.first}';
  final adresse = identite.adresse.trim();
  final l = <LigneTicket>[
    LigneTicket.texte(identite.nomCourt, style: StyleLigne.cadreTitre),
    if (adresse.isNotEmpty) LigneTicket.texte(adresse, style: StyleLigne.cadre),
    if (identite.bp.isNotEmpty || tel.isNotEmpty)
      LigneTicket.texte([identite.bp, tel].where((t) => t.isNotEmpty).join('  '), style: StyleLigne.cadre),
    LigneTicket.texte('Ticket N° ${o.numero}', style: StyleLigne.titre),
    LigneTicket.texte(
        'Date: ${dateFR(o.date)} à ${_deux(o.date.hour)}:${_deux(o.date.minute)}:${_deux(o.date.second)}',
        style: StyleLigne.entete),
    if ((o.service ?? '').trim().isNotEmpty) LigneTicket.texte('Service: ${o.service}', style: StyleLigne.entete),
    if ((o.assureur ?? '').trim().isNotEmpty) LigneTicket.texte('PEC: ${o.assureur}', style: StyleLigne.entete),
    if ((o.dossier ?? '').trim().isNotEmpty) LigneTicket.texte('N° Patient: ${o.dossier}', style: StyleLigne.entete),
    if ((o.patient ?? o.assure ?? '').trim().isNotEmpty) LigneTicket.texte('Patient: ${o.patient ?? o.assure}', style: StyleLigne.entete),
    const LigneTicket.colonnes(['DESIGNATION', 'QTE', 'P.U.', 'MONTANT'], gras: true),
  ];
  for (final a in o.lignes) {
    l.add(LigneTicket.colonnes([
      a.designation,
      nombre(a.quantite),
      money(a.prixUnitaire, avecDevise: false),
      money(a.montant, avecDevise: false),
    ]));
  }
  l.add(LigneTicket.paire('TOTAL', money(o.total, avecDevise: false), gras: true));
  if (_vrai(o.remise)) l.add(LigneTicket.paire('Remise', '- ${money(o.remise, avecDevise: false)}'));
  if (_vrai(o.partAssureur)) l.add(LigneTicket.paire('Prise en charge', money(o.partAssureur, avecDevise: false)));
  if (_vrai(o.partNonAssuree)) l.add(LigneTicket.paire('dont non assurée', money(o.partNonAssuree, avecDevise: false)));
  l.add(LigneTicket.paire('MONTANT A PAYER', money(o.partPatient, avecDevise: false), gras: true));
  if (o.regle != null) l.add(LigneTicket.paire('Montant payé :', money(o.regle, avecDevise: false)));
  final rendu = o.rendu ?? (o.regle != null ? (o.regle! - o.partPatient).clamp(0, double.infinity) : null);
  if (rendu != null) l.add(LigneTicket.paire('Monnaie Rendue', money(rendu, avecDevise: false)));
  final due = o.reste ?? (o.regle != null ? (o.partPatient - o.regle!).clamp(0, double.infinity) : null);
  if (due != null && due > 0) l.add(LigneTicket.paire('TOTAL DÛ', money(due, avecDevise: false), gras: true));
  final m = o.mecef;
  if (m != null) {
    l.addAll([
      const LigneTicket.texte(_sep, style: StyleLigne.separateur),
      if (identite.ifu.isNotEmpty) LigneTicket.texte('IFU ${identite.ifu}', style: StyleLigne.fiscal),
      LigneTicket.texte('NIM : ${m.nim ?? 'non reçu'}', style: StyleLigne.fiscal),
      LigneTicket.texte('CODE DGI : ${m.code ?? 'non reçu'}', style: StyleLigne.fiscal),
      LigneTicket.texte('CPT : ${m.compteurs ?? 'non reçu'}', style: StyleLigne.fiscal),
      LigneTicket.texte('HEURE : ${m.heure ?? heure(o.date)}', style: StyleLigne.fiscal),
    ]);
    if (_vrai(o.baseMecef)) l.add(LigneTicket.texte('BASE MECeF : ${money(o.baseMecef, avecDevise: false)}', style: StyleLigne.fiscal));
  }
  if (identite.formulePolitesse.isNotEmpty) l.add(LigneTicket.texte(identite.formulePolitesse, style: StyleLigne.centreGras));
  if ((o.fonctionOperateur ?? '').trim().isNotEmpty) l.add(LigneTicket.texte(o.fonctionOperateur!, style: StyleLigne.centre));
  return l;
}
