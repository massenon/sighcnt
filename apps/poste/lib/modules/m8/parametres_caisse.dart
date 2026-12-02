import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sigh_domaine/sigh_domaine.dart';

import '../../core/service_installation.dart';
import '../../core/service_parametres.dart';
import '../../donnees/magasin.dart';
import '../../donnees/session_caisse_poste.dart';
import '../../kit/kit.dart';
import '../../shell/contexte_ecran.dart';
import '../../shell/gestes_ecran.dart';
import 'commun.dart';

/// `m8-parametres-caisse` : « Paramètres de caisse » (lot SESS-CAISSE, PRD EX-06 et EX-26, Direction, 23/11/2026) : les coupures du franc CFA, le fond de caisse fixe, les seuils d'écart et de
/// liquidité, le compte du coffre, les comptes d'écart, le nombre de sessions par guichet et l'obligation d'une session. Écran RÉSERVÉ au geste `regler_coupures_caisse` (administrateur et DAF
/// d'origine, réglable à la fiche de rôle) : sans lui, l'écran ne s'ouvre pas ; une commande interdite est absente.
///
/// Les MONTANTS et les COMPTES sont des paramètres datés (une nouvelle version à partir d'une date d'effet, jamais une réécriture) : la mère règle, un poste rattaché consulte. Les COUPURES sont un
/// référentiel en base (créer, modifier, archiver, restaurer) : un poste rattaché les reçoit de la mère.
class EcranParametresCaisse extends StatelessWidget with EcranMaquette {
  const EcranParametresCaisse({super.key});

  @override
  String get titre => 'Paramètres de caisse';

  @override
  String get description => 'Coupures du franc CFA, fond fixe, seuils d’écart et de liquidité, comptes de la caisse, sessions obligatoires.';

  @override
  String get regle =>
      'Tout est enregistré en base avec un défaut semé : les coupures (billets de 10 000 à 500, pièces de 500 à 5, créer, modifier, archiver), les seuils d’écart d’ouverture et de clôture et de liquidité (0 : non évalué), le compte du coffre et les comptes d’écart. Réservé au droit « Régler les coupures et les seuils de la caisse ».';

  static const _cles = [
    cleCaisseSessionObligatoire,
    cleCaissePlusieursSessionsParGuichet,
    cleCaisseFondFixe,
    cleCaisseSeuilEcartOuverture,
    cleCaisseSeuilEcartCloture,
    cleCaisseReserveLiquidite,
    cleCaisseCompteCoffre,
    cleCaisseCompteCreditPatient,
    cleCaisseCompteAttenteEcart,
    cleCaisseCompteEcartManquant,
    cleCaisseCompteEcartExcedent,
  ];

  @override
  Widget build(BuildContext context) {
    final c = ContexteEcran.of(context);
    final mg = c.magasin;
    return ListenableBuilder(
        listenable: Listenable.merge([mg.collection(parCollectionParametres), mg.collection(parCollectionUsages), mg.collection(colCoupuresCaisse)]),
        builder: (ctx, _) {
          final peut = gestesEcran(c).peut(c.role, gesteReglerCoupuresCaisse);
          if (!peut) {
            final r = refusParametresCaisse(gestesEcran(c), c.role)!;
            return NoteSigh('${r.code} : ${r.motif}', key: const Key('parametres-caisse:refus'), ton: TonSigh.attention, icone: LucideIcons.lock);
          }
          final estMere = !ServiceInstallation.de(mg).rattache;
          final service = serviceParametres(mg, auteur: () => acteur(c).nom, horloge: () => c.aujourdhui);
          final affiches = {for (final p in service.parFamille(parametreDateIso(c.aujourdhui))['caisse'] ?? const <ParametreAffiche>[]) p.definition.cle: p};
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const NoteSigh(
                'Valeurs d’attente et propositions : les seuils sont vides (0, non évalué) tant que la Direction n’en a pas donné la valeur ; le compte du coffre est à arrêter par le comptable ; les comptes d’écart sont des graines à valider ; les coupures du franc CFA sont celles que la Direction a validées le 23/11/2026. Rien n’est présenté comme arrêté tant qu’une décision ne l’a pas posé.',
                key: Key('parametres-caisse:note'),
                ton: TonSigh.info,
                icone: LucideIcons.info),
            if (!estMere) ...[
              const SizedBox(height: 8),
              const NoteSigh('Ces réglages sont tenus par la mère : ils se règlent sur le poste mère, ce poste les reçoit par la synchronisation.', key: Key('parametres-caisse:fileul'), ton: TonSigh.info, icone: LucideIcons.lock),
            ],
            const SizedBox(height: 16),
            for (final cle in _cles)
              if (affiches[cle] != null) ...[_CarteParametre(c: c, p: affiches[cle]!, estMere: estMere), const SizedBox(height: 12)],
            const SizedBox(height: 4),
            _Coupures(c: c, estMere: estMere),
          ]);
        });
  }
}

