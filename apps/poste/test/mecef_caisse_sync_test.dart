import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/core/donnees_navigation.dart';
import 'package:sigh_poste/donnees/demandes_mecef_poste.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/donnees/mecef_caisse_poste.dart';
import 'package:sigh_poste/donnees/mecef_poste.dart';
import 'package:sigh_poste/mere/client_mere.dart';
import 'package:sigh_poste/sync/configuration_sync.dart';
import 'package:sigh_poste/sync/moteur_fileul.dart';
import 'package:sigh_poste/sync/pont_activite.dart';
import 'package:sigh_poste/sync/service_demandes_mecef.dart';
import 'package:sigh_sync/sigh_sync.dart';

/// LOT MECEF-CAISSE : LA CAISSE (un FILEUL) RÈGLE LE MODE ET L'IMPRIMANTE, la mère revérifie sous le rôle de l'auteur et le réglage arrive aux AUTRES fileuls, contre la VRAIE mère et DEUX vrais
/// moteurs de fileul. Avant ce lot : `FILEUL_LECTURE_SEULE`, il fallait aller au poste de la mère.
typedef M = Map<String, Object?>;
final donnees = DonneesNavigation.depuisDossier();

Magasin poste() => Magasin({
      'parametres': <M>[],
      'usagesParametres': <M>[],
      'demandesMecef': <M>[],
      'reglages': <M>[],
      'audit': const [],
    });

