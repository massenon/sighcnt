/// LES RÉGLAGES DE LA CAISSE PAR SESSIONS (lot SESS-CAISSE, PRD EX-03, EX-07, EX-12, EX-26 ; port adapté de SIGH-CBG) : une valeur DATÉE en base, un défaut SEMÉ, jamais une constante du code.
/// Les seuils sont VIDES par défaut (0 : « non évalué », dit à l'écran, jamais un zéro qui protégerait quelque chose) ; les comptes sont des graines « à valider » par le comptable. Rien ne part vers
/// un téléphone.
library;

import '../caisse/comptes_caisse.dart';
import 'parametres.dart';

const String _attenteCaisse = 'Proposition à valider (session de caisse) : valeur d’attente, à valider par la Direction ou le comptable';

const String cleCaisseFondFixe = 'caisse.fondDeCaisseFixe';
const String cleCaisseReserveLiquidite = 'caisse.reserveLiquidite';
const String cleCaisseCompteCoffre = 'caisse.compteCoffre';
const String cleCaisseSeuilEcartOuverture = 'caisse.seuilEcartOuverture';
const String cleCaisseSeuilEcartCloture = 'caisse.seuilEcartCloture';
const String cleCaisseSessionObligatoire = 'caisse.sessionObligatoire';

/// Durée (jours) pendant laquelle une pro-forma réserve le stock ; 0 (défaut semé) : aucune mention imprimée. Modèle : « NB » de la pro-forma du fournisseur, sans sa clause de décharge.
const String cleCaisseProformaReservationJours = 'caisse.proformaReservationJours';

/// La mention de réservation imprimée au pied d'une pro-forma, ou `null` quand le réglage vaut 0 (jamais une durée inventée). Libellé : proposition à valider par la Direction.
String? mentionReservationProforma(int jours) => jours <= 0
    ? null
    : 'NB : les prestations et produits sont disponibles à la date d’établissement de la facture pro-forma et peuvent être réservés sur demande pour une durée de $jours jours à compter de la date de confirmation du devis.';