/// Les paramètres dont la valeur est un NUMÉRO DE COMPTE du plan comptable (graine « à valider » par le comptable).
const Set<String> _clesComptes = {cleCaisseCompteCreditPatient, cleCaisseCompteAttenteEcart, cleCaisseCompteEcartManquant, cleCaisseCompteEcartExcedent};

String _valeur(DefinitionParametre d, Object? v) {
  if (d.type == TypeParametre.booleen) return v == true ? 'Oui' : 'Non';
  if (_clesComptes.contains(d.cle)) return 'Compte $v';
  if (d.cle == cleCaisseCompteCoffre) return '$v'.isEmpty ? 'Non réglé (alimentation refusée)' : '$v';
  if (d.type == TypeParametre.entier && v is num) return v == 0 ? 'Non évalué (0)' : money(v);
  return v is num ? money(v) : '$v';
}

class _CarteParametre extends StatelessWidget {
  const _CarteParametre({required this.c, required this.p, required this.estMere});
  final ContexteEcran c;
  final ParametreAffiche p;
  final bool estMere;

  DefinitionParametre get d => p.definition;

  String get _statut => p.origine == 'defaut' ? 'Valeur d’attente (à valider)' : 'Version ${p.version}, effective depuis le ${_dateFr(p.dateEffet ?? '')}';

