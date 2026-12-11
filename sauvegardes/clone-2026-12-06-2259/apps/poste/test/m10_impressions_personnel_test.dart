import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/impression/pdf.dart';
import 'package:sigh_poste/impression/piece.dart';
import 'package:sigh_poste/kit/kit.dart';

import 'aide_polices.dart';
import 'aide_signataires.dart';
import 'm14_aide.dart';
import 'rhb_aide.dart';

/// Les états imprimés du personnel (Direction, 02/12/2026) : planning mensuel de garde, grille sécurité et entretien, planning des agents selon les filtres, fiche du personnel.
/// Agents et vacations FICTIFS. La mise en page pure est testée au domaine (`planning_etats_test.dart`) ; ici, l'aperçu monté et le PDF.
final _jour = DateTime(2026, 12, 7, 10);

Magasin _magasin() {
  final m = magasinRhb();
  final p = m.collection('personnel');
  for (final (id, nom, f) in [('EMPG1', 'AGENT Garde Fictif', 'medecin'), ('EMPS1', 'AGENT Securite Fictif', 'securite'), ('EMPE1', 'AGENT Entretien Fictif', 'entretien')]) {
    p.inserer({'id': id, 'statut': 'actif', 'nomComplet': nom, 'matricule': '0', 'fonction': f, 'service': 'Service Fictif', 'poste': 'Agent', 'categorie': 'B'}, prefixe: 'EMP');
  }
  var n = 0;
  void vac(String id, String nom, String f, String date, String type, {String? etat}) => m.collection('planning').inserer({
        'id': 'VIM${n++}', 'statut': 'validee', 'date': date, 'type': type, 'employeId': id, 'employe': nom, 'fonction': f, 'service': 'Service Fictif',
        'validationEtat': etat ?? 'validee',
      }, prefixe: 'PLN');
  vac('EMPG1', 'AGENT Garde Fictif', 'medecin', '2026-12-03', 'garde');
  vac('EMPG1', 'AGENT Garde Fictif', 'medecin', '2026-12-04', 'repos48');
  vac('EMPG1', 'AGENT Garde Fictif', 'medecin', '2026-12-05', 'garde', etat: vacationEtatAValider);
  vac('EMPS1', 'AGENT Securite Fictif', 'securite', '2026-12-01', 'permanence');
  vac('EMPS1', 'AGENT Securite Fictif', 'securite', '2026-12-02', 'entretien_general');
  vac('EMPE1', 'AGENT Entretien Fictif', 'entretien', '2026-12-02', 'permanence');
  // Un horaire individuel propre à la vacation, avec sa dérogation ; un validateur nommé sur la garde.
  m.collection('planning').inserer({
    'id': 'VIMI', 'statut': 'validee', 'date': '2026-12-09', 'type': 'permanence', 'employeId': 'EMPS1', 'employe': 'AGENT Securite Fictif', 'fonction': 'securite', 'service': 'Service Fictif',
    'validationEtat': 'validee', 'heureDebut': '09:00', 'heureFin': '17:00', 'derogations': ['heureDebut', 'heureFin'],
  }, prefixe: 'PLN');
  m.collection('planning').mettreAJour('VIM0', {'validePar': 'Valideur Fictif'});
  return m;
}

/// Un texte DANS le tableau de la pièce imprimée (l'écran, dessous, en porte d'autres).
Finder _dansPiece(String texte) => find.descendant(of: find.byKey(const Key('impression:tableau')), matching: find.text(texte));

String _textes(WidgetTester t) => t.widgetList<Text>(find.byType(Text)).map((w) => w.data ?? w.textSpan?.toPlainText() ?? '').join('|');

