// LE VISA DU CHEF DE SERVICE (Direction, 07/12/2026) : activable (désactivé par défaut), geste réservé lié au service de l'agent, refus nommés.
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

void main() {
  const postes = <Map<String, Object?>>[
    {'id': 'P1', 'statut': 'actif', 'poste': 'Chef du laboratoire', 'chef': true, 'titulaire': 'ESSAI Biologiste'},
    {'id': 'P2', 'statut': 'actif', 'poste': 'Laborantin', 'chef': false, 'titulaire': 'ESSAI Technicien'},
  ];
  const personnel = <Map<String, Object?>>[
    {'id': 'A1', 'statut': 'actif', 'nom': 'ESSAI', 'prenom': 'Biologiste', 'service': 'Laboratoire'},
    {'id': 'A2', 'statut': 'actif', 'nom': 'ESSAI', 'prenom': 'Technicien', 'service': 'Laboratoire'},
  ];

  test('le paramètre existe, désactivé par défaut, au registre (famille « validations »)', () {
    final d = definitionDeParametre(visaCleActif);
    expect(d, isNotNull);
    expect(d!.defaut, false);
    expect(d.famille, 'validations');
  });

  test('le geste réservé existe et n’est accordé à personne d’origine', () {
    expect(gesteReserve(gesteViserService), isNotNull);
    expect(gestesOrigine().rolesAvec(gesteViserService, const ['admin', 'direction', 'da', 'rh', 'comptable', 'biologiste']), isEmpty);
  });

  test('le chef du service vise ; refus nommés : sans le geste, pas chef, sans service, déjà visé', () {
    RefusVisaService? viser(String agent, {bool geste = true, String service = 'Laboratoire', Map<String, Object?> piece = const {}}) =>
        visaRefusViser(detientGeste: geste, agent: agent, service: service, piece: piece, personnel: personnel, postes: postes);
    expect(viser('ESSAI Biologiste'), isNull);
    expect(viser('ESSAI Biologiste', geste: false)!.code, visaCodeGesteRequis);
    expect(viser('ESSAI Technicien')!.code, visaCodePasChef);
    expect(viser('ESSAI Biologiste', service: 'Maternité')!.code, visaCodePasChef, reason: 'chef d’un AUTRE service');
    expect(viser('ESSAI Biologiste', service: '')!.code, visaCodeSansService);
    expect(viser('ESSAI Biologiste', piece: const {'visaServicePar': 'X'})!.code, visaCodeDejaVise);
    expect(visaChamps(agent: 'ESSAI Biologiste', service: 'Laboratoire', instant: '2026-12-07T10:00:00'), containsPair('visaServicePar', 'ESSAI Biologiste'));
  });

  test('la validation finale attend le visa seulement quand il est actif, et seulement sur les pièces concernées', () {
    expect(visaRefusValidationFinale(actif: false, collection: 'besoins', piece: const {}), isNull);
    expect(visaRefusValidationFinale(actif: true, collection: 'besoins', piece: const {})!.code, visaCodeRequis);
    expect(visaRefusValidationFinale(actif: true, collection: 'conges', piece: const {'visaServicePar': 'ESSAI Biologiste'}), isNull);
    expect(visaRefusValidationFinale(actif: true, collection: 'factures', piece: const {}), isNull);
  });
}
