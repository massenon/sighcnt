// Les fiches d'aide de l'assistant (parité SIGH-CBG, 29/11/2026) : rédaction, validation par geste réservé, auteur différent du validateur, archivage (jamais de suppression),
// statut calculé des fiches attendues, règle d'écriture entre postes. L'assistant ne cite qu'une fiche VALIDÉE avec son validateur nommé et sa date. Le logiciel ne livre aucune fiche :
// le contenu est celui de la clinique.
import 'dart:convert';
import 'dart:io';

import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

Map<String, Object?> _json(String chemin) => (jsonDecode(File(chemin).readAsStringSync()) as Map).cast<String, Object?>();

final auj = DateTime(2026, 11, 29, 9, 0);

void main() {
  final rbac = _json('../rbac/data/rbac.json');
  final manifeste = Manifeste.depuisJson(_json('../referentiels/data/manifeste.json'));
  // les rôles de la MATRICE (jamais une liste écrite ici)
  final roles = [for (final r in rbac['roles'] as List) '${(r as Map)['id']}'];
  final ecrans = [for (final e in manifeste.tousLesEcrans) e.id];
  final validateur = fichesAideRolesDefaut.first;
  final sansGeste = roles.firstWhere((r) => !fichesAideRolesDefaut.contains(r));

  Map<String, Object?> saisie({String type = ficheAideTypeAide, List<String> roles = const []}) => {
        'type': type,
        'titre': 'Enregistrer un courrier entrant',
        'motsCles': ['courrier entrant', 'courrier arrivée', 'courrier entrant'],
        'roles': roles,
        'ecrans': [ecrans.first],
        if (type == ficheAideTypeAide) 'etapes': ['Ouvrir l’écran', 'Choisir « arrivée »'] else 'definition': 'Une pièce qui annule tout ou partie d’une facture.',
      };

  Map<String, Object?> creer(Map<String, Object?> s, {String id = 'FA-1', String auteur = 'U-AUTEUR'}) =>
      creerFicheAide(saisie: s, id: id, auteurId: auteur, auteurNom: 'Auteur Fictif', maintenant: auj, rolesConnus: roles, ecransConnus: ecrans).fiche!;

  VerdictFicheAide valider(Map<String, Object?>? f, {String? role, String id = 'U-VALIDEUR', String nom = 'Valideur Fictif', bool fileul = false, LecteurDroitFicheAide? g}) => validerFicheAide(
      fiche: f, role: role ?? validateur, validateurId: id, validateurNom: nom, maintenant: auj, gestes: g ?? fichesAidePeut, rolesConnus: roles, estFileul: fileul);

  test('le logiciel ne livre AUCUNE fiche ni question attendue : le contenu est celui de la clinique', () {
    expect(fichesAideAttendues, isEmpty);
    expect(fichesAideDomainesPro, isEmpty, reason: 'aucun geste de professionnel déclaré : la liste se remplit avec le chantier du bloc');
  });

  group('rédaction : une fiche naît proposée, avec son auteur ; le contenu est contrôlé', () {
    test('création : proposée, auteur nommé, jamais validée, mots-clés sans doublon', () {
      final f = creer(saisie());
      expect(f['statut'], ficheAideProposee);
      expect(f['auteurId'], 'U-AUTEUR');
      expect(f['motsCles'], ['courrier entrant', 'courrier arrivée']);
      expect(f.containsKey('validePar'), isFalse);
    });
    test('refus nommés : titre, mots-clés, étapes, définition, rôle hors matrice, écran inconnu, auteur anonyme', () {
      String? code(Map<String, Object?> s) => creerFicheAide(saisie: s, auteurId: 'U', auteurNom: 'N', maintenant: auj, rolesConnus: roles, ecransConnus: ecrans).refus?.code;
      expect(code({...saisie(), 'titre': ' '}), 'TITRE_ABSENT');
      expect(code({...saisie(), 'motsCles': []}), 'MOTS_CLES_ABSENTS');
      expect(code({...saisie(), 'etapes': []}), 'ETAPES_ABSENTES');
      expect(code({...saisie(type: ficheAideTypeDefinition), 'definition': ''}), 'DEFINITION_ABSENTE');
      expect(code({...saisie(), 'type': 'autre'}), 'TYPE_INVALIDE');
      expect(code({...saisie(), 'roles': ['role_invente']}), 'ROLE_INCONNU');
      expect(code({...saisie(), 'ecrans': ['ecran-invente']}), 'ECRAN_INCONNU');
      expect(creerFicheAide(saisie: saisie(), auteurId: '', auteurNom: '', maintenant: auj, rolesConnus: roles).refus?.code, 'AUTEUR_ABSENT');
    });
    test('un rôle de la matrice passe, une fiche non validée se modifie, une validée ne se réécrit pas (on la révise), une archivée non plus', () {
      expect(creer(saisie(roles: [roles.first]))['roles'], [roles.first]);
      final f = creer(saisie());
      expect(modifierFicheAide(actuelle: f, saisie: {'titre': 'Nouveau titre'}, maintenant: auj, rolesConnus: roles).fiche!['titre'], 'Nouveau titre');
      final v = {...f, ...valider(f).fiche!};
      expect(modifierFicheAide(actuelle: v, saisie: {'titre': 'x'}, maintenant: auj, rolesConnus: roles).refus!.code, 'FICHE_VALIDEE');
      expect(modifierFicheAide(actuelle: {...f, 'statut': ficheAideArchivee}, saisie: {'titre': 'x'}, maintenant: auj, rolesConnus: roles).refus!.code, 'FICHE_ARCHIVEE');
    });
    test('réviser une fiche validée crée une fiche nouvelle, proposée, qui la remplace ; une non validée ne se révise pas', () {
      final f = creer(saisie());
      final v = {...f, ...valider(f).fiche!};
      final r = reviserFicheAide(source: v, id: 'FA-2', auteurId: 'U-AUTEUR', auteurNom: 'Auteur Fictif', maintenant: auj, rolesConnus: roles).fiche!;
      expect(r['statut'], ficheAideProposee);
      expect(r['remplace'], 'FA-1');
      expect(r.containsKey('validePar'), isFalse);
      expect(reviserFicheAide(source: f, auteurId: 'U', auteurNom: 'N', maintenant: auj, rolesConnus: roles).refus!.code, 'REVISION_SANS_OBJET');
      // validée à son tour, elle ARCHIVE celle qu'elle remplace
      expect(valider({...r, 'id': 'FA-2'}).archiver, 'FA-1');
    });
  });

  group('validation : geste réservé, validateur nommé, jamais l’auteur', () {
    test('le validateur détient le geste : la fiche porte son validateur, son compte et la date du jour', () {
      final p = valider(creer(saisie())).fiche!;
      expect(p['statut'], ficheAideValidee);
      expect(p['validePar'], 'Valideur Fictif');
      expect(p['validateurId'], 'U-VALIDEUR');
      expect(p['valideLe'], '2026-11-29');
    });
    test('sans le geste réservé : refus nommé ; la clinique accorde ou retire le geste par la fiche de rôle (lecteur injecté)', () {
      expect(valider(creer(saisie()), role: sansGeste).refus!.code, 'GESTE_RESERVE');
      expect(valider(creer(saisie()), role: sansGeste, g: (r, g) => r == sansGeste).accepte, isTrue, reason: 'accordé par la fiche de rôle');
      expect(valider(creer(saisie()), g: (r, g) => false).refus!.code, 'GESTE_RESERVE', reason: 'retiré par la fiche de rôle');
    });
    test('l’auteur ne valide pas sa propre fiche ; un validateur anonyme est refusé ; une fiche sans auteur connu ne se valide pas', () {
      expect(valider(creer(saisie()), id: 'U-AUTEUR').refus!.code, 'AUTEUR_NE_VALIDE_PAS');
      expect(valider(creer(saisie()), id: '', nom: '').refus!.code, 'VALIDATEUR_ABSENT');
      expect(valider({...creer(saisie())}..remove('auteurId')).refus!.code, 'AUTEUR_INCONNU');
    });
    test('déjà validée, archivée, inconnue ; un poste rattaché n’écrit pas la validation ; la validation en masse répète le geste unitaire', () {
      final f = creer(saisie());
      expect(valider({...f, 'statut': ficheAideValidee}).refus!.code, 'DEJA_VALIDEE');
      expect(valider({...f, 'statut': ficheAideArchivee}).refus!.code, 'FICHE_ARCHIVEE');
      expect(valider(null).refus!.code, 'FICHE_INCONNUE');
      expect(valider(f, fileul: true).refus!.code, 'REGLE_SUR_LA_MERE');
      expect(ficheAideValidableEnMasse(f, role: validateur), isTrue);
      expect(ficheAideValidableEnMasse(f, role: sansGeste), isFalse);
      expect(validerFicheAideEnMasse(fiche: f, role: validateur, validateurId: 'U-V', validateurNom: 'V', maintenant: auj, rolesConnus: roles).fiche!['statut'], ficheAideValidee);
    });
  });

  group('archivage et règle d’écriture entre postes', () {
    test('archiver : motif et auteur obligatoires, le statut passe à archive, l’ancien est gardé', () {
      final f = creer(saisie());
      expect(archiverFicheAide(fiche: f, motif: ' ', auteurNom: 'N', maintenant: auj).refus!.code, 'MOTIF_ABSENT');
      final a = archiverFicheAide(fiche: f, motif: 'Remplacée', auteurNom: 'N', maintenant: auj).fiche!;
      expect(a['statut'], ficheAideArchivee);
      expect(a['statutAvantArchivage'], ficheAideProposee);
      expect(archiverFicheAide(fiche: {...f, 'statut': ficheAideArchivee}, motif: 'x', auteurNom: 'N', maintenant: auj).refus!.code, 'DEJA_ARCHIVEE');
    });
    test('un poste ne crée pas une fiche déjà validée, ne pose aucun champ de validation ; une validée ne se réécrit pas ; l’archivage passe', () {
      expect(refusEcritureFicheAide('creer', {'statut': ficheAideValidee})!.code, 'validation_reservee_mere');
      expect(refusEcritureFicheAide('modifier', {'validePar': 'X'}, actuelle: {'statut': ficheAideProposee})!.code, 'validation_reservee_mere');
      expect(refusEcritureFicheAide('creer', {'statut': ficheAideProposee, 'titre': 't'}), isNull);
      final v = {'statut': ficheAideValidee, 'titre': 'a'};
      expect(refusEcritureFicheAide('modifier', {'titre': 'b'}, actuelle: v)!.code, 'fiche_validee');
      expect(refusEcritureFicheAide('modifier', {'statut': ficheAideArchivee, 'motifArchivage': 'm'}, actuelle: v), isNull);
    });
    test('la garde du moteur : le CONTENU d’une fiche validée ne se réécrit pas ; la validation et l’archivage passent', () {
      final v = {'id': 'FA-1', 'statut': ficheAideValidee, 'titre': 'a', 'motsCles': ['x']};
      expect(gardeFicheAide('modifier', {...v, 'titre': 'b'}, v), contains('titre'));
      expect(gardeFicheAide('modifier', {...v, 'statut': ficheAideArchivee}, v), isNull);
      expect(gardeFicheAide('inserer', {...v, 'titre': 'b'}, null), isNull);
    });
  });

  group('l’assistant ne cite QUE ce qui est validé avec son validateur nommé et sa date', () {
    test('citable : validée + validateur + date ; « validée » SANS validateur ou SANS date, proposée, archivée : jamais', () {
      final ok = {'statut': ficheAideValidee, 'validePar': 'Direction', 'valideLe': '2026-11-29'};
      expect(ficheAideCitable(ok), isTrue);
      expect(ficheAideCitable({...ok, 'validePar': ''}), isFalse);
      expect(ficheAideCitable({...ok}..remove('valideLe')), isFalse);
      expect(ficheAideCitable({...ok, 'statut': ficheAideProposee}), isFalse);
      expect(ficheAideCitable({...ok, 'statut': ficheAideArchivee}), isFalse);
    });
    test('une fiche qui engage un professionnel n’est citée qu’avec son nom et sa date', () {
      final base = {'statut': ficheAideValidee, 'validePar': 'D', 'valideLe': '2026-11-29', 'domainePro': 'bloc'};
      expect(ficheAideCitable(base), isFalse);
      expect(ficheAideCitable({...base, 'professionnel': 'Dr X', 'professionnelLe': '2026-11-29'}), isTrue);
    });
    test('le statut d’une question attendue se calcule : à écrire, écrite en attente, validée citable', () {
      const a = FicheAideAttendue(1, 'Un rôle', 'Une question ?', ficheAideTypeAide);
      expect(statutFicheAttendue(a, const []), attendueAEcrire);
      expect(statutFicheAttendue(a, [{'questionAttendue': 1, 'statut': ficheAideProposee}]), attendueProposee);
      expect(statutFicheAttendue(a, [{'questionAttendue': 1, 'statut': ficheAideValidee, 'validePar': 'D', 'valideLe': '2026-11-29'}]), attendueValidee);
      expect(statutFicheAttendue(a, [{'questionAttendue': 1, 'statut': ficheAideArchivee}]), attendueAEcrire);
    });
  });
}
