import 'package:sigh_domaine/sigh_domaine.dart' show RefusMaj;

import '../donnees/persistance.dart';

/// LA CLÉ DE CHIFFREMENT AU DÉMARRAGE (Direction, 30/11/2026, REMPLACE l'écran « clé de chiffrement de la clinique » du lot MAJ) : plus aucun écran de clé au démarrage. Un poste dont le fichier
/// `cle-poste.bin` est absent la crée EN SILENCE ([assurerClePoste]) ; elle reste dans le dossier des données, hors de la base, jamais envoyée au relais. La restauration de la clé d'une clinique existante (poste
/// remplacé) se fait depuis l'administration (écran « Restaurer la clé de la clinique »), et l'administration rappelle de sauvegarder la clé hors de la machine : sans elle, les données et les sauvegardes sont illisibles.
RefusMaj refusCle(Object e) {
  final m = e is StateError ? e.message : '$e';
  if (m.contains('Phrase de passe incorrecte')) {
    return const RefusMaj('CLE_PHRASE_INCORRECTE', 'La phrase de passe est incorrecte, ou la sauvegarde de clé est altérée.', 'Ressaisir la phrase de passe ; sans elle la clé ne se restaure pas (copie papier de la clinique sous scellé)');
  }
  if (m.contains('pas une sauvegarde de clé')) {
    return const RefusMaj('CLE_FICHIER_INVALIDE', 'Ce fichier n’est pas une sauvegarde de clé SIGH.', 'Choisir le fichier .cle exporté par « Sauvegarder la clé de chiffrement »');
  }
  return RefusMaj('CLE_RESTAURATION_REFUSEE', m, 'Aucune clé n’a été écrite ; vérifier le fichier et la phrase de passe');
}

/// Le fichier de clé est-il absent ?
bool cleAbsente(String chemin) => !CleLocale(chemin).existe();

/// Garantit la clé du poste : la crée si elle manque, sans rien demander ; ne touche jamais une clé existante. Rend `true` quand elle vient d'être créée.
Future<bool> assurerClePoste(CleLocale cle) async {
  final neuve = !cle.existe();
  await cle.obtenir();
  return neuve;
}
