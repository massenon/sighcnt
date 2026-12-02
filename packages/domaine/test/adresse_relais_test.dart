import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

/// Lot PETITES-CORR, étape 4 : l'adresse du relais ne peut pas être celle de CE poste sur le port du service de la mère. La règle est pure : les adresses
/// de la machine et le port sont des PARAMÈTRES, jamais écrits dans la règle.
void main() {
  const interfaces = {'192.168.8.101', '10.0.0.5'};
  RefusAdresseRelais? juger(String adresse, {int port = 9000, Set<String> locales = interfaces}) =>
      refusAdresseRelaisLocale(adresse: adresse, portMere: port, adressesLocales: locales);

  test('localhost, 127.x et ::1 sur le port de la mère : refus nommé avec le geste', () {
    for (final a in ['http://localhost:9000', 'http://127.0.0.1:9000', 'http://127.0.0.2:9000', 'http://[::1]:9000']) {
      final r = juger(a);
      expect(r, isNotNull, reason: a);
      expect(r!.code, 'relais_adresse_de_la_mere');
      expect(r.motif, contains('celle de la mère'));
      expect(r.geste, contains('adresse du site du relais web'));
    }
  });

  test('l’adresse d’une interface réseau de la machine (192.168.8.101:9000, la capture de la Direction) : refus', () {
    expect(juger('http://192.168.8.101:9000')?.code, 'relais_adresse_de_la_mere');
    expect(juger('192.168.8.101:9000')?.code, 'relais_adresse_de_la_mere', reason: 'sans schéma, comme on la tape');
  });

  test('une adresse distante, ou un autre port (relais local d’essai), n’est pas touchée', () {
    expect(juger('https://sighcnt.nassieratoo.com'), isNull);
    expect(juger('http://192.168.8.200:9000'), isNull, reason: 'une autre machine');
    expect(juger('http://127.0.0.1:8099'), isNull, reason: 'relais d’essai sur un autre port');
    expect(juger('http://192.168.8.101:8099'), isNull);
  });

  test('le port de la mère est lu du paramètre : 9100 refuse 9100 et laisse 9000', () {
    expect(juger('http://127.0.0.1:9100', port: 9100)?.code, 'relais_adresse_de_la_mere');
    expect(juger('http://127.0.0.1:9000', port: 9100), isNull);
  });

  test('un relais sans port explicite vaut 80 ou 443 : jamais le port de la mère', () {
    expect(juger('https://127.0.0.1'), isNull);
    expect(juger('http://localhost', port: 80)?.code, 'relais_adresse_de_la_mere');
  });

  test('une adresse illisible n’est pas jugée ici (le contrôle de forme existe ailleurs)', () {
    expect(juger(''), isNull);
    expect(juger('pas une adresse'), isNull);
  });
}
