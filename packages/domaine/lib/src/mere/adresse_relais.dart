/// Lot PETITES-CORR, étape 4 : l'adresse du RELAIS saisie à l'activation de la mère ne peut pas être celle de CE poste sur le port du service de la mère.
///
/// Cas réel (capture de la Direction) : `192.168.8.101:9000`, l'adresse de la machine, saisie à la place de l'adresse du site du relais web. Le poste
/// envoyait la requête à son propre service et affichait l'erreur technique brute. La règle refuse AVANT toute requête, en nommant le motif et le geste.
/// Elle est pure : le port du service de la mère et les adresses de la machine sont des paramètres, jamais des constantes. Un relais d'essai local sur
/// un AUTRE port n'est pas touché.
library;

/// Un refus nommé : un code, le motif en français, le geste de correction.
class RefusAdresseRelais {
  const RefusAdresseRelais(this.code, this.motif, this.geste);
  final String code;
  final String motif;
  final String geste;
}

/// `null` si l'adresse est acceptable, sinon le refus. [adressesLocales] : les adresses des interfaces réseau de la machine (injectées).
RefusAdresseRelais? refusAdresseRelaisLocale({required String adresse, required int portMere, required Set<String> adressesLocales}) {
  var s = adresse.trim();
  if (s.isEmpty) return null;
  if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(s)) s = 'https://$s';
  final uri = Uri.tryParse(s);
  if (uri == null || uri.host.isEmpty) return null;
  final port = uri.hasPort ? uri.port : (uri.scheme == 'http' ? 80 : 443);
  if (port != portMere) return null;
  final hote = uri.host.toLowerCase();
  final estCePoste = hote == 'localhost' || hote == '::1' || RegExp(r'^127\.\d{1,3}\.\d{1,3}\.\d{1,3}$').hasMatch(hote) || adressesLocales.contains(hote);
  if (!estCePoste) return null;
  return RefusAdresseRelais(
    'relais_adresse_de_la_mere',
    'Cette adresse est celle de la mère (le service de synchronisation de cet ordinateur : $hote:$port), pas celle du relais web.',
    'Saisir l’adresse du site du relais web.',
  );
}
