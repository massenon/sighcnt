// LES LISTES DE RÉFÉRENCE EN BASE (portage de SIGH-CBG, 29/11/2026, règle 6 du CLAUDE.md). On prouve, liste par liste : (1) la valeur semée est EXACTEMENT la liste qu'écrivait le code de
// CNT ; (2) le lecteur de la liste (celui que l'écran appelle) suit une version DATÉE : avant sa date l'ancienne liste, à partir de sa date la nouvelle, jamais une réécriture ;
// (3) aucune définition n'est un faux : chaque liste a au moins un lecteur dans le domaine ou dans le poste (la couverture du poste est dans `listes_reference_branchement_test.dart`).
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

Map<String, Object?> version(String cle, String valeur, {String effet = '2026-12-01', int v = 1}) {
  final d = definitionDeParametre(cle)!;
  return Parametre(cle: cle, famille: d.famille, type: d.type, valeur: valeur, defaut: d.defaut, dateEffet: effet, version: v, auteur: 'Test', motif: 'essai', creeLe: '2026-11-29T08:00:00.000').toJson();
}

void brancher(List<Map<String, Object?>> fiches, DateTime jour) => ListesReference.brancher(() => fiches, horloge: () => jour);

/// Les listes lues par le DOMAINE : clé du réglage, lecteur appelé par l'écran, valeur semée attendue (celle d'avant le portage).
final Map<String, (List<String> Function(), List<String>)> lecteurs = {
  'listes.m1.moyensTransport': (() => patMoyensTransport, ['Ambulance', 'Véhicule administratif', 'Taxi', 'Barque motorisée', 'Moto', 'Moyen personnel', 'Autre']),
  'listes.m1.evolutionsSortie': (() => patEvolutions, ['Guéri(e)', 'Évadé(e)', 'Décédé(e)', 'Sortie contre avis médical', 'Référé vers un autre centre']),
  'listes.m1.antecedentsARisque': (() => patAntecedentsRisque, ['Drépanocytose', 'Insuffisance rénale', 'Épilepsie', 'Tuberculose traitée', 'Hépatite B']),
  'listes.m2.motifsReport': (() => agMotifsReport, ['Indisponibilité du praticien', 'Demande du patient', 'Urgence prioritaire', 'Examen non disponible', 'Patient absent — nouvelle date convenue', 'Autre motif']),
  'listes.m2.orientations': (() => agOrientations, ['Médecine générale', 'Chirurgie', 'Maternité', 'Laboratoire', 'Imagerie / Échographie', 'Salle de soins', 'Mise en observation', 'Pharmacie', 'Retour à domicile']),
  'listes.m2.objetsAppel': (() => agObjetsAppel, ['Prise de rendez-vous', 'Report de rendez-vous', 'Demande de résultat d’analyse', 'Renseignement tarifaire', 'Suivi post-hospitalisation', 'Rappel de règlement', 'Demande d’ambulance', 'Information administrative']),
  'listes.m2.suitesAppel': (() => agSuitesAppel, ['Rendez-vous fixé', 'Information donnée', 'Rappel à programmer', 'Transféré au médecin', 'Sans suite']),
  'listes.m2.typesRendezvous': (() => agTypesRdv, ['Consultation', 'Contrôle', 'Urgence', 'Domicile', 'Visite', 'Affaire privée']),
  'listes.m2.aptitudesMedecineTravail': (() => mdtAptitudes, ['Apte', 'Apte avec aménagement de poste', 'Inapte temporaire', 'Inapte définitif']),
  'listes.m3.techniquesAnesthesie': (() => blocTechniques, ['Anesthésie générale', 'Rachianesthésie', 'Péridurale', 'Anesthésie locale', 'Sédation']),
  'listes.m3.actesSoins': (() => hosActesSoins, ['Injection intraveineuse', 'Injection intramusculaire', 'Pose de perfusion', 'Réfection de pansement', 'Sondage urinaire', 'Prise de constantes', 'Aérosol', 'Soins de nursing', 'Transfusion sanguine', 'Mise en observation']),
  'listes.m5.domainesUnite': (() => catDomainesUnite, ['Hématologie', 'Biochimie', 'Hormonologie', 'Bactériologie', 'Parasitologie', 'Hémostase', 'Andrologie', 'Général']),
  'listes.m5.typesDonSang': (() => sangTypesDon, ['Bénévole', 'Familial', 'Compensation']),
  'listes.m5.motifsCommentaireGeneral': (() => motifsCommentaireGeneral, [
    'Échantillon hémolysé — reprendre le prélèvement.',
    'Échantillon coagulé — reprendre le prélèvement.',
    'Quantité insuffisante pour la totalité des examens demandés.',
    'Échantillon parvenu hors délai de conservation.',
    'Examen non réalisé — réactif indisponible.',
    'Examen à confirmer sur un second prélèvement.',
    'Résultat rendu par téléphone au prescripteur.',
  ]),
  'listes.m5.valeursBinaire': (() => valeursTypeVariable['binaire']!, ['Positif', 'Négatif']),
  'listes.m5.valeursTernaire': (() => valeursTypeVariable['ternaire']!, ['Positif', 'Négatif', 'Indéterminé']),
  'listes.m5.valeursTitre': (() => valeursTypeVariable['titre']!, ['Négatif', '1/40', '1/80', '1/160', '1/320', '1/640', '1/1280']),
  'listes.m6.zonesEmplacement': (() => zonesEmplacement, ['Rayonnage sec', 'Chaîne du froid', 'Armoire sécurisée', 'Réserve', 'Salle de soins']),
  'listes.m7.categoriesBesoin': (() => categoriesBesoin, [
    'Produits d’entretien (nettoyage, désinfection)',
    'Produits administratifs (stylos, cahiers, classeurs, cartouches, papier RAM)',
    'Matériel technique léger',
    'Consommables médicaux',
    'Autre — à préciser',
  ]),
  'listes.m7.typesFournisseur': (() => typesFournisseur, ['Grossiste pharmaceutique', 'Centrale d’achat', 'Réactifs & consommables labo', 'Matériel médical', 'Fournitures & entretien', 'Prestataire de services']),
  'listes.m9.etatsConvention': (() => assConventions, ['Signée', 'En cours de renouvellement', 'Suspendue']),
  'listes.m9.niveauxRelance': (() => assNiveauxRelance, ['1re relance', '2e relance', 'Mise en demeure']),
  'listes.m9.canauxRelance': (() => assCanauxRelance, ['Courrier remis en main propre', 'Courrier électronique', 'Courrier recommandé', 'Appel téléphonique']),
  'listes.m10.naturesContrat': (() => rhaNaturesContrat, ['CDI', 'CDD', 'Stage', 'Prestation']),
  'listes.m10.periodesEssai': (() => rhaPeriodesEssai, ['1 mois', '3 mois', '6 mois']),
  'listes.m10.naturesConge': (() => rhaNaturesConge, ['Congé annuel', 'Congé de maternité', 'Congé de maladie', 'Absence autorisée', 'Congé exceptionnel']),
  'listes.m10.naturesMission': (() => rhaNaturesMission, ['Mission', 'Formation', 'Représentation', 'Convoyage']),
  'listes.m10.moyensMission': (() => rhaMoyensMission, ['Véhicule de service', 'Transport en commun', 'Ambulance', 'Moyen personnel']),
  'listes.m10.typesCouverture': (() => rhaTypesCouverture, ['CNSS — régime général', 'Mutuelle de santé', 'Assurance accident du travail', 'Assurance maladie complémentaire', 'Assurance vie', 'Prise en charge clinique (personnel)']),
  'listes.m10.specialitesPrestataire': (() => rhaSpecialitesPrestataire, ['Circoncision', 'Hydrotubation', 'Accouchement', 'Analyses spécialisées', 'Chirurgie', 'Échographie', 'Anesthésie']),
  'listes.m12.moyensReglement': (() => cpcMoyensReglement, ['Virement bancaire', 'Chèque', 'Espèces', 'Mobile Money']),
  'listes.m12.categoriesImmobilisation': (() => cpbCategoriesImmobilisation, ['Matériel médical', 'Matériel de laboratoire', 'Matériel technique', 'Matériel de transport', 'Mobilier médical', 'Matériel informatique', 'Installations']),
  'listes.m12.naturesBudget': (() => cpbNaturesBudget, ['Charges de fonctionnement', 'Investissements', 'Charges de personnel', 'Achats de marchandises']),
  'listes.m13.naturesCourrier': (() => admNaturesCourrier, ['Lettre', 'Courriel', 'Note', 'Facture', 'Convocation', 'Rapport']),
  'listes.m13.typesReunion': (() => admTypesReunion, ['Réunion de direction', 'Réunion de service', 'Comité d’hygiène', 'Revue mensuelle d’activité', 'Réunion du personnel', 'Comité de gestion des stocks']),
  'listes.m13.lieuxReunion': (() => admLieuxReunion, ['Salle de réunion', 'Bureau de la Direction', 'Salle de garde']),
  'listes.m13.categoriesEvenement': (() => admCategoriesEvenement, ['Santé publique', 'Formation', 'Qualité', 'Technique', 'Logistique', 'Communication', 'Sécurité', 'Réunion']),
  'listes.m13.motifsIntervention': (() => admMotifsIntervention, ['Urgence médicale', 'Transfert inter-hospitalier', 'Évacuation sanitaire', 'Retour à domicile', 'Accident de la voie publique', 'Urgence obstétricale']),
  'listes.m13.categoriesMateriel': (() => admCategoriesMateriel, ['Automate de laboratoire', 'Imagerie', 'Bloc opératoire', 'Matériel de soins', 'Énergie & froid', 'Bureautique & réseau', 'Véhicule']),
  'listes.m13.localisationsMateriel': (() => admLocalisationsMateriel, ['Laboratoire', 'Salle d’échographie', 'Bloc opératoire', 'Salle de soins', 'Maternité', 'Hospitalisation', 'Pharmacie', 'Administration', 'Local technique']),
  'listes.m13.canauxReponseEnquete': (() => qualCanaux, ['Au guichet', 'À la sortie', 'Par téléphone']),
  'listes.rap.destinataires': (() => rapDestinataires, ['Direction', 'Conseil de gestion', 'Partenaire technique', 'Usage interne']),
  'listes.rap.filigranes': (() => rapFiligranes, ['Document officiel', 'Confidentiel', 'Brouillon']),
  'listes.mecef.motifsAvoir': (() => motifsAvoirMecef, ['Erreur de facturation', 'Prestation non réalisée', 'Remise commerciale', 'Annulation de commande', 'Erreur de tarif']),
};

