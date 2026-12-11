import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/core/donnees_navigation.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/modules/m8/recap_assurance.dart' show notifierCouvertureDepuisCaisse;
import 'package:sigh_poste/shell/centre_notifications.dart';
import 'package:sigh_poste/shell/contexte_ecran.dart';
import 'package:sigh_poste/shell/recherche_globale.dart' show ecranOuvertAuRole;

/// LE GESTIONNAIRE DE STOCK TIENT AUSSI LES ASSURANCES (décision de l'utilisateur du 10/12/2026, CNT seulement) : le rôle `stock` reçoit le module Assurances (M9) en
/// lecture et en écriture, sur tous ses écrans, sans annulation, par sa FICHE DE RÔLE de la graine (`RBAC15` du jeu livré), réglable ensuite dans « Rôles & permissions ».
/// `rbac.json` et `manifeste.json` (engendrés) ne sont pas touchés. Les gestes réservés (validations, décisions) restent à leurs détenteurs : la fiche n'en accorde aucun.
/// Il reçoit, comme le responsable des assurances, la notification « carte à vérifier » (couverture saisie à la caisse, poste `editeurs:m9-assures`).
final donnees = DonneesNavigation.depuisDossier();
const role = 'stock';
const ecransM9 = [
  'm9-dashboard',
  'm9-compagnies',
  'm9-assures',
  'm9-conventions',
  'm9-prises-en-charge',
  'm9-factures-assureur',
  'm9-facture-mere',
  'm9-historique',
  'm9-creances',
  'm9-relances',
];

/// La fiche du Gestionnaire de stock du jeu LIVRÉ de CNT (la graine).
Fiche ficheLivree() => Magasin.depuisDossier(['rbac'], 'assets/donnees/jeu').collection('rbac').toutes.firstWhere((f) => f['role'] == role);

/// Un poste CNT : le jeu de test, la fiche du Gestionnaire de stock remplacée par celle de la graine livrée.
Magasin posteCnt([List<String> collections = const ['rbac', 'modulesActifs', 'specialites']]) {
  final m = Magasin.depuisDossier(collections);
  final f = m.collection('rbac').toutes.firstWhere((x) => x['role'] == role);
  final livree = ficheLivree();
  m.collection('rbac').mettreAJour(f['id'], {'droits': livree['droits'], 'droitsEcrans': livree['droitsEcrans'], 'motif': livree['motif'], 'definiLe': livree['definiLe']});
  return m;
}

void main() {
  test('la graine livrée de CNT : M9 en voir et modifier, sans annuler, aucun geste réservé', () {
    final f = ficheLivree();
    expect((f['droits'] as Map)['M9'], {'voir': true, 'editer': true, 'annuler': false});
    expect(f['droitsGestes'], isNull, reason: 'aucun geste réservé accordé');
    expect(f['definiLe'], '2026-12-10');
  });

  test('le Gestionnaire de stock voit et modifie les dix écrans du module, sans annuler ; la page d’accueil du module lui est ouverte', () {
    final nav = donnees.aChaud(posteCnt());
    for (final e in ecransM9) {
      expect(nav.matrice.peutVoir(role, e), isTrue, reason: e);
      expect(nav.matrice.peutEditer(role, e), isTrue, reason: e);
      expect(nav.matrice.peutAnnuler(role, e), isFalse, reason: e);
    }
    expect(ecranOuvertAuRole(nav, role, 'hub-m9'), isTrue);
    // Ce qu'il avait reste : le stock et les achats.
    expect(nav.matrice.peutEditer(role, 'm6-produits'), isTrue);
  });

  test('le ruban et le méga-menu portent la rangée Assurances, avec ses écrans', () {
    final m = posteCnt();
    final nav = donnees.aChaud(m);
    final ruban = nav.manifeste.ruban(nav.matrice, role, estMere: false, gestes: DroitsGestes(fiches: m.collection('rbac').actives, estArchive: nav.matrice.estArchive));
    final rangees = [
      for (final d in ruban)
        for (final r in d.rangees)
          if (r.code == 'M9') r
    ];
    expect(rangees, isNotEmpty);
    final ids = {for (final r in rangees) ...r.ecrans.map((e) => e.id)};
    expect(ids, containsAll(ecransM9));
  });

  test('aucun geste réservé n’est ajouté : les validations et décisions restent à leurs détenteurs', () {
    final avant = Magasin.depuisDossier(['rbac']);
    final apres = posteCnt(['rbac']);
    final ga = DroitsGestes(fiches: avant.collection('rbac').actives), gb = DroitsGestes(fiches: apres.collection('rbac').actives);
    for (final g in gestesReserves) {
      expect(gb.peut(role, g.id), ga.peut(role, g.id), reason: g.id);
    }
    for (final g in gestesReserves.where((g) => g.module == 'M9' || g.ecran.startsWith('m9-'))) {
      expect(gb.peut(role, g.id), isFalse, reason: g.id);
    }
  });

  test('la notification « carte à vérifier » (couverture saisie à la caisse) atteint le Gestionnaire de stock', () {
    final m = posteCnt([...Magasin.collectionsDuJeu, 'couverturesAssurance', 'notifications']);
    final p = (m.collection('patients').actives.toList()..sort((a, b) => '${a['code']}'.compareTo('${b['code']}'))).first;
    // Une couverture EN COURS du dossier (la marque « à vérifier » se pose sur elle) : le jeu de test n'en porte aucune.
    m.collection('couverturesAssurance').inserer({'patientId': p['id'], 'rang': 1, 'debut': '2026-12-01', 'assureur': 'ESSAI', 'statut': 'actif'}, prefixe: 'COU');
    final caisse = ContexteEcran(
        ecranId: 'm8-facturation',
        role: 'caissier',
        droit: const Droit(voir: true, editer: true, annuler: true),
        magasin: m,
        donnees: donnees.aChaud(m),
        utilisateur: 'U-ESSAI',
        aller: (_) {},
        horloge: () => DateTime(2026, 12, 10, 9),
        child: const SizedBox());
    notifierCouvertureDepuisCaisse(caisse, p['id'], 'ajoutee');
    final n = m.collection('notifications').toutes.where((x) => x['type'] == typeNotifCartesAVerifier && x['lue'] != true).single;
    expect(n['poste'], 'editeurs:m9-assures', reason: 'routée par le droit de modifier l’écran, aucun rôle nommé');
    List<AlerteNotif> pour(String r) =>
        CentreNotifications(magasin: m, donnees: () => donnees.aChaud(m), role: () => r, horloge: () => DateTime(2026, 12, 10, 9)).collecter().where((a) => a.lien == 'm9-assures').toList();
    expect(pour(role), isNotEmpty, reason: 'le Gestionnaire de stock la reçoit');
    expect(pour('responsable_assurance'), isNotEmpty, reason: 'comme le responsable des assurances');
    expect(pour('medecin'), isEmpty, reason: 'pas un rôle qui ne modifie pas « Assurés et cartes »');
  });
}
