// LES NOTIFICATIONS DE L'APPAIRAGE À LA CLOCHE (portage du 29/11/2026) : chaque événement du journal d'appairage de la mère devient une entrée d'audit (RG-12) et UNE notification par
// rôle qui détient le geste réservé « gérer l'appairage » ; rejouable (aucun doublon), un rôle qui perd le geste n'est plus destinataire, jamais un code ni une clé dans le texte.
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/mere/notifications_appairage.dart';

void main() {
  final evenements = <Map<String, Object?>>[
    {'id': 1, 'type': appEvtCodeEmis, 'etiquette': 'Annexe', 'role': 'fileul', 'par': 'Admin'},
    {'id': 2, 'type': appEvtAppareilAppaire, 'etiquette': 'Annexe', 'role': 'fileul', 'appareil': 'u-1'},
    {'id': 3, 'type': appEvtEchec, 'etiquette': 'Annexe', 'role': 'fileul', 'motif_code': 'code_expire'},
  ];

  NotificationsAppairage monter(Magasin m, {List<Map<String, Object?>>? journal}) => NotificationsAppairage(
      magasin: m,
      droits: () => DroitsGestes(fiches: m.collection('rbac').actives),
      lireJournal: (depuis) async => [for (final e in (journal ?? evenements)) if ((e['id'] as int) > depuis) e]);

  test('les destinataires sont les rôles qui détiennent le geste (origine, puis fiches de rôle) ; un rôle qui le perd n’est plus destinataire', () {
    final m = Magasin(const {}, 'POSTE');
    final d = monter(m).destinataires();
    expect(d, containsAll(gesteAppairage(gesteGererAppairage)!.rolesDefaut));
    // Une fiche de rôle retire le geste à un rôle d'origine, et l'accorde à un autre.
    final origine = gesteAppairage(gesteGererAppairage)!.rolesDefaut.first;
    m.collection('rbac').inserer({'id': 'R1', 'role': origine, 'statut': 'actif', 'droitsGestes': {gesteGererAppairage: false}});
    m.collection('rbac').inserer({'id': 'R2', 'role': 'caissier', 'statut': 'actif', 'droitsGestes': {gesteGererAppairage: true}});
    final apres = monter(m).destinataires();
    expect(apres, isNot(contains(origine)));
    expect(apres, contains('caissier'));
  });

  test('chaque événement écrit une entrée d’audit et UNE notification par destinataire ; rejouer ne double rien ; seuls les événements nouveaux passent', () async {
    final m = Magasin(const {}, 'POSTE');
    final n = monter(m);
    final roles = n.destinataires();
    final ecrites = await n.relever();
    expect(ecrites, 3 * roles.length, reason: 'trois événements, une notification par rôle destinataire');
    final notifs = m.collection('notifications').toutes.where((x) => x['type'] == appTypeNotification).toList();
    expect(notifs.map((x) => x['reference']).toSet(), {'appairage:1', 'appairage:2', 'appairage:3'});
    expect({for (final x in notifs) x['poste']}, roles.toSet());
    // Les écrans mènent où le texte le dit.
    expect(notifs.every((x) => x['ecran'] == 'mere-appareils'), isTrue);
    // Ni code ni clé dans un texte de cloche.
    for (final x in notifs) {
      expect('${x['libelle']} ${x['detail']}'.toLowerCase(), isNot(contains('cle_code')));
    }
    // RG-12 : au journal d'audit, une ligne par événement, au nom de son auteur ou de la mère.
    final audit = m.collection('audit').toutes.where((a) => '${a['entite']}' == 'Appairage').toList();
    expect(audit.length, 3);
    expect(audit.map((a) => a['utilisateur']), contains('Admin'));
    expect(audit.map((a) => a['utilisateur']), contains('Mère (service)'));
    // Rejouer : le curseur est le plus grand identifiant déjà noté ; rien n'est écrit deux fois.
    expect(await n.relever(), 0);
    expect(n.dernierNote(), 3);
    expect(m.collection('notifications').toutes.where((x) => x['type'] == appTypeNotification).length, notifs.length);
    // Un événement nouveau n'écrit que le sien.
    final suite = monter(m, journal: [
      ...evenements,
      {'id': 4, 'type': appEvtAppareilRevoque, 'etiquette': 'Annexe', 'role': 'fileul', 'par': 'Admin', 'motif': 'poste volé'},
    ]);
    expect(await suite.relever(), roles.length);
    expect(suite.dernierNote(), 4);
  });
}
