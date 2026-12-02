/// LES RÉGLAGES DE L'APPAIRAGE ET DES DEMANDES D'ACCÈS (lot ACCES, portage du 29/11/2026), famille « mere » : une valeur DATÉE en base, un défaut SEMÉ, jamais une constante du code.
/// Valeurs d'attente reprises de SIGH-CBG (décision de la Direction de cette clinique du 24/11/2026), PROPOSITIONS à valider par la Direction de CNT. Rien ne part vers un téléphone.
library;

import '../mere/demande_acces.dart' show daCleMaxEnAttente, daCleCadenceParMinute, daCleRelanceDelaiMinutes, daCleRappelIntervalleMinutes, daCleRappelReportMinutes;
import '../mere/reprise_poste_regles.dart'
    show cleValiditeCodeAppairage, cleCheminFileul, cleFenetreRelaisFileul, cleTrancheRelaisFileul, cheminsFileul, cheminFileulRelais, cheminFileulLocal, cheminFileulLesDeux;
import 'parametres.dart';

const String _proposition = 'Proposition à valider par la Direction (portage du lot « demandes d\'accès et appairage », 29/11/2026)';

DefinitionParametre _entier(String cle, int defaut, int min, int max, String libelle, String aide, String appliquePar) => DefinitionParametre(
      cle: cle,
      famille: 'mere',
      type: TypeParametre.entier,
      defaut: defaut,
      min: min,
      max: max,
      libelle: libelle,
      aide: '$aide Valeur proposée, à valider par la Direction. Entier de $min à $max ; hors bornes, la valeur d\'attente ($defaut) s\'applique. Se règle par une nouvelle version datée.',
      source: _proposition,
      branche: true,
      appliquePar: appliquePar,
    );

final List<DefinitionParametre> definitionsAppairage = [
  // Un code d'appairage reste valable SANS limite de durée par défaut (0), à usage unique et annulable ; une durée en minutes le fait expirer.
  DefinitionParametre(
    cle: cleValiditeCodeAppairage,
    famille: 'mere',
    type: TypeParametre.entier,
    defaut: 0,
    min: 0,
    max: 10080,
    libelle: 'Appairage : durée de validité d\'un code (minutes ; 0 = sans expiration)',
    aide: 'Un code d\'appairage (poste, mobile, reprise d\'un poste) est à usage unique. À 0, il n\'expire jamais mais reste annulable depuis « Appareils et appairage » ; au-dessus de 0, il expire après cette durée. La mère renvoie la durée réglée avec chaque code émis et les écrans la lisent, ils ne l\'écrivent jamais. Entier de 0 à 10080 ; hors bornes, la valeur d\'attente (0) s\'applique. Se règle par une nouvelle version datée ; un code déjà émis garde l\'échéance qu\'il a reçue.',
    source: _proposition,
    branche: true,
    appliquePar: 'Mère (émission des codes d\'appairage) et écrans d\'appairage',
  ),
  _entier(daCleMaxEnAttente, 20, 1, 500, 'Demandes d\'accès : nombre maximal en attente',
      'Au-delà de ce nombre de demandes en attente (tous postes confondus), la mère refuse les nouvelles demandes en le disant (TROP_DE_DEMANDES).', 'Mère (demandes d\'accès des postes fileuls)'),
  _entier(daCleCadenceParMinute, 30, 5, 600, 'Demandes d\'accès : enveloppes reçues d\'une même adresse par minute',
      'Au-delà de ce nombre d\'enveloppes (dépôt, interrogation, annulation) reçues d\'une même adresse en une minute, la mère répond « trop de demandes, patienter une minute ».',
      'Mère (demandes d\'accès des postes fileuls)'),
  _entier(daCleRelanceDelaiMinutes, 30, 5, 1440, 'Demande d\'accès : délai minimal entre deux relances du poste demandeur (minutes)',
      'Un poste en attente de rattachement peut « Relancer l\'administrateur » au plus une fois par ce délai ; plus tôt, la relance est refusée en le disant (RELANCE_TROP_RAPPROCHEE).',
      'Mère (relance des demandes d\'accès des postes fileuls)'),
  _entier(daCleRappelIntervalleMinutes, 60, 5, 1440, 'Demandes d\'accès en attente : intervalle de l\'alerte de rappel (minutes)',
      'Tant que des demandes attendent une décision, l\'alerte « N demandes d\'accès attendent votre décision » s\'ouvre à l\'ouverture de session de qui gère l\'appairage, puis à cet intervalle. Elle n\'est jamais bloquante.',
      'Poste mère (alerte de rappel des demandes d\'accès)'),
  _entier(daCleRappelReportMinutes, 120, 5, 1440, 'Demandes d\'accès en attente : report de l\'alerte « Plus tard » (minutes)',
      'Le bouton « Plus tard » de l\'alerte de rappel la repousse de ce délai.', 'Poste mère (alerte de rappel des demandes d\'accès)'),
  // ADR-0010 (portage du 29/11/2026) : le chemin des postes fileuls vers la mère se règle ici, jamais dans le code du poste.
  DefinitionParametre(
    cle: cleCheminFileul,
    famille: 'mere',
    type: TypeParametre.choix,
    choix: cheminsFileul,
    libellesChoix: {cheminFileulRelais: 'Par le relais', cheminFileulLocal: 'Réseau local seul', cheminFileulLesDeux: 'Réseau local quand la mère répond, relais sinon'},
    defaut: cheminFileulLesDeux,
    libelle: 'Synchronisation : chemin des postes fileuls vers la mère',
    aide: 'Les deux (défaut) : le poste synchronise directement avec la mère quand elle répond sur le réseau de la clinique ; sinon il passe par le relais, puis revient au réseau local dès qu\x27il redevient possible. Une seule file : aucun doublon, aucune perte au basculement. Par le relais : relais seul. Réseau local seul : jamais le relais. Un poste appairé sans relais reste sur le réseau local. Valeur proposée, à valider par la Direction. Se règle par une nouvelle version datée ; les postes la lisent à leur prochain échange.',
    source: _proposition,
    branche: true,
    appliquePar: 'Poste fileul (moteur de synchronisation)',
  ),
  _entier(cleFenetreRelaisFileul, 20, 2, 500, 'Synchronisation par le relais : enveloppes d\x27avance par poste fileul',
      'La mère ne dépose pas au relais plus de ce nombre d\x27enveloppes qu\x27un poste fileul n\x27a pas encore relevées : un poste éteint longtemps ne remplit pas l\x27espace du relais.', 'Mère (pont vers le relais)'),
  _entier(cleTrancheRelaisFileul, 300, 20, 500, 'Synchronisation par le relais : opérations par tranche (poste fileul)',
      'Le premier téléchargement d\x27un poste fileul par le relais part en tranches de ce nombre d\x27opérations au plus, compressées puis chiffrées. Un hébergement mutualisé borne la taille d\x27une requête : une tranche trop grosse est refusée par le relais.', 'Mère (pont vers le relais)'),
];
