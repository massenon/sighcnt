import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sigh_domaine/sigh_domaine.dart' as d;

import '../../core/icones.dart';
import '../../donnees/magasin.dart';
import '../../donnees/versements_poste.dart';
import '../../kit/kit.dart';
import '../../shell/contexte_ecran.dart';
import '../m9/commun.dart' show ecoute;
import 'commun.dart';

/// `m8-rapprochement-mobile-money` (lot PAIE-V2, Direction, 23/11/2026, point 12) : les versements de mobile money par opérateur et par période, filtrés par la référence de la transaction ; le comptable
/// les POINTE contre le relevé de l'opérateur qu'il SAISIT À LA MAIN (référence, montant, date) : aucun appel à un opérateur. Chaque pointage est une version SIGNÉE (qui, quand, sous quel rôle), jamais
/// réécrite ; « rapproché » quand le relevé égale le versement, « écart » NOMMÉ en francs (motif obligatoire) sinon ; un écart se régularise par un pointage suivant ; rien ne se supprime. L'écran est
/// ouvert par le geste réservé `rapprocher_mobile_money` (`parGeste`) ; la commande est absente sans lui, le moteur refuse aussi.
class EcranRapprochementMobileMoney extends StatefulWidget with EcranMaquette {
  const EcranRapprochementMobileMoney({super.key});

  @override
  String get titre => 'Rapprochement mobile money';
  @override
  String get description => 'Versements de mobile money par opérateur et par période, rapprochés par leur référence du relevé de l’opérateur saisi à la main.';
  @override
  String get regle =>
      'Le rapprochement se fait à la main : le comptable recopie la ligne du relevé de l’opérateur (référence, montant, date) ; la clinique n’appelle aucun opérateur. Chaque pointage est une version signée (qui, quand, sous quel rôle), jamais réécrite : « rapproché » quand le relevé égale le versement, « écart » nommé en francs (motif obligatoire) sinon ; un écart se régularise par un pointage suivant. Rien ne se supprime. Réservé au droit « Rapprocher le mobile money ».';

  @override
  State<EcranRapprochementMobileMoney> createState() => _EtatRapprochement();
}

class _EtatRapprochement extends State<EcranRapprochementMobileMoney> {
  ControleurFormulaire? _filtre;

