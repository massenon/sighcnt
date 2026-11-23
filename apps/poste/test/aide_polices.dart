import 'dart:io';

import 'package:flutter/services.dart';

/// Charge les VRAIES polices (Inter, Lucide) dans un test : sans cela Flutter dessine tout en carrés « Ahem » et les
/// captures de comparaison visuelle (N3) ne disent rien.
Future<void> chargerPolices() async {
  final inter = FontLoader('Inter');
  for (final f in ['Regular', 'Medium', 'SemiBold', 'Bold', 'Italic']) {
    inter.addFont(Future.value(ByteData.view(
        File('assets/polices/Inter-$f.otf').readAsBytesSync().buffer)));
  }
  await inter.load();
  final mono = FontLoader('LiberationMono');
  for (final f in ['Regular', 'Bold']) {
    mono.addFont(Future.value(ByteData.view(
        File('assets/polices/pdf/LiberationMono-$f.ttf')
            .readAsBytesSync()
            .buffer)));
  }
  await mono.load();
  final lucide = FontLoader('packages/lucide_icons_flutter/Lucide');
  final cfg = File('.dart_tool/package_config.json').readAsStringSync();
  final m =
      RegExp(r'"name":\s*"lucide_icons_flutter",\s*"rootUri":\s*"([^"]+)"')
          .firstMatch(cfg)!;
  // Un rootUri est absolu (file:///C:/...) ou relatif au dossier du fichier (../ pour un paquet du depot).
  final racine = File('.dart_tool/package_config.json')
      .absolute
      .uri
      .resolve(m.group(1)!.endsWith('/') ? m.group(1)! : '${m.group(1)!}/')
      .toFilePath();
  lucide.addFont(Future.value(ByteData.view(
      File('${racine}assets/lucide.ttf').readAsBytesSync().buffer)));
  await lucide.load();
}
