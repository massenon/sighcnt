import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sigh_domaine/sigh_domaine.dart';

import '../../core/jetons_shell.dart';
import '../../donnees/chambres_poste.dart';
import '../../donnees/magasin.dart';
import '../../kit/kit.dart';
import '../../shell/contexte_ecran.dart';
import '../m2/cs_modale.dart';

/// L'ÉTAT DES LITS À L'ÉCRAN (Direction, 06/12/2026) : « à nettoyer » après une sortie, « hors service », « fin de bionettoyage ». Les règles sont dans
/// `packages/domaine/lib/src/hospitalisation/hos_etat_lits.dart` ; l'état est écrit sur la fiche du lit (collection `lits`), jamais sur l'admission.

/// La fiche active du lit [libelle] (« A1 LIT1 ») ; `null` : le plan par défaut, sans fiche (le lit est alors disponible).
Fiche? ficheDuLit(Magasin m, Object? libelle) => m.collection(ChambresPoste.colLits).actives.where((l) => '${l['code']}' == '$libelle').firstOrNull;

HosEtatLit etatDuLit(Magasin m, Object? libelle) => hosEtatDuLit(ficheDuLit(m, libelle));

/// La couleur du point d'un lit LIBRE au plan : disponible, à nettoyer, hors service.
Color couleurEtatLit(HosEtatLit e) => switch (e.code) {
      hosLitANettoyer => JetonsShell.info500,
      hosLitHorsService => JetonsShell.slate400,
      _ => JetonsShell.success500,
    };

/// Le refus d'une admission sur un lit qui n'est pas disponible (texte nommé), ou `null`.
String? refusLitNonDisponible(Magasin m, Object? libelle) => hosRefusLitNonDisponible('$libelle', ficheDuLit(m, libelle))?.message;

/// La sortie d'un patient rend son lit À NETTOYER. Rend l'annulation (le lit retrouve son état) ; sans fiche de lit, rien n'est écrit.
VoidCallback? marquerLitANettoyer(ContexteEcran c, Object? libelle, {Object? admissionId}) {
  ChambresPoste.assurer(c.magasin);
  final lit = ficheDuLit(c.magasin, libelle);
  if (lit == null) return null;
  final patch = hosPatchLitANettoyer(lit, acteur(c).nom, c.aujourdhui, admissionId: admissionId);
  if (patch.isEmpty) return null;
  return c.magasin.collection(ChambresPoste.colLits).mettreAJour(lit['id'], patch);
}

/// Les gestes sur un lit LIBRE, au plan des lits : fin de bionettoyage, mise hors service, remise en service. Absents sans le droit d'écrire, ou sans objet.
List<Widget> boutonsEtatLit(BuildContext ecran, ContexteEcran c, String libelle, VoidCallback fermer) {
  if (!c.droit.editer) return const [];
  final lit = ficheDuLit(c.magasin, libelle);
  if (lit == null) return const [];
  final col = c.magasin.collection(ChambresPoste.colLits);
  final etat = hosEtatDuLit(lit).code;
  void ecrire(Fiche Function() patch, String message) {
    try {
      final annuler = col.mettreAJour(lit['id'], patch());
      fermer();
      ToastsSigh.afficher(ecran, message, type: TypeToast.succes, detail: 'Lit $libelle', annuler: annuler);
    } on RefusLit catch (r) {
      ToastsSigh.afficher(ecran, r.motif, type: TypeToast.erreur, detail: '${r.geste} (${r.code})');
    }
  }

  return [
    if (etat == hosLitANettoyer)
      BoutonSigh(
          key: const Key('lit:fin-bionettoyage'),
          libelle: 'Fin de bionettoyage',
          icone: LucideIcons.sparkles,
          onPressed: () => ecrire(() => hosPatchFinBionettoyage(libelle, lit, acteur(c).nom, c.aujourdhui), 'Bionettoyage terminé — le lit est disponible.')),
    if (etat == hosLitHorsService)
      BoutonSigh(
          key: const Key('lit:remettre-en-service'),
          libelle: 'Remettre en service',
          icone: LucideIcons.wrench,
          onPressed: () => ecrire(() => hosPatchLitRemisEnService(libelle, lit, acteur(c).nom, c.aujourdhui), 'Lit remis en service — à nettoyer avant la prochaine admission.')),
    if (etat != hosLitHorsService)
      BoutonSigh(
          key: const Key('lit:hors-service'),
          libelle: 'Mettre hors service',
          icone: LucideIcons.wrench,
          variante: VarianteBouton.secondaire,
          onPressed: () {
            fermer();
            modaleFormulaire(ecran,
                titre: 'Mettre hors service — lit $libelle',
                sousTitre: 'Le lit ne recevra plus d’admission tant qu’il n’est pas remis en service.',
                taille: TailleModale.md,
                libelleOk: 'Mettre hors service',
                champs: const [ChampDef(nom: 'motif', libelle: 'Motif (maintenance, panne, travaux)', requis: true, col: ColChamp.plein)],
                valider: (v) {
                  try {
                    col.mettreAJour(
                        lit['id'],
                        hosPatchLitHorsService(libelle, ficheDuLit(c.magasin, libelle),
                            occupe: ChambresPoste.occupant(c.magasin, libelle) != null, motif: '${v['motif'] ?? ''}', agent: acteur(c).nom, maintenant: c.aujourdhui));
                  } on RefusLit catch (r) {
                    return r.message;
                  }
                  ToastsSigh.afficher(ecran, 'Lit mis hors service.', type: TypeToast.succes, detail: 'Lit $libelle');
                  return null;
                });
          }),
  ];
}
