// Les SIGNATAIRES se lisent au dossier du personnel selon leur QUALITÉ (`PaiQualite`), jamais dans le code. Ce test rejoue la résolution sur le jeu RÉEL de la clinique
// (`apps/poste/test/fixtures/jeu_demo/personnel.json`) : chaque qualité qu'une pièce imprimait par un nom écrit en dur retrouve son titulaire au personnel (aucun nom n'est
// recopié ici : on compare au poste de l'agent trouvé), et sans titulaire la ligne reste sans nom.
import 'dart:convert';
import 'dart:io';

import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

List<Map<String, Object?>> _personnel() => [
      for (final x in (jsonDecode(File('../../apps/poste/test/fixtures/jeu_demo/personnel.json').readAsStringSync()) as List)) (x as Map).cast<String, Object?>()
    ];

Map<String, Object?>? _agent(List<Map<String, Object?>> p, String? nom) => p.where((a) => a['nomComplet'] == nom).firstOrNull;

void main() {
  final personnel = _personnel();

  group('chaque qualité retrouve son titulaire au personnel de la clinique', () {
    final attendus = <PaiQualite, bool Function(String poste)>{
      PaiQualite.comptable: (p) => p == 'Comptable',
      PaiQualite.daf: (p) => p.contains('Administration') && p.contains('Finances'),
      PaiQualite.directeurMedical: (p) => p == 'Directeur Médical',
      PaiQualite.surveillant: (p) => p == 'Surveillant',
      PaiQualite.gestionnaireStock: (p) => p == 'Gestionnaire de Stock',
      PaiQualite.pharmacien: (p) => p.contains('Dispensatrice'),
      PaiQualite.laborantin: (p) => p.startsWith('Biologiste'),
      PaiQualite.direction: (p) => p == 'Directeur Médical',
    };
    for (final e in attendus.entries) {
      test('${e.key.name}', () {
        final nom = paiSignataire(personnel, e.key);
        expect(nom, isNotNull, reason: 'aucun titulaire trouvé pour ${e.key.name}');
        final a = _agent(personnel, nom);
        expect(a, isNotNull);
        expect(e.value('${a!['poste']}'), isTrue, reason: 'poste lu : ${a['poste']}');
      });
    }
  });

  test('l\'assistant de direction (rangé dans la fonction comptable) ne signe jamais pour le comptable', () {
    final assistant = personnel.where((a) => '${a['poste']}'.contains('Assistant')).toList();
    expect(assistant, isNotEmpty);
    expect(paiSignataire(personnel, PaiQualite.comptable), isNot(assistant.first['nomComplet']));
  });

  test('sans titulaire (ou titulaire inactif ou archivé), aucun nom : la ligne reste à signer à la main', () {
    for (final q in PaiQualite.values) {
      expect(paiSignataire(const [], q), isNull, reason: q.name);
    }
    final sansDm = [for (final a in personnel) if (a['poste'] != 'Directeur Médical') a];
    expect(paiSignataire(sansDm, PaiQualite.directeurMedical), isNull);
    final dmInactif = [
      for (final a in personnel) if (a['poste'] == 'Directeur Médical') {...a, 'statut': 'inactif'} else a
    ];
    expect(paiSignataire(dmInactif, PaiQualite.directeurMedical), isNull);
    final dmArchive = [
      for (final a in personnel) if (a['poste'] == 'Directeur Médical') {...a, 'statut': 'archive'} else a
    ];
    expect(paiSignataire(dmArchive, PaiQualite.directeurMedical), isNull);
  });

  test('un changement de titulaire ne demande aucune reprogrammation : le nouveau nom est lu', () {
    final autre = [
      for (final a in personnel) if (a['poste'] == 'Comptable') {...a, 'nomComplet': 'NOUVEAU Comptable'} else a
    ];
    expect(paiSignataire(autre, PaiQualite.comptable), 'NOUVEAU Comptable');
    expect(paiSignataireLibelle(autre, PaiQualite.comptable, 'Le Comptable'), 'NOUVEAU Comptable, Le Comptable');
    expect(paiSignataireLibelle(const [], PaiQualite.comptable, 'Le Comptable'), 'Le Comptable');
  });
}
