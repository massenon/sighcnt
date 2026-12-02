/// LES SEMENCES DU RÉFÉRENTIEL DE NUMÉROTATION (parité SIGH-CBG, 29/11/2026) : une série par famille de pièce, au format EXACT que le code de SIGH-CNT écrivait avant ce lot.
///
/// Chaque ligne reprend le préfixe, la place et le format de l'année, le séparateur et la longueur du rang tels que les fabriques de CNT les écrivaient (`referenceSuivante`,
/// `matReferenceSuivante`, `referenceAnnuelle`, `_numeroDe`...) : aucune pièce existante ne change de numéro (RG-01, une pièce émise ne se renumérote jamais) et un test compare, série par
/// série, l'ancienne fabrique et la nouvelle sur les mêmes entrées (`numerotation_test.dart`). Toutes sont « à valider » : aucun document de la clinique ne fixe ces formats.
///
/// `remiseAnnuelle` reprend le comportement du code : vrai quand le rang se cherchait sous un préfixe millésimé (plus grand rang de l'année), faux sinon.
/// L'identifiant patient (RG-01, `CNT/[n°]/[année]`) a sa propre règle et ses plages : il n'est PAS une série d'ici.
/// Ajouter une série = ajouter sa ligne ici ; le code ne nomme jamais que son `code`.
library;

import 'numerotation.dart';

const _n = 'Format repris du code de CNT au 29/11/2026 (proposition à valider).';

/// Les séries dont le préfixe est PARTAGÉ avec un autre registre dans CNT (consultations et rendez-vous, demandes d'analyses et réactifs, dépenses et courriers départ) : la Direction de
/// CBG a retenu un préfixe PAR registre (17/11/2026) ; CNT garde le sien tant que la Direction de CNT n'a pas tranché (les numéros déjà émis ne changent pas dans les deux cas).
const _nPartage = 'Préfixe partagé avec un autre registre (comme avant ce lot) : proposition à valider, un préfixe propre à chaque registre est possible par une version datée.';