/// Les listes lues par le POSTE seul (formulaires et filtres des écrans) : la semence attendue est celle d'avant le portage ; le branchement est vérifié dans le test du poste.
const Map<String, List<String>> listesDuPoste = {
  'listes.m2.conditionsExamen': ['Bonne', 'Moyenne', 'Difficile'],
  'listes.m2.statutsVaccinaux': ['À jour', 'Incomplet', 'Non vacciné', 'Inconnu'],
  'listes.m4.lieuxDeSurvenue': ['Hospitalisation', 'Urgences', 'Bloc opératoire', 'Maternité', 'Domicile'],
  'listes.m4.complicationsAccouchement': ['Aucune', 'Hémorragie de la délivrance', 'Souffrance fœtale', 'Dystocie', 'Éclampsie'],
  'listes.m4.etiologiesHemorragieAntePartum': ['Placenta praevia', 'Hématome rétro-placentaire', 'Rupture utérine', 'Autre'],
  'listes.m4.resultatsPcrNaissance': ['En attente', 'Négatif', 'Positif'],
  'listes.m5.delaisRendu': ['Immédiat', '1 h', '2 h', '4 h', '6 h', '24 h', '48 h', '72 h'],
  'listes.m6.typesInventaire': ['Hebdomadaire', 'Mensuel', 'Annuel', 'Tournant', 'Ponctuel'],
  'listes.m8.motifsAvoir': ['Erreur de facturation', 'Interruption de soins', 'Évacuation vers un autre centre', 'Prestation non réalisée', 'Autre (préciser en observations)'],
  'listes.m8.naturesFacture': ['Consultation', 'Hospitalisation', 'Laboratoire', 'Pharmacie', 'Soins à domicile'],
  'listes.m9.motifsChangementCouverture': [
    'Changement d’employeur',
    'Changement de compagnie par l’assuré',
    'Convention non reconduite',
    'Renouvellement de carte',
    'Changement de police',
    'Fin de couverture — patient redevenu non assuré',
    'Correction d’une saisie erronée',
  ],
  'listes.m11.motifsHeuresSup': ['Renfort de garde', 'Urgence', 'Remplacement', 'Surcroît d’activité'],
  'listes.m11.motifsAvance': ['Frais de santé', 'Frais de scolarité', 'Événement familial', 'Besoin personnel', 'Autre'],
  'listes.m12.motifsSortieImmobilisation': ['Cession', 'Réforme', 'Destruction', 'Vol ou perte', 'Don'],
  'listes.m12.devisesBancaires': ['FCFA', 'EUR', 'USD'],
  'listes.mecef.modesTransmission': ['Automatique à l’émission', 'Manuelle groupée', 'Différée en fin de journée'],
  'listes.cfg.secteursActivite': ['Médecine générale', 'Chirurgie', 'Maternité', 'Imagerie médicale', 'Laboratoire', 'Accueil', 'Soins et observation', 'Pharmacie'],
};

