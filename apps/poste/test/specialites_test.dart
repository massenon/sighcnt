import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/kit/kit.dart';
import 'package:sigh_poste/modules/m2/sp_natures_travail.dart' show assurerPrestationsMedecineTravail;
import 'package:sigh_poste/modules/m2/sp_travail.dart' show entreprisesClientes, naturesAjoutees;

import 'aide_polices.dart';
import 'aide_qualite.dart' show ouvrir, toucher, saisir, cas, kpi, donnees, aujourdhui;

/// LES SPÉCIALITÉS (portage de SIGH-CBG, 29/11/2026), au geste : une seule mécanique pilotée par des données. On crée une consultation depuis le formulaire ENGENDRÉ du modèle, on la
/// retrouve au dossier du patient, on ajoute une quinzième spécialité par une fiche (sans code) et on la voit au ruban ; un rôle sans le module n'ouvre rien ; les statistiques se recomptent.
/// Les règles pures sont rejouées dans `packages/domaine/test/spec_*_test.dart`. Les patients, entreprises et prix viennent du jeu livré de CNT ; les prix de la médecine du travail sont
/// posés par le test (le logiciel n'en propose aucun).
List<Map<String, Object?>> livre(String nom) =>
    [for (final x in (jsonDecode(File('test/fixtures/jeu_demo/$nom.json').readAsStringSync()) as List)) (x as Map).cast<String, Object?>()];

/// Le patient de référence des tests : le premier du jeu livré de CNT.
final patientDeTest = livre('patients').first;
final codePatient = '${patientDeTest['code']}';
final etiquettePatient = '${patientDeTest['code']}, ${patientDeTest['nom']} ${patientDeTest['prenom']}';
final entrepriseDeTest = livre('souscripteurs').firstWhere((s) => s['categorie'] == 'entreprise');
final nomEntreprise = '${entrepriseDeTest['nom']}';

/// Le prix non assuré de la prestation [code] au jeu livré : la facture d'une consultation spécialisée le porte.
num prixLivre(String code) => livre('versionsTarif').firstWhere((v) => v['code'] == code && v['statut'] == 'valide')['prixNonAssure'] as num;

Magasin magasin({bool consultations = true, bool prixTravail = true}) {
  final m = Magasin({
    'audit': const <Fiche>[],
    'specialites': specFichesDeBase(),
    'patients': [for (final p in livre('patients').take(3)) {...p}],
    'personnel': livre('personnel'),
    'actes': livre('actes'),
    'catalogueTarifs': livre('catalogueTarifs'),
    'tarifs': livre('tarifs'),
    'versionsTarif': livre('versionsTarif'),
    'souscripteurs': livre('souscripteurs'),
    'typesPiece': livre('typesPiece'),
    'conventionsVisites': const <Fiche>[],
    'consultations': consultations ? livre('consultations') : const <Fiche>[],
    'pieces': const <Fiche>[],
    'factures': const <Fiche>[],
    'ecritures': const <Fiche>[],
    'taches': const <Fiche>[],
    'fileAttente': const <Fiche>[],
  }, 'POSTE', {...(jsonDecode(File('test/fixtures/jeu_demo/referentiels.json').readAsStringSync()) as Map).cast<String, Object?>()});
  // Les prestations de la médecine du travail s'ouvrent SANS PRIX au démarrage de la mère (jamais d'arrêté de prix dans le code) ; le test pose ici des montants de démonstration.
  assurerPrestationsMedecineTravail(m);
  if (prixTravail) {
    for (final (code, na, pa) in const [('MT01', 10000, 6000), ('MT02', 8000, 4800), ('MT03', 8000, 4800), ('MT04', 5000, 5000)]) {
      m.collection('versionsTarif').ajouterSansJournal({
        'id': '$code@test@1', 'code': code, 'version': 1, 'prixNonAssure': na, 'prixAssure': pa, 'etatAssure': 'montant', 'origine': 'saisie', 'statut': 'valide', //
        'dateEffet': '2026-01-01', 'motif': 'Prix posé par le test',
      });
    }
  }
  return m;
}

/// Choisit une entrée d'une liste du formulaire : l'étiquette peut déjà figurer derrière la modale (tableau), on compte donc les occurrences avant d'ouvrir le panneau, puis on cherche si
/// l'option n'est pas apparue (une longue liste ne construit que les lignes visibles).
Future<void> choisir(WidgetTester t, String champ, String cible) async {
  final portee = find.descendant(of: find.byKey(const Key('kit:modale-panneau')), matching: find.byKey(Key('kit:champ:$champ')));
  final zone = portee.evaluate().isNotEmpty ? portee : find.byKey(Key('kit:champ:$champ'));
  final avant = find.text(cible).evaluate().length;
  await toucher(t, find.descendant(of: zone, matching: find.byType(InkWell)).first);
  if (find.text(cible).evaluate().length == avant) {
    await t.enterText(find.byType(TextField).last, cible);
    await t.pump(const Duration(milliseconds: 200));
  }
  await toucher(t, find.text(cible).last);
  await t.pump(const Duration(milliseconds: 400));
}

Future<void> saisirDernier(WidgetTester t, String champ, String valeur) async {
  await t.enterText(find.descendant(of: find.byKey(Key('kit:champ:$champ')).last, matching: find.byType(TextField)), valeur);
  await t.pump();
}

bool aBouton(String libelle) => find.byWidgetPredicate((w) => w is BoutonSigh && w.libelle == libelle).evaluate().isNotEmpty;

int compte(Magasin m, String code, {String statut = 'terminee'}) =>
    m.collection('consultations').actives.where((x) => specDeLaConsultation(x) == code && x['statut'] == statut).length;