void main() {
  test('MESURE : la famille, l’activité, l’exclusion des téléphones et la propagation du registre sont DITES par les listes', () {
    expect(familles[mecefCollectionDemandes], 'A');
    expect(collectionsActivite, contains(mecefCollectionDemandes));
    expect(collectionsIdentiteJamaisMobile, contains(mecefCollectionDemandes));
    expect(collectionsMecefJamaisMobile, contains(mecefCollectionDemandes));
    expect(collectionsConfiguration(), contains(parCollectionParametres), reason: 'le registre des paramètres (famille mecef) descend de la mère aux fileuls');
    expect(collectionsConfiguration(), isNot(contains(mecefCollectionDemandes)), reason: 'une demande remonte par le pont (famille A), elle ne descend pas par la configuration');
  });

  test('DROITS : caissier, DA et admin règlent et testent ; un médecin ni l’un ni l’autre ; tester n’est pas régler', () {
    final dm = DemandesMecefPoste(poste(), matrice: donnees.matrice);
    for (final role in ['caissier', 'da', 'admin']) {
      expect(dm.droit(role, mecefTypeMode), isTrue, reason: '$role règle le mode');
      expect(dm.droit(role, mecefTypeImprimante), isTrue, reason: '$role règle l’imprimante');
      expect(dm.peutTester(role), isTrue, reason: '$role teste');
    }
    for (final role in ['medecin', 'reception', 'laborantin']) {
      expect(dm.droit(role, mecefTypeMode), isFalse, reason: role);
      expect(dm.droit(role, mecefTypeImprimante), isFalse, reason: role);
      expect(dm.peutTester(role), isFalse, reason: role);
    }
    expect(DemandesMecefPoste(poste()).droit('caissier', mecefTypeMode), isFalse, reason: 'jamais un droit supposé sans matrice');
  });

  test('SANS DROIT au moteur : refus nommé, rien de déposé (fileul) ni d’écrit (mère)', () {
    final mf = poste();
    final f = DemandesMecefPoste(mf, matrice: donnees.matrice, horloge: () => DateTime(2026, 11, 26, 9))
        .poser(fileul: true, type: mecefTypeMode, valeur: {'mode': 'emecef'}, role: 'medecin', acteur: 'X');
    expect(f.refus!.code, 'MODE_RESERVE');
    expect(mf.collection(mecefCollectionDemandes).toutes, isEmpty);
    final mm = poste();
    final r = DemandesMecefPoste(mm, matrice: donnees.matrice, horloge: () => DateTime(2026, 11, 26, 9))
        .poser(fileul: false, type: mecefTypeMode, valeur: {'mode': 'emecef'}, role: 'medecin', acteur: 'X');
    expect(r.refus!.code, 'MODE_RESERVE');
    expect(mm.collection(parCollectionParametres).toutes, isEmpty, reason: 'rien n’est écrit sans le droit, même si la commande avait été masquée');
  });

  test('BOUT EN BOUT : la caisse d’un fileul signe et dépose, la mère revérifie et pose, le réglage arrive au SECOND fileul ; demande forgée refusée ; rejeu sans doublon', () async {
    const port = 19597;
    final mere0 = await Mere.creer(ConfigMere(port: port, dbChemin: ':memory:', admin: 'secret-test', dossierSauvegardes: '/tmp/sigh-test-sauvegardes-mecef-1'));
    await mere0.demarrer();
    final console = ClientMere(base: Uri.parse('http://127.0.0.1:$port'), secretAdmin: 'secret-test');
    final mm = poste(), mf1 = poste(), mf2 = poste();
    final moteur1 = MoteurFileul.creer(dbChemin: ':memory:', mere: 'http://127.0.0.1:1', nom: 'Caisse 1');
    final moteur2 = MoteurFileul.creer(dbChemin: ':memory:', mere: 'http://127.0.0.1:1', nom: 'Pharmacie 2');
    final pub = PublicateurConfiguration(mm, publierVersMereLocale(port: port, admin: 'secret-test'), delai: Duration.zero, collections: {...collectionsConfiguration()});
    final appl1 = ApplicateurConfiguration(mf1, moteur1.liste), appl2 = ApplicateurConfiguration(mf2, moteur2.liste);
    final pontM = PontActivite(mm, TransportMereLocale(port: port, admin: 'secret-test'), etiquette: 'M');
    PontActivite pontDe(Magasin m, MoteurFileul mo, String e) =>
        PontActivite(m, TransportFileul(lire: mo.liste, ecrireFiche: (c, f, {required existe, required champs}) => mo.ecrire(c, f, existe: existe, champs: champs)), etiquette: e);
    final pontF1 = pontDe(mf1, moteur1, 'F1'), pontF2 = pontDe(mf2, moteur2, 'F2');
    final signe = DateTime(2026, 11, 26, 9, 30);
    final service = ServiceDemandesMecef(mm, donnees: () async => donnees, horloge: () => DateTime.utc(2026, 11, 26, 12));
    final dem1 = DemandesMecefPoste(mf1, matrice: donnees.matrice, horloge: () => signe, etiquette: 'F1');
    Future<void> converger(bool Function() fini, String quoi) async {
      final fin = DateTime.now().add(const Duration(seconds: 45));
      while (!fini()) {
        await pub.pousser();
        await appl1.tirer();
        await appl2.tirer();
        await pontF1.cycle();
        await pontF2.cycle();
        await pontM.cycle();
        await service.traiter();
        if (DateTime.now().isAfter(fin)) {
          fail('$quoi : pas de convergence (pub ${pub.erreur.value}, appl1 ${appl1.erreur.value}, appl2 ${appl2.erreur.value}, pontF1 ${pontF1.erreur.value}, pontM ${pontM.erreur.value}, service ${service.derniereErreur})');
        }
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }

    try {
      final code1 = await console.codeAppareil('Caisse 1').timeout(const Duration(seconds: 20));
      await moteur1.rattacher('http://127.0.0.1:$port', code1).timeout(const Duration(seconds: 20));
      moteur1.demarrer();
      final code2 = await console.codeAppareil('Pharmacie 2').timeout(const Duration(seconds: 20));
      await moteur2.rattacher('http://127.0.0.1:$port', code2).timeout(const Duration(seconds: 20));
      moteur2.demarrer();
      appl1.poserGardes();
      expect(modeMecefDuPoste(mf2, DateTime(2026, 11, 26, 15)), 'boitier', reason: 'défaut semé avant le réglage');

      // LA CAISSE (caissier d'un fileul) règle le MODE : déposé, rien d'écrit chez le fileul avant la mère.
      final p = dem1.poser(fileul: true, type: mecefTypeMode, valeur: {'mode': 'emecef'}, role: 'caissier', acteur: 'DOSSOU Paul', motif: 'Passage au e-MECeF');
      expect(p.refus, isNull, reason: '${p.refus?.code}');
      expect(p.mode, 'deposee');
      expect(dem1.enAttente(), hasLength(1));
      expect(mf1.collection(parCollectionParametres).toutes, isEmpty, reason: 'rien n’est écrit chez le fileul avant l’application par la mère');
      final doublon = dem1.poser(fileul: true, type: mecefTypeMode, valeur: {'mode': 'emecef'}, role: 'caissier', acteur: 'DOSSOU Paul');
      expect(doublon.refus!.code, 'DEMANDE_DEJA_DEPOSEE');

      await converger(
          () => modeMecefDuPoste(mm, DateTime(2026, 11, 26, 15)) == 'emecef' &&
              modeMecefDuPoste(mf1, DateTime(2026, 11, 26, 15)) == 'emecef' &&
              modeMecefDuPoste(mf2, DateTime(2026, 11, 26, 15)) == 'emecef' &&
              dem1.demandes.toutes.every((d) => d['etat'] == mecefEtatAppliquee),
          'la mère applique, le mode arrive aux DEUX fileuls, le verdict revient');
      expect(dem1.demandes.toutes.single['traitePar'], 'Mère');
      expect(mm.collection('audit').toutes.where((a) => a['action'] == 'Réglage MECeF : demande d’un fileul appliquée'), hasLength(1), reason: 'RG-12');
      expect(mm.collection('audit').toutes.where((a) => a['action'] == 'Mode de facturation normalisée'), hasLength(1));

      // L'IMPRIMANTE : un second poste (rôle DA) la règle, elle arrive au premier.
      final dem2 = DemandesMecefPoste(mf2, matrice: donnees.matrice, horloge: () => signe.add(const Duration(minutes: 5)), etiquette: 'F2');
      final i = dem2.poser(fileul: true, type: mecefTypeImprimante, valeur: {'nom': 'Caisse principale', 'liaison': 'usb'}, role: 'da', acteur: 'ADJOVI Koffi', motif: 'Branchée en USB');
      expect(i.refus, isNull, reason: '${i.refus?.code}');
      await converger(
          () => imprimanteDuPoste(mf1, DateTime(2026, 11, 26, 15)).liaison == 'usb' &&
              imprimanteDuPoste(mm, DateTime(2026, 11, 26, 15)).nom == 'Caisse principale' &&
              dem2.demandes.toutes.every((d) => d['etat'] == mecefEtatAppliquee),
          'l’imprimante réglée sur un fileul arrive à la mère et à l’autre fileul');

      // DEMANDE FORGÉE : un rôle sans droit, posée sans passer par le moteur du fileul, est refusée par la mère en nommant ; le mode ne change pas.
      mf1.collection(mecefCollectionDemandes).inserer({
        'id': 'DMFORGE1',
        'statut': 'actif',
        'etat': mecefEtatDeposee,
        'type': mecefTypeMode,
        'valeur': {'mode': 'boitier'},
        'dateEffet': '2026-11-26',
        'motif': 'forgée',
        'demandePar': 'DOSSOU Paul',
        'demandeRole': 'medecin',
        'demandeLe': valInstant(signe.add(const Duration(minutes: 10))),
      });
      await converger(() => mf1.collection(mecefCollectionDemandes).parId('DMFORGE1')!['etat'] == mecefEtatRefusee, 'la mère refuse la demande forgée');
      final forgee = mf1.collection(mecefCollectionDemandes).parId('DMFORGE1')!;
      expect(forgee['resultatCode'], 'MODE_RESERVE');
      expect(forgee['resultatGeste'], isNotEmpty);
      expect(modeMecefDuPoste(mm, DateTime(2026, 11, 26, 15)), 'emecef', reason: 'une demande refusée ne change rien');

      // REJEU SANS DOUBLON : des tours de plus ne créent rien.
      final versionsAvant = mm.collection(parCollectionParametres).toutes.length;
      for (var k = 0; k < 4; k++) {
        await pub.pousser();
        await appl1.tirer();
        await appl2.tirer();
        await pontF1.cycle();
        await pontF2.cycle();
        await pontM.cycle();
        await service.traiter();
      }
      expect(mm.collection(parCollectionParametres).toutes, hasLength(versionsAvant));
      expect(mm.collection('audit').toutes.where((a) => a['action'] == 'Réglage MECeF : demande d’un fileul appliquée'), hasLength(2));
    } finally {
      appl1.arreter();
      appl2.arreter();
      pontF1.arreter();
      pontF2.arreter();
      pontM.arreter();
      service.arreter();
      await mere0.arreter();
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
