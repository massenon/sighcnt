import 'dart:convert';
import 'dart:io';

import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

/// Fiches de poste : le modèle papier de la clinique (description de poste). Les deux documents remis (`newinfos/description_de_poste*.pdf`) sont relevés tels quels
/// dans le jeu livré ; ce test vérifie la fidélité (missions, numéros du document, résultats attendus), l'aller-retour du formulaire, les refus nommés et la
/// couverture de l'organigramme.
typedef M = Map<String, Object?>;
List<M> jeu(String nom) => [for (final x in (jsonDecode(File('../../apps/poste/test/fixtures/jeu_demo/$nom.json').readAsStringSync()) as List)) (x as Map).cast<String, Object?>()];
M fiche(String intitule) => jeu('fichesPoste').firstWhere((f) => f['intitule'] == intitule);

void main() {
  final ig = fiche('Infirmier Général (IG)');
  final da = fiche('Assistant(e) de Direction');

  group('fidélité aux documents remis', () {
    test('Infirmier Général : 5 missions, 22 activités numérotées comme le document (deux « 8 », 17 à 19 sautés), 9 résultats attendus', () {
      final m = rhaMissionsDeFiche(ig);
      expect(m.length, 5);
      final n = fdpNumerosActivites(m);
      expect([for (final x in n) ...x], ['1', '2', '3', '4', '5', '6', '7', '8', '8', '9', '10', '11', '12', '13', '14', '15', '16', '20', '21', '22', '23', '24']);
      expect(rhaNbIndicateurs(ig), 9);
      expect((m[1]['indicateurs'] as List), isEmpty, reason: 'la mission 2 n’a pas de résultat attendu au document');
      expect(ig['archivage'], '213/10/CNT/DA/2023');
      expect(ig['elaboration'], '2023-10-26');
      expect(ig['niveauSup'], 'Médecin, DA');
      expect(ig['miseAJour'], isNull, reason: 'la case « mise à jour » est un tiret au document : rien d’inventé');
    });

    test('Directrice Administrative : 5 missions (1, 2, 3, 5, 6), 29 et 30 en double, mission 6 sans activité, 13 résultats attendus', () {
      final m = rhaMissionsDeFiche(da);
      expect([for (var i = 0; i < m.length; i++) fdpNumeroMission(m[i], i)], ['1', '2', '3', '5', '6']);
      final n = fdpNumerosActivites(m);
      expect(n[0].length, 18);
      expect(n[1], ['19', '20', '21', '22', '23', '24', '25', '26', '27', '29', '28']);
      expect(n[2], ['29', '30']);
      expect(n[3], ['30', '31', '32', '33']);
      expect(n[4], isEmpty);
      expect(rhaNbIndicateurs(da), 13);
      expect(da['archivage'], '245');
      expect(da['niveauN'], 'Décideur');
      expect(da['niveauInf'], 'DAF');
      expect(fdpLignes(da['diplomes']), ['Bac G2', 'Licence en comptabilité']);
      expect(fdpLignes(da['savoirFaire']).length, 11);
      expect(fdpLignes(da['relationsExternes']).length, 9);
      expect(fdpLignes(da['textes']).length, 3);
      expect(da['anomalie'], contains('DIRECTRICE ADMINISTRATIVE'));
    });

    test('une fiche non rédigée n’invente rien : aucune mission, aucun résumé, aucune compétence', () {
      final vides = [for (final f in jeu('fichesPoste')) if (f['redigee'] != true) f];
      expect(vides.length, 26);
      for (final f in vides) {
        expect(rhaMissionsDeFiche(f), isEmpty, reason: '${f['intitule']}');
        for (final k in ['resume', 'diplomes', 'savoirFaire', 'savoirEtre', 'textes', 'relationsInternes', 'relationsExternes', 'environnement']) {
          expect('${f[k] ?? ''}', isEmpty, reason: '${f['intitule']} : $k');
        }
      }
    });
  });

  group('texte des missions du formulaire', () {
    for (final nom in ['Infirmier Général (IG)', 'Assistant(e) de Direction']) {
      test('aller-retour sans perte : $nom', () {
        final f = fiche(nom);
        final lu = fdpMissionsDepuisTexte(fdpMissionsEnTexte(f));
        expect(lu.refusee, isFalse, reason: '${lu.message}');
        final avant = rhaMissionsDeFiche(f), apres = lu.missions;
        expect(apres.length, avant.length);
        final na = fdpNumerosActivites(avant), nb = fdpNumerosActivites(apres);
        for (var i = 0; i < avant.length; i++) {
          expect(apres[i]['mission'], avant[i]['mission']);
          expect(fdpNumeroMission(apres[i], i), fdpNumeroMission(avant[i], i));
          expect(apres[i]['activites'], avant[i]['activites']);
          expect(nb[i], na[i]);
          expect(apres[i]['indicateurs'], avant[i]['indicateurs']);
        }
      });
    }

    test('un texte vide ne donne aucune mission ; sans numéro, les activités se numérotent à la suite', () {
      expect(fdpMissionsDepuisTexte('').missions, isEmpty);
      expect(fdpMissionsDepuisTexte(null).missions, isEmpty);
      final l = fdpMissionsDepuisTexte('Mission : Accueillir\nActivité : saluer\nActivité : orienter\nMission : Clore\nActivité : fermer\nRésultat attendu : 100 % clos');
      expect(l.refusee, isFalse);
      expect(fdpNumerosActivites(l.missions), [
        ['1', '2'],
        ['3']
      ]);
      expect(fdpNumeroMission(l.missions[1], 1), '2');
      expect(l.missions[1]['indicateurs'], ['100 % clos']);
    });

    final refus = <String, String>{
      'Activité 1 : saluer': 'FICHE_POSTE_ACTIVITE_SANS_MISSION',
      'Résultat attendu : 100 %': 'FICHE_POSTE_RESULTAT_SANS_MISSION',
      'Mission 1 :': 'FICHE_POSTE_MISSION_SANS_INTITULE',
      'Mission 1 : A\nActivité 1 :': 'FICHE_POSTE_ACTIVITE_SANS_TEXTE',
      'Mission 1 : A\nRésultat attendu :': 'FICHE_POSTE_RESULTAT_SANS_TEXTE',
      'Mission 1 : A\nn’importe quoi': 'FICHE_POSTE_LIGNE_NON_RECONNUE',
    };
    refus.forEach((texte, code) {
      test('refus nommé $code', () {
        final l = fdpMissionsDepuisTexte(texte);
        expect(l.code, code);
        expect(l.missions, isEmpty);
        expect(l.message, contains('ligne'));
      });
    });
  });

  group('couverture de l’organigramme', () {
    test('chaque poste de l’organigramme a sa fiche (rédigée ou à renseigner)', () {
      final postes = jeu('postes'), fiches = jeu('fichesPoste');
      expect(postes.length, 16);
      expect(fdpPostesSansFiche(postes, fiches), isEmpty);
    });

    test('sans la fiche du poste, le poste est nommé', () {
      final postes = jeu('postes'), fiches = jeu('fichesPoste');
      final sans = [for (final f in fiches) if (f['posteId'] != 'PST012') f];
      expect([for (final p in fdpPostesSansFiche(postes, sans)) p['id']], ['PST012']);
      final archivee = [for (final f in fiches) f['posteId'] == 'PST012' ? {...f, 'statut': 'archive'} : f];
      expect([for (final p in fdpPostesSansFiche(postes, archivee)) p['id']], ['PST012'], reason: 'une fiche archivée ne couvre plus le poste');
    });
  });
}
