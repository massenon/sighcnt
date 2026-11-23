import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sigh_domaine/sigh_domaine.dart' as d;

import '../../core/jetons_shell.dart';
import '../../core/service_installation.dart';
import '../../donnees/magasin.dart';
import '../../donnees/versements_poste.dart';
import '../../kit/kit.dart';
import '../../shell/contexte_ecran.dart';
import '../m9/commun.dart' show ecoute;

/// `m8-modalites-versement` (lot PAIE-V2, Direction, 23/11/2026) : les types de versement, les modalités (espèces, mobile money, TPE) et les opérateurs de mobile money de la caisse, PARAMÈTRES DE
/// CLINIQUE en base, datés, défaut semé « à valider ». L'écran est OUVERT par le geste réservé `regler_modalites_versement` de la fiche RBAC (`parGeste` du manifeste, jamais une liste de rôles) : le
/// caissier ne l'ouvre pas. Les commandes (ajouter, modifier, archiver, réactiver) sont ABSENTES sans le droit ET sur un fileul rattaché (réglage de branche posé à la mère) ; le moteur refuse aussi
/// (`reglerModaliteVersementPoste`). Un code archivé n'est plus proposé à la saisie mais reste lisible sur les pièces passées : rien ne se supprime (RG-14), chaque changement est une version datée.
class EcranModalitesVersement extends StatelessWidget with EcranMaquette {
  const EcranModalitesVersement({super.key});

  @override
  String get titre => 'Modalités de versement';
  @override
  String get description =>
      'Types de versement, modalités (espèces, mobile money, TPE) et opérateurs de mobile money de la caisse : paramètres de clinique datés.';
  @override
  String get regle =>
      'Un réglage de clinique : chaque changement est une version datée (jamais une réécriture), avec son motif ; un code archivé n’est plus proposé à la saisie mais reste lisible sur les pièces passées (rien ne se supprime, RG-14). La dernière modalité proposée ne s’archive pas. Réservé au droit « Régler les modalités de versement de la caisse » ; un poste fileul ne règle pas (réglage posé à la mère).';

  static const _noms = {'type': 'Types de versement', 'modalite': 'Modalités', 'operateur': 'Opérateurs de mobile money'};

