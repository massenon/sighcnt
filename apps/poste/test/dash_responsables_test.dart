import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_poste/core/config_poste.dart';
import 'package:sigh_poste/core/donnees_navigation.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/kit/kit.dart';
import 'package:sigh_poste/main.dart';

import 'aide_polices.dart';

/// TABLEAUX DE BORD DES QUATRE RESPONSABLES (parité avec SIGH-CBG, 29/11/2026) : Radiologie, Assurance, Maternité (sage-femme) et Bloc Opératoire. Montés sous la VRAIE matrice
/// des droits, sous le rôle concerné (indicateurs du kit, alertes, accès rapides limités aux écrans ouverts), sous un autre rôle (écran absent : la coque sert l'accueil de ce rôle) et
/// sur un jeu VIDE (états vides francs, délai « non disponible », aucun chiffre inventé). Aucun bandeau explicatif.
final donnees = DonneesNavigation.depuisDossier();

const _registres = [
  'patients', 'factures', 'assureurs', 'couverturesAssurance', 'relances', 'facturesMere', 'demandesImagerie', 'resultatsImagerie', 'examensImagerie', 'facturesTiers', 'avoirsTiers',
  'reglementsTiers', 'lettragesTiers', 'dossiersObstetricaux', 'partogrammes', 'accouchements', 'naissances', 'checklistsBloc', 'crOperatoires', 'admissions'
];

/// Le jeu du poste réduit aux collections que ces écrans lisent (les droits, les rôles, les registres) : un jeu complet dépend de fichiers d'autres lots.
const _jeu = [
  'rbac', 'modulesActifs', 'audit', 'rolesBase', 'specialites', 'postes', 'patients', 'factures', 'assureurs', 'couverturesAssurance', 'relances', 'facturesMere', 'demandesImagerie',
  'resultatsImagerie', 'examensImagerie', 'dossiersObstetricaux', 'partogrammes', 'accouchements', 'naissances', 'checklistsBloc', 'crOperatoires', 'admissions'
];

Magasin jeuReference() => Magasin.depuisDossier(_jeu);

/// Le même poste, registres métier VIDÉS (la configuration et les droits restent).
Magasin jeuVide() {
  final m = jeuReference();
  for (final n in _registres) {
    m.collection(n).remplacerContenu(const []);
  }
  return m;
}