/// Les définitions de la caisse par sessions.
final List<DefinitionParametre> caisseSessionDefinitions = [
  DefinitionParametre(
    cle: cleCaisseProformaReservationJours,
    famille: 'caisse',
    type: TypeParametre.entier,
    defaut: 0,
    min: 0,
    max: 365,
    libelle: 'Pro-forma : durée de réservation du stock (jours)',
    aide: '0 (défaut) : aucune mention. Au-delà, la pro-forma imprime que les prestations et produits peuvent être réservés sur demande pendant ce nombre de jours à compter de la confirmation du devis. Entier de 0 à 365 ; libellé de la mention à valider par la Direction.',
    source: 'Proposition à valider (exemplaire de facture SoBAPS, pro-forma 26BNA00031 : « 15 jours » est la condition du fournisseur, non reprise comme valeur de la clinique)',
    branche: true,
    appliquePar: 'Impression de la pro-forma (m8)',
  ),
  DefinitionParametre(
    cle: cleCaisseSessionObligatoire,
    famille: 'caisse',
    type: TypeParametre.booleen,
    defaut: true,
    libelle: 'Pas d’encaissement ni de facturation sans session de caisse ouverte',
    aide: 'Oui (par défaut, décision de la Direction) : sans session ouverte à son nom et à son poste, le caissier n’a aucune commande de facturation ni d’encaissement, et le moteur refuse (SESSION_CAISSE_ABSENTE). Non : la caisse fonctionne sans session (usage de transition, à motiver).',
    source: _attenteCaisse,
    branche: true,
    appliquePar: 'Facturation, encaissement et vente de la pharmacie (m8)',
  ),
  DefinitionParametre(
    cle: cleCaisseFondFixe,
    famille: 'caisse',
    type: TypeParametre.entier,
    defaut: 0,
    min: 0,
    max: 100000000,
    libelle: 'Fond de caisse fixe à l’ouverture (FCFA)',
    aide: 'Le montant que le tiroir doit contenir à l’ouverture d’une session. 0 : aucun fond fixe, le fond déclaré est comparé au fond de caisse reporté de la clôture précédente du poste. L’écart est signalé dès l’ouverture, il ne bloque jamais l’ouverture.',
    source: _attenteCaisse,
    branche: true,
    appliquePar: 'Ouverture de caisse (m8)',
  ),
  DefinitionParametre(
    cle: cleCaisseSeuilEcartOuverture,
    famille: 'caisse',
    type: TypeParametre.entier,
    defaut: 0,
    min: 0,
    max: 100000000,
    libelle: 'Seuil d’alerte de l’écart d’ouverture (FCFA)',
    aide: 'Au-delà de ce montant (en valeur absolue), l’écart entre le fond déclaré et le fond de caisse reporté alerte la Directrice Administrative. 0 : non évalué, aucune alerte de seuil (l’écart est toujours dit et motivé).',
    source: _attenteCaisse,
    branche: true,
    appliquePar: 'Ouverture de caisse (m8)',
  ),
  DefinitionParametre(
    cle: cleCaisseSeuilEcartCloture,
    famille: 'caisse',
    type: TypeParametre.entier,
    defaut: 0,
    min: 0,
    max: 100000000,
    libelle: 'Seuil d’alerte de l’écart de clôture (FCFA)',
    aide: 'Au-delà de ce montant (en valeur absolue), l’écart de clôture alerte la Directrice Administrative. 0 : non évalué, aucune alerte de seuil (l’écart non nul est toujours motivé).',
    source: _attenteCaisse,
    branche: true,
    appliquePar: 'Clôture de caisse (m8)',
  ),
  DefinitionParametre(
    cle: cleCaisseReserveLiquidite,
    famille: 'caisse',
    type: TypeParametre.entier,
    defaut: 0,
    min: 0,
    max: 100000000,
    libelle: 'Réserve de liquidité de la caisse (FCFA)',
    aide: 'Les espèces que la caisse doit garder en plus des remboursements en attente avant que l’alerte « fond faible » se lève. 0 : non évalué, seule la couverture des remboursements en attente est contrôlée.',
    source: _attenteCaisse,
    branche: true,
    appliquePar: 'Remboursements à effectuer (m8)',
  ),
  DefinitionParametre(
    cle: cleCaisseCompteCoffre,
    famille: 'caisse',
    type: TypeParametre.texte,
    defaut: '',
    libelle: 'Compte du coffre (alimentation de caisse)',
    aide: 'Le compte comptable du coffre (classe 5, six chiffres), crédité quand le caissier est approvisionné (débit de la caisse). Vide tant que le comptable ne l’a pas arrêté : l’alimentation est alors refusée en le disant.',
    source: _attenteCaisse,
    branche: true,
    appliquePar: 'Alimentation de caisse (m8)',
  ),
  DefinitionParametre(
    cle: cleCaissePlusieursSessionsParGuichet,
    famille: 'caisse',
    type: TypeParametre.booleen,
    defaut: false,
    libelle: 'Plusieurs sessions de caisse par guichet',
    aide: 'Non (par défaut) : une session ouverte par agent et par guichet. Oui : un guichet peut porter plusieurs sessions, SEULEMENT si chacune porte son propre identifiant de tiroir (un tiroir = une session) pour garder la traçabilité des espèces.',
    source: _attenteCaisse,
    branche: true,
    appliquePar: 'Ouverture de caisse (m8)',
  ),
  DefinitionParametre(
    cle: cleCaisseCompteCreditPatient,
    famille: 'caisse',
    type: TypeParametre.texte,
    defaut: compteCreditPatientGraine,
    libelle: 'Compte du crédit patient (clients, avances et acomptes reçus)',
    aide: 'Le compte crédité quand la clinique garde un trop-perçu, débité quand le crédit se rend en espèces. Graine 4191 du plan SYSCOHADA, à valider par le comptable.',
    source: _attenteCaisse,
    branche: true,
    appliquePar: 'Trop-perçu et restitution du crédit patient (m8)',
  ),
  DefinitionParametre(
    cle: cleCaisseCompteAttenteEcart,
    famille: 'caisse',
    type: TypeParametre.texte,
    defaut: compteAttenteEcartGraine,
    libelle: 'Compte d’attente des écarts de caisse',
    aide: 'Où repose l’écart de caisse tant que le comptable ne l’a pas qualifié (manquant ou excédent). Graine 471 du plan SYSCOHADA, à valider par le comptable.',
    source: _attenteCaisse,
    branche: true,
    appliquePar: 'Clôture et qualification de l’écart de caisse (m8)',
  ),
  DefinitionParametre(
    cle: cleCaisseCompteEcartManquant,
    famille: 'caisse',
    type: TypeParametre.texte,
    defaut: compteEcartManquantGraine,
    libelle: 'Compte de charge d’un manquant de caisse',
    aide: 'Le compte débité quand le comptable qualifie un écart de manquant. Graine 658 (charges diverses), à valider par le comptable.',
    source: _attenteCaisse,
    branche: true,
    appliquePar: 'Régularisation d’un écart de caisse (m8)',
  ),
  DefinitionParametre(
    cle: cleCaisseCompteEcartExcedent,
    famille: 'caisse',
    type: TypeParametre.texte,
    defaut: compteEcartExcedentGraine,
    libelle: 'Compte de produit d’un excédent de caisse',
    aide: 'Le compte crédité quand le comptable qualifie un écart d’excédent. Graine 758 (produits divers), à valider par le comptable.',
    source: _attenteCaisse,
    branche: true,
    appliquePar: 'Régularisation d’un écart de caisse (m8)',
  ),
];