  @override
  void dispose() {
    _filtre?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ContexteEcran.of(context);
    return ListenableBuilder(
        listenable: ecoute(c, ['versementsCaisse', 'pointagesMobileMoney', 'modalitesVersement']),
        builder: (context, _) {
          final jour = d.iso(c.aujourdhui);
          final fiches = modalitesVersementPoste(c.magasin);
          _filtre ??= ControleurFormulaire([
            ChampDef(nom: 'operateur', libelle: 'Opérateur', type: TypeChamp.select, options: [
              const OptionChamp('', 'Tous les opérateurs'),
              for (final o in _operateurs(fiches, jour)) OptionChamp('${o['code']}', '${o['libelle']}'),
            ]),
            const ChampDef(nom: 'du', libelle: 'Du', type: TypeChamp.date),
            const ChampDef(nom: 'au', libelle: 'Au', type: TypeChamp.date),
            const ChampDef(nom: 'reference', libelle: 'Référence'),
            const ChampDef(nom: 'etat', libelle: 'État', type: TypeChamp.select, options: [
              OptionChamp('', 'Tous les états'),
              OptionChamp('a_rapprocher', 'À rapprocher'),
              OptionChamp('rapproche', 'Rapprochés'),
              OptionChamp('ecart', 'Écarts'),
            ]),
          ], {'du': d.iso(c.aujourdhui.subtract(const Duration(days: 30))), 'au': jour, 'operateur': '', 'etat': ''})
            ..addListener(() => setState(() {}));
          final f = _filtre!;
          final peut = c.donnees?.matrice.droitGeste(c.role, d.gesteRapprocherMobileMoney) ?? false;
          final rows = versementsMobileMoneyPoste(c.magasin, {
            'operateur': f['operateur'], 'du': f['du'], 'au': f['au'], 'reference': f['reference'], 'etat': f['etat'],
          });
          final tot = d.totauxMobileMoneyParOperateur(rows);
          num somme(Iterable<num> x) => x.fold<num>(0, (a, b) => a + b);
          int nb(String code) => rows.where((x) => x.etat['code'] == code).length;
          final lignes = [
            for (final x in rows) <String, Object?>{'id': x.versement['id'], ...x.versement, '_etat': x.etat}
          ];
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // Coller le relevé de l'opérateur (parité CBG) : écriture réservée, commande ABSENTE sans le geste ; le moteur refuse aussi.
            if (peut)
              Align(alignment: Alignment.centerRight, child: BoutonSigh(key: const Key('rapprochement:coller'), libelle: 'Coller le relevé de l’opérateur', icone: LucideIcons.clipboardPaste, variante: VarianteBouton.secondaire, onPressed: () => _coller(context, c))),
            if (peut) const SizedBox(height: 12),
            CarteSigh(titre: 'Sélection', child: FormulaireSigh(controleur: f)),
            const SizedBox(height: 16),
            KpiGrilleSigh(kpis: [
              KpiSigh(libelle: 'Versements mobile money', valeur: d.nombre(rows.length), icone: icone('smartphone')),
              KpiSigh(libelle: 'Montant', valeur: d.money(somme([for (final x in rows) n(x.versement['montant'])])), icone: icone('banknote')),
              KpiSigh(libelle: 'À rapprocher', valeur: d.nombre(nb('a_rapprocher')), icone: icone('clock')),
              KpiSigh(libelle: 'Écarts', valeur: d.nombre(nb('ecart')), icone: icone('triangle-alert')),
            ]),
            const SizedBox(height: 16),
            CarteSigh(
                titre: 'Par opérateur',
                sansRemplissage: true,
                child: MiniTableauSigh(vide: 'Aucun versement de mobile money sur cette sélection.', colonnes: [
                  ColonneMini('Opérateur', (r) => '${r['libelle']}'),
                  ColonneMini('Versements', (r) => '${r['nb']}', droite: true),
                  ColonneMini('Montant', (r) => m(r['montant']), droite: true),
                  ColonneMini('Rapprochés', (r) => '${r['rapproches']}', droite: true),
                  ColonneMini('Écarts', (r) => '${r['ecarts']}', droite: true),
                  ColonneMini('À rapprocher', (r) => '${r['aRapprocher']}', droite: true),
                ], lignes: tot)),
            const SizedBox(height: 16),
            TableauSigh(
              titre: 'Versements de mobile money',
              lignes: lignes,
              taillePage: 15,
              nomExport: 'rapprochement-mobile-money',
              messageVide: 'Aucun versement de mobile money sur cette sélection.',
              colonnes: [
                ColonneTableau(cle: 'date', libelle: 'Jour', texte: (v) => d.dateFR(DateTime.parse('${v['date']}'))),
                const ColonneTableau(cle: 'operateurLibelle', libelle: 'Opérateur'),
                ColonneTableau(cle: 'referenceTransaction', libelle: 'Référence', texte: (v) => '${v['referenceTransaction'] ?? ''}'),
                const ColonneTableau(cle: 'factureNumero', libelle: 'Pièce'),
                ColonneTableau(cle: 'montant', libelle: 'Montant versé', droite: true, texte: (v) => m(v['montant'])),
                ColonneTableau(
                    cle: '_etat',
                    libelle: 'Rapprochement',
                    texte: (v) => '${(v['_etat']! as Map)['libelle']}',
                    rendu: (_, v) {
                      final e = (v['_etat']! as Map)['code'];
                      return BadgeSigh('${(v['_etat']! as Map)['libelle']}', key: Key('rapprochement:etat:${v['referenceTransaction']}'), ton: e == 'rapproche' ? TonSigh.succes : (e == 'ecart' ? TonSigh.danger : TonSigh.attention));
                    }),
              ],
              // Rapprocher est une ÉCRITURE réservée : la commande est ABSENTE sans le geste, et pour un versement déjà rapproché (il ne se repointe pas) ; le moteur refuse aussi.
              actionsLigne: (ctx, v) => [
                if (peut && (v['_etat']! as Map)['code'] != 'rapproche')
                  BoutonSigh(
                      key: Key('rapprochement:pointer:${v['referenceTransaction']}'),
                      libelle: (v['_etat']! as Map)['code'] == 'ecart' ? 'Régulariser' : 'Rapprocher',
                      icone: LucideIcons.checkCheck,
                      taille: TailleBouton.sm,
                      onPressed: () => _pointer(ctx, c, v)),
              ],
            ),
          ]);
        });
  }

  List<Fiche> _operateurs(List<Fiche> fiches, String jour) {
    final vus = <String>{};
    return [
      for (final r in d.versionsModalitesVersement(fiches, 'operateur'))
        if (vus.add('${r['code']}')) {...?d.modaliteVersementALaDate(fiches, 'operateur', r['code'], jour)}
    ];
  }

  void _coller(BuildContext ctx, ContexteEcran c) {
    final form = ControleurFormulaire(const [
      ChampDef(nom: 'releve', libelle: 'Relevé de l’opérateur (une ligne par transaction : référence ; montant ; date facultative)', type: TypeChamp.textarea, lignes: 8, col: ColChamp.plein, requis: true),
    ]);
    afficherModale<void>(ctx,
        titre: 'Coller le relevé de l’opérateur',
        sousTitre: 'Les lignes qui égalent un versement par leur référence sont rapprochées ; les autres sont refusées en le disant.',
        corps: FormulaireSigh(controleur: form),
        pied: (fermer) => [
              BoutonSigh(libelle: 'Annuler', variante: VarianteBouton.secondaire, onPressed: fermer),
              BoutonSigh(
                  key: const Key('rapprochement:importer'),
                  libelle: 'Rapprocher le relevé',
                  icone: LucideIcons.checkCheck,
                  onPressed: () {
                    final x = form.valider();
                    if (x == null) return;
                    final List<({d.IssueReleve issue, Fiche? pointage})> res;
                    try {
                      res = importerReleveMobileMoneyPoste(c.magasin, peut: c.donnees?.matrice.droitGeste(c.role, d.gesteRapprocherMobileMoney) ?? false, role: c.role, texte: '${x['releve']}');
                    } on RefusRapprochement catch (e) {
                      ToastsSigh.afficher(ctx, '${e.code} : ${e.motif}', type: TypeToast.erreur, detail: e.geste, duree: const Duration(seconds: 9));
                      return;
                    }
                    fermer();
                    final faits = res.where((r) => r.pointage != null).length;
                    final refus = [for (final r in res) if (r.issue.refus != null) '${r.issue.refus!.code} : ${r.issue.refus!.motif}'];
                    ToastsSigh.afficher(ctx, '$faits ligne(s) rapprochée(s), ${refus.length} refusée(s).',
                        type: refus.isEmpty ? TypeToast.succes : TypeToast.attention, detail: refus.isEmpty ? null : refus.take(3).join(' | '), duree: const Duration(seconds: 12));
                  }),
            ]);
  }

  void _pointer(BuildContext ctx, ContexteEcran c, Fiche v) {
    final form = ControleurFormulaire(const [
      ChampDef(nom: 'releveReference', libelle: 'Référence au relevé de l’opérateur', requis: true, aide: 'À recopier du relevé : c’est elle qui rapproche.'),
      ChampDef(nom: 'releveMontant', libelle: 'Montant au relevé (FCFA)', type: TypeChamp.nombre, requis: true),
      ChampDef(nom: 'releveDate', libelle: 'Date au relevé', type: TypeChamp.date, requis: true),
      ChampDef(nom: 'motif', libelle: 'Motif de l’écart (obligatoire s’il y en a un)', type: TypeChamp.textarea, lignes: 2, col: ColChamp.plein),
    ], {'releveDate': d.iso(c.aujourdhui)});
    afficherModale<void>(ctx,
        titre: 'Rapprocher ${v['operateurLibelle'] ?? ''} ${v['referenceTransaction'] ?? ''}',
        sousTitre: '${v['factureNumero']} · ${d.money(v['montant'])}',
        corps: FormulaireSigh(controleur: form),
        pied: (fermer) => [
              BoutonSigh(libelle: 'Annuler', variante: VarianteBouton.secondaire, onPressed: fermer),
              BoutonSigh(
                  key: const Key('rapprochement:signer'),
                  libelle: 'Signer le pointage',
                  icone: LucideIcons.signature,
                  onPressed: () {
                    final x = form.valider();
                    if (x == null) return;
                    final Fiche p;
                    try {
                      p = pointerMobileMoneyPoste(c.magasin,
                          peut: c.donnees?.matrice.droitGeste(c.role, d.gesteRapprocherMobileMoney) ?? false, role: c.role, versementId: v['id'], saisie: x);
                    } on RefusRapprochement catch (e) {
                      ToastsSigh.afficher(ctx, '${e.code} : ${e.motif}', type: TypeToast.erreur, detail: e.geste, duree: const Duration(seconds: 9));
                      return;
                    }
                    fermer();
                    ToastsSigh.afficher(ctx, p['etat'] == 'rapproche' ? 'Versement rapproché (version ${p['version']}).' : 'Écart de ${n(p['ecart']) > 0 ? '+' : ''}${d.money(p['ecart'])} consigné (version ${p['version']}).',
                        type: p['etat'] == 'rapproche' ? TypeToast.succes : TypeToast.attention);
                  }),
            ]);
  }
}