  @override
  Widget build(BuildContext context) {
    return CarteSigh(
        key: Key('parametres-caisse:carte:${d.cle}'),
        titre: d.libelle,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          DescListeSigh([
            ('Valeur en vigueur aujourd’hui', _valeur(d, p.valeur)),
            ('Statut', _statut),
            ('Prochaine version', p.prochaine == null ? 'Aucune' : '${_valeur(d, p.prochaine!.valeur)} à partir du ${_dateFr(p.prochaine!.dateEffet!)}'),
          ]),
          const SizedBox(height: 6),
          Text(d.aide, style: const TextStyle(fontSize: 12)),
          if (estMere) ...[
            const SizedBox(height: 8),
            Align(
                alignment: Alignment.centerLeft,
                child: BoutonSigh(key: Key('parametres-caisse:regler:${d.cle}'), libelle: 'Régler à partir d’une date', icone: LucideIcons.slidersHorizontal, taille: TailleBouton.sm, onPressed: () => _regler(context))),
          ],
        ]));
  }

  void _regler(BuildContext ctx) {
    final mg = c.magasin;
    final estCoffre = d.cle == cleCaisseCompteCoffre;
    final estNumeroCompte = _clesComptes.contains(d.cle);
    final estBool = d.type == TypeParametre.booleen;
    final ctl = ControleurFormulaire([
      if (estBool)
        const ChampDef(nom: 'valeur', libelle: 'Valeur', type: TypeChamp.select, requis: true, options: [OptionChamp('non', 'Non'), OptionChamp('oui', 'Oui')])
      else if (estCoffre)
        const ChampDef(nom: 'valeur', libelle: 'Compte du coffre (classe 5, six chiffres)', col: ColChamp.plein, aide: 'À arrêter par le comptable. Jamais le compte de la caisse (571000). Vide : l’alimentation est refusée.')
      else if (estNumeroCompte)
        const ChampDef(nom: 'valeur', libelle: 'Numéro de compte du plan comptable', requis: true, aide: 'À arrêter par le comptable : la valeur d’attente est une graine « à valider ».')
      else
        const ChampDef(nom: 'valeur', libelle: 'Nouvelle valeur (FCFA)', type: TypeChamp.nombre, requis: true),
      const ChampDef(nom: 'dateEffet', libelle: 'Effective à partir du', type: TypeChamp.date, requis: true, aide: 'Les pièces émises à cette date ou après l’utiliseront.'),
      const ChampDef(nom: 'motif', libelle: 'Motif', type: TypeChamp.textarea, lignes: 2, col: ColChamp.plein),
    ], {'valeur': estBool ? (p.valeur == true ? 'oui' : 'non') : '${p.valeur}', 'dateEffet': parametreDateIso(c.aujourdhui)});
    afficherModale<void>(ctx,
        titre: 'Régler : ${d.libelle}',
        sousTitre: 'Valeur actuelle : ${_valeur(d, p.valeur)}',
        corps: FormulaireSigh(controleur: ctl),
        pied: (fermer) => [
              BoutonSigh(libelle: 'Annuler', variante: VarianteBouton.secondaire, onPressed: fermer),
              BoutonSigh(
                  key: const Key('parametres-caisse:enregistrer'),
                  libelle: 'Enregistrer',
                  icone: LucideIcons.save,
                  onPressed: () {
                    final v = ctl.valider();
                    if (v == null) {
                      ToastsSigh.afficher(ctx, 'Le formulaire comporte des erreurs.', type: TypeToast.erreur);
                      return;
                    }
                    final refusGeste = refusParametresCaisse(gestesEcran(c), c.role);
                    if (refusGeste != null) {
                      ToastsSigh.afficher(ctx, '${refusGeste.code} : ${refusGeste.motif}', type: TypeToast.erreur, detail: refusGeste.geste, duree: const Duration(seconds: 10));
                      return;
                    }
                    final Object valeur;
                    if (estCoffre) {
                      valeur = '${v['valeur'] ?? ''}'.trim();
                      final refus = refusCompteCoffre('$valeur');
                      if (refus != null) {
                        ToastsSigh.afficher(ctx, '${refus.code} : ${refus.motif}', type: TypeToast.erreur, detail: refus.geste, duree: const Duration(seconds: 10));
                        return;
                      }
                    } else if (estBool) {
                      valeur = '${v['valeur']}' == 'oui';
                    } else if (estNumeroCompte) {
                      valeur = '${v['valeur'] ?? ''}'.trim();
                      if ('$valeur'.isEmpty) {
                        ToastsSigh.afficher(ctx, 'Le numéro de compte est vide.', type: TypeToast.erreur);
                        return;
                      }
                    } else {
                      final n = num.tryParse('${v['valeur']}'.replaceAll(RegExp(r'\s'), '').replaceAll(',', '.'));
                      if (n == null) {
                        ToastsSigh.afficher(ctx, 'La valeur saisie n’est pas un nombre.', type: TypeToast.erreur);
                        return;
                      }
                      valeur = d.type == TypeParametre.entier ? n.toInt() : n;
                    }
                    final service = serviceParametres(mg, auteur: () => acteur(c).nom, horloge: () => c.aujourdhui);
                    final r = service.regler(d.cle, valeur, '${v['dateEffet']}', motif: '${v['motif'] ?? ''}');
                    if (!r.ok) {
                      ToastsSigh.afficher(ctx, r.refus!.motif, type: TypeToast.erreur, detail: r.refus!.geste, duree: const Duration(seconds: 10));
                      return;
                    }
                    fermer();
                    ToastsSigh.afficher(ctx, 'Nouvelle version enregistrée.', type: TypeToast.succes, detail: 'Version ${r.valeur!.version}, effective à partir du ${_dateFr('${v['dateEffet']}')}.');
                  }),
            ]);
  }
}

String _dateFr(String iso) {
  final p = iso.split('-');
  return p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : iso;
}

// ---------------------------------------------------------------------------------------------------------------------------------------------
// LES COUPURES
// ---------------------------------------------------------------------------------------------------------------------------------------------

class _Coupures extends StatelessWidget {
  const _Coupures({required this.c, required this.estMere});
  final ContexteEcran c;
  final bool estMere;

  void _refus(BuildContext ctx, RefusSession r) => ToastsSigh.afficher(ctx, '${r.code} : ${r.motif}', type: TypeToast.erreur, detail: r.geste, duree: const Duration(seconds: 10));

