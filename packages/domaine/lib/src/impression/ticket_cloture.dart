/// LE TICKET DE CLÔTURE DE SESSION DE CAISSE, ROULEAU 80 MM (PRD EX-14 et EX-17, Direction, 23/11/2026) : le gabarit rouleau existant (`LigneTicket`, même rendu écran et PDF que le ticket de caisse),
/// avec l'en-tête officiel de la clinique lu à la DATE de la session. Il dit l'encaissement par mode et par catégorie (contre-passations déduites), les espèces (fond, entrées, sorties, théorique,
/// compté, écart), le montant laissé au tiroir et le versement au comptable, le statut. Un total est CALCULÉ (somme des lignes), jamais fourni ; une valeur que la session ne porte pas se dit
/// « Non renseigné », jamais zéro. Aucune donnée de santé : un ticket de caisse ne porte ni diagnostic ni acte.
library;

import '../caisse/session_caisse.dart' show Brouillard, libellesCategoriesBrouillard;
import '../format/format_fr.dart';
import 'identite.dart';
import 'ticket.dart';

const String _nonRenseigne = 'Non renseigné';
const String _sep = '--------------------------------';

String _deux(int n) => n.toString().padLeft(2, '0');

/// La session telle que le ticket la lit. [session] : la fiche (clôturée ou non), [brouillard] : `brouillardDeSession`, [edite] : l'instant de l'édition.
class EntreeTicketCloture {
  const EntreeTicketCloture({required this.session, required this.brouillard, required this.edite, this.utilisateur = ''});
  final Map<String, Object?> session;
  final Brouillard brouillard;
  final DateTime edite;

  /// L'agent qui édite le ticket (RG-12 : aucune édition anonyme).
  final String utilisateur;
}

num? _num(Object? v) => v == null || '$v'.isEmpty ? null : (v is num ? v : num.tryParse('$v'));

String _m(num? v) => v == null ? _nonRenseigne : money(v, avecDevise: false);

/// Les lignes du ticket de clôture, dans l'ordre : identité, titre, session, espèces, modes, catégories, laissé et versé, écart motivé, signatures.
List<LigneTicket> lignesTicketCloture(EntreeTicketCloture e, {IdentiteImprimee identite = IdentiteImprimee.semence}) {
  final s = e.session;
  final tel = identite.telephones.isEmpty ? '' : 'Tel ${identite.telephones.first}';
  final adresse = identite.adresse.trim();
  const sep = LigneTicket.texte(_sep, style: StyleLigne.separateur);
  final cloturee = s['montantReel'] != null;
  final theorique = _num(s['montantTheorique']);
  final reel = _num(s['montantReel']);
  final ecart = _num(s['ecart']);
  final l = <LigneTicket>[
    LigneTicket.texte(identite.nomCourt, style: StyleLigne.cadreTitre),
    if (adresse.isNotEmpty) LigneTicket.texte(adresse, style: StyleLigne.cadre),
    if (identite.bp.isNotEmpty || tel.isNotEmpty) LigneTicket.texte([identite.bp, tel].where((t) => t.isNotEmpty).join('  '), style: StyleLigne.cadre),
    LigneTicket.texte('Clôture de caisse N° ${s['numero'] ?? s['id']}', style: StyleLigne.titre),
    LigneTicket.texte('Agent: ${s['utilisateurNom'] ?? s['utilisateur'] ?? _nonRenseigne}', style: StyleLigne.entete),
    LigneTicket.texte('Poste: ${s['poste'] ?? _nonRenseigne}', style: StyleLigne.entete),
    LigneTicket.texte('Ouverte le: ${_instant(s['ouvreLe'])}', style: StyleLigne.entete),
    LigneTicket.texte('Fermée le: ${s['fermeLe'] == null ? 'session en cours' : _instant(s['fermeLe'])}', style: StyleLigne.entete),
    sep,
    const LigneTicket.texte('ESPÈCES', style: StyleLigne.centreGras),
    LigneTicket.paire('Fond de caisse reporté', _m(_num(s['montantOuverture']))),
    LigneTicket.paire('Encaissements espèces', _m(_num(s['encaissementsEspeces']))),
    LigneTicket.paire('Contre-passations', _m(_num(s['contrepassationsEspeces']))),
    LigneTicket.paire('Remboursements', _m(_num(s['remboursementsEspeces']))),
    LigneTicket.paire('Alimentations coffre', _m(_num(s['alimentations']))),
    LigneTicket.paire('Versements comptable', _m(_num(s['versementsComptable']))),
    LigneTicket.paire('THÉORIQUE', _m(theorique), gras: true),
    LigneTicket.paire('COMPTÉ', _m(reel), gras: true),
    LigneTicket.paire('ÉCART', cloturee ? _m(ecart) : _nonRenseigne, gras: true),
    if ('${s['motifEcart'] ?? ''}'.isNotEmpty) LigneTicket.texte('Motif: ${s['motifEcart']}', style: StyleLigne.entete),
    sep,
    const LigneTicket.texte('ENCAISSEMENTS PAR MODE', style: StyleLigne.centreGras),
  ];
  var totalModes = 0.0;
  for (final mode in e.brouillard.modes) {
    final t = e.brouillard.totalMode(mode);
    totalModes += t;
    l.add(LigneTicket.paire(mode, money(t, avecDevise: false)));
  }
  if (e.brouillard.modes.isEmpty) l.add(const LigneTicket.texte('Aucun encaissement', style: StyleLigne.entete));
  l.add(LigneTicket.paire('TOTAL', money(totalModes, avecDevise: false), gras: true));
  l.addAll([sep, const LigneTicket.texte('PAR CATÉGORIE', style: StyleLigne.centreGras)]);
  var totalCats = 0.0;
  for (final k in e.brouillard.categories) {
    final t = e.brouillard.totalCategorie(k);
    totalCats += t;
    l.add(LigneTicket.paire(libellesCategoriesBrouillard[k] ?? k, money(t, avecDevise: false)));
  }
  if (e.brouillard.categories.isEmpty) l.add(const LigneTicket.texte('Aucune catégorie', style: StyleLigne.entete));
  l.add(LigneTicket.paire('TOTAL', money(totalCats, avecDevise: false), gras: true));
  final laisse = _num(s['montantLaisse']);
  l.addAll([
    sep,
    LigneTicket.paire('Laissé au tiroir', laisse == null ? _nonRenseigne : money(laisse, avecDevise: false)),
    LigneTicket.paire('Versé au comptable', laisse == null ? _nonRenseigne : money(_num(s['versementComptable']) ?? 0, avecDevise: false)),
    LigneTicket.paire('Statut', '${s['statut'] ?? _nonRenseigne}'),
    if ('${s['valideePar'] ?? ''}'.isNotEmpty) LigneTicket.paire('Validée par', '${s['valideePar']}'),
    sep,
    const LigneTicket.texte('Caissier:', style: StyleLigne.entete),
    const LigneTicket.texte(' ', style: StyleLigne.entete),
    const LigneTicket.texte('Comptable:', style: StyleLigne.entete),
    const LigneTicket.texte(' ', style: StyleLigne.entete),
    LigneTicket.texte('Édité le ${dateFR(e.edite)} à ${_deux(e.edite.hour)}:${_deux(e.edite.minute)}${e.utilisateur.isEmpty ? '' : ' par ${e.utilisateur}'}', style: StyleLigne.centre),
  ]);
  return l;
}

String _instant(Object? v) {
  final d = DateTime.tryParse('${v ?? ''}');
  return d == null ? _nonRenseigne : '${dateFR(d)} ${_deux(d.hour)}:${_deux(d.minute)}';
}
