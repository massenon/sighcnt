import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sigh_poste/kit/kit.dart';
import 'package:sigh_poste/mere/client_mere.dart';
import 'package:sigh_poste/mere/console.dart';

import 'console_test.dart' show FauxService;

/// Reprise sighcbg R92 : un code d'appairage émis est TOUJOURS affiché, même si la console est reconstruite pendant l'attente de l'émission
/// (un code de téléphone attend le relais ; le code est déjà consommé, un affichage sauté le perdrait sans un mot).
void main() {
  testWidgets('R92 : la console est retirée de l’écran pendant l’émission du code d’un mobile : le code et la clé s’affichent quand même', (t) async {
    final f = FauxService();
    final reponse = Completer<void>();
    final delegue = f.client();
    final client = MockClient((req) async {
      if (req.url.path == '/admin/code-mobile') await reponse.future;
      return http.Response.fromStream(await delegue.send(http.Request(req.method, req.url)..headers.addAll(req.headers)..body = req.body));
    });
    final affiche = ValueNotifier(true);
    t.view.physicalSize = const Size(1400, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    await t.pumpWidget(MaterialApp(
      home: ValueListenableBuilder<bool>(
        valueListenable: affiche,
        builder: (_, v, __) => v
            ? ConsoleMere(
                client: ClientMere(base: Uri.parse('http://mere.test'), secretAdmin: 'secret', client: client),
                intervalle: const Duration(hours: 1),
                maintenant: () => DateTime.fromMillisecondsSinceEpoch(61000),
              )
            : const Scaffold(body: Text('Autre écran')),
      ),
    ));
    await t.pumpAndSettle();
    await t.tap(find.text('Appareils'));
    await t.pumpAndSettle();
    await t.tap(find.text('Appairer un mobile'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Dr Yeni');
    await t.tap(find.text('Générer le code'));
    await t.pump();
    // L'émission attend le relais : la console est reconstruite (retirée) pendant ce temps.
    affiche.value = false;
    await t.pumpAndSettle();
    expect(find.text('Autre écran'), findsOneWidget);
    reponse.complete();
    await t.pumpAndSettle();
    expect(find.text('MOBI9999'), findsOneWidget, reason: 'le code émis doit s’afficher même si la console n’est plus montée');
    expect(find.text('Y2xlLWRlLWNsaW5pcXVl'), findsOneWidget);
    ToastsSigh.viderPourTests();
  });
}