void main() {
  setUpAll(chargerPolices);
  tearDown(ToastsSigh.viderPourTests);

  group('impressions du planning', () {
    casM14('planning mensuel de garde : tableau par fonction, mois lu, signature du gestionnaire, vacation à valider non imprimée', (t) async {
      await ouvrirM14(t, _magasin(), 'm10-planning', horloge: _jour);
      await toucherM14(t, find.byKey(const Key('rhb:imprimer:mensuel')));
      final x = _textes(t);
      expect(x, contains('Planning mensuel de garde et de permanence'));
      expect(x, contains('Mois de décembre 2026'));
      expect(x, contains('PLANNING DE TRAVAIL : MÉDECIN — DÉCEMBRE 2026'));
      expect(x, contains('J/03/12/2026'));
      expect(x, contains('GARDE 8H-8H'));
      expect(x, contains('REPOS 48H'));
      expect(x, contains('1 vacation(s) du mois en attente de validation ne sont pas imprimées'));
      expect(x, contains(intituleSigne(magasinRhb(), PaiQualite.gestionnaireStock, signataireARenseigner(rhCleSignatairePlanning))));
      expect(x, isNot(contains('PLANNING DE TRAVAIL : AGENT')));
    });

    casM14('planning sécurité et entretien : grille paysage, cases P et EGJ, légende, aucun débordement', (t) async {
      await ouvrirM14(t, _magasin(), 'm10-planning', horloge: _jour);
      await toucherM14(t, find.byKey(const Key('rhb:imprimer:securite')));
      final x = _textes(t);
      expect(x, contains('Planning des agents de sécurité et d’entretien'));
      expect(x, contains('AGENT SECURITE FICTIF'));
      expect(x, contains('LÉGENDE : P = PERMANENCE ; EGJ = ENTRETIEN GÉNÉRAL DE LA JOURNÉE'));
      expect(find.text('EGJ'), findsWidgets);
      expect(t.takeException(), isNull);
    });

    casM14('planning des agents : une ligne par vacation validée du mois courant', (t) async {
      await ouvrirM14(t, _magasin(), 'm10-planning', horloge: _jour);
      await toucherM14(t, find.byKey(const Key('rhb:imprimer:agents')));
      final x = _textes(t);
      expect(x, contains('Planning des agents'));
      expect(x, contains('Du 01/12/2026 au 31/12/2026'));
      expect(x, contains('Vacations imprimées'));
      expect(_dansPiece('Garde 24h'), findsWidgets);
    });

    casM14('filtre « type de vacation » : l’état des agents ne garde que ce type', (t) async {
      await ouvrirM14(t, _magasin(), 'm10-planning', horloge: _jour);
      await regler(t, 'pl_f_type', 'garde');
      await toucherM14(t, find.byKey(const Key('rhb:imprimer:agents')));
      expect(_dansPiece('Garde 24h'), findsWidgets);
      expect(_dansPiece('Entretien général de la journée'), findsNothing);
      expect(_dansPiece('Repos 48h'), findsNothing);
    });

    casM14('filtre « validé par » : seule la vacation du validateur choisi ; « non renseignée » écarte celle-ci', (t) async {
      await ouvrirM14(t, _magasin(), 'm10-planning', horloge: _jour);
      await regler(t, 'pl_f_validepar', 'Valideur Fictif');
      await toucherM14(t, find.byKey(const Key('rhb:imprimer:agents')));
      expect(_dansPiece('Garde 24h'), findsWidgets);
      expect(_dansPiece('Repos 48h'), findsNothing);
      expect(_dansPiece('Entretien général de la journée'), findsNothing);
      await toucherM14(t, find.text('Fermer').last);
      await regler(t, 'pl_f_validepar', '__aucun');
      await toucherM14(t, find.byKey(const Key('rhb:imprimer:agents')));
      expect(_dansPiece('Garde 24h'), findsNothing);
      expect(_dansPiece('Repos 48h'), findsWidgets);
    });

    casM14('filtre « régime » (dérogation individuelle) : seule la vacation à régime individuel, son horaire propre marqué et expliqué en légende', (t) async {
      await ouvrirM14(t, _magasin(), 'm10-planning', horloge: _jour);
      await regler(t, 'pl_f_regime', '__individuel');
      await toucherM14(t, find.byKey(const Key('rhb:imprimer:agents')));
      final x = _textes(t);
      expect(x, contains('9h-17h *'));
      expect(x, contains(legendeHoraireIndividuel));
      expect(_dansPiece('Garde 24h'), findsNothing);
      expect(_dansPiece('Entretien général de la journée'), findsNothing);
    });

    casM14('sans dérogation, l’horaire est celui du type et rien n’est marqué', (t) async {
      await ouvrirM14(t, _magasin(), 'm10-planning', horloge: _jour);
      await regler(t, 'pl_f_agent', 'EMPG1');
      await toucherM14(t, find.byKey(const Key('rhb:imprimer:agents')));
      final x = _textes(t);
      expect(x, contains('8h-8h'));
      expect(x, isNot(contains(legendeHoraireIndividuel)));
    });

    casM14('signataire : aucun libellé de titre écrit dans le code ; réglage daté lu, sinon « à renseigner »', (t) async {
      final m = _magasin();
      for (final p in m.collection('postes').actives.toList()) {
        m.collection('postes').mettreAJour(p['id'], {'poste': 'Poste neutre'});
      }
      await ouvrirM14(t, m, 'm10-planning', horloge: _jour);
      await toucherM14(t, find.byKey(const Key('rhb:imprimer:mensuel')));
      expect(_textes(t), contains(signataireARenseigner(rhCleSignatairePlanning)));
      expect(_textes(t), isNot(contains('Le Gestionnaire')));
    });

    casM14('refus nommé : la sélection ne contient aucun agent de sécurité ni d’entretien', (t) async {
      await ouvrirM14(t, _magasin(), 'm10-planning', horloge: _jour);
      await regler(t, 'pl_f_agent', 'EMPG1');
      await toucherM14(t, find.byKey(const Key('rhb:imprimer:securite')));
      expect(find.text('Aucun agent de sécurité ni d’entretien ne correspond aux filtres.'), findsOneWidget);
      expect(find.text('Planning des agents de sécurité et d’entretien'), findsNothing);
    });
  });

  group('fiche du personnel imprimée', () {
    casM14('l’écran fiche employé imprime identité, fonction, service, planning du mois', (t) async {
      await ouvrirM14(t, _magasin(), 'm10-employe-profil', horloge: _jour);
      t.widget<FormulaireSigh>(find.byType(FormulaireSigh).first).controleur.poser('agent', 'EMPG1');
      await t.pump(const Duration(milliseconds: 300));
      await toucherM14(t, find.byKey(const Key('fiche:imprimer')));
      final x = _textes(t);
      expect(x, contains('Fiche du personnel'));
      expect(x, contains('AGENT Garde Fictif'));
      expect(x, contains('FONCTION, SERVICE ET RÔLE'));
      expect(x, contains('Service Fictif'));
      expect(x, contains('PLANNING DE DÉCEMBRE 2026'));
      expect(x, contains('Garde 24h'));
    });
  });

  testWidgets('PDF : la grille de 31 jours tient en A4 paysage et le PDF est valide', (t) async {
    final p = await t.runAsync(PolicesPdf.charger);
    final g = grilleAgentsJours([
      {'id': 'A', 'nomComplet': 'Agent Fictif'}
    ], [
      {'date': '2026-12-02', 'type': 'permanence', 'employeId': 'A'},
      {'date': '2026-12-03', 'type': 'entretien_general', 'employeId': 'A'},
    ], 2026, 12);
    final piece = PieceA4(
        titre: 'Planning des agents de sécurité et d’entretien',
        reference: 'CNT-20261207-0001',
        utilisateur: 'Fictif',
        edite: _jour,
        paysage: true,
        blocs: [
          BlocTableau(TableauEtat(
              colonnes: [for (final (i, l) in g.colonnes.indexed) ColonneEtat(libelle: l, valeur: (r) => r['c$i'])],
              lignes: [
                for (final l in g.lignes) {for (final (i, v) in l.indexed) 'c$i': v}
              ])),
          BlocTexte('LÉGENDE : ${g.legende}', gras: true),
        ],
        signatures: const [Signature('Signataire de test')]);
    final pdf = (await t.runAsync(() => pdfA4(piece, p!, compresser: false)))!;
    expect(pdf.length, greaterThan(1500));
    expect(String.fromCharCodes(pdf.sublist(0, 5)), '%PDF-');
    final box = RegExp(r'/MediaBox\s*\[\s*0\s+0\s+([\d.]+)\s+([\d.]+)\s*\]').firstMatch(String.fromCharCodes(pdf))!;
    expect(double.parse(box.group(1)!), closeTo(841.89, 1)); // paysage
  });
}