Future<void> monter(WidgetTester t, Magasin m, {required String role, String? ecran}) async {
  t.view.physicalSize = const Size(1600, 1200);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  await t.pumpWidget(SighPoste(
      donnees: donnees,
      config: ConfigPoste(mode: ModePoste.fileul, role: role, nomPoste: 'Poste'),
      magasin: m,
      ecranInitial: ecran,
      horloge: () => DateTime(2026, 11, 10, 10)));
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

String kpi(WidgetTester t, String libelle) => t.widget<KpiSigh>(find.byWidgetPredicate((w) => w is KpiSigh && w.libelle == libelle)).valeur;

Set<String> raccourcis(WidgetTester t) => {for (final w in t.widgetList<RaccourcisSigh>(find.byType(RaccourcisSigh))) for (final i in w.items) i.id};

void main() {
  setUpAll(chargerPolices);
  tearDown(ToastsSigh.viderPourTests);

  group('Responsable Radiologie', () {
    testWidgets('sous son rôle : premier regard, huit indicateurs du kit, alertes, demandes du jour, modalités ; accès rapides = écrans ouverts au rôle', (t) async {
      final m = jeuReference();
      await monter(t, m, role: 'responsable_radiologie');
      expect(find.text('Tableau de bord — Responsable Radiologie'), findsWidgets);
      expect(find.byKey(const Key('tbb:premier-regard')), findsOneWidget);
      final kpis = t.widgetList<KpiSigh>(find.byType(KpiSigh)).map((k) => k.libelle).toList();
      expect(kpis, containsAll(['En attente de la caisse', 'Payés, à exécuter', 'Demandes du jour', 'Urgentes en cours', 'Comptes rendus à rédiger', 'Comptes rendus à rendre', 'Rendus ce mois-ci', 'Délai moyen de rendu']));
      expect(find.byType(KpiGrilleSigh), findsOneWidget, reason: 'la grille du kit aligne les cartes');
      expect(find.byKey(const Key('tbb-radio:alertes')), findsOneWidget);
      expect(find.byKey(const Key('tbb-radio:jour')), findsOneWidget);
      expect(find.byKey(const Key('tbb-radio:modalites')), findsOneWidget);
      final mat = donnees.aChaud(m).matrice;
      expect(raccourcis(t), isNotEmpty);
      for (final id in raccourcis(t)) {
        expect(mat.peutVoir('responsable_radiologie', id), isTrue, reason: 'raccourci $id : un écran fermé au rôle est absent');
      }
      expect(find.text('Ce que votre profil ne voit pas'), findsNothing, reason: 'aucun bandeau explicatif');
      expect(find.textContaining('seuil à valider'), findsWidgets, reason: 'le seuil d’alerte est un réglage proposé, dit à valider');
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('jeu vide : états vides francs, délai « non disponible », aucune alerte inventée', (t) async {
      await monter(t, jeuVide(), role: 'responsable_radiologie');
      expect(kpi(t, 'Délai moyen de rendu'), 'non disponible');
      expect(kpi(t, 'Payés, à exécuter'), '0');
      expect(find.text('Aucune demande d’imagerie aujourd’hui.'), findsOneWidget);
      expect(find.text('Aucune demande d’imagerie ce mois-ci.'), findsOneWidget);
      expect(find.textContaining('Aucune alerte'), findsOneWidget);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('sous un autre rôle (médecin) : l’écran est absent, la coque sert l’accueil du médecin', (t) async {
      final m = jeuReference();
      expect(donnees.aChaud(m).matrice.peutVoir('medecin', 'dash-responsable-radiologie'), isFalse);
      await monter(t, m, role: 'medecin', ecran: 'dash-responsable-radiologie');
      expect(find.text('Tableau de bord — Responsable Radiologie'), findsNothing);
      expect(find.byKey(const Key('tbb-radio:alertes')), findsNothing);
      await t.pump(const Duration(seconds: 10));
    });
  });

  group('Responsable Assurance', () {
    testWidgets('sous son rôle : huit indicateurs, alertes, prises en charge du jour, relevés à émettre, créances en trois tranches, tiers ; accès rapides ouverts au rôle', (t) async {
      final m = jeuReference();
      await monter(t, m, role: 'responsable_assurance');
      expect(find.text('Tableau de bord — Responsable Assurance'), findsWidgets);
      final kpis = t.widgetList<KpiSigh>(find.byType(KpiSigh)).map((k) => k.libelle).toList();
      expect(kpis, containsAll(['Prises en charge du jour', 'Assurés actifs', 'Cartes expirées', 'Créances des assureurs', 'Factures à un tiers émises', 'Factures à un tiers en attente', 'Impayé des tiers']));
      for (final k in ['tbb-assu:alertes', 'tbb-assu:pec-jour', 'tbb-assu:releves', 'tbb-assu:creances', 'tbb-assu:tiers']) {
        expect(find.byKey(Key(k)), findsOneWidget, reason: k);
      }
      final colonnes = t.widget<MiniTableauSigh>(find.descendant(of: find.byKey(const Key('tbb-assu:creances')), matching: find.byType(MiniTableauSigh))).colonnes.map((c) => c.libelle).toList();
      expect(colonnes, hasLength(5), reason: 'Compagnie, trois tranches lues en base, Total');
      expect(colonnes.first, 'Compagnie');
      expect(colonnes.last, 'Total');
      final mat = donnees.aChaud(m).matrice;
      final ids = raccourcis(t);
      expect(ids, containsAll(['m9-factures-assureur', 'm9-assures']));
      for (final id in ids) {
        expect(mat.peutVoir('responsable_assurance', id), isTrue, reason: 'raccourci $id : un écran fermé au rôle est absent');
      }
      expect(find.text('Ce que votre profil ne voit pas'), findsNothing);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('jeu vide : aucune créance, aucun tiers, aucun relevé ; « Aucune alerte »', (t) async {
      await monter(t, jeuVide(), role: 'responsable_assurance');
      expect(kpi(t, 'Créances des assureurs'), contains('0'));
      expect(kpi(t, 'Prises en charge du jour'), '0');
      expect(find.text('Aucune créance sur les assureurs.'), findsOneWidget);
      expect(find.text('Aucune facture à un tiers.'), findsOneWidget);
      expect(find.text('Aucune prise en charge aujourd’hui.'), findsOneWidget);
      expect(find.textContaining('Aucune alerte'), findsOneWidget);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('sous un autre rôle (Responsable Radiologie) : l’écran est absent', (t) async {
      final m = jeuReference();
      expect(donnees.aChaud(m).matrice.peutVoir('responsable_radiologie', 'dash-responsable-assurance'), isFalse);
      await monter(t, m, role: 'responsable_radiologie', ecran: 'dash-responsable-assurance');
      expect(find.text('Tableau de bord — Responsable Assurance'), findsNothing);
      expect(find.text('Tableau de bord — Responsable Radiologie'), findsWidgets);
      await t.pump(const Duration(seconds: 10));
    });
  });

  group('Responsable Maternité (sage-femme)', () {
    testWidgets('sous son rôle : la lecture de la maternité, accès rapides ouverts au rôle, aucun bandeau finance', (t) async {
      final m = jeuReference();
      await monter(t, m, role: 'sage_femme');
      expect(find.text('Tableau de bord — Responsable Maternité'), findsWidgets);
      expect(find.byKey(const Key('tbb:premier-regard')), findsOneWidget);
      final mat = donnees.aChaud(m).matrice;
      expect(raccourcis(t), isNotEmpty);
      for (final id in raccourcis(t)) {
        expect(mat.peutVoir('sage_femme', id), isTrue, reason: 'raccourci $id');
      }
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('sous un autre rôle (infirmier) : l’écran est absent', (t) async {
      final m = jeuReference();
      expect(donnees.aChaud(m).matrice.peutVoir('infirmier', 'dash-sage-femme'), isFalse);
      await monter(t, m, role: 'infirmier', ecran: 'dash-sage-femme');
      expect(find.text('Tableau de bord — Responsable Maternité'), findsNothing);
      await t.pump(const Duration(seconds: 10));
    });
  });

  group('Responsable Bloc Opératoire', () {
    testWidgets('sous son rôle : la lecture du bloc, accès rapides ouverts au rôle (jamais un écran fermé)', (t) async {
      final m = jeuReference();
      await monter(t, m, role: 'responsable_bloc');
      expect(find.text('Tableau de bord — Responsable Bloc Opératoire'), findsWidgets);
      expect(find.byKey(const Key('tbb:premier-regard')), findsOneWidget);
      final mat = donnees.aChaud(m).matrice;
      expect(raccourcis(t), isNotEmpty);
      for (final id in raccourcis(t)) {
        expect(mat.peutVoir('responsable_bloc', id), isTrue, reason: 'raccourci $id');
      }
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('sous un autre rôle (chirurgien) : l’écran est absent, la coque sert l’accueil du chirurgien', (t) async {
      final m = jeuReference();
      expect(donnees.aChaud(m).matrice.peutVoir('chirurgien', 'dash-responsable-bloc'), isFalse);
      await monter(t, m, role: 'chirurgien', ecran: 'dash-responsable-bloc');
      expect(find.text('Tableau de bord — Responsable Bloc Opératoire'), findsNothing);
      await t.pump(const Duration(seconds: 10));
    });
  });
}