  @override
  Widget build(BuildContext context) {
    final mg = c.magasin;
    final lignes = coupuresPourEcran(mg.collection(colCoupuresCaisse).toutes);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Expanded(child: Text('Coupures du franc CFA', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
        if (estMere) BoutonSigh(key: const Key('coupures:nouvelle'), libelle: 'Nouvelle coupure', icone: LucideIcons.plus, onPressed: () => _formulaire(context, null)),
      ]),
      const SizedBox(height: 8),
      TableauSigh(
        titre: 'Coupures (billets et pièces) proposées au billetage',
        lignes: lignes,
        taillePage: 20,
        triInitial: 'valeur',
        sensInitial: 'desc',
        nomExport: 'coupures-de-caisse',
        messageVide: 'Aucune coupure.',
        selectionnable: false,
        actionsLigne: (context, f) => [
          if (estMere)
            if (f['statut'] == 'archive')
              BoutonSigh(
                  key: Key('coupures:restaurer:${f['id']}'),
                  libelle: 'Restaurer',
                  taille: TailleBouton.sm,
                  variante: VarianteBouton.secondaire,
                  onPressed: () {
                    final r = SessionCaissePoste.restaurerCoupure(mg, '${f['id']}', role: c.role);
                    if (r != null) _refus(context, r);
                  })
            else ...[
              BoutonSigh(key: Key('coupures:modifier:${f['id']}'), libelle: 'Modifier', taille: TailleBouton.sm, variante: VarianteBouton.secondaire, onPressed: () => _formulaire(context, f)),
              BoutonSigh(
                  key: Key('coupures:archiver:${f['id']}'),
                  libelle: 'Archiver',
                  taille: TailleBouton.sm,
                  variante: VarianteBouton.secondaire,
                  onPressed: () {
                    final r = SessionCaissePoste.archiverCoupure(mg, '${f['id']}', role: c.role);
                    if (r != null) {
                      _refus(context, r);
                      return;
                    }
                    ToastsSigh.afficher(context, 'Coupure archivée (annulable : Restaurer).', type: TypeToast.info);
                  }),
            ],
        ],
        colonnes: [
          ColonneTableau(cle: 'valeur', libelle: 'Valeur', droite: true, texte: (f) => m(f['valeur'])),
          ColonneTableau(cle: 'nature', libelle: 'Nature', texte: (f) => naturesCoupure['${f['nature']}'] ?? '${f['nature']}'),
          ColonneTableau(cle: 'libelle', libelle: 'Libellé', texte: (f) => '${f['libelle'] ?? ''}'),
          ColonneTableau(cle: 'aConfirmer', libelle: 'Statut', texte: (f) => f['statut'] == 'archive' ? 'Archivée' : (f['aConfirmer'] == true ? 'Défaut semé (validé par la Direction)' : 'Réglée par la clinique')),
        ],
      ),
    ]);
  }

  void _formulaire(BuildContext ctx, Fiche? f) {
    final ctl = ControleurFormulaire([
      const ChampDef(nom: 'valeur', libelle: 'Valeur (FCFA)', type: TypeChamp.nombre, requis: true),
      ChampDef(nom: 'nature', libelle: 'Nature', type: TypeChamp.select, requis: true, options: [for (final e in naturesCoupure.entries) OptionChamp(e.key, e.value)]),
      const ChampDef(nom: 'libelle', libelle: 'Libellé (facultatif)', col: ColChamp.plein, aide: 'Vide : « Billet de 1000 », « Pièce de 100 »...'),
    ], {'valeur': f == null ? '' : '${f['valeur']}', 'nature': f == null ? 'billet' : '${f['nature']}', 'libelle': f == null ? '' : '${f['libelle'] ?? ''}'});
    afficherModale<void>(ctx,
        titre: f == null ? 'Nouvelle coupure' : 'Modifier la coupure',
        sousTitre: 'La valeur d’une coupure déjà comptée reste gelée sur ses billetages passés',
        corps: FormulaireSigh(controleur: ctl),
        pied: (fermer) => [
              BoutonSigh(libelle: 'Annuler', variante: VarianteBouton.secondaire, onPressed: fermer),
              BoutonSigh(
                  key: const Key('coupures:enregistrer'),
                  libelle: 'Enregistrer',
                  icone: LucideIcons.save,
                  onPressed: () {
                    final v = ctl.valider();
                    if (v == null) {
                      ToastsSigh.afficher(ctx, 'Le formulaire comporte des erreurs.', type: TypeToast.erreur);
                      return;
                    }
                    final valeur = num.tryParse('${v['valeur']}'.replaceAll(RegExp(r'\s'), '').replaceAll(',', '.'));
                    final r = f == null
                        ? SessionCaissePoste.creerCoupure(c.magasin, role: c.role, valeur: valeur, nature: '${v['nature']}', libelle: '${v['libelle'] ?? ''}')
                        : SessionCaissePoste.modifierCoupure(c.magasin, '${f['id']}', role: c.role, valeur: valeur, nature: '${v['nature']}', libelle: '${v['libelle'] ?? ''}');
                    if (r != null) {
                      _refus(ctx, r);
                      return;
                    }
                    fermer();
                    ToastsSigh.afficher(ctx, f == null ? 'Coupure créée.' : 'Coupure modifiée.', type: TypeToast.succes);
                  }),
            ]);
  }
}