void main() {
  setUpAll(chargerPolices);
  tearDown(ToastsSigh.viderPourTests);

  group('le jeu livré', () {
    test('les quatorze fiches de base sont semées, avec leur source (proposition à valider par la Direction de CNT), sans donnée de CBG', () {
      final f = livre('specialites');
      expect(f.length, 14);
      expect(f.map((x) => x['libelle']).toList(), specFichesDeBase().map((x) => x['libelle']).toList());
      for (final x in f) {
        expect(x['source'], contains('à valider par la Direction de CNT'));
        expect(specRefusModele(x['modele']), isNull, reason: '${x['code']}');
      }
      final texte = File('test/fixtures/jeu_demo/specialites.json').readAsStringSync();
      for (final interdit in ['Baguidi', 'Parakou', 'CBG', 'AS DU C']) {
        expect(texte.contains(interdit), isFalse, reason: interdit);
      }
      expect(livre('conventionsVisites'), isEmpty, reason: 'aucune convention livrée : elles se saisissent');
    });

    test('les prestations de la médecine du travail s\'ouvrent SANS version de prix ; la fiche d\'aptitude a son type ; rejouable', () {
      final m = magasin(prixTravail: false);
      final h = TarifsPoste_lire(m);
      for (final code in ['MT01', 'MT02', 'MT03', 'MT04']) {
        expect(h.parCode[code], isNotNull, reason: code);
        expect(m.collection('versionsTarif').toutes.where((v) => v['code'] == code), isEmpty, reason: 'aucun prix écrit par le logiciel');
      }
      expect(h.parCode['MT01']!['codeGrille'], 'MT-EMB');
      expect(mdtTypePieceFicheAptitude(m.collection('typesPiece').actives), isNotNull);
      expect(assurerPrestationsMedecineTravail(m), isEmpty, reason: 'rejouer n\'ouvre plus rien');
    });
  });

  group('le ruban et les droits', () {
    cas('les quatorze spécialités sont au ruban du médecin, dans la rangée « Spécialités » du ruban Hospitalisation', (t) async {
      await ouvrir(t, magasin(), 'm2-specialites', role: 'medecin');
      expect(find.byKey(const Key('panneau-ruban')), findsOneWidget);
      for (final f in specFichesDeBase()) {
        expect(find.byKey(Key('pastille-spec-${f['code']}')), findsOneWidget, reason: '${f['libelle']}');
      }
      expect(find.text('SPÉCIALITÉS'), findsWidgets);
    });

    test('les droits d\'une spécialité sont ceux de l\'écran modèle, pour CHAQUE rôle : aucun écran ouvert à un rôle qui n\'a pas le module', () {
      final nav = donnees.aChaud(magasin());
      expect(nav.manifeste.ecran('spec-cardiologie'), isNotNull);
      for (final r in nav.matrice.rolesBruts) {
        final role = '${r['id']}';
        for (final v in SpecVue.values) {
          final modele = nav.matrice.droit(role, specModelesDroits[v]!);
          expect(nav.matrice.droit(role, specIdEcran('cardiologie', v)), modele, reason: '$role / ${v.name}');
        }
      }
      for (final role in ['caissier', 'comptable', 'stock', 'laborantin', 'rh', 'pharmacien']) {
        expect(nav.matrice.ecransVisibles(role).where((e) => e.startsWith(specPrefixe)), isEmpty, reason: role);
      }
      // L'accueil entre à l'agenda, jamais à la consultation (RG-13) ; le médecin à tout.
      expect(nav.matrice.peutVoir('reception', 'spec-cardiologie-agenda'), isTrue);
      expect(nav.matrice.peutVoir('reception', 'spec-cardiologie-consultation'), isFalse);
      for (final v in SpecVue.values) {
        expect(nav.matrice.peutVoir('medecin', specIdEcran('cardiologie', v)), isTrue);
      }
      expect(nav.matrice.peutEditer('direction', 'spec-cardiologie-consultation'), isFalse);
    });

    test('les quatre écrans propres (répertoire, visites, entreprises, conventions) : droits dérivés de leur modèle, le répertoire en lecture seule pour l\'infirmier', () {
      final nav = donnees.aChaud(magasin());
      final m = nav.matrice;
      for (final id in ['m2-specialites', 'm2-mdt-visites', 'm2-mdt-entreprises', 'm2-mdt-conventions']) {
        expect(nav.manifeste.ecran(id), isNotNull, reason: id);
        expect(nav.manifeste.ecran(id)!.domaine, 'Hospitalisation', reason: id);
        for (final role in ['caissier', 'comptable', 'stock', 'laborantin', 'rh', 'pharmacien']) {
          expect(m.peutVoir(role, id), isFalse, reason: '$role / $id');
        }
        expect(m.peutEditer('medecin', id), isTrue, reason: id);
        expect(m.peutEditer('direction', id), isFalse, reason: id);
      }
      expect(m.peutVoir('infirmier', 'm2-specialites'), isTrue);
      expect(m.peutEditer('infirmier', 'm2-specialites'), isFalse, reason: 'l\'infirmier consulte le répertoire sans le modifier');
      expect(m.peutVoir('reception', 'm2-mdt-visites'), isFalse, reason: 'clinique : l\'accueil n\'y entre pas');
      expect(m.peutEditer('reception', 'm2-mdt-entreprises'), isTrue, reason: 'l\'accueil tient les entreprises et les conventions');
      expect(m.peutEditer('reception', 'm2-mdt-conventions'), isTrue);
    });

    cas('un rôle sans le module n\'ouvre pas la consultation : le formulaire ne se dessine pas', (t) async {
      await ouvrir(t, magasin(), 'spec-cardiologie-consultation', role: 'caissier');
      expect(aBouton('Nouvelle consultation'), isFalse);
      expect(find.byType(TableauSigh), findsNothing);
    });

    cas('l\'accueil ne voit pas la consultation ; la direction la lit sans pouvoir y écrire', (t) async {
      final m = magasin();
      await ouvrir(t, m, 'spec-cardiologie-consultation', role: 'reception');
      expect(find.byType(TableauSigh), findsNothing);
      await ouvrir(t, m, 'spec-cardiologie-consultation', role: 'direction');
      expect(find.byType(TableauSigh), findsOneWidget);
      expect(aBouton('Nouvelle consultation'), isFalse, reason: 'une commande interdite est absente, jamais grisée');
    });
  });

  group('la consultation spécialisée : le formulaire naît du modèle', () {
    Future<ControleurFormulaire> ouvrirNouvelle(WidgetTester t, Magasin m) async {
      await ouvrir(t, m, 'spec-cardiologie-consultation', role: 'medecin');
      await toucher(t, find.text('Nouvelle consultation').first);
      return t.widget<FormulaireSigh>(find.byType(FormulaireSigh).last).controleur;
    }

    cas('prestation réalisée par un prestataire externe de la liste : le prestataire signe, la rémunération suit son tarif par acte, son compteur d\'actes avance', (t) async {
      final m = magasin(consultations: false);
      final col = m.collection('prestataires');
      final p = col.inserer({'statut': 'actif', 'reference': 'PE-9001', 'nom': 'Cardiologue Test', 'specialite': 'Cardiologie', 'tarifActe': 12000, 'tarifAFournir': false, 'actesRealises': 4, 'factureNormalisee': true}, prefixe: 'PRE').fiche;
      final ctl = await ouvrirNouvelle(t, m);
      expect(ctl.champs.firstWhere((c) => c.nom == 'realisePar').options.map((o) => o.libelle), ['Une personne de la clinique', 'Un prestataire externe']);
      expect(find.byKey(const Key('kit:champ:prestataireId')), findsNothing, reason: 'par défaut : une personne de la clinique');
      expect(find.byKey(const Key('kit:champ:medecin')), findsOneWidget);
      ctl.poser('realisePar', 'externe');
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('kit:champ:medecin')), findsNothing, reason: 'le praticien de la clinique ne se choisit plus');
      expect(ctl.champs.firstWhere((c) => c.nom == 'prestataireId').options.last.libelle, 'Autre prestataire…');
      expect(find.byKey(const Key('kit:champ:remunerationPrestataire')), findsOneWidget);
      expect(find.byKey(const Key('kit:champ:referencePrestataire')), findsOneWidget);
      ctl.poser('patientCode', codePatient);
      ctl.poser('prestataireId', '${p['id']}');
      ctl.poser('referencePrestataire', 'FAC-EXT-17');
      ctl.poser('diagnostic', 'Hypertension artérielle');
      await toucher(t, find.text('Enregistrer la consultation').last);
      final c = m.collection('consultations').toutes.single;
      expect([c['realisePar'], c['prestataireId'], c['prestataireNom'], c['medecin']], ['externe', p['id'], 'Cardiologue Test', 'Cardiologue Test']);
      expect([c['remunerationPrestataire'], c['remunerationAValider'], c['referencePrestataire']], [12000, false, 'FAC-EXT-17']);
      expect(col.parId(p['id'])!['actesRealises'], 5, reason: 'montant dû = tarif par acte x actes réalisés (M10)');
      expect(m.collection('factures').toutes, hasLength(1), reason: 'le patient est facturé comme toujours');
    });

    cas('« Autre prestataire… » : la fiche est créée (tarif par acte à fournir, jamais zéro), la rémunération est « à valider », un nom déjà connu ne crée aucun doublon', (t) async {
      final m = magasin(consultations: false);
      final col = m.collection('prestataires');
      final avant = col.toutes.length;
      var ctl = await ouvrirNouvelle(t, m);
      ctl.poser('realisePar', 'externe');
      ctl.poser('prestataireId', '__autre__');
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('kit:champ:prestataireAutre')), findsOneWidget);
      ctl.poser('realisePar', 'clinique');
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('kit:champ:prestataireAutre')), findsNothing, reason: 'masqué avec son parent : la valeur oubliée ne le fait pas reparaître');
      ctl.poser('realisePar', 'externe');
      ctl.poser('patientCode', codePatient);
      ctl.poser('prestataireAutre', 'Dr Nouveau Intervenant');
      ctl.poser('diagnostic', 'RAS');
      await toucher(t, find.text('Enregistrer la consultation').last);
      expect(col.toutes.length, avant + 1);
      final f = col.toutes.firstWhere((x) => x['nom'] == 'Dr Nouveau Intervenant');
      expect([f['tarifAFournir'], f['tarifActe'], f['actesRealises'], f['statut']], [true, 0, 1, 'actif']);
      expect('${f['reference']}', startsWith('PE-'));
      final c = m.collection('consultations').toutes.single;
      expect([c['prestataireId'], c['remunerationPrestataire'], c['remunerationAValider']], [f['id'], null, true]);
      ctl = await ouvrirNouvelle(t, m);
      ctl.poser('realisePar', 'externe');
      ctl.poser('prestataireId', '__autre__');
      ctl.poser('patientCode', codePatient);
      ctl.poser('prestataireAutre', ' dr nouveau intervenant ');
      ctl.poser('diagnostic', 'RAS');
      await toucher(t, find.text('Enregistrer la consultation').last);
      expect(col.toutes.length, avant + 1);
      expect(col.parId(f['id'])!['actesRealises'], 2);
    });

    cas('prestataire externe sans choix, sans nom, ou rémunération illisible : refus, rien d\'écrit', (t) async {
      final m = magasin(consultations: false);
      final avant = m.collection('prestataires').toutes.length;
      final ctl = await ouvrirNouvelle(t, m);
      ctl.poser('realisePar', 'externe');
      ctl.poser('patientCode', codePatient);
      ctl.poser('diagnostic', 'RAS');
      await toucher(t, find.text('Enregistrer la consultation').last);
      expect(find.text('Le formulaire comporte des erreurs.'), findsOneWidget, reason: 'le prestataire est obligatoire');
      ctl.poser('prestataireId', '__autre__');
      ctl.poser('prestataireAutre', 'Dr Pressé');
      ctl.poser('remunerationPrestataire', '-5');
      await toucher(t, find.text('Enregistrer la consultation').last);
      expect(find.textContaining('REMUNERATION_INVALIDE'), findsWidgets);
      expect(m.collection('consultations').toutes, isEmpty);
      expect(m.collection('prestataires').toutes.length, avant, reason: 'rien n\'est créé tant que tout n\'est pas net');
    });

    cas('on crée une consultation de cardiologie, elle passe par la caisse et se retrouve au dossier du patient', (t) async {
      final m = magasin(consultations: false);
      await ouvrir(t, m, 'spec-cardiologie-consultation', role: 'medecin');
      await toucher(t, find.text('Nouvelle consultation').first);
      expect(find.text('Fréquence cardiaque (bpm)'), findsOneWidget);
      expect(find.text('Appareil cardio-vasculaire, Auscultation'), findsOneWidget);
      expect(find.textContaining('Diagnostic retenu'), findsWidgets);
      await choisir(t, 'patientCode', etiquettePatient);
      await saisir(t, 'q_fc', '88');
      await saisir(t, 'q_tension', '15/9');
      await saisir(t, 'ex.cardio_vasculaire.auscultation', 'B1 B2 réguliers, pas de souffle');
      await saisir(t, 'diagnostic', 'Hypertension artérielle');
      await toucher(t, find.text('Enregistrer la consultation').last);

      final c = m.collection('consultations').toutes.single;
      expect(c['specialite'], 'cardiologie');
      expect(c['patientCode'], codePatient);
      expect(c['statut'], 'terminee');
      expect(c['diagnostic'], 'Hypertension artérielle');
      expect(c['reponses'], {'fc': 88, 'tension': '15/9'});
      expect((c['examensPhysiques'] as Map)['cardio_vasculaire'], {'auscultation': 'B1 B2 réguliers, pas de souffle'});
      expect(c['reference'], 'C00001');
      // La caisse : l'acte de consultation spécialiste, au tarif de la grille, facture non réglée ; le comptable informé en brouillon (RG-10).
      final f = m.collection('factures').toutes.single;
      expect(f['type'], specTypeConsultation);
      expect(((f['lignes'] as List).single as Map)['acteCode'], 'CH01');
      expect(f['montantTTC'], prixLivre('CH01'));
      expect(f['montantPaye'], 0);
      expect(c['factureNumero'], f['numero']);
      expect(c['tarif'], prixLivre('CH01'));
      expect(m.collection('audit').toutes, isNotEmpty, reason: 'Le geste est journalisé');
      expect(find.text('Consultation enregistrée au dossier de ${patientDeTest['nom']} ${patientDeTest['prenom']}.'), findsOneWidget);
    });

    cas('un diagnostic absent ou un nombre hors des bornes du modèle : rien n\'est écrit, le refus est nommé', (t) async {
      final m = magasin(consultations: false);
      await ouvrir(t, m, 'spec-cardiologie-consultation', role: 'medecin');
      await toucher(t, find.text('Nouvelle consultation').first);
      await choisir(t, 'patientCode', etiquettePatient);
      await toucher(t, find.text('Enregistrer la consultation').last);
      expect(find.text('Le formulaire comporte des erreurs.'), findsOneWidget, reason: 'le diagnostic est obligatoire');
      await saisir(t, 'diagnostic', 'RAS');
      await saisir(t, 'q_fc', '900');
      await toucher(t, find.text('Enregistrer la consultation').last);
      expect(find.textContaining('dépasse le maximum'), findsOneWidget);
      expect(m.collection('consultations').toutes, isEmpty);
      expect(m.collection('factures').toutes, isEmpty);
    });

    cas('une spécialité sans acte de consultation tarifé : la consultation s\'enregistre, rien n\'est facturé et l\'écran le dit', (t) async {
      final m = magasin(consultations: false);
      await ouvrir(t, m, 'spec-sante-publique-consultation', role: 'medecin');
      await toucher(t, find.text('Nouvelle consultation').first);
      await choisir(t, 'patientCode', etiquettePatient);
      await saisir(t, 'diagnostic', 'Vaccination à jour');
      await toucher(t, find.text('Enregistrer la consultation').last);
      expect(m.collection('consultations').toutes.single['tarif'], 0);
      expect(m.collection('factures').toutes, isEmpty);
      expect(find.textContaining('Aucun acte tarifé n’est rattaché'), findsOneWidget);
    });
  });

  group('une quinzième spécialité : une fiche, aucun code', () {
    cas('Dermatologie créée par sa fiche paraît au ruban, avec son hub et le formulaire de son modèle', (t) async {
      final m = magasin(consultations: false);
      expect(m.collection('specialites').actives.length, 14);
      await ouvrir(t, m, 'm2-specialites', role: 'admin');
      await toucher(t, find.text('Nouvelle spécialité').first);
      await saisirDernier(t, 'libelle', 'Dermatologie');
      await saisirDernier(t, 'code', 'dermatologie');
      await toucher(t, find.text('Ajouter une question').last);
      await saisirDernier(t, 'libelle', 'Type de lésion');
      await toucher(t, find.text('Ajouter').last);
      await toucher(t, find.text('Créer la spécialité').last);

      final f = m.collection('specialites').actives;
      expect(f.length, 15);
      final neuve = f.firstWhere((x) => x['code'] == 'dermatologie');
      expect(neuve['libelle'], 'Dermatologie');
      expect(neuve['statut'], 'actif');
      expect(specQuestionsPlates(neuve['modele']).single['libelle'], 'Type de lésion');
      expect(m.collection('audit').toutes, isNotEmpty);

      final nav = donnees.aChaud(m);
      for (final role in ['medecin', 'admin']) {
        final ruban = nav.manifeste.ruban(nav.matrice, role, estMere: false);
        expect([for (final d in ruban) for (final r in d.rangees) for (final e in r.ecrans) e.id], contains('spec-dermatologie'), reason: role);
      }
      expect(nav.manifeste.ruban(nav.matrice, 'caissier', estMere: false).expand((d) => d.rangees).expand((r) => r.ecrans).map((e) => e.id), isNot(contains('spec-dermatologie')));
      await ouvrir(t, m, 'm2-specialites', role: 'medecin');
      expect(find.byKey(const Key('pastille-spec-dermatologie')), findsOneWidget);

      await ouvrir(t, m, 'spec-dermatologie', role: 'medecin');
      expect(find.byKey(const Key('spec-carte:spec-dermatologie-consultation')), findsOneWidget);
      await ouvrir(t, m, 'spec-dermatologie-consultation', role: 'medecin');
      await toucher(t, find.text('Nouvelle consultation').first);
      expect(find.text('Type de lésion'), findsOneWidget);
    });

    cas('un code déjà pris, ou qui finit par un suffixe réservé, est refusé : aucune fiche n\'est créée', (t) async {
      final m = magasin(consultations: false);
      await ouvrir(t, m, 'm2-specialites', role: 'admin');
      await toucher(t, find.text('Nouvelle spécialité').first);
      await saisirDernier(t, 'libelle', 'Doublon');
      await saisirDernier(t, 'code', 'cardiologie');
      await toucher(t, find.text('Ajouter une question').last);
      await saisirDernier(t, 'libelle', 'Q');
      await toucher(t, find.text('Ajouter').last);
      await toucher(t, find.text('Créer la spécialité').last);
      expect(m.collection('specialites').actives.length, 14);
      expect(find.textContaining('déjà le code'), findsOneWidget);
    });

    test('une fiche archivée quitte le ruban sans rien perdre', () {
      final m = magasin();
      final spec = m.collection('specialites').actives.firstWhere((x) => x['code'] == 'urologie');
      final avant = compte(m, 'urologie');
      m.collection('specialites').archiver(spec['id']);
      final nav = donnees.aChaud(m);
      expect(nav.manifeste.ecran('spec-urologie'), isNull);
      expect(nav.manifeste.ecran('spec-cardiologie'), isNotNull);
      expect(compte(m, 'urologie'), avant, reason: 'les consultations restent lisibles');
      expect(m.collection('specialites').toutes.length, 14);
    });
  });

  group('les statistiques sont recomptées depuis les registres', () {
    cas('les chiffres affichés sont ceux d\'un recomptage indépendant, et suivent une nouvelle consultation', (t) async {
      final m = magasin(consultations: false);
      Map<String, Object?> consult(String id, String patient, num tarif) => {
            'statut': 'terminee', 'specialite': 'cardiologie', 'specialiteLibelle': 'Cardiologie', 'patientId': patient, 'patientCode': codePatient,
            'patient': 'TEST Stat', 'medecin': 'Cardiologue vacataire', 'date': '2026-08-16T08:00:00.000Z', 'diagnostic': 'Angor', 'tarif': tarif,
          };
      m.collection('consultations').inserer(consult('a', 'PAT1', 10000), prefixe: 'CON');
      m.collection('consultations').inserer(consult('b', 'PAT1', 10000), prefixe: 'CON');
      m.collection('consultations').inserer(consult('c', 'PAT2', 5000), prefixe: 'CON');
      await ouvrir(t, m, 'spec-cardiologie-stats', role: 'medecin');
      String nb(String l) => kpi(t, l).replaceAll(RegExp(r'\s'), '');
      expect(nb('Consultations'), '3');
      expect(nb('Patients distincts'), '2');
      expect(kpi(t, 'Facturé').replaceAll(RegExp(r'[^\d]'), ''), '25000');
      m.collection('consultations').inserer(consult('d', 'PAT3', 10000), prefixe: 'CON');
      await t.pump(const Duration(milliseconds: 100));
      expect(nb('Consultations'), '4');
      expect(nb('Patients distincts'), '3');
      expect(find.text('Par praticien'), findsOneWidget);
      expect(find.text('Diagnostics les plus fréquents'), findsOneWidget);
    });

    test('médecine du travail : la répartition des avis d\'aptitude est celle des visites', () {
      final visites = [
        for (final (i, a) in ['Apte', 'Apte', 'Inapte temporaire'].indexed)
          {'id': 'V$i', 'statut': 'terminee', 'type': 'Médecine du travail', 'specialite': 'medecine-travail', 'aptitude': a, 'date': '2026-08-1${i}T08:00:00.000Z', 'patientId': 'P$i'}
      ];
      final s = specStatistiques('medecine-travail', consultations: visites, aujourdhui: aujourdhui);
      expect(s.aptitudes.firstWhere((e) => e.libelle == 'Apte').valeur, 2);
      expect(s.aptitudes.firstWhere((e) => e.libelle == 'Inapte temporaire').valeur, 1);
    });
  });

  group('l\'agenda et la file', () {
    cas('un rendez-vous pris dans la spécialité, honoré, DEVIENT la consultation (il n\'en naît pas une seconde)', (t) async {
      final m = magasin(consultations: false);
      await ouvrir(t, m, 'spec-cardiologie-agenda', role: 'medecin');
      await toucher(t, find.text('Nouveau rendez-vous').first);
      await choisir(t, 'patientCode', etiquettePatient);
      await saisir(t, 'motif', 'Contrôle tensionnel');
      await toucher(t, find.text('Enregistrer le rendez-vous').last);
      final rdv = m.collection('consultations').toutes.single;
      expect(rdv['statut'], 'planifiee');
      expect(rdv['specialite'], 'cardiologie');
      expect(compte(m, 'cardiologie'), 0, reason: 'un rendez-vous planifié n\'est pas une consultation');

      await toucher(t, find.byTooltip('Consulter (honorer le rendez-vous)').first);
      await saisir(t, 'diagnostic', 'Hypertension équilibrée');
      await toucher(t, find.text('Enregistrer la consultation').last);
      final apres = m.collection('consultations').toutes;
      expect(apres.length, 1, reason: 'le rendez-vous est devenu la consultation');
      expect(apres.single['id'], rdv['id']);
      expect(apres.single['statut'], 'terminee');
      expect(apres.single['diagnostic'], 'Hypertension équilibrée');
      expect(apres.single['reference'], rdv['reference']);
      expect(compte(m, 'cardiologie'), 1);
    });

    cas('la file : on inscrit un patient, on l\'appelle ; la file porte le poste « Consultation » et la spécialité', (t) async {
      final m = magasin(consultations: false);
      await ouvrir(t, m, 'spec-cardiologie-agenda', role: 'medecin');
      await toucher(t, find.text('File d’attente (0)'));
      await toucher(t, find.text('Inscrire un patient').first);
      await choisir(t, 'patientCode', etiquettePatient);
      await saisir(t, 'motif', 'Palpitations');
      await toucher(t, find.text('Inscrire').last);
      final tk = m.collection('fileAttente').toutes.single;
      expect(tk['poste'], 'consultation');
      expect(tk['specialite'], 'cardiologie');
      expect(tk['etat'], 'attente');
      await toucher(t, find.byTooltip('Appeler').first);
      expect(m.collection('fileAttente').toutes.single['etat'], 'servi');
      expect(specStatistiques('urologie', consultations: const [], fileAttente: m.collection('fileAttente').actives, aujourdhui: aujourdhui).fileEnAttente, 0);
    });

    cas('l\'accueil prend le rendez-vous mais ne peut pas consulter : la commande « Consulter » est absente', (t) async {
      final m = magasin(consultations: false);
      m.collection('consultations').inserer({
        'statut': 'planifiee', 'specialite': 'cardiologie', 'patientId': '${patientDeTest['id']}', 'patientCode': codePatient, 'patient': '${patientDeTest['nom']} ${patientDeTest['prenom']}',
        'medecin': 'Médecin Test', 'date': '2026-08-20T09:00:00.000Z', 'motif': 'Contrôle'
      }, prefixe: 'CON');
      await ouvrir(t, m, 'spec-cardiologie-agenda', role: 'reception');
      expect(aBouton('Nouveau rendez-vous'), isTrue);
      expect(find.byTooltip('Reporter'), findsWidgets);
      expect(find.byTooltip('Consulter (honorer le rendez-vous)'), findsNothing, reason: 'consulter, c\'est ouvrir le formulaire clinique : l\'accueil n\'y entre pas');
    });
  });

  group('la médecine du travail', () {
    cas('une visite d\'embauche : au dossier, avis d\'aptitude, pièce de caisse de la visite et fiche d\'aptitude tarifée comme pièce certifiante', (t) async {
      final m = magasin(consultations: false);
      await ouvrir(t, m, 'm2-mdt-visites', role: 'medecin');
      await toucher(t, find.text('Nouvelle visite').first);
      await choisir(t, 'nature', 'Visite médicale d’embauche');
      await choisir(t, 'entrepriseId', nomEntreprise);
      await choisir(t, 'patientCode', etiquettePatient);
      await saisir(t, 'q_poste', 'Imprimeur');
      await choisir(t, 'q_aptitude', 'Apte');
      await saisir(t, 'diagnostic', 'Apte au poste de travail');
      await toucher(t, find.text('Enregistrer la visite').last);

      final c = m.collection('consultations').toutes.single;
      expect(c['type'], 'Médecine du travail');
      expect(c['natureVisite'], 'embauche');
      expect(c['entreprise'], nomEntreprise);
      expect(c['aptitude'], 'Apte');
      expect(c['poste'], 'Imprimeur');
      expect(specDeLaConsultation(c), 'medecin-travail'.replaceAll('medecin-travail', 'medecine-travail'));
      final fa = c['ficheAptitude'] as Map;
      expect('${fa['reference']}', startsWith('FA-0001/'));
      expect('${fa['pieceReference']}', startsWith('FAP 001/001/'));
      expect(fa['valableJusqua'], isNotNull);
      final piece = m.collection('pieces').toutes.single;
      expect(piece['sigle'], 'FAP');
      expect(piece['montant'], 5000);
      expect(piece['factureId'], isNotNull);
      final factures = m.collection('factures').toutes;
      expect(factures.length, 2);
      final visite = factures.firstWhere((f) => f['type'] == 'Médecine du travail');
      expect(((visite['lignes'] as List).first as Map)['acteCode'], 'MT01');
      expect(visite['consultationId'], c['id']);
      expect(c['factureNumero'], visite['numero']);
      expect(m.collection('taches').toutes.where((x) => x['type'] == 'encaissement'), isNotEmpty);
      expect(compte(m, 'medecine-travail'), 1);
    });

    cas('sans prix posé : la visite s\'enregistre, aucune pièce de caisse n\'est émise pour la visite et l\'écran le dit (jamais un prix inventé)', (t) async {
      final m = magasin(consultations: false, prixTravail: false);
      await ouvrir(t, m, 'm2-mdt-visites', role: 'medecin');
      await toucher(t, find.text('Nouvelle visite').first);
      await choisir(t, 'nature', 'Visite médicale périodique');
      await choisir(t, 'entrepriseId', nomEntreprise);
      await choisir(t, 'patientCode', etiquettePatient);
      await saisir(t, 'q_poste', 'Agent d’accueil');
      await choisir(t, 'q_aptitude', 'Apte');
      await saisir(t, 'diagnostic', 'RAS');
      await toucher(t, find.text('Enregistrer la visite').last);
      expect(m.collection('consultations').toutes, hasLength(1));
      expect(m.collection('factures').toutes.where((f) => f['type'] == 'Médecine du travail'), isEmpty);
    });

    cas('sans l\'entreprise ou sans avis d\'aptitude : rien n\'est écrit', (t) async {
      final m = magasin(consultations: false);
      await ouvrir(t, m, 'm2-mdt-visites', role: 'medecin');
      await toucher(t, find.text('Nouvelle visite').first);
      await choisir(t, 'nature', 'Visite médicale périodique');
      await choisir(t, 'patientCode', etiquettePatient);
      await saisir(t, 'diagnostic', 'RAS');
      await toucher(t, find.text('Enregistrer la visite').last);
      expect(find.text('Le formulaire comporte des erreurs.'), findsOneWidget, reason: 'l\'entreprise et l\'avis sont obligatoires');
      expect(m.collection('consultations').toutes, isEmpty);
      expect(m.collection('pieces').toutes, isEmpty);
      expect(m.collection('factures').toutes, isEmpty);
    });

    cas('une entreprise et une nature absentes des listes : « Autre entreprise… » et « Autre… » enregistrent la visite, créent l\'entreprise cliente et enrichissent les référentiels', (t) async {
      final m = magasin(consultations: false);
      await ouvrir(t, m, 'm2-mdt-visites', role: 'medecin');
      await toucher(t, find.text('Nouvelle visite').first);
      final ctl = t.widget<FormulaireSigh>(find.byType(FormulaireSigh).last).controleur;
      expect(ctl.champs.firstWhere((c) => c.nom == 'nature').options.last.valeur, mdtChoixAutre);
      expect(ctl.champs.firstWhere((c) => c.nom == 'entrepriseId').options.last.libelle, 'Autre entreprise…');
      await choisir(t, 'nature', 'Autre…');
      await saisir(t, 'natureAutre', 'visite de pré-reprise');
      await choisir(t, 'entrepriseId', 'Autre entreprise…');
      await saisir(t, 'entrepriseAutre', 'Menuiserie du Nord');
      await choisir(t, 'patientCode', etiquettePatient);
      await saisir(t, 'q_poste', 'Menuisier');
      await choisir(t, 'q_aptitude', 'Apte');
      await saisir(t, 'diagnostic', 'RAS');
      await toucher(t, find.text('Enregistrer la visite').last);
      final c = m.collection('consultations').toutes.single;
      expect(c['natureVisite'], 'autre-visite-de-pre-reprise');
      expect(c['natureLibelle'], 'Visite de pré-reprise');
      expect(c['entreprise'], 'Menuiserie du Nord');
      final sous = m.collection('souscripteurs').toutes.firstWhere((s) => s['nom'] == 'Menuiserie du Nord');
      expect(sous['categorie'], 'entreprise', reason: 'la fiche entreprise cliente est créée');
      expect(c['entrepriseId'], sous['id']);
      final nat = m.collection(colElementsReference).toutes.where((f) => f['liste'] == refListeNaturesVisiteTravail);
      expect(nat.map((f) => f['libelle']), ['Visite de pré-reprise'], reason: 'la nature enrichit le référentiel (en base)');
      final ele = m.collection(colElementsReference).toutes.firstWhere((f) => f['liste'] == refListeNaturesVisiteTravail);
      expect(ele['acteCode'], 'MT06');
      final presta = m.collection('tarifs').toutes.firstWhere((p) => p['code'] == 'MT06');
      expect([presta['libelle'], presta['famille'], presta['secteur'], presta['codeGrille'], presta['statut']], ['Visite de pré-reprise', 'CONSULTATION', 'Médecine du travail', 'MT-N06', 'actif']);
      expect(m.collection('versionsTarif').toutes.where((v) => v['code'] == 'MT06'), isEmpty, reason: 'aucun prix proposé par le logiciel');
      expect(m.collection('notifications').toutes.where((n) => n['type'] == 'prix_a_tarifer' && n['reference'] == 'MT06'), hasLength(1), reason: 'la Direction est prévenue');
      expect(m.collection('factures').toutes.where((f) => f['type'] == 'Médecine du travail'), isEmpty);
      expect(find.textContaining('l’acte MT06 est au catalogue tarifaire, prix à valider'), findsWidgets);
      expect(entreprisesClientes(m).map((e) => e['nom']), contains('Menuiserie du Nord'));
      expect(mdtNaturesProposees(naturesAjoutees(m)).map((n) => n.libelle), contains('Visite de pré-reprise'));
      await toucher(t, find.text('Nouvelle visite').first);
      await choisir(t, 'nature', 'Visite de pré-reprise');
      await choisir(t, 'entrepriseId', 'Autre entreprise…');
      await saisir(t, 'entrepriseAutre', ' menuiserie DU nord ');
      await choisir(t, 'patientCode', etiquettePatient);
      await saisir(t, 'q_poste', 'Menuisier');
      await choisir(t, 'q_aptitude', 'Apte');
      await saisir(t, 'diagnostic', 'RAS');
      await toucher(t, find.text('Enregistrer la visite').last);
      expect(m.collection('souscripteurs').toutes.where((s) => '${s['nom']}'.toLowerCase().contains('menuiserie')), hasLength(1));
      expect(m.collection(colElementsReference).toutes.where((f) => f['liste'] == refListeNaturesVisiteTravail), hasLength(1));
      expect(m.collection('consultations').toutes, hasLength(2));
    });

    cas('« Autre… » sans libellé : refus, rien d\'écrit', (t) async {
      final m = magasin(consultations: false);
      await ouvrir(t, m, 'm2-mdt-visites', role: 'medecin');
      await toucher(t, find.text('Nouvelle visite').first);
      await choisir(t, 'nature', 'Autre…');
      await choisir(t, 'entrepriseId', nomEntreprise);
      await choisir(t, 'patientCode', etiquettePatient);
      await choisir(t, 'q_aptitude', 'Apte');
      await saisir(t, 'diagnostic', 'RAS');
      await toucher(t, find.text('Enregistrer la visite').last);
      expect(find.text('Le formulaire comporte des erreurs.'), findsOneWidget, reason: 'le libellé de « Autre… » est obligatoire');
      expect(m.collection('consultations').toutes, isEmpty);
    });

    Map<String, Object?> visiteSansFiche() => {
          'statut': 'terminee', 'type': 'Médecine du travail', 'specialite': 'medecine-travail', 'natureVisite': 'periodique', 'entrepriseId': '${entrepriseDeTest['id']}',
          'entreprise': nomEntreprise, 'patientId': '${patientDeTest['id']}', 'patientCode': codePatient, 'patient': '${patientDeTest['nom']} ${patientDeTest['prenom']}',
          'medecin': 'Médecin Test', 'date': '2026-08-10T09:00:00.000Z', 'motif': 'Visite périodique', 'diagnostic': 'Apte', 'aptitude': 'Apte', 'poste': 'Imprimeur', 'reference': 'C00001',
        };

    cas('la fiche d\'aptitude d\'une visite qui n\'en a pas se délivre depuis la ligne, une seule fois', (t) async {
      final m = magasin(consultations: false);
      m.collection('consultations').inserer(visiteSansFiche(), prefixe: 'CON');
      await ouvrir(t, m, 'm2-mdt-visites', role: 'medecin');
      expect(kpi(t, 'Sans fiche d’aptitude'), '1');
      await toucher(t, find.byTooltip('Délivrer la fiche d’aptitude').first);
      final c = m.collection('consultations').toutes.single;
      expect((c['ficheAptitude'] as Map)['reference'], 'FA-0001/26');
      expect(m.collection('pieces').toutes.length, 1);
      expect(kpi(t, 'Sans fiche d’aptitude'), '0');
      expect(find.byTooltip('Délivrer la fiche d’aptitude'), findsNothing, reason: 'une fiche délivrée ne se délivre pas deux fois');
    });

    cas('annuler la délivrance défait TOUT : la fiche, la pièce du registre, la facture et la tâche de caisse', (t) async {
      final m = magasin(consultations: false);
      m.collection('consultations').inserer(visiteSansFiche(), prefixe: 'CON');
      await ouvrir(t, m, 'm2-mdt-visites', role: 'medecin');
      await toucher(t, find.byTooltip('Délivrer la fiche d’aptitude').first);
      expect(m.collection('pieces').actives.length, 1);
      expect(m.collection('factures').actives.length, 1);
      expect(m.collection('taches').actives.length, 1);
      await toucher(t, find.text('Annuler').first);
      expect(m.collection('pieces').actives, isEmpty);
      expect(m.collection('factures').actives, isEmpty, reason: 'la pièce de caisse de la fiche annulée ne reste pas due');
      expect(m.collection('taches').actives, isEmpty);
      expect(m.collection('consultations').toutes.single['ficheAptitude'], isNull);
    });

    cas('entreprises et salariés : les entreprises du jeu livré, leurs salariés (patients rattachés) et l\'échéance de chacun, sans avis d\'aptitude', (t) async {
      final m = magasin();
      final ent = livre('souscripteurs').where((s) => s['categorie'] == 'entreprise').map((s) => s['id']).toSet();
      await ouvrir(t, m, 'm2-mdt-entreprises', role: 'medecin');
      expect(kpi(t, 'Entreprises clientes'), '${ent.length}');
      expect(find.text('AVIS'), findsNothing, reason: 'aucune donnée de santé sur cette vue');
    });

    cas('conventions : aucune livrée, l\'écran le dit par ses compteurs à zéro ; une convention saisie est en vigueur', (t) async {
      final m = magasin();
      await ouvrir(t, m, 'm2-mdt-conventions', role: 'medecin');
      expect(kpi(t, 'Conventions en vigueur'), '0');
      m.collection('conventionsVisites').inserer({
        'statut': 'actif', 'entrepriseId': '${entrepriseDeTest['id']}', 'entreprise': nomEntreprise, 'dateDebut': '2026-01-01', 'periodiciteMois': 12, 'visitesAnnuellesPrevues': 40,
      }, prefixe: 'CNV');
      await t.pump(const Duration(milliseconds: 100));
      expect(kpi(t, 'Conventions en vigueur'), '1');
      expect(kpi(t, 'Visites prévues par an').replaceAll(RegExp(r'\s'), ''), '40');
    });
  });
}

ReferentielTarifs TarifsPoste_lire(Magasin m) => ReferentielTarifs(m.collection('tarifs').toutes, m.collection('versionsTarif').toutes);