/// Les semences, dans l'ordre des modules.
const List<SerieNumerotation> seriesNumerotationSemence = [
  // M1 Patients & DMI
  SerieNumerotation(code: 'patients.constantes', libelle: 'Relevés de constantes', module: 'M1', prefixe: 'CST', largeur: 5, note: _n),
  SerieNumerotation(code: 'patients.fiches-reference', libelle: 'Fiches de référence', module: 'M1', prefixe: 'REF', largeur: 5, champ: 'numero', note: _n),
  SerieNumerotation(code: 'patients.contre-references', libelle: 'Contre-références', module: 'M1', prefixe: 'CRF', largeur: 5, note: _n),
  // M2 Consultations, imagerie
  SerieNumerotation(code: 'consultation.dossiers', libelle: 'Dossiers de consultation', module: 'M2', prefixe: 'DOS', largeur: 5, note: _n),
  SerieNumerotation(code: 'consultation.consultations', libelle: 'Consultations', module: 'M2', prefixe: 'C', separateur: '', largeur: 5, note: _nPartage),
  SerieNumerotation(code: 'agenda.rendezvous', libelle: 'Rendez-vous et venues', module: 'M2', prefixe: 'C', separateur: '', largeur: 5, note: _nPartage),
  SerieNumerotation(code: 'agenda.appels', libelle: 'Registre des appels', module: 'M2', prefixe: 'A', separateur: '', largeur: 5, note: _n),
  SerieNumerotation(code: 'consultation.factures', libelle: 'Factures de la prescription (consultation)', module: 'M2', prefixe: 'FP', annee: anneeLongue, largeur: 5, remiseAnnuelle: true, champ: 'numero', note: _n),
  SerieNumerotation(code: 'soins.prescriptions', libelle: 'Prescriptions de soins', module: 'M2', prefixe: 'PRS', largeur: 5, note: _n),
  SerieNumerotation(code: 'soins.administrations', libelle: 'Administrations de soins', module: 'M2', prefixe: 'ADM', largeur: 5, note: _n),
  SerieNumerotation(code: 'imagerie.demandes', libelle: 'Demandes d’imagerie', module: 'M2', prefixe: 'IME', largeur: 5, note: _n),
  SerieNumerotation(code: 'imagerie.comptes-rendus', libelle: 'Comptes rendus d’imagerie', module: 'M2', prefixe: 'IMG', largeur: 4, note: _n),
  // M3 Hospitalisation & bloc
  SerieNumerotation(code: 'hospitalisation.observations', libelle: 'Mises en observation', module: 'M3', prefixe: 'OBS', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, note: _n),
  SerieNumerotation(code: 'hospitalisation.admissions', libelle: 'Admissions', module: 'M3', prefixe: 'H', separateur: '', largeur: 5, note: _n),
  SerieNumerotation(code: 'hospitalisation.sorties-contre-avis', libelle: 'Sorties contre avis médical', module: 'M3', prefixe: 'SAM', separateur: '', largeur: 4, note: _n),
  SerieNumerotation(code: 'hospitalisation.glasgow', libelle: 'Scores de Glasgow', module: 'M3', prefixe: 'GCS', largeur: 4, note: _n),
  SerieNumerotation(code: 'hospitalisation.rapports', libelle: 'Rapports de surveillance', module: 'M3', prefixe: 'RAP', largeur: 4, note: _n),
  SerieNumerotation(code: 'hospitalisation.transfusions', libelle: 'Surveillances de transfusion', module: 'M3', prefixe: 'TRF', largeur: 4, note: _n),
  SerieNumerotation(code: 'bloc.cpa', libelle: 'Consultations pré-anesthésiques (CPA)', module: 'M3', prefixe: 'CPA', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, note: _n),
  SerieNumerotation(code: 'bloc.cra', libelle: 'Comptes rendus d’anesthésie (CRA)', module: 'M3', prefixe: 'CRA', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, note: _n),
  SerieNumerotation(code: 'bloc.cro', libelle: 'Comptes rendus opératoires (CRO)', module: 'M3', prefixe: 'CRO', largeur: 4, note: _n),
  SerieNumerotation(code: 'bloc.checklists', libelle: 'Check-listes du bloc', module: 'M3', prefixe: 'CKL', largeur: 4, note: _n),
  SerieNumerotation(code: 'bloc.interventions', libelle: 'Interventions programmées au bloc', module: 'M3', prefixe: 'INT', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, note: _n),
  SerieNumerotation(code: 'bloc.consentements', libelle: 'Consentements éclairés du bloc', module: 'M3', prefixe: 'CSE', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, note: _n),
  // M4 Maternité
  SerieNumerotation(code: 'maternite.partogrammes', libelle: 'Partogrammes', module: 'M4', prefixe: 'PARTO', largeur: 4, note: _n),
  SerieNumerotation(code: 'maternite.accouchements', libelle: 'Accouchements', module: 'M4', prefixe: 'ACC', largeur: 4, note: _n),
  SerieNumerotation(code: 'maternite.naissances', libelle: 'Naissances', module: 'M4', prefixe: 'NAI', largeur: 4, note: _n),
  SerieNumerotation(code: 'maternite.deces', libelle: 'Décès', module: 'M4', prefixe: 'DEC', largeur: 4, note: _n),
  SerieNumerotation(code: 'maternite.cpn', libelle: 'Consultations prénatales (CPN)', module: 'M4', prefixe: 'CPN', largeur: 4, note: _n),
  SerieNumerotation(code: 'maternite.cpon', libelle: 'Consultations postnatales (CPoN)', module: 'M4', prefixe: 'CPO', largeur: 4, note: _n),
  SerieNumerotation(code: 'maternite.planification', libelle: 'Planification familiale', module: 'M4', prefixe: 'PF', largeur: 4, note: _n),
  SerieNumerotation(code: 'maternite.sonu', libelle: 'Registre SONU', module: 'M4', prefixe: 'SONU', largeur: 4, note: _n),
  SerieNumerotation(code: 'maternite.ptme', libelle: 'PTME', module: 'M4', prefixe: 'PTME', largeur: 4, note: _n),
  SerieNumerotation(code: 'maternite.soins-curatifs', libelle: 'Soins curatifs de la maternité', module: 'M4', prefixe: 'SCM', largeur: 4, note: _n),
  SerieNumerotation(code: 'maternite.comptes-rendus', libelle: 'Comptes rendus de la maternité', module: 'M4', prefixe: 'CRM', largeur: 4, note: _n),
  // M5 Laboratoire & sang
  SerieNumerotation(code: 'labo.demandes', libelle: 'Demandes d’analyses', module: 'M5', prefixe: 'LAB', largeur: 5, note: _nPartage),
  SerieNumerotation(code: 'labo.reactifs', libelle: 'Codes des réactifs du laboratoire', module: 'M5', prefixe: 'LAB', largeur: 4, champ: 'code', note: _nPartage),
  SerieNumerotation(code: 'labo.donneurs', libelle: 'Donneurs de sang', module: 'M5', prefixe: 'DON', largeur: 4, note: _n),
  // M6 Pharmacie & stocks
  SerieNumerotation(code: 'stock.dispensations', libelle: 'Dispensations', module: 'M6', prefixe: 'DISP', largeur: 5, note: _n),
  SerieNumerotation(code: 'stock.transferts', libelle: 'Bons de transfert', module: 'M6', prefixe: 'TR', largeur: 5, note: _n),
  SerieNumerotation(code: 'stock.mouvements', libelle: 'Mouvements de stock', module: 'M6', prefixe: 'M', separateur: '', largeur: 6, note: _n),
  SerieNumerotation(code: 'stock.pertes', libelle: 'Pertes déclarées (mouvements)', module: 'M6', prefixe: 'MVT', largeur: 5, note: _n),
  SerieNumerotation(code: 'stock.inventaires', libelle: 'Inventaires', module: 'M6', prefixe: 'INV', largeur: 4, note: _n),
  // M7 Achats & fournisseurs
  SerieNumerotation(code: 'achats.besoins', libelle: 'Bons d’expression de besoins', module: 'M7', prefixe: 'BEB', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, note: _n),
  SerieNumerotation(code: 'achats.commandes', libelle: 'Bons de commande', module: 'M7', prefixe: 'BC', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, note: _n),
  SerieNumerotation(code: 'achats.livraisons', libelle: 'Bons de livraison', module: 'M7', prefixe: 'BL', largeur: 5, note: _n),
  // M8 Facturation & caisse
  SerieNumerotation(code: 'caisse.factures-tiers', libelle: 'Factures à une entreprise (tiers payeur)', module: 'M8', prefixe: 'FT', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, champ: 'numero', note: _n),
  SerieNumerotation(code: 'caisse.avoirs-tiers', libelle: 'Avoirs sur une facture à une entreprise', module: 'M8', prefixe: 'AVT', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, champ: 'numero', note: _n),
  SerieNumerotation(code: 'caisse.reglements-tiers', libelle: 'Règlements reçus des tiers payeurs', module: 'M8', prefixe: 'RGT', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, champ: 'numero', note: _n),
  SerieNumerotation(code: 'caisse.tiers-payeurs', libelle: 'Tiers payeurs (fiches)', module: 'M8', prefixe: 'TP', largeur: 3, note: _n),
  SerieNumerotation(code: 'caisse.sessions', libelle: 'Sessions de caisse (vacations)', module: 'M8', prefixe: 'SC', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, champ: 'numero', note: 'Série SC-AAAA-nnnn : un numéro provisoire au poste, le rang définitif est celui de la mère.'),
  SerieNumerotation(code: 'caisse.bons-retour', libelle: 'Bons de retour de caisse', module: 'M8', prefixe: 'BR', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, champ: 'numero', note: _n),
  SerieNumerotation(code: 'caisse.mouvements', libelle: 'Mouvements de caisse (remboursements, alimentations)', module: 'M8', prefixe: 'MC', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, champ: 'numero', note: _n),
  SerieNumerotation(code: 'caisse.factures', libelle: 'Factures normalisées', module: 'M8', prefixe: 'FN', annee: anneeLongue, largeur: 5, remiseAnnuelle: true, champ: 'numero', note: _n),
  SerieNumerotation(code: 'caisse.proformas', libelle: 'Factures pro-forma', module: 'M8', prefixe: 'PRO', annee: anneeLongue, largeur: 5, remiseAnnuelle: true, champ: 'numero', note: _n),
  SerieNumerotation(code: 'caisse.avoirs', libelle: 'Avoirs', module: 'M8', prefixe: 'AV', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, note: _n),
  SerieNumerotation(code: 'caisse.pieces', libelle: 'Pièces de caisse (journal CAI)', module: 'M8', prefixe: 'CAI', annee: anneeLongue, largeur: 5, remiseAnnuelle: true, champ: 'numero', note: _n),
  // M10 RH
  SerieNumerotation(code: 'rh.conges', libelle: 'Congés', module: 'M10', prefixe: 'CG', largeur: 4, note: _n),
  SerieNumerotation(code: 'rh.contrats', libelle: 'Contrats', module: 'M10', prefixe: 'CT', largeur: 4, note: _n),
  SerieNumerotation(code: 'rh.prestataires', libelle: 'Prestataires externes', module: 'M10', prefixe: 'PE', largeur: 4, note: _n),
  SerieNumerotation(code: 'rh.evaluations', libelle: 'Évaluations', module: 'M10', prefixe: 'EV', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, note: _n),
  SerieNumerotation(code: 'rh.evenements', libelle: 'Événements du personnel', module: 'M10', prefixe: 'EVT', largeur: 4, note: _n),
  SerieNumerotation(code: 'rh.recus-participation', libelle: 'Reçus de participation', module: 'M10', prefixe: 'REC-PART', largeur: 4, champ: 'recu', note: _n),
  SerieNumerotation(code: 'rh.securite-entretien', libelle: 'Matricules du personnel de sécurité et d’entretien', module: 'M10', prefixe: 'SE', largeur: 3, champ: 'matricule', note: _n),
  // M11 Paie
  SerieNumerotation(code: 'paie.bulletins', libelle: 'Bulletins de paie (registre)', module: 'M11', prefixe: 'BP', largeur: 5, note: _n),
  SerieNumerotation(code: 'paie.prets', libelle: 'Prêts', module: 'M11', prefixe: 'PRT', largeur: 4, note: _n),
  SerieNumerotation(code: 'paie.heures-sup', libelle: 'Heures supplémentaires', module: 'M11', prefixe: 'HS', largeur: 4, note: _n),
  SerieNumerotation(code: 'paie.avances', libelle: 'Avances sur salaire', module: 'M11', prefixe: 'AVS', largeur: 4, note: _n),
  SerieNumerotation(code: 'paie.pieces', libelle: 'Pièces de paie (journal SAL)', module: 'M11', prefixe: 'SAL', annee: anneeLongue, largeur: 5, remiseAnnuelle: true, champ: 'numero', note: _n),
  // M9 Assurances
  SerieNumerotation(code: 'assurances.reglements', libelle: 'Règlements des factures mères (journal BQ)', module: 'M9', prefixe: 'BQ', annee: anneeLongue, largeur: 5, remiseAnnuelle: true, champ: 'numero', note: _n),
  // M12 Comptabilité
  SerieNumerotation(code: 'compta.depenses', libelle: 'Dépenses', module: 'M12', prefixe: 'DEP', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, note: _nPartage),
  SerieNumerotation(code: 'compta.budgets', libelle: 'Budgets (par exercice)', module: 'M12', prefixe: 'BG', annee: anneeLongue, largeur: 3, remiseAnnuelle: true, note: _n),
  SerieNumerotation(code: 'compta.immobilisations', libelle: 'Immobilisations', module: 'M12', prefixe: 'IM', largeur: 3, note: _n),
  // M13 Administration, qualité
  SerieNumerotation(code: 'adm.courriers-arrivee', libelle: 'Courriers arrivée', module: 'M13', prefixe: 'ARR', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, note: _n),
  SerieNumerotation(code: 'adm.courriers-depart', libelle: 'Courriers départ', module: 'M13', prefixe: 'DEP', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, note: _nPartage),
  SerieNumerotation(code: 'adm.reunions', libelle: 'Réunions', module: 'M13', prefixe: 'RU', annee: anneeLongue, largeur: 3, remiseAnnuelle: true, note: _n),
  SerieNumerotation(code: 'adm.ambulance', libelle: 'Missions d’ambulance', module: 'M13', prefixe: 'AM', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, note: _n),
  SerieNumerotation(code: 'adm.materiel', libelle: 'Parc technique (équipements)', module: 'M13', prefixe: 'EQ', largeur: 3, note: _n),
  SerieNumerotation(code: 'qualite.enquetes', libelle: 'Enquêtes de satisfaction', module: 'M13', prefixe: 'ENQ', largeur: 3, note: _n),
  SerieNumerotation(code: 'plan.actions', libelle: 'Actions du plan annuel de travail (par exercice)', module: 'M13', prefixe: 'PA', annee: anneeLongue, largeur: 3, remiseAnnuelle: true, note: _n),
  // M14 Sécurité & accès
  SerieNumerotation(code: 'acces.support', libelle: 'Demandes de support', module: 'M14', prefixe: 'SUP', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, note: _n),
  // CFG Configuration
  SerieNumerotation(code: 'cfg.rappels', libelle: 'Rappels (messages)', module: 'CFG', prefixe: 'RPL', largeur: 5, note: _n),
  SerieNumerotation(code: 'import.lots', libelle: 'Lots d’import', module: 'CFG', prefixe: 'IMP', annee: anneeLongue, largeur: 3, remiseAnnuelle: true, note: _n),
  SerieNumerotation(code: 'cfg.certificats', libelle: 'Certificats', module: 'CFG', prefixe: 'CERT', annee: anneeLongue, largeur: 4, remiseAnnuelle: true, champ: 'numero', note: _n),
];