void main() {
  tearDown(ListesReference.debrancher);

  final listes = [for (final d in definitionsParametres) if (d.cle.startsWith('listes.')) d];

  test('73 listes de référence en base, chacune lue par un lecteur du domaine ou du poste, sans définition en double', () {
    // 3 d'avant (allergies, antécédents, aptitudes), plus 70 portées. La 73e, `listes.m1.lotsNumerisation` (lots du plan de numérisation, portage SIGH-CBG), est LÉGITIME : elle a son
    // propre lecteur (`plan_numerisation.dart`, `PlanNumerisation`) et son propre test (`plan_numerisation_test.dart`) ; elle est donc dans la liste fermée ci-dessous, hors du tableau `lecteurs`.
    expect(listes.length, 73);
    expect({for (final d in listes) d.cle}.length, 73);
    final couvertes = {...lecteurs.keys, ...listesDuPoste.keys, 'listes.m1.allergies', 'listes.m1.antecedents'};
    final hors = [
      for (final d in listes)
        if (!couvertes.contains(d.cle) &&
            !const {
              'listes.m3.checklistBlocEntree',
              'listes.m3.checklistBlocSortie',
              'listes.m3.originesReleveSurveillance',
              'listes.m2.typesRendezvousUrgents',
              'listes.m13.motifsInterventionUrgents',
              'listes.m10.naturesPrestationPersonnel',
              'listes.m5.tranchesAgeStatistiques',
              'listes.socle.tranchesAgeStatistiquesPilotage',
              'listes.socle.secteurParService',
              'listes.m1.lotsNumerisation',
            }.contains(d.cle))
          d.cle
    ];
    expect(hors, isEmpty, reason: 'liste sans lecteur déclaré');
  });

  test('chaque liste : réglage texte, famille « listes_* » libellée, source, jamais vers un téléphone, valeur semée non vide', () {
    for (final d in listes) {
      expect(d.type, TypeParametre.texte, reason: d.cle);
      expect(d.famille, startsWith('listes_'), reason: d.cle);
      expect(libellesFamillesParametres.containsKey(d.famille), isTrue, reason: '${d.cle} : famille ${d.famille} sans libellé');
      expect(d.source, isNotNull, reason: d.cle);
      expect(d.mobile, isFalse, reason: d.cle);
      expect(ListesReference.semence(d.cle), isNotEmpty, reason: d.cle);
      expect('${d.defaut}'.contains('Baguidi') || '${d.defaut}'.contains('Parakou'), isFalse, reason: '${d.cle} : donnée de CBG');
    }
  });

  group('la valeur semée est celle du code d\'avant ; une version datée la remplace à sa date, jamais avant', () {
    for (final e in lecteurs.entries) {
      test(e.key, () {
        final lire = e.value.$1;
        expect(lire(), e.value.$2, reason: 'valeur semée');
        final fiches = [version(e.key, 'Valeur X; Valeur Y')];
        brancher(fiches, DateTime(2026, 11, 30));
        expect(lire(), e.value.$2, reason: 'avant la date d\'effet');
        brancher(fiches, DateTime(2026, 12, 2));
        expect(lire(), ['Valeur X', 'Valeur Y'], reason: 'à partir de la date d\'effet');
        brancher([version(e.key, ' ; ', effet: '2026-01-01')], DateTime(2026, 12, 2));
        expect(lire(), e.value.$2, reason: 'une version vide retombe sur la semence');
      });
    }
  });

  test('les listes du poste portent leur valeur semée d\'avant, et suivent une version datée', () {
    for (final e in listesDuPoste.entries) {
      expect(ListesReference.semence(e.key), e.value, reason: e.key);
      brancher([version(e.key, 'Valeur X; Valeur Y')], DateTime(2026, 12, 2));
      expect(ListesReference.valeurs(e.key), ['Valeur X', 'Valeur Y'], reason: e.key);
      ListesReference.debrancher();
    }
  });

  test('les check-listes du bloc : valeur semée, puis une version datée', () {
    expect(blocChecklistEntree.length, 12);
    expect(blocChecklistEntree.first, 'Identité du patient confirmée par le patient lui-même');
    expect(blocChecklistSortie.length, 9);
    expect(blocChecklistSortie.last, 'Dysfonctionnement matériel éventuel signalé');
    brancher([version('listes.m3.checklistBlocEntree', 'Un; Deux'), version('listes.m3.checklistBlocSortie', 'Trois')], DateTime(2026, 12, 2));
    expect(blocChecklistEntree, ['Un', 'Deux']);
    expect(blocChecklistSortie, ['Trois']);
  });

  test('l\'urgence d\'un rendez-vous et d\'une intervention d\'ambulance vient de la liste des urgents, la fiche explicite l\'emporte', () {
    expect(agEstUrgent({'type': 'Urgence'}), isTrue);
    expect(agEstUrgent({'type': 'Contrôle'}), isFalse);
    expect(agEstUrgent({'type': 'Urgence', 'urgent': false}), isFalse);
    expect(admEstUrgente({'motif': 'Urgence médicale'}), isTrue);
    expect(admEstUrgente({'motif': 'Urgence obstétricale'}), isTrue);
    expect(admEstUrgente({'motif': 'Retour à domicile'}), isFalse);
    brancher([version('listes.m2.typesRendezvousUrgents', 'Visite'), version('listes.m13.motifsInterventionUrgents', 'Retour à domicile')], DateTime(2026, 12, 2));
    expect(agEstUrgent({'type': 'Urgence'}), isFalse);
    expect(agEstUrgent({'type': 'Visite'}), isTrue);
    expect(admEstUrgente({'motif': 'Urgence médicale'}), isFalse);
    expect(admEstUrgente({'motif': 'Retour à domicile'}), isTrue);
  });

  test('les sources d\'un relevé de surveillance : le code est la donnée, le libellé et le ton sont le réglage', () {
    expect(ListesReference.libelleDe(hosCleOriginesReleve, hosOrigineAccueil), 'Accueil');
    expect(ListesReference.tonDe(hosCleOriginesReleve, hosOrigineAccueil), 'info');
    expect(ListesReference.libelleDe(hosCleOriginesReleve, hosOrigineHospitalisation), 'Hospitalisation');
    brancher([version(hosCleOriginesReleve, 'accueil=Triage|danger; hospitalisation=Service|neutre')], DateTime(2026, 12, 2));
    expect(ListesReference.libelleDe(hosCleOriginesReleve, hosOrigineAccueil), 'Triage');
    expect(ListesReference.tonDe(hosCleOriginesReleve, hosOrigineAccueil), 'danger');
  });

  test('les natures de prestation du personnel : le code est la donnée, le libellé et le ton sont le réglage', () {
    final lignes = rhcPrestations(
      patients: [
        {'id': 'P1', 'nom': 'A', 'prenom': 'B', 'personnelId': 'E1'}
      ],
      consultations: [
        {'id': 'C1', 'patientId': 'P1', 'date': '2026-11-20', 'type': 'Consultation', 'motif': 'x', 'medecin': 'M', 'tarif': 5000}
      ],
      analyses: const [],
      admissions: const [],
    );
    expect(lignes.single['natureCode'], natureAssuranceConsultation);
    expect(lignes.single['nature'], 'Consultation');
    brancher([version(rhcCleNaturesPrestation, 'consultation=Visite médicale|succes; analyse=Analyse|navy; hospitalisation=Hospitalisation|attention')], DateTime(2026, 12, 2));
    final l2 = rhcPrestations(
      patients: [
        {'id': 'P1', 'nom': 'A', 'prenom': 'B', 'personnelId': 'E1'}
      ],
      consultations: [
        {'id': 'C1', 'patientId': 'P1', 'date': '2026-11-20', 'type': 'Consultation', 'motif': 'x', 'medecin': 'M', 'tarif': 5000}
      ],
      analyses: const [],
      admissions: const [],
    );
    expect(l2.single['natureCode'], natureAssuranceConsultation, reason: 'renommer ne change aucun compte');
    expect(l2.single['nature'], 'Visite médicale');
  });

  test('les tranches d\'âge des statistiques : bornes lues du réglage, deux écrans, deux réglages, valeurs d\'attente d\'avant', () {
    expect(tranchesAge.map((t) => t.label), ['0 – 5 ans', '6 – 15 ans', '16 – 25 ans', '26 – 45 ans', '46 – 65 ans', '66 ans et plus']);
    expect(pilTranchesAgeExamens.map((t) => t.$2), ['0–4 ans', '5–14 ans', '15–24 ans', '25–44 ans', '45–64 ans', '65 ans et plus']);
    brancher([version(cleTranchesAgeLabo, '10; 20'), version(clePilTranchesAgeExamens, '9')], DateTime(2026, 12, 2));
    expect(tranchesAge.map((t) => t.id), ['0-10', '11-20', '21+']);
    expect(pilTranchesAgeExamens.map((t) => t.$1), ['0-9', '10+']);
    brancher([version(cleTranchesAgeLabo, '10; 5')], DateTime(2026, 12, 2));
    expect(tranchesAge.length, 6, reason: 'des bornes qui ne croissent pas retombent sur la valeur d\'attente');
  });

  test('le secteur de chaque service : une association ouverte, la valeur d\'attente reprend la table d\'avant', () {
    expect(agentSecteurDeService['Laboratoire'], 'LAB');
    expect(agentSecteurDeService['Soins infirmiers'], 'SOI');
    expect(agentSecteurDeService.length, 11);
    brancher([version('listes.socle.secteurParService', 'Laboratoire=ECH; Pédiatrie=PED')], DateTime(2026, 12, 2));
    expect(agentSecteurDeService, {'Laboratoire': 'ECH', 'Pédiatrie': 'PED'});
  });
}
