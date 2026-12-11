/// M3 — L'ÉTAT D'UN LIT (Direction, 06/12/2026) : « à nettoyer » après une sortie, « hors service » pour une maintenance, « fin de bionettoyage » pour le rendre.
///
/// L'état est porté par la fiche du lit (collection `lits`, champ `etat`) ; un lit sans état est DISPONIBLE (le comportement d'avant). Un lit occupé se lit sur les admissions,
/// jamais ici. Un lit à nettoyer ou hors service ne reçoit pas d'admission : le refus se nomme (code, motif, geste). Rien n'est supprimé : chaque changement garde son auteur,
/// son instant et, pour la mise hors service, son motif.
library;

typedef FicheLit = Map<String, Object?>;

const hosLitDisponible = 'disponible';
const hosLitANettoyer = 'a_nettoyer';
const hosLitHorsService = 'hors_service';

class HosEtatLit {
  const HosEtatLit(this.code, this.libelle, this.ton);
  final String code;
  final String libelle;
  final String ton;
}

const hosEtatsLit = [
  HosEtatLit(hosLitDisponible, 'Disponible', 'success'),
  HosEtatLit(hosLitANettoyer, 'À nettoyer', 'info'),
  HosEtatLit(hosLitHorsService, 'Hors service', 'neutral'),
];

/// L'état d'un lit LIBRE : celui de sa fiche, disponible à défaut (fiche absente, état inconnu).
HosEtatLit hosEtatDuLit(FicheLit? lit) => hosEtatsLit.firstWhere((e) => e.code == lit?['etat'], orElse: () => hosEtatsLit.first);

/// Un refus sur un lit : ce qui est refusé, pourquoi, et le geste qui corrige.
class RefusLit implements Exception {
  const RefusLit(this.code, this.motif, this.geste);
  final String code;
  final String motif;
  final String geste;
  String get message => '$motif $geste ($code)';
  @override
  String toString() => message;
}

String _iso(DateTime d) => d.toUtc().toIso8601String();

/// Le refus d'une admission sur un lit qui n'est pas disponible, ou `null`.
RefusLit? hosRefusLitNonDisponible(String libelle, FicheLit? lit) => switch (hosEtatDuLit(lit).code) {
      hosLitANettoyer => RefusLit('LIT_A_NETTOYER', 'Le lit $libelle est à nettoyer : il n’a pas été rendu depuis la dernière sortie.',
          'Enregistrer la fin du bionettoyage au plan des lits, ou choisir un autre lit.'),
      hosLitHorsService => RefusLit('LIT_HORS_SERVICE', 'Le lit $libelle est hors service${'${lit?['horsServiceMotif'] ?? ''}'.isEmpty ? '' : ' (${lit!['horsServiceMotif']})'}.',
          'Choisir un autre lit, ou remettre celui-ci en service au plan des lits.'),
      _ => null,
    };

/// La sortie d'un patient : son lit est À NETTOYER. Un lit hors service le reste.
FicheLit hosPatchLitANettoyer(FicheLit? lit, String agent, DateTime maintenant, {Object? admissionId}) => hosEtatDuLit(lit).code == hosLitHorsService
    ? const {}
    : {'etat': hosLitANettoyer, 'aNettoyerDepuis': _iso(maintenant), 'aNettoyerPar': agent, 'derniereAdmissionId': admissionId};

/// « Fin de bionettoyage » : le lit redevient disponible ; qui l'a rendu et quand restent écrits.
FicheLit hosPatchFinBionettoyage(String libelle, FicheLit? lit, String agent, DateTime maintenant) {
  if (hosEtatDuLit(lit).code != hosLitANettoyer) {
    throw RefusLit('LIT_PAS_A_NETTOYER', 'Le lit $libelle n’est pas à nettoyer (${hosEtatDuLit(lit).libelle.toLowerCase()}).', 'Aucun geste.');
  }
  return {'etat': hosLitDisponible, 'nettoyeLe': _iso(maintenant), 'nettoyePar': agent};
}

/// « Mettre hors service » : motif obligatoire ; refusé sur un lit occupé (le patient se transfère d'abord).
FicheLit hosPatchLitHorsService(String libelle, FicheLit? lit, {required bool occupe, required String motif, required String agent, required DateTime maintenant}) {
  if (occupe) {
    throw RefusLit('LIT_OCCUPE', 'Le lit $libelle est occupé.', 'Faire sortir ou transférer le patient avant de mettre le lit hors service.');
  }
  if (hosEtatDuLit(lit).code == hosLitHorsService) {
    throw RefusLit('LIT_DEJA_HORS_SERVICE', 'Le lit $libelle est déjà hors service.', 'Aucun geste.');
  }
  if (motif.trim().isEmpty) {
    throw const RefusLit('MOTIF_REQUIS', 'La mise hors service demande un motif.', 'Écrire la raison (maintenance, panne, travaux).');
  }
  return {'etat': hosLitHorsService, 'horsServiceMotif': motif.trim(), 'horsServiceDepuis': _iso(maintenant), 'horsServicePar': agent, 'etatAvantHorsService': hosEtatDuLit(lit).code};
}

/// « Remettre en service » : le lit sort de maintenance À NETTOYER (il se rend par la fin du bionettoyage, comme après une sortie).
FicheLit hosPatchLitRemisEnService(String libelle, FicheLit? lit, String agent, DateTime maintenant) {
  if (hosEtatDuLit(lit).code != hosLitHorsService) {
    throw RefusLit('LIT_PAS_HORS_SERVICE', 'Le lit $libelle n’est pas hors service.', 'Aucun geste.');
  }
  return {'etat': hosLitANettoyer, 'aNettoyerDepuis': _iso(maintenant), 'aNettoyerPar': agent, 'remisEnServiceLe': _iso(maintenant), 'remisEnServicePar': agent};
}