  @override
  Widget build(BuildContext context) {
    final c = ContexteEcran.of(context);
    return ListenableBuilder(
        listenable: ecoute(c, ['modalitesVersement']),
        builder: (context, _) {
          final jour = d.iso(c.aujourdhui);
          final peut = c.donnees?.matrice.droitGeste(c.role, d.gesteReglerModalitesVersement) ?? false;
          final fileul = ServiceInstallation.de(c.magasin).rattache;
          final peutReglerIci = peut && !fileul;
          final fiches = modalitesVersementPoste(c.magasin);
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (fileul)
              const NoteSigh('Ce poste est un fileul rattaché : les modalités de versement sont tenues par la mère (réglage de clinique). Les modifier sur le poste mère : elles arriveront ici par la synchronisation.', ton: TonSigh.info),
            CarteSigh(
                titre: 'Modalités de versement',
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, key: const Key('modalites:carte'), children: [
                  for (final fam in d.famillesVersement) ...[
                    Padding(padding: const EdgeInsets.only(top: 8, bottom: 4), child: Text(_noms[fam]!.toUpperCase(), key: Key('modalites:famille:$fam'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: JetonsShell.navy900))),
                    for (final v in _courantes(fiches, fam, jour))
                      Container(
                        key: Key('modalites:code:$fam:${v['code']}'),
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: JetonsShell.slate100))),
                        child: Row(children: [
                          Expanded(
                              child: Text(
                                  '${v['libelle']} (${v['code']})${fam == 'modalite' ? ' · compte ${v['compte']}${v['exigeOperateur'] == true ? ' · opérateur exigé' : ''}${v['exigeReference'] == true ? ' · référence exigée' : ''}' : ''}',
                                  style: const TextStyle(fontSize: 14))),
                          if (v['actif'] == false) BadgeSigh('Archivée depuis le ${d.dateFR(DateTime.parse('${v['dateEffet'] ?? jour}'))}', ton: TonSigh.neutre),
                          if ('${v['source'] ?? ''}'.contains('valider') && v['dateEffet'] == null) const BadgeSigh('À valider', ton: TonSigh.attention),
                          if (peutReglerIci) ...[
                            const SizedBox(width: 8),
                            BoutonSigh(key: Key('modalites:modifier:${v['code']}'), libelle: 'Modifier', variante: VarianteBouton.secondaire, taille: TailleBouton.sm, onPressed: () => _ouvrir(context, c, fam, v)),
                            const SizedBox(width: 4),
                            if (v['actif'] == false)
                              BoutonSigh(key: Key('modalites:reactiver:${v['code']}'), libelle: 'Réactiver', variante: VarianteBouton.secondaire, taille: TailleBouton.sm, onPressed: () => _ouvrir(context, c, fam, {...v, 'actif': true}))
                            else
                              BoutonSigh(key: Key('modalites:archiver:${v['code']}'), libelle: 'Archiver', variante: VarianteBouton.secondaire, taille: TailleBouton.sm, onPressed: () => _archiver(context, c, fam, v)),
                          ],
                        ]),
                      ),
                    if (peutReglerIci)
                      Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: BoutonSigh(key: Key('modalites:ajouter:$fam'), libelle: 'Ajouter', icone: LucideIcons.plus, variante: VarianteBouton.secondaire, taille: TailleBouton.sm, onPressed: () => _ouvrir(context, c, fam, null)))),
                  ],
                ])),
          ]);
        });
  }

  /// La version EN VIGUEUR à la date de chaque code d'une famille, dans l'ordre de création.
  List<Fiche> _courantes(List<Fiche> fiches, String fam, String jour) {
    final vus = <String>{};
    final out = <Fiche>[];
    for (final r in d.versionsModalitesVersement(fiches, fam)) {
      if (vus.add('${r['code']}')) {
        final v = d.modaliteVersementALaDate(fiches, fam, r['code'], jour);
        if (v != null) out.add(v);
      }
    }
    return out;
  }

  void _regler(BuildContext ctx, ContexteEcran c, Map<String, Object?> a, {required void Function() fermer}) {
    try {
      reglerModaliteVersementPoste(c.magasin,
          peutRegler: c.donnees?.matrice.droitGeste(c.role, d.gesteReglerModalitesVersement) ?? false,
          fileul: ServiceInstallation.de(c.magasin).rattache,
          famille: '${a['famille']}',
          code: '${a['code']}',
          libelle: '${a['libelle'] ?? ''}',
          compte: a['compte'] == null ? null : '${a['compte']}',
          exigeReference: a['exigeReference'] == true,
          exigeOperateur: a['exigeOperateur'] == true,
          actif: a['actif'] != false,
          dateEffet: '${a['dateEffet']}',
          motif: '${a['motif'] ?? ''}');
    } on RefusReglageVersement catch (e) {
      ToastsSigh.afficher(ctx, '${e.code} : ${e.motif}', type: TypeToast.erreur, detail: e.geste, duree: const Duration(seconds: 9));
      return;
    }
    fermer();
    ToastsSigh.afficher(ctx, 'Nouvelle version enregistrée, à effet du ${d.dateFR(DateTime.parse('${a['dateEffet']}'))}.', type: TypeToast.succes);
  }

  void _archiver(BuildContext ctx, ContexteEcran c, String fam, Map<String, Object?> v) {
    final jour = d.iso(c.aujourdhui);
    final form = ControleurFormulaire(const [
      ChampDef(nom: 'dateEffet', libelle: 'Archivée à partir du', type: TypeChamp.date, requis: true),
      ChampDef(nom: 'motif', libelle: 'Motif', requis: true, col: ColChamp.plein),
    ], {'dateEffet': jour});
    afficherModale<void>(ctx,
        titre: 'Archiver « ${v['libelle']} »',
        sousTitre: 'Elle reste lisible sur les pièces passées ; elle n’est plus proposée à la saisie.',
        corps: FormulaireSigh(controleur: form),
        pied: (fermer) => [
              BoutonSigh(libelle: 'Annuler', variante: VarianteBouton.secondaire, onPressed: fermer),
              BoutonSigh(
                  key: const Key('modalites:confirmer-archivage'),
                  libelle: 'Archiver',
                  icone: LucideIcons.archive,
                  onPressed: () {
                    final x = form.valider();
                    if (x == null) return;
                    _regler(ctx, c, {...v, 'famille': fam, 'actif': false, 'dateEffet': x['dateEffet'], 'motif': x['motif']}, fermer: fermer);
                  }),
            ]);
  }

  void _ouvrir(BuildContext ctx, ContexteEcran c, String fam, Map<String, Object?>? v) {
    final jour = d.iso(c.aujourdhui);
    final form = ControleurFormulaire([
      ChampDef(nom: 'code', libelle: 'Code', requis: true, aide: 'Minuscules, chiffres et tiret bas (par exemple celtiis).'),
      const ChampDef(nom: 'libelle', libelle: 'Libellé affiché au guichet', requis: true),
      if (fam == 'modalite') ...[
        const ChampDef(nom: 'compte', libelle: 'Compte comptable de l’encaissement', requis: true, aide: 'Six chiffres : 571000 pour la caisse, 521000 pour la banque et le mobile money.'),
        const ChampDef(nom: 'exigeOperateur', libelle: 'Exige l’opérateur', type: TypeChamp.case_),
        const ChampDef(nom: 'exigeReference', libelle: 'Exige la référence de la transaction', type: TypeChamp.case_),
      ],
      const ChampDef(nom: 'dateEffet', libelle: 'Date d’effet', type: TypeChamp.date, requis: true),
      const ChampDef(nom: 'motif', libelle: 'Motif', requis: true, col: ColChamp.plein),
    ], {
      'dateEffet': jour,
      if (v != null) ...{
        'code': v['code'],
        'libelle': v['libelle'],
        'compte': v['compte'] ?? '',
        'exigeOperateur': v['exigeOperateur'] == true,
        'exigeReference': v['exigeReference'] == true,
      },
    });
    afficherModale<void>(ctx,
        titre: v == null ? 'Ajouter : ${_noms[fam]}' : 'Modifier « ${v['libelle']} »',
        corps: FormulaireSigh(controleur: form),
        pied: (fermer) => [
              BoutonSigh(libelle: 'Annuler', variante: VarianteBouton.secondaire, onPressed: fermer),
              BoutonSigh(
                  key: const Key('modalites:enregistrer'),
                  libelle: 'Enregistrer',
                  icone: LucideIcons.save,
                  onPressed: () {
                    final x = form.valider();
                    if (x == null) return;
                    _regler(ctx, c, {...x, 'famille': fam, 'actif': v?['actif'] != false}, fermer: fermer);
                  }),
            ]);
  }
}
