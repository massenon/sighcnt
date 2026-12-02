// LES REFUS DE L'ACTIVATION, DITS EN FRANÇAIS COURANT (manuel « Configuration du poste mère et des postes fileuls », 3.5 et 2.11) : un relais muet, un site qui n'est pas le relais,
// un secret refusé. Chaque refus porte son CODE NOMMÉ ; le message ne cite jamais le texte d'une exception technique.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sigh_poste/mere/activation.dart';

Future<ActivationRefusee> _refus(http.Client client) async {
  final r = RelaisMereHttp(base: Uri.parse('https://relais.exemple.test'), secretMere: 'secret-de-la-mere-assez-long-pour-essai', client: client);
  try {
    await r.activer(uuid: 'u-1', etiquette: 'Poste principal', remplacer: false);
  } on ActivationRefusee catch (e) {
    return e;
  }
  fail('le refus attendu n’a pas été levé');
}

void main() {
  test('relais qui ne répond pas : relais_injoignable, message du manuel, sans le texte de l’exception', () async {
    final e = await _refus(MockClient((_) async => throw const SocketException('Connection refused (OS Error: 10061)')));
    expect(e.code, 'relais_injoignable');
    expect(e.motif, startsWith('Le relais n’a pas répondu : l’activation exige de le joindre (une seule mère par clinique).'));
    expect(e.motif, contains('Vérifiez l’adresse du relais (sans « https:// ») et la connexion Internet de ce poste.'));
    expect(e.motif, isNot(contains('10061')), reason: 'aucun texte technique d’exception');
    expect(e.motif, isNot(contains('SocketException')));
  });

  test('un site qui répond autre chose que du JSON du relais : relais_refuse, « ce n’est probablement pas le relais web »', () async {
    final e = await _refus(MockClient((_) async => http.Response('<html><body>Bienvenue</body></html>', 404)));
    expect(e.code, 'relais_refuse');
    expect(e.motif, contains('ce n’est probablement pas le relais web'));
    expect(e.motif, isNot(contains('html')));
  });

  test('le secret de la mère refusé par le relais : secret_invalide, « Le secret de la mère est refusé par le relais. »', () async {
    final e = await _refus(MockClient((_) async => http.Response('{}', 403)));
    expect(e.code, 'secret_invalide');
    expect(e.motif, 'Le secret de la mère est refusé par le relais.');
  });

  test('une mère déjà déclarée : le refus du relais garde son code, son motif et son geste (mere_deja_active)', () async {
    final e = await _refus(MockClient((_) async => http.Response.bytes(
        utf8.encode('{"code":"mere_deja_active","motif":"Une mère est déjà déclarée : Poste du bureau.","geste":"Arrêter d’abord l’ancienne mère.","etiquette_actuelle":"Poste du bureau","silencieuse":false}'),
        409,
        headers: {'content-type': 'application/json; charset=utf-8'})));
    expect(e.code, 'mere_deja_active');
    expect(e.etiquetteActuelle, 'Poste du bureau');
    expect(e.silencieuse, isFalse);
    expect(e.geste, 'Arrêter d’abord l’ancienne mère.');
  });
}
