/// LES ÉTATS D'UN DÉPÔT DE TÉLÉPHONE (parité CBG, 29/11/2026) : ce qu'un téléphone dépose (une décision signée de la Direction, un « Fait » ou un « Administrer » du soignant) porte un
/// ÉTAT que SEULE la mère écrit : « déposée » tant qu'elle n'a rien appliqué, puis son verdict. Les noms sont ceux de `demande_validation.dart` (`deposee`, `appliquee`, `refusee`) plus
/// `sans_effet` (déjà fait). Un téléphone ne pose jamais un champ de verdict : la mère les retire à l'arrivée ([valChampsVerdictDepot]).
library;

const String valDepotDeposee = 'deposee';
const String valDepotAppliquee = 'appliquee';
const String valDepotSansEffet = 'sans_effet';
const String valDepotRefusee = 'refusee';

/// Les champs que seule la mère écrit sur un dépôt.
const List<String> valChampsVerdictDepot = ['etat', 'resultatCode', 'resultatMotif', 'resultatGeste', 'traiteLe', 'traitePar', 'signeLe', 'appliqueLe'];
