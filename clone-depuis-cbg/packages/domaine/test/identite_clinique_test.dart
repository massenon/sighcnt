// L'IDENTITÉ LÉGALE IMPRIMÉE (réplique Nassiera Too, PRD §4) : valeurs initiales, surcharge enregistrée (écart E841 levé) et mention vide jamais imprimée.
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

import 'aide_identite_origine.dart';

void main() {
  tearDown(IdentiteClinique.reinitialiser);

  group('valeurs initiales : la fiche d’identité de la Clinique Nassiera Too (06/11/2026)', () {
    test('dénomination, sigle, devise, coordonnées, IFU, RCCM', () {
      expect(IdentiteClinique.sigle, 'CNT');
      expect(IdentiteClinique.nom, 'CLINIQUE NASSIERA TOO SARL');
      expect(IdentiteClinique.nomCourt, 'CLINIQUE NASSIERA TOO');
      expect(IdentiteClinique.slogan, 'Votre santé, notre raison de vivre');
      expect(IdentiteClinique.adresse, 'Quartier Tchirimina, Natitingou');
      expect(IdentiteClinique.ville, 'Natitingou');
      expect(IdentiteClinique.localisation, 'Natitingou, République du Bénin');
      expect(IdentiteClinique.activite, '', reason: 'non renseignée (02/12/2026, clone CNT)');
      expect(IdentiteClinique.bp, 'BP : 507 NATITINGOU (Rép. du Bénin)');
      expect(IdentiteClinique.telephones, ['01 95 44 51 51', '01 66 43 28 20']);
      expect(IdentiteClinique.email, 'cliniquenassiera@gmail.com');
      expect(IdentiteClinique.ifu, '3201642748214');
      expect(IdentiteClinique.rccm, 'RB/NAT/2016-B-268');
      expect(IdentiteClinique.formuleArrete, 'Arrêtée la présente facture à la somme de');
      expect(IdentiteClinique.logiciel, 'SIGH-CNT');
      expect(IdentiteClinique.editeDepuis, 'Édité depuis le SIGH-CNT');
      expect(IdentiteClinique.prefixeFichier, 'sigh-cnt');
    });

    // 02/12/2026 (clone CNT) : la Clinique Nassiera Too a une forme juridique et une autorisation d'ouverture ; elle n'a ni n° d'enregistrement à l'Ordre ni dates d'IFU et de RCCM.
    test('forme juridique et autorisation d’ouverture renseignées ; n° d’enregistrement et dates d’IFU et de RCCM VIDES (non renseignés)', () {
      expect(IdentiteClinique.forme, 'Société à Responsabilité Limitée');
      expect(IdentiteClinique.autorisation, 'N° 066/MS/DC/SGM/CJ/DNSP/SRS/SA/058SGG20/N°20 du 02/07/2020');
      expect(IdentiteClinique.formulePolitesse, 'QUE DIEU VOUS GUÉRISSE ! AMINE !'); // 02/12/2026 : formule du ticket réel
      expect(IdentiteClinique.rccmDate, '');
      expect(IdentiteClinique.ifuDate, '');
      expect(IdentiteImprimee.semence.fiche['ifuDate'], '');
      expect(IdentiteClinique.enregistrement, '');
      expect(IdentiteClinique.ligneEnregistrement, '', reason: 'pas de n° d’enregistrement : pas de ligne');
      expect(IdentiteClinique.ligneAutorisation, 'AUTORISATION D’OUVERTURE N° 066/MS/DC/SGM/CJ/DNSP/SRS/SA/058SGG20/N°20 du 02/07/2020');
    });

    test('la mention légale est DÉRIVÉE de la dénomination, de l’IFU et du RCCM', () {
      expect(IdentiteClinique.mentionLegale,
          'CLINIQUE NASSIERA TOO SARL — IFU 3201642748214 — RCCM RB/NAT/2016-B-268.');
    });

    test('aucune trace de l’identité de la clinique sœur', () {
      final tout = [
        for (final k in IdentiteClinique.champs) k == 'telephones' ? IdentiteClinique.telephones.join(' ') : '${IdentiteClinique.defauts[k]}',
        IdentiteClinique.mentionLegale,
        ...IdentiteClinique.lignesEnTete,
      ].join(' ');
      for (final interdit in [...motifsOrigine(), 'CB' 'G']) {
        // 02/12/2026 : « DIEU » n'est plus interdit, la formule du ticket réel de Nassiera Too (« QUE DIEU VOUS GUÉRISSE ! AMINE ! ») le porte.
        expect(tout.contains(interdit), isFalse, reason: interdit);
      }
    });
  });

  group('surcharge : l’identité ENREGISTRÉE l’emporte sur l’identité initiale', () {
    test('une valeur saisie est reprise ; une clé absente garde la valeur initiale', () {
      IdentiteClinique.appliquer({'forme': 'SARL', 'autorisation': 'N° 012/MS/DNSP/2009', 'formulePolitesse': 'MERCI DE VOTRE CONFIANCE'});
      expect(IdentiteClinique.forme, 'SARL');
      expect(IdentiteClinique.autorisation, 'N° 012/MS/DNSP/2009');
      expect(IdentiteClinique.formulePolitesse, 'MERCI DE VOTRE CONFIANCE');
      expect(IdentiteClinique.ifu, '3201642748214', reason: 'non surchargé');
      expect(IdentiteClinique.ligneAutorisation, 'AUTORISATION D’OUVERTURE N° 012/MS/DNSP/2009');
      expect(IdentiteClinique.lignesEnTete, contains('AUTORISATION D’OUVERTURE N° 012/MS/DNSP/2009'));
    });

    test('les téléphones saisis en une ligne deviennent une liste ; les espaces de bord tombent', () {
      IdentiteClinique.appliquer({'telephones': ' 01 95 44 51 51 / 01 66 43 28 20 /', 'nom': '  CLINIQUE TEST  '});
      expect(IdentiteClinique.telephones, ['01 95 44 51 51', '01 66 43 28 20']);
      expect(IdentiteClinique.nom, 'CLINIQUE TEST');
      expect(IdentiteClinique.mentionLegale, startsWith('CLINIQUE TEST — IFU '));
    });

    test('le sigle surchargé préfixe les codes, les pièces et le nom du logiciel', () {
      IdentiteClinique.appliquer({'sigle': 'XYZ'});
      expect(codePatient(12, 2026), 'XYZ/012/26'); // format du 09/12/2026 : rang sur 3 chiffres au moins
      expect(IdentiteClinique.logiciel, 'SIGH-XYZ');
      expect(IdentiteClinique.prefixeFichier, 'sigh-xyz');
    });

    test('réinitialiser (ou appliquer une fiche vide) rend l’identité initiale', () {
      IdentiteClinique.appliquer({'ifu': '1'});
      expect(IdentiteClinique.ifu, '1');
      IdentiteClinique.appliquer(null);
      expect(IdentiteClinique.ifu, '3201642748214');
      IdentiteClinique.appliquer({'ifu': '1'});
      IdentiteClinique.reinitialiser();
      expect(IdentiteClinique.surcharge, isEmpty);
    });
  });

  group('une mention VIDE n’est pas imprimée : ni ligne, ni libellé orphelin', () {
    test('en-tête : pas de ligne « AUTORISATION D’OUVERTURE » sans numéro (le numéro est vidé ici : la clinique en a un par défaut)', () {
      IdentiteClinique.appliquer({'autorisation': ''});
      expect(IdentiteClinique.ligneAutorisation, '');
      expect(IdentiteClinique.lignesEnTete.any((l) => l.contains('AUTORISATION')), isFalse);
      expect(IdentiteClinique.lignesEnTete.any((l) => l.trim().isEmpty), isFalse);
    });

    test('IFU, RCCM, courriel, BP et téléphones vidés : ni « IFU : », ni « RCCM », ni « E-mail : », ni « TÉL. : »', () {
      IdentiteClinique.appliquer({'ifu': '', 'rccm': '', 'email': '', 'bp': '', 'telephones': '', 'enregistrement': '', 'autorisation': ''});
      expect(IdentiteClinique.ligneFiscale, '');
      expect(IdentiteClinique.ligneEmail, '');
      expect(IdentiteClinique.ligneCoordonnees, '');
      expect(IdentiteClinique.lignesEnTete, [IdentiteClinique.slogan]);
      expect(IdentiteClinique.mentionLegale, '${IdentiteClinique.nom}.');
      expect(IdentiteClinique.piedLegal, IdentiteClinique.nom);
    });

    test('une seule des deux mentions fiscales : l’autre n’a pas de libellé', () {
      IdentiteClinique.appliquer({'rccm': ''});
      expect(IdentiteClinique.ligneFiscale, 'IFU : 3201642748214');
      expect(IdentiteClinique.piedLegal, '${IdentiteClinique.nom} — IFU 3201642748214');
    });

    test('un seul ordre du pied : dénomination, IFU, RCCM (classe, version et en-tête trois zones)', () {
      IdentiteClinique.appliquer({'ifu': '3201642748214', 'rccm': 'RB/NAT/2016-B-268'});
      expect(IdentiteClinique.piedLegal, '${IdentiteClinique.nom} — IFU 3201642748214 — RCCM RB/NAT/2016-B-268');
    });

    test('« Fait à » : la ville de l’adresse ; sans ville, « Fait le »', () {
      expect(IdentiteClinique.faitA('6 novembre 2026'), 'Fait à Natitingou, le 6 novembre 2026');
      IdentiteClinique.appliquer({'adresse': ''});
      expect(IdentiteClinique.faitA('6 novembre 2026'), 'Fait le 6 novembre 2026');
    });

    test('rouleau de caisse : sans formule de politesse, ni ligne ni séparateur final ; avec, les deux', () {
      final entree = EntreeTicket(
          operateur: 'Caisse',
          typeVente: 'COMPTANT',
          numero: 'F-1',
          date: DateTime(2026, 11, 6, 10),
          lignes: const [],
          total: 1000,
          partPatient: 1000);
      final sans = lignesTicket(entree).map((l) => l.gauche).toList();
      expect(sans.last, isNot(contains('---')));
      expect(sans.last, 'QUE DIEU VOUS GUÉRISSE ! AMINE !'); // 02/12/2026 : formule du ticket réel
      expect(sans.first, 'CLINIQUE NASSIERA TOO');
      IdentiteClinique.appliquer({'formulePolitesse': 'MERCI DE VOTRE CONFIANCE', 'rccm': ''});
      final avec = lignesTicket(entree).map((l) => l.gauche).toList();
      expect(avec.last, 'MERCI DE VOTRE CONFIANCE');
      expect(avec[avec.length - 2], startsWith('---'));
      expect(avec.any((t) => t.startsWith('RCCM')), isFalse, reason: 'RCCM vidé : pas de libellé orphelin');
    });
  });

  group('codes patient : le sigle EN VIGUEUR, et tous les sigles se relisent', () {
    test('codePatient lit le sigle', () {
      expect(codePatient(530, 2025), 'CNT/530/25');
    });
    test('lireCodePatient : nouveau format, ancien format, autre sigle ; un texte quelconque ne se lit pas', () {
      expect(lireCodePatient('CNT/12/26'), (rang: 12, annee: '26'));
      expect(lireCodePatient('CNT530/25'), (rang: 530, annee: '25'));
      expect(lireCodePatient('CNT/7/26'), (rang: 7, annee: '26'));
      expect(lireCodePatient('PROV-ab12'), isNull);
      expect(lireCodePatient(null), isNull);
    });
    test('le prochain code compte les codes déjà attribués sous un AUTRE sigle (jamais réutilisé)', () {
      final p = [
        {'code': 'CNT/40/26', 'statut': 'actif'},
        {'code': 'CNT/3/26', 'statut': 'actif'},
      ];
      expect(patProchainCode(p, DateTime(2026, 11, 6)), 'CNT/041/26');
    });
  });

  group('autorisation d’ouverture (26/11/2026)', () {
    test('sans saisie, l’écran reprend le n° d’enregistrement ; l’en-tête ne répète pas le même numéro', () {
      IdentiteClinique.appliquer({'autorisation': '', 'enregistrement': '0000/TEST/2026'});
      expect(IdentiteClinique.autorisation, '');
      expect(IdentiteClinique.autorisationOuverture, IdentiteClinique.enregistrement);
      expect(IdentiteClinique.ligneAutorisation, '');
      IdentiteClinique.appliquer({'autorisation': '0000/TEST/2026', 'enregistrement': '0000/TEST/2026'});
      expect(IdentiteClinique.ligneAutorisation, '', reason: 'même numéro : une seule ligne imprimée');
      IdentiteClinique.appliquer({'autorisation': 'N° 012/MS'});
      expect(IdentiteClinique.autorisationOuverture, 'N° 012/MS');
      expect(IdentiteClinique.ligneAutorisation, contains('N° 012/MS'));
    });
  });
}
