/// LA GRAINE DES FICHES DE POSTE (Direction, 02/12/2026 : « tout renseigner pour chacun des 16 postes et passer l'état à Validée ») : la description des seize postes de l'organigramme de la
/// Clinique Nassiera Too, rattachement hiérarchique déduit de l'organigramme (PST001 à PST016). SOURCES : les postes PST004 (assistant comptable) et PST014 (infirmiers, infirmier général) reprennent
/// les deux descriptions de poste remises par la clinique (`description_de_poste.pdf` et `description_de_poste_1.pdf`) ; les QUATORZE autres sont une rédaction standard du métier en clinique,
/// SANS document source, écrite sur décision de la Direction et marquée comme telle dans leur champ `source` : missions et indicateurs chiffrés (cibles proposées) à confirmer par la Direction.
/// Donnée de départ seulement : la Direction modifie ensuite chaque fiche à l'écran (« Fiches de poste »), le logiciel ne relit pas cette graine pour une fiche déjà enregistrée.
library;

const Map<String, Map<String, Object?>> fpGraine = {
 "PST001": {
  "intitule": "Directeur Médical",
  "redigee": true,
  "elaboration": "2026-12-02",
  "miseAJour": "2026-12-02",
  "archivage": "FP/CNT/001",
  "rattachement": "Direction",
  "niveauN": "Direction médicale",
  "niveauSup": "Aucun (sommet de l’organigramme)",
  "niveauInf": "DA, Médecins généralistes, Échographiste, Laborantins, Infirmiers, Secrétaires médicaux, Agents d’entretiens",
  "statutTitulaire": "Cadre dirigeant",
  "textes": "Code du travail du Bénin (loi n° 98-004 du 27 janvier 1998)\nContrat de travail\nRèglement intérieur de la clinique\nCode de déontologie médicale\nTextes sur l’ouverture et l’exercice des établissements de santé privés",
  "resume": "Diriger la clinique sur le plan médical : garantir la qualité et la sécurité des soins, organiser et coordonner les services de soins, et représenter la clinique auprès des autorités sanitaires.",
  "missions": [
   {
    "numero": "1",
    "mission": "Diriger l’activité médicale",
    "activites": [
     "Définir et faire appliquer les protocoles de soins",
     "Organiser les gardes et la continuité des soins",
     "Veiller à la qualité et à la sécurité des soins dispensés",
     "Valider les prescriptions et les décisions médicales de sa compétence",
     "Assurer les consultations et les actes médicaux qui lui reviennent"
    ],
    "indicateurs": [
     "100 % des protocoles de soins à jour chaque année",
     "Moins de 2 % de dossiers médicaux incomplets à la revue mensuelle",
     "100 % des gardes pourvues"
    ],
    "numerosActivites": [
     "1",
     "2",
     "3",
     "4",
     "5"
    ]
   },
   {
    "numero": "2",
    "mission": "Encadrer les équipes médicales et soignantes",
    "activites": [
     "Superviser les médecins, l’échographiste, les laborantins et les infirmiers",
     "Organiser les réunions de service et les staffs",
     "Évaluer les agents placés sous sa responsabilité",
     "Valider les besoins en personnel de santé"
    ],
    "indicateurs": [
     "Au moins 1 réunion de service par mois",
     "100 % des évaluations semestrielles faites à bonne date"
    ],
    "numerosActivites": [
     "6",
     "7",
     "8",
     "9"
    ]
   },
   {
    "numero": "3",
    "mission": "Représenter la clinique sur le plan sanitaire",
    "activites": [
     "Représenter la clinique auprès du ministère de la Santé et de la zone sanitaire",
     "Transmettre les déclarations et statistiques sanitaires obligatoires",
     "Traiter les réclamations et incidents graves en lien avec la DA"
    ],
    "indicateurs": [
     "100 % des déclarations sanitaires transmises dans les délais",
     "Réponse à toute réclamation sous 72 heures"
    ],
    "numerosActivites": [
     "10",
     "11",
     "12"
    ]
   },
   {
    "numero": "4",
    "mission": "Piloter la clinique avec la Directrice Administrative",
    "activites": [
     "Participer à l’élaboration du budget",
     "Valider les équipements et consommables médicaux à acquérir",
     "Suivre les indicateurs d’activité et de qualité"
    ],
    "indicateurs": [
     "Tableau de bord d’activité présenté chaque mois",
     "Écart budgétaire des dépenses médicales inférieur à 10 %"
    ],
    "numerosActivites": [
     "13",
     "14",
     "15"
    ]
   }
  ],
  "missionsAcompleter": false,
  "relationsInternesEntites": "Directrice Administrative (DA)\nMédecins généralistes\nÉchographiste\nLaborantins\nInfirmiers\nSecrétaires médicaux",
  "relationsInternesMoyens": "Contacts physiques\nTéléphone\nMessagerie interne\nNotes de service",
  "relationsExternesEntites": "Ministère de la Santé\nDirection départementale de la santé\nZone sanitaire de Natitingou\nOrdre national des médecins\nPatients et familles\nCompagnies d’assurance",
  "relationsExternesMoyens": "Contacts physiques\nTéléphone\nMessagerie électronique\nCourriers",
  "environnementLieux": "Direction\nSalles de consultation\nServices de soins",
  "environnementMoyens": "Bureau, ordinateur, imprimante, téléphone, connexion internet, logiciel de gestion de la clinique, matériel médical",
  "diplomes": "Doctorat en médecine\nInscription à l’Ordre des médecins",
  "savoirFaire": "Expérience clinique confirmée\nMaîtrise de l’organisation des soins\nEsprit de décision et leadership\nMaîtrise de l’outil informatique",
  "savoirEtre": "Respect de la hiérarchie\nRespect du secret professionnel\nCourtoisie avec les collègues et les usagers\nPonctualité et assiduité\nTravail en équipe et sous pression\nSens de l’éthique médicale",
  "source": "Contenu rédigé le 02/12/2026 sur décision de la Direction (tout renseigner et valider) : aucune description de poste n’a été remise pour ce poste, la fiche est standard du métier en clinique, à confirmer et à ajuster par la Direction ; indicateurs : cibles proposées, à valider"
 },
 "PST002": {
  "intitule": "Directrice Administrative (DA)",
  "redigee": true,
  "elaboration": "2026-12-02",
  "miseAJour": "2026-12-02",
  "archivage": "FP/CNT/002",
  "rattachement": "Direction",
  "niveauN": "Direction administrative",
  "niveauSup": "Directeur Médical",
  "niveauInf": "Comptable, Dispensatrices, Agents de sécurités",
  "statutTitulaire": "Cadre dirigeant",
  "textes": "Code du travail du Bénin (loi n° 98-004 du 27 janvier 1998)\nContrat de travail\nRèglement intérieur de la clinique\nCode général des impôts\nTextes de la CNSS\nActe uniforme OHADA relatif au droit comptable",
  "resume": "Diriger l’administration et les finances de la clinique : gérer le personnel non médical, le budget, la comptabilité, les achats et les relations avec les assureurs et les administrations.",
  "missions": [
   {
    "numero": "1",
    "mission": "Gérer les finances et le budget",
    "activites": [
     "Élaborer le budget annuel avec le Directeur Médical",
     "Suivre les recettes et les dépenses",
     "Autoriser les achats et les paiements",
     "Valider les arrêtés de caisse et les rapprochements bancaires",
     "Présenter le bilan financier annuel"
    ],
    "indicateurs": [
     "Budget présenté avant la fin du premier mois de l’exercice",
     "Écart entre budget et réalisé inférieur à 10 %",
     "100 % des paiements autorisés par écrit"
    ],
    "numerosActivites": [
     "1",
     "2",
     "3",
     "4",
     "5"
    ]
   },
   {
    "numero": "2",
    "mission": "Gérer le personnel non médical",
    "activites": [
     "Recruter et affecter le personnel administratif et d’appui",
     "Établir les plannings et suivre les présences",
     "Valider les congés et les primes",
     "Préparer les paies avec le Comptable"
    ],
    "indicateurs": [
     "100 % des paies prêtes à bonne date",
     "Taux d’absentéisme inférieur à 5 %"
    ],
    "numerosActivites": [
     "6",
     "7",
     "8",
     "9"
    ]
   },
   {
    "numero": "3",
    "mission": "Encadrer la comptabilité, la pharmacie et la sécurité",
    "activites": [
     "Superviser le Comptable, les dispensatrices et les agents de sécurité",
     "Contrôler les stocks et les inventaires",
     "Veiller au respect des obligations fiscales et sociales"
    ],
    "indicateurs": [
     "100 % des déclarations fiscales et sociales faites à bonne date",
     "2 inventaires complets par an"
    ],
    "numerosActivites": [
     "10",
     "11",
     "12"
    ]
   },
   {
    "numero": "4",
    "mission": "Gérer les relations avec les partenaires",
    "activites": [
     "Négocier avec les fournisseurs et les prestataires",
     "Suivre les conventions et le recouvrement des créances des assureurs",
     "Représenter la clinique auprès des banques et des administrations"
    ],
    "indicateurs": [
     "Taux de recouvrement des créances supérieur à 90 % à 90 jours",
     "Délai moyen de traitement d’une facture fournisseur inférieur à 15 jours"
    ],
    "numerosActivites": [
     "13",
     "14",
     "15"
    ]
   }
  ],
  "missionsAcompleter": false,
  "relationsInternesEntites": "Directeur Médical\nComptable\nAssistant comptable\nDispensatrices\nAgents de sécurités\nGestionnaire de stock",
  "relationsInternesMoyens": "Contacts physiques\nTéléphone\nMessagerie interne\nNotes de service",
  "relationsExternesEntites": "Banques et microfinances\nImpôts, CNSS\nFournisseurs et prestataires\nCompagnies d’assurance\nAutres administrations",
  "relationsExternesMoyens": "Contacts physiques\nTéléphone\nMessagerie électronique\nCourriers",
  "environnementLieux": "Direction\nAdministration",
  "environnementMoyens": "Bureau, ordinateur, imprimante, téléphone, connexion internet, logiciel de gestion de la clinique",
  "diplomes": "Licence ou master en gestion, finance ou comptabilité",
  "savoirFaire": "Expérience de gestion d’au moins 5 ans\nMaîtrise de la comptabilité et de la fiscalité\nGestion des ressources humaines\nMaîtrise de l’outil informatique",
  "savoirEtre": "Respect de la hiérarchie\nRespect du secret professionnel\nCourtoisie avec les collègues et les usagers\nPonctualité et assiduité\nTravail en équipe et sous pression\nSens de l’organisation et de la négociation",
  "source": "Contenu rédigé le 02/12/2026 sur décision de la Direction (tout renseigner et valider) : aucune description de poste n’a été remise pour ce poste, la fiche est standard du métier en clinique, à confirmer et à ajuster par la Direction ; indicateurs : cibles proposées, à valider"
 },
 "PST003": {
  "intitule": "Comptable",
  "redigee": true,
  "elaboration": "2026-12-02",
  "miseAJour": "2026-12-02",
  "archivage": "FP/CNT/003",
  "rattachement": "Comptabilité",
  "niveauN": "Comptabilité",
  "niveauSup": "Directrice Administrative (DA)",
  "niveauInf": "Assistant comptable",
  "statutTitulaire": "Cadre",
  "textes": "Code du travail du Bénin (loi n° 98-004 du 27 janvier 1998)\nContrat de travail\nRèglement intérieur de la clinique\nActe uniforme OHADA relatif au droit comptable\nCode général des impôts",
  "resume": "Tenir la comptabilité de la clinique, produire les états financiers et assurer les déclarations fiscales et sociales.",
  "missions": [
   {
    "numero": "1",
    "mission": "Tenir la comptabilité",
    "activites": [
     "Enregistrer les écritures dans les livres comptables",
     "Faire les rapprochements bancaires",
     "Suivre les comptes clients, assureurs et fournisseurs",
     "Contrôler les pièces justificatives"
    ],
    "indicateurs": [
     "100 % des écritures passées dans la semaine",
     "Rapprochement bancaire mensuel fait avant le 10 du mois suivant"
    ],
    "numerosActivites": [
     "1",
     "2",
     "3",
     "4"
    ]
   },
   {
    "numero": "2",
    "mission": "Produire les états financiers et déclarer",
    "activites": [
     "Établir la balance et les états mensuels",
     "Préparer le bilan annuel",
     "Faire les déclarations fiscales et sociales (impôts, CNSS)"
    ],
    "indicateurs": [
     "100 % des déclarations déposées avant l’échéance",
     "Clôture mensuelle faite avant le 15 du mois suivant"
    ],
    "numerosActivites": [
     "5",
     "6",
     "7"
    ]
   },
   {
    "numero": "3",
    "mission": "Préparer la paie",
    "activites": [
     "Calculer les salaires et les retenues",
     "Établir les bulletins de paie",
     "Suivre les avances et les prêts du personnel"
    ],
    "indicateurs": [
     "100 % des bulletins remis à bonne date",
     "Moins de 1 % d’erreurs sur les bulletins"
    ],
    "numerosActivites": [
     "8",
     "9",
     "10"
    ]
   },
   {
    "numero": "4",
    "mission": "Encadrer l’assistant comptable",
    "activites": [
     "Répartir et contrôler son travail",
     "Rendre compte à la DA de l’état de la comptabilité"
    ],
    "indicateurs": [
     "Compte rendu mensuel à la DA"
    ],
    "numerosActivites": [
     "11",
     "12"
    ]
   }
  ],
  "missionsAcompleter": false,
  "relationsInternesEntites": "Directrice Administrative (DA)\nAssistant comptable\nGestionnaire de stock\nDispensatrices",
  "relationsInternesMoyens": "Contacts physiques\nTéléphone\nMessagerie interne\nNotes de service",
  "relationsExternesEntites": "Banques et microfinances\nImpôts, CNSS\nFournisseurs\nCompagnies d’assurance",
  "relationsExternesMoyens": "Contacts physiques\nTéléphone\nMessagerie électronique\nCourriers",
  "environnementLieux": "Comptabilité\nAdministration",
  "environnementMoyens": "Bureau, ordinateur, imprimante, logiciel comptable, connexion internet, armoire d’archivage",
  "diplomes": "Licence en comptabilité ou en gestion",
  "savoirFaire": "Maîtrise du référentiel SYSCOHADA\nMaîtrise de la fiscalité béninoise\nMaîtrise d’un logiciel comptable et du tableur\nRigueur et méthode",
  "savoirEtre": "Respect de la hiérarchie\nRespect du secret professionnel\nCourtoisie avec les collègues et les usagers\nPonctualité et assiduité\nTravail en équipe et sous pression\nDiscrétion sur les données financières",
  "source": "Contenu rédigé le 02/12/2026 sur décision de la Direction (tout renseigner et valider) : aucune description de poste n’a été remise pour ce poste, la fiche est standard du métier en clinique, à confirmer et à ajuster par la Direction ; indicateurs : cibles proposées, à valider"
 },
 "PST004": {
  "redigee": true,
  "intitule": "Assistant(e) de Direction",
  "elaboration": "2023-12-01",
  "archivage": "245",
  "rattachement": "Comptabilité",
  "niveauN": "Décideur",
  "niveauSup": "Comptable",
  "niveauInf": "Gestionnaire de Stock",
  "textes": "Convention collective du travail\nContrat de travail\nNote de service portant nomination de la DA",
  "resume": "Tenir la comptabilité, assister la DA, représenter la Clinique à diverses occasions, sous l’autorité de la DA.",
  "anomalie": "Le document s’intitule « DIRECTRICE ADMINISTRATIVE (DA) » mais son corps décrit son ADJOINT : mission 2 « assister la Directrice Administrative », activité 28 « assurer l’intérim de la DA ». Un poste ne peut pas être à la fois la DA et son assistant. L’intitulé retenu est donc « Assistant(e) de Direction », conformément à la liste de comptes du 25/08/2026, et l’écart avec le titre du document est signalé plutôt que corrigé en silence. Le document numérote deux fois « Activité 29 » (petites commandes, puis porte-parole) et deux fois « Activité 30 » (courses administratives, puis réunions), place l’activité 28 après la 29, saute la mission 4 et ne donne à la mission 6 aucune activité ; la case « mise à jour » est vide. Numéros relevés tels quels.",
  "missions": [
   {
    "numero": "1",
    "mission": "Tenir la comptabilité",
    "activites": [
     "Mettre à jour les différents livres de compte",
     "Réclamer les factures normalisées après chaque achat",
     "Enregistrer les recettes et les dépenses",
     "Suivre les versements des recettes à la Banque",
     "Suivre le compte de la banque à la clinique et le compte de la clinique à la banque",
     "Faire les rapprochements bancaires",
     "Faire le recouvrement de créances de la clinique chez les débiteurs particuliers et les compagnies d’assurance",
     "Suivre le règlement des créances par nos débiteurs et surtout les Assureurs",
     "Exécuter les achats et les dépenses budgétisés",
     "Faire les dépôts des recettes, les remises de chèque, de l’ordre de virement et les retraits à la banque en cas d’indisponibilité du Chauffeur-Coursier",
     "Faire à bonne date, le traitement des salaires des employés, les rémunérations des prestataires et procéder à leurs paiements sur avis de la DA",
     "Faire le point des recettes et dépenses autorisées à la caisse en l’absence de la DA ou à sa demande",
     "Déclarer et payer à bonne date les obligations fiscales et sociales (Impôts, CNSS, CCIB)",
     "Suivre et rembourser les emprunts de la clinique à bonne date",
     "Calculer pour chaque mois le bénéfice comptable et le bénéfice fiscal",
     "Suivre les décaissements et les recouvrements des prêts-études",
     "Faire un compte rendu mensuel de la comptabilité à la hiérarchie",
     "Analyser et commenter l’évolution des recettes et des dépenses"
    ],
    "numerosActivites": [
     "1",
     "2",
     "3",
     "4",
     "5",
     "6",
     "7",
     "8",
     "9",
     "10",
     "11",
     "12",
     "13",
     "14",
     "15",
     "16",
     "17",
     "18"
    ],
    "indicateurs": [
     "100 % des livres de compte sont à jour",
     "100 % des factures d’achats sont normalisées",
     "100 % des irrégularités et écarts à la banque sont constatés et réglés",
     "Proportion de créances recouvrées",
     "100 % des traitements salariaux et de rémunérations sont prêts à bonne date",
     "100 % des déclarations des obligations fiscales et sociales sont faites à bonne date",
     "Proportion de retard de paiement des emprunts",
     "Proportions de compte rendu de la comptabilité effectué"
    ]
   },
   {
    "numero": "2",
    "mission": "Assister la Directrice Administrative",
    "activites": [
     "Faire des suggestions éventuelles pour améliorer le climat des affaires",
     "Anticiper par une proactivité, sur les évènements susceptibles de susciter des déconvenues à la clinique Nassièra Too, en matière de comptabilité, de fiscalité et de gestion",
     "Veiller au bon fonctionnement du groupe électrogène en collaboration avec les agents de sécurité",
     "Assister la DA dans la gestion du personnel médical, paramédical et non soignant",
     "Faire l’inventaire périodique et annuel des médicaments d’urgence et des réactifs de laboratoire en collaboration avec le gestionnaire du Stock et/ou de la DA",
     "Faire l’inventaire périodique et annuel des matériels en collaboration avec le Directeur Médical",
     "Faire le point journalier de la caisse en l’absence de la DA ou à sa demande",
     "Faire appel aux réparateurs pour les pannes quelconques sur avis de la DA",
     "Établir un plan de maintenance des appareils et matériels (informatique, mécanique, médical, électrique, de plomberie, de froid, etc…) sur avis de la DA et du DM",
     "Faire les petites commandes et les petites dépenses urgentes sur avis de la DA",
     "Assurer l’intérim de la DA"
    ],
    "numerosActivites": [
     "19",
     "20",
     "21",
     "22",
     "23",
     "24",
     "25",
     "26",
     "27",
     "29",
     "28"
    ],
    "indicateurs": [
     "Proportions de bonnes suggestions faites",
     "Proportions des inventaires faits à bonne date"
    ]
   },
   {
    "numero": "3",
    "mission": "Représenter la clinique à diverses occasions",
    "activites": [
     "Être le porte-parole de la clinique",
     "Faire les courses administratives"
    ],
    "numerosActivites": [
     "29",
     "30"
    ],
    "indicateurs": [
     "Pourcentage de courses administratives réussies"
    ]
   },
   {
    "numero": "5",
    "mission": "Responsabilités managériales",
    "activites": [
     "Participer aux réunions et aux prises de décisions pour la clinique",
     "Participer à l’élaboration du budget de la clinique",
     "Aider à l’élaboration du bilan financier annuel",
     "Procéder au contrôle des agents dans l’exécution de leurs attributs"
    ],
    "numerosActivites": [
     "30",
     "31",
     "32",
     "33"
    ],
    "indicateurs": [
     "Proportions de participation aux réunions",
     "80 % des cas de manquements aux tâches des agents constatés"
    ]
   },
   {
    "numero": "6",
    "mission": "Accomplir toutes tâches conviées par la hiérarchie",
    "activites": [],
    "numerosActivites": [],
    "indicateurs": []
   }
  ],
  "relationsInternes": "Clinique Nassièra Too\nAdministration CNT",
  "contactsInternes": "Contacts physiques\nCorporate ou non\nMails\nCourriers",
  "relationsExternes": "MS\nDDS\nZone Sanitaire Nati.\nSOBAPS\nFournisseurs/prestataires\nImpôts, CNSS\nBanques, microfinances\nAutres administrations\nUsagers",
  "contactsExternes": "Contacts physiques\nCorporate ou non\nMails\nCourriers",
  "environnementLieux": "CNT\nAdministration",
  "environnement": "Mobilier de bureau, armoire, brasseur, ordinateur de bureau, imprimante, connexion internet, corporate, logiciels.",
  "diplomes": "Bac G2\nLicence en comptabilité",
  "savoirFaire": "Expérience professionnelle d’au moins 02 ans\nMaîtrise de la comptabilité\nMaîtrise de la gestion d’entreprise\nConnaissances des textes réglementaires\nMaîtrise de la loi des finances\nMaîtrise du code général des impôts\nMaîtrise du référentiel comptable SYSCOHADA\nMaîtrise de l’outil informatique et de l’internet\nAptitude à organiser\nFacilité à communiquer et sens de la négociation\nRigueur et méthode",
  "savoirEtre": "Respect de la hiérarchie\nRespect du secret professionnel\nCourtoisie avec les collègues\nCourtoisie avec les usagers\nRéactivité, disponibilité et discrétion\nTravail en équipe et sous pression\nÉviction des actes immoraux : ivresse, propos déplacés, vol…",
  "source": "Description de poste du 01/12/2023 ; rattachement, niveaux N+1 et N−1 alignés le 02/12/2026 sur l’organigramme de la clinique",
  "statutTitulaire": "Employé(e)",
  "missionsAcompleter": false
 },
 "PST005": {
  "intitule": "Gestionnaire de Stock",
  "redigee": true,
  "elaboration": "2026-12-02",
  "miseAJour": "2026-12-02",
  "archivage": "FP/CNT/005",
  "rattachement": "Pharmacie et stocks",
  "niveauN": "Gestion des stocks",
  "niveauSup": "Assistant comptable",
  "niveauInf": "Aucun",
  "statutTitulaire": "Employé",
  "textes": "Code du travail du Bénin (loi n° 98-004 du 27 janvier 1998)\nContrat de travail\nRèglement intérieur de la clinique\nRéglementation sur les produits pharmaceutiques",
  "resume": "Gérer les stocks de médicaments, réactifs et consommables : réceptions, rangement, suivi, inventaires, alertes de rupture et de péremption.",
  "missions": [
   {
    "numero": "1",
    "mission": "Réceptionner et ranger les produits",
    "activites": [
     "Contrôler les livraisons par rapport aux bons de commande",
     "Enregistrer les entrées en stock",
     "Ranger les produits selon leurs conditions de conservation"
    ],
    "indicateurs": [
     "100 % des livraisons contrôlées le jour de la réception",
     "0 produit non enregistré en entrée"
    ],
    "numerosActivites": [
     "1",
     "2",
     "3"
    ]
   },
   {
    "numero": "2",
    "mission": "Suivre les stocks",
    "activites": [
     "Enregistrer les sorties et les transferts",
     "Suivre les seuils de réapprovisionnement",
     "Surveiller les dates de péremption",
     "Signaler les ruptures et les écarts"
    ],
    "indicateurs": [
     "Taux de rupture de stock inférieur à 2 %",
     "0 produit périmé en rayon à la fin du mois"
    ],
    "numerosActivites": [
     "4",
     "5",
     "6",
     "7"
    ]
   },
   {
    "numero": "3",
    "mission": "Faire les inventaires",
    "activites": [
     "Réaliser l’inventaire périodique et annuel avec la DA ou le comptable",
     "Rapprocher le stock physique du stock enregistré",
     "Proposer les ajustements justifiés"
    ],
    "indicateurs": [
     "Écart d’inventaire inférieur à 1 % en valeur",
     "1 inventaire tournant par mois"
    ],
    "numerosActivites": [
     "8",
     "9",
     "10"
    ]
   },
   {
    "numero": "4",
    "mission": "Préparer les commandes",
    "activites": [
     "Établir les besoins de réapprovisionnement",
     "Transmettre les demandes d’achat à la Direction"
    ],
    "indicateurs": [
     "100 % des demandes d’achat établies avant le seuil critique"
    ],
    "numerosActivites": [
     "11",
     "12"
    ]
   }
  ],
  "missionsAcompleter": false,
  "relationsInternesEntites": "Assistant comptable\nDirectrice Administrative (DA)\nDispensatrices\nLaborantins\nInfirmiers",
  "relationsInternesMoyens": "Contacts physiques\nTéléphone\nMessagerie interne\nNotes de service",
  "relationsExternesEntites": "Fournisseurs de médicaments, réactifs et consommables\nGrossistes pharmaceutiques",
  "relationsExternesMoyens": "Contacts physiques\nTéléphone\nMessagerie électronique\nCourriers",
  "environnementLieux": "Magasin\nPharmacie",
  "environnementMoyens": "Étagères, armoire sécurisée, chaîne du froid, ordinateur, logiciel de gestion des stocks",
  "diplomes": "BAC ou BTS en gestion, logistique ou équivalent",
  "savoirFaire": "Gestion de stock\nConnaissance des produits de santé\nMaîtrise du tableur et du logiciel de gestion\nRigueur et sens de l’ordre",
  "savoirEtre": "Respect de la hiérarchie\nRespect du secret professionnel\nCourtoisie avec les collègues et les usagers\nPonctualité et assiduité\nTravail en équipe et sous pression\nHonnêteté et intégrité",
  "source": "Contenu rédigé le 02/12/2026 sur décision de la Direction (tout renseigner et valider) : aucune description de poste n’a été remise pour ce poste, la fiche est standard du métier en clinique, à confirmer et à ajuster par la Direction ; indicateurs : cibles proposées, à valider"
 },
 "PST006": {
  "intitule": "Secrétaires Médicaux",
  "redigee": true,
  "elaboration": "2026-12-02",
  "miseAJour": "2026-12-02",
  "archivage": "FP/CNT/006",
  "rattachement": "Accueil",
  "niveauN": "Accueil et secrétariat médical",
  "niveauSup": "Directeur Médical",
  "niveauInf": "Chauffeur Coursier",
  "statutTitulaire": "Employé",
  "textes": "Code du travail du Bénin (loi n° 98-004 du 27 janvier 1998)\nContrat de travail\nRèglement intérieur de la clinique",
  "resume": "Accueillir et orienter les patients, ouvrir leur dossier, gérer les rendez-vous et l’encaissement à l’accueil, et assurer le secrétariat médical.",
  "missions": [
   {
    "numero": "1",
    "mission": "Accueillir et orienter les patients",
    "activites": [
     "Accueillir les patients et les visiteurs avec courtoisie",
     "Ouvrir et mettre à jour le dossier administratif du patient",
     "Orienter vers la consultation ou le service concerné"
    ],
    "indicateurs": [
     "Patient pris en charge à l’accueil en moins de 5 minutes",
     "100 % des dossiers ouverts avec les informations obligatoires"
    ],
    "numerosActivites": [
     "1",
     "2",
     "3"
    ]
   },
   {
    "numero": "2",
    "mission": "Gérer les rendez-vous et les appels",
    "activites": [
     "Prendre et confirmer les rendez-vous",
     "Répondre au téléphone",
     "Gérer l’ordre de passage en consultation"
    ],
    "indicateurs": [
     "Appel décroché en moins de 4 sonneries",
     "Taux de rendez-vous honorés supérieur à 80 %"
    ],
    "numerosActivites": [
     "4",
     "5",
     "6"
    ]
   },
   {
    "numero": "3",
    "mission": "Assurer le secrétariat médical",
    "activites": [
     "Saisir les comptes rendus et courriers médicaux",
     "Classer et archiver les dossiers",
     "Remettre les résultats et documents aux patients"
    ],
    "indicateurs": [
     "100 % des documents classés dans la journée",
     "0 dossier égaré"
    ],
    "numerosActivites": [
     "7",
     "8",
     "9"
    ]
   },
   {
    "numero": "4",
    "mission": "Tenir la caisse d’accueil",
    "activites": [
     "Encaisser les consultations et les actes",
     "Remettre un reçu ou une facture normalisée",
     "Verser les recettes à la caisse centrale"
    ],
    "indicateurs": [
     "0 écart de caisse non justifié",
     "100 % des encaissements enregistrés le jour même"
    ],
    "numerosActivites": [
     "10",
     "11",
     "12"
    ]
   }
  ],
  "missionsAcompleter": false,
  "relationsInternesEntites": "Directeur Médical\nMédecins généralistes\nInfirmiers\nLaborantins\nDispensatrices\nChauffeur Coursier",
  "relationsInternesMoyens": "Contacts physiques\nTéléphone\nMessagerie interne\nNotes de service",
  "relationsExternesEntites": "Patients et familles\nCompagnies d’assurance\nPrestataires extérieurs",
  "relationsExternesMoyens": "Contacts physiques\nTéléphone\nMessagerie électronique\nCourriers",
  "environnementLieux": "Accueil\nSecrétariat",
  "environnementMoyens": "Poste d’accueil, ordinateur, imprimante, téléphone, logiciel de gestion de la clinique, caisse",
  "diplomes": "BAC ou diplôme de secrétariat",
  "savoirFaire": "Accueil et communication\nSaisie informatique\nMaîtrise du français écrit et parlé\nNotions de secrétariat médical",
  "savoirEtre": "Respect de la hiérarchie\nRespect du secret professionnel\nCourtoisie avec les collègues et les usagers\nPonctualité et assiduité\nTravail en équipe et sous pression\nSens de l’écoute et patience",
  "source": "Contenu rédigé le 02/12/2026 sur décision de la Direction (tout renseigner et valider) : aucune description de poste n’a été remise pour ce poste, la fiche est standard du métier en clinique, à confirmer et à ajuster par la Direction ; indicateurs : cibles proposées, à valider"
 },
 "PST007": {
  "intitule": "Dispensatrices",
  "redigee": true,
  "elaboration": "2026-12-02",
  "miseAJour": "2026-12-02",
  "archivage": "FP/CNT/007",
  "rattachement": "Pharmacie",
  "niveauN": "Pharmacie",
  "niveauSup": "Directrice Administrative (DA)",
  "niveauInf": "Aucun",
  "statutTitulaire": "Employé",
  "textes": "Code du travail du Bénin (loi n° 98-004 du 27 janvier 1998)\nContrat de travail\nRèglement intérieur de la clinique\nRéglementation sur la dispensation des médicaments",
  "resume": "Dispenser les médicaments prescrits, conseiller les patients, tenir le stock de la pharmacie et encaisser les ventes.",
  "missions": [
   {
    "numero": "1",
    "mission": "Dispenser les médicaments",
    "activites": [
     "Vérifier l’ordonnance avant toute délivrance",
     "Délivrer les médicaments et expliquer la posologie",
     "Alerter le prescripteur en cas d’anomalie"
    ],
    "indicateurs": [
     "100 % des délivrances sur ordonnance vérifiées",
     "0 erreur de délivrance"
    ],
    "numerosActivites": [
     "1",
     "2",
     "3"
    ]
   },
   {
    "numero": "2",
    "mission": "Gérer le stock de la pharmacie",
    "activites": [
     "Enregistrer les entrées et les sorties",
     "Surveiller les péremptions et les ruptures",
     "Participer aux inventaires"
    ],
    "indicateurs": [
     "0 produit périmé en rayon",
     "Écart d’inventaire inférieur à 1 %"
    ],
    "numerosActivites": [
     "4",
     "5",
     "6"
    ]
   },
   {
    "numero": "3",
    "mission": "Encaisser les ventes",
    "activites": [
     "Facturer les médicaments",
     "Encaisser et remettre un reçu",
     "Clôturer la caisse en fin de service"
    ],
    "indicateurs": [
     "0 écart de caisse non justifié",
     "100 % des ventes enregistrées"
    ],
    "numerosActivites": [
     "7",
     "8",
     "9"
    ]
   },
   {
    "numero": "4",
    "mission": "Conseiller et informer",
    "activites": [
     "Informer sur le bon usage des médicaments",
     "Orienter vers le médecin si nécessaire"
    ],
    "indicateurs": [
     "Satisfaction des patients supérieure à 90 % à l’enquête semestrielle"
    ],
    "numerosActivites": [
     "10",
     "11"
    ]
   }
  ],
  "missionsAcompleter": false,
  "relationsInternesEntites": "Directrice Administrative (DA)\nGestionnaire de stock\nMédecins généralistes\nInfirmiers\nSecrétaires médicaux",
  "relationsInternesMoyens": "Contacts physiques\nTéléphone\nMessagerie interne\nNotes de service",
  "relationsExternesEntites": "Patients et familles\nGrossistes pharmaceutiques\nCompagnies d’assurance",
  "relationsExternesMoyens": "Contacts physiques\nTéléphone\nMessagerie électronique\nCourriers",
  "environnementLieux": "Pharmacie",
  "environnementMoyens": "Comptoir, armoire sécurisée, réfrigérateur, ordinateur, caisse, logiciel de gestion de la clinique",
  "diplomes": "Diplôme d’aide-pharmacien, de préparateur en pharmacie ou équivalent",
  "savoirFaire": "Connaissance des médicaments et des posologies\nGestion de stock\nEncaissement\nMaîtrise de l’outil informatique",
  "savoirEtre": "Respect de la hiérarchie\nRespect du secret professionnel\nCourtoisie avec les collègues et les usagers\nPonctualité et assiduité\nTravail en équipe et sous pression\nSens de la précision",
  "source": "Contenu rédigé le 02/12/2026 sur décision de la Direction (tout renseigner et valider) : aucune description de poste n’a été remise pour ce poste, la fiche est standard du métier en clinique, à confirmer et à ajuster par la Direction ; indicateurs : cibles proposées, à valider"
 },
 "PST008": {
  "intitule": "Agents de Sécurités",
  "redigee": true,
  "elaboration": "2026-12-02",
  "miseAJour": "2026-12-02",
  "archivage": "FP/CNT/008",
  "rattachement": "Sécurité",
  "niveauN": "Sécurité et surveillance",
  "niveauSup": "Directrice Administrative (DA)",
  "niveauInf": "Aucun",
  "statutTitulaire": "Employé",
  "textes": "Code du travail du Bénin (loi n° 98-004 du 27 janvier 1998)\nContrat de travail\nRèglement intérieur de la clinique",
  "resume": "Assurer la sécurité des personnes, des biens et des locaux de la clinique, jour et nuit, et contribuer au bon ordre des accès.",
  "missions": [
   {
    "numero": "1",
    "mission": "Contrôler les accès",
    "activites": [
     "Surveiller les entrées et sorties",
     "Orienter les visiteurs",
     "Faire respecter les horaires et le règlement de visite"
    ],
    "indicateurs": [
     "100 % des visiteurs orientés à l’entrée",
     "0 accès non autorisé aux zones réservées"
    ],
    "numerosActivites": [
     "1",
     "2",
     "3"
    ]
   },
   {
    "numero": "2",
    "mission": "Assurer la sécurité des biens et des personnes",
    "activites": [
     "Effectuer des rondes régulières",
     "Signaler tout incident à la Direction",
     "Surveiller le parking et les équipements extérieurs"
    ],
    "indicateurs": [
     "Au moins 4 rondes consignées par nuit",
     "Incident signalé dans l’heure"
    ],
    "numerosActivites": [
     "4",
     "5",
     "6"
    ]
   },
   {
    "numero": "3",
    "mission": "Veiller au bon fonctionnement des équipements de sécurité",
    "activites": [
     "Contrôler l’éclairage, les portails et le groupe électrogène",
     "Alerter en cas de panne"
    ],
    "indicateurs": [
     "Panne signalée le jour même",
     "Groupe électrogène vérifié chaque semaine"
    ],
    "numerosActivites": [
     "7",
     "8"
    ]
   },
   {
    "numero": "4",
    "mission": "Tenir la main courante",
    "activites": [
     "Consigner les événements du service",
     "Transmettre les consignes à l’équipe suivante"
    ],
    "indicateurs": [
     "100 % des relèves consignées"
    ],
    "numerosActivites": [
     "9",
     "10"
    ]
   }
  ],
  "missionsAcompleter": false,
  "relationsInternesEntites": "Directrice Administrative (DA)\nAgents d’entretiens\nSecrétaires médicaux\nInfirmiers",
  "relationsInternesMoyens": "Contacts physiques\nTéléphone\nMessagerie interne\nNotes de service",
  "relationsExternesEntites": "Police ou gendarmerie (urgences)\nSapeurs-pompiers\nVisiteurs et familles",
  "relationsExternesMoyens": "Contacts physiques\nTéléphone\nMessagerie électronique\nCourriers",
  "environnementLieux": "Entrée de la clinique\nParking\nEnceinte de la clinique",
  "environnementMoyens": "Lampe, registre de main courante, téléphone, tenue de service",
  "diplomes": "BEPC minimum, formation en gardiennage souhaitée",
  "savoirFaire": "Vigilance\nGestion des incidents\nConnaissance des consignes de sécurité incendie",
  "savoirEtre": "Respect de la hiérarchie\nRespect du secret professionnel\nCourtoisie avec les collègues et les usagers\nPonctualité et assiduité\nTravail en équipe et sous pression\nSang-froid et sens des responsabilités",
  "source": "Contenu rédigé le 02/12/2026 sur décision de la Direction (tout renseigner et valider) : aucune description de poste n’a été remise pour ce poste, la fiche est standard du métier en clinique, à confirmer et à ajuster par la Direction ; indicateurs : cibles proposées, à valider"
 },
 "PST009": {
  "intitule": "Agents d’Entretiens",
  "redigee": true,
  "elaboration": "2026-12-02",
  "miseAJour": "2026-12-02",
  "archivage": "FP/CNT/009",
  "rattachement": "Entretien",
  "niveauN": "Entretien et hygiène",
  "niveauSup": "Directeur Médical",
  "niveauInf": "Aucun",
  "statutTitulaire": "Employé",
  "textes": "Code du travail du Bénin (loi n° 98-004 du 27 janvier 1998)\nContrat de travail\nRèglement intérieur de la clinique\nRèglement relatif à l’hygiène hospitalière",
  "resume": "Assurer la propreté et l’hygiène des locaux de la clinique, la gestion des déchets et l’entretien du linge.",
  "missions": [
   {
    "numero": "1",
    "mission": "Entretenir les locaux",
    "activites": [
     "Nettoyer et désinfecter les chambres, salles de soins, couloirs et sanitaires",
     "Respecter les protocoles de bio-nettoyage",
     "Réapprovisionner les consommables d’hygiène"
    ],
    "indicateurs": [
     "100 % des locaux nettoyés selon le planning",
     "Contrôle hygiène hebdomadaire sans non-conformité majeure"
    ],
    "numerosActivites": [
     "1",
     "2",
     "3"
    ]
   },
   {
    "numero": "2",
    "mission": "Gérer les déchets",
    "activites": [
     "Trier les déchets ordinaires et biomédicaux",
     "Évacuer les déchets vers les lieux prévus",
     "Respecter les règles de sécurité"
    ],
    "indicateurs": [
     "0 erreur de tri constatée par mois",
     "Collecte biomédicale quotidienne"
    ],
    "numerosActivites": [
     "4",
     "5",
     "6"
    ]
   },
   {
    "numero": "3",
    "mission": "Entretenir le linge",
    "activites": [
     "Collecter, laver et ranger le linge",
     "Distribuer le linge propre aux services"
    ],
    "indicateurs": [
     "Linge propre disponible dans 100 % des chambres"
    ],
    "numerosActivites": [
     "7",
     "8"
    ]
   },
   {
    "numero": "4",
    "mission": "Signaler les dysfonctionnements",
    "activites": [
     "Signaler les pannes et dégradations",
     "Tenir les registres d’entretien"
    ],
    "indicateurs": [
     "Signalement dans la journée"
    ],
    "numerosActivites": [
     "9",
     "10"
    ]
   }
  ],
  "missionsAcompleter": false,
  "relationsInternesEntites": "Directeur Médical\nInfirmiers\nAide-soignante\nAgents de sécurités",
  "relationsInternesMoyens": "Contacts physiques\nTéléphone\nMessagerie interne\nNotes de service",
  "relationsExternesEntites": "Fournisseurs de produits d’entretien",
  "relationsExternesMoyens": "Contacts physiques\nTéléphone\nMessagerie électronique\nCourriers",
  "environnementLieux": "Ensemble des locaux de la clinique",
  "environnementMoyens": "Produits d’entretien, balais, serpillières, chariot de ménage, équipements de protection individuelle",
  "diplomes": "Certificat d’études primaires minimum",
  "savoirFaire": "Techniques de nettoyage et de désinfection\nConnaissance des règles d’hygiène hospitalière\nTri des déchets",
  "savoirEtre": "Respect de la hiérarchie\nRespect du secret professionnel\nCourtoisie avec les collègues et les usagers\nPonctualité et assiduité\nTravail en équipe et sous pression\nSens de l’hygiène et de la propreté",
  "source": "Contenu rédigé le 02/12/2026 sur décision de la Direction (tout renseigner et valider) : aucune description de poste n’a été remise pour ce poste, la fiche est standard du métier en clinique, à confirmer et à ajuster par la Direction ; indicateurs : cibles proposées, à valider"
 },
 "PST010": {
  "intitule": "Chauffeur Coursier",
  "redigee": true,
  "elaboration": "2026-12-02",
  "miseAJour": "2026-12-02",
  "archivage": "FP/CNT/010",
  "rattachement": "Accueil",
  "niveauN": "Transport et courses",
  "niveauSup": "Secrétaires Médicaux",
  "niveauInf": "Aucun",
  "statutTitulaire": "Employé",
  "textes": "Code du travail du Bénin (loi n° 98-004 du 27 janvier 1998)\nContrat de travail\nRèglement intérieur de la clinique\nCode de la route du Bénin",
  "resume": "Assurer les déplacements et les courses de la clinique : dépôts bancaires, démarches administratives, livraisons, transport de documents et de produits.",
  "missions": [
   {
    "numero": "1",
    "mission": "Assurer les courses de la clinique",
    "activites": [
     "Effectuer les dépôts et retraits bancaires sur ordre de la DA",
     "Déposer et retirer le courrier et les dossiers administratifs",
     "Acheter les petits articles urgents sur ordre"
    ],
    "indicateurs": [
     "100 % des dépôts de recettes faits le jour prévu",
     "0 pièce égarée"
    ],
    "numerosActivites": [
     "1",
     "2",
     "3"
    ]
   },
   {
    "numero": "2",
    "mission": "Assurer les transports",
    "activites": [
     "Transporter le personnel ou des patients dans le véhicule de la clinique selon les consignes",
     "Livrer les échantillons et résultats"
    ],
    "indicateurs": [
     "100 % des transports effectués dans le créneau demandé"
    ],
    "numerosActivites": [
     "4",
     "5"
    ]
   },
   {
    "numero": "3",
    "mission": "Entretenir le véhicule",
    "activites": [
     "Vérifier le niveau d’huile, les pneus et l’état général",
     "Signaler les pannes",
     "Tenir le carnet de bord"
    ],
    "indicateurs": [
     "Carnet de bord à jour à 100 %",
     "Panne signalée le jour même"
    ],
    "numerosActivites": [
     "6",
     "7",
     "8"
    ]
   },
   {
    "numero": "4",
    "mission": "Rendre compte",
    "activites": [
     "Remettre les justificatifs des dépenses",
     "Rendre compte des courses à sa hiérarchie"
    ],
    "indicateurs": [
     "Justificatifs remis dans la journée"
    ],
    "numerosActivites": [
     "9",
     "10"
    ]
   }
  ],
  "missionsAcompleter": false,
  "relationsInternesEntites": "Secrétaires Médicaux\nDirectrice Administrative (DA)\nComptable",
  "relationsInternesMoyens": "Contacts physiques\nTéléphone\nMessagerie interne\nNotes de service",
  "relationsExternesEntites": "Banques et microfinances\nAdministrations\nFournisseurs",
  "relationsExternesMoyens": "Contacts physiques\nTéléphone\nMessagerie électronique\nCourriers",
  "environnementLieux": "Déplacements en ville\nGarage de la clinique",
  "environnementMoyens": "Véhicule de la clinique, carnet de bord, téléphone",
  "diplomes": "BEPC minimum, permis de conduire en cours de validité",
  "savoirFaire": "Conduite sûre\nConnaissance de la ville de Natitingou\nNotions de mécanique de base",
  "savoirEtre": "Respect de la hiérarchie\nRespect du secret professionnel\nCourtoisie avec les collègues et les usagers\nPonctualité et assiduité\nTravail en équipe et sous pression\nHonnêteté dans le maniement des fonds",
  "source": "Contenu rédigé le 02/12/2026 sur décision de la Direction (tout renseigner et valider) : aucune description de poste n’a été remise pour ce poste, la fiche est standard du métier en clinique, à confirmer et à ajuster par la Direction ; indicateurs : cibles proposées, à valider"
 },
 "PST011": {
  "intitule": "Médecins Généralistes",
  "redigee": true,
  "elaboration": "2026-12-02",
  "miseAJour": "2026-12-02",
  "archivage": "FP/CNT/011",
  "rattachement": "Médecine générale",
  "niveauN": "Consultation et soins médicaux",
  "niveauSup": "Directeur Médical",
  "niveauInf": "Aucun",
  "statutTitulaire": "Employé",
  "textes": "Code du travail du Bénin (loi n° 98-004 du 27 janvier 1998)\nContrat de travail\nRèglement intérieur de la clinique\nCode de déontologie médicale",
  "resume": "Consulter, diagnostiquer, prescrire et suivre les patients en consultation et en hospitalisation, dans le respect de l’éthique médicale.",
  "missions": [
   {
    "numero": "1",
    "mission": "Assurer les consultations",
    "activites": [
     "Interroger et examiner les patients",
     "Poser le diagnostic et prescrire les examens et traitements",
     "Renseigner le dossier médical à chaque consultation"
    ],
    "indicateurs": [
     "100 % des consultations avec dossier renseigné",
     "Délai d’attente du patient inférieur à 30 minutes"
    ],
    "numerosActivites": [
     "1",
     "2",
     "3"
    ]
   },
   {
    "numero": "2",
    "mission": "Suivre les patients hospitalisés",
    "activites": [
     "Visiter les patients chaque jour",
     "Adapter les prescriptions",
     "Décider des entrées et sorties avec le Directeur Médical"
    ],
    "indicateurs": [
     "100 % des patients hospitalisés vus chaque jour",
     "Compte rendu de sortie remis le jour de la sortie"
    ],
    "numerosActivites": [
     "4",
     "5",
     "6"
    ]
   },
   {
    "numero": "3",
    "mission": "Assurer la continuité des soins",
    "activites": [
     "Participer au planning de garde",
     "Orienter ou référer vers une structure spécialisée si nécessaire",
     "Établir les certificats et documents médicaux"
    ],
    "indicateurs": [
     "100 % des gardes assurées",
     "Certificat remis dans les 24 heures"
    ],
    "numerosActivites": [
     "7",
     "8",
     "9"
    ]
   },
   {
    "numero": "4",
    "mission": "Respecter la qualité et la sécurité",
    "activites": [
     "Appliquer les protocoles de la clinique",
     "Déclarer les incidents",
     "Participer aux staffs"
    ],
    "indicateurs": [
     "Au moins 80 % de présence aux staffs",
     "100 % des incidents déclarés"
    ],
    "numerosActivites": [
     "10",
     "11",
     "12"
    ]
   }
  ],
  "missionsAcompleter": false,
  "relationsInternesEntites": "Directeur Médical\nInfirmiers\nSages-femmes\nLaborantins\nÉchographiste\nDispensatrices\nSecrétaires médicaux",
  "relationsInternesMoyens": "Contacts physiques\nTéléphone\nMessagerie interne\nNotes de service",
  "relationsExternesEntites": "Patients et familles\nStructures de référence\nCompagnies d’assurance",
  "relationsExternesMoyens": "Contacts physiques\nTéléphone\nMessagerie électronique\nCourriers",
  "environnementLieux": "Salles de consultation\nHospitalisation\nSalle de soins",
  "environnementMoyens": "Matériel d’examen clinique, ordinateur, logiciel de gestion de la clinique, téléphone",
  "diplomes": "Doctorat en médecine\nInscription à l’Ordre des médecins",
  "savoirFaire": "Diagnostic et prise en charge des pathologies courantes\nGestes d’urgence\nTenue du dossier médical\nMaîtrise de l’outil informatique",
  "savoirEtre": "Respect de la hiérarchie\nRespect du secret professionnel\nCourtoisie avec les collègues et les usagers\nPonctualité et assiduité\nTravail en équipe et sous pression\nSens de l’écoute et empathie",
  "source": "Contenu rédigé le 02/12/2026 sur décision de la Direction (tout renseigner et valider) : aucune description de poste n’a été remise pour ce poste, la fiche est standard du métier en clinique, à confirmer et à ajuster par la Direction ; indicateurs : cibles proposées, à valider"
 },
 "PST012": {
  "intitule": "Echographiste",
  "redigee": true,
  "elaboration": "2026-12-02",
  "miseAJour": "2026-12-02",
  "archivage": "FP/CNT/012",
  "rattachement": "Imagerie / Échographie",
  "niveauN": "Imagerie médicale",
  "niveauSup": "Directeur Médical",
  "niveauInf": "Aucun",
  "statutTitulaire": "Employé",
  "textes": "Code du travail du Bénin (loi n° 98-004 du 27 janvier 1998)\nContrat de travail\nRèglement intérieur de la clinique\nCode de déontologie médicale",
  "resume": "Réaliser les examens d’échographie prescrits, en rédiger le compte rendu et en assurer la remise dans les délais.",
  "missions": [
   {
    "numero": "1",
    "mission": "Réaliser les examens d’échographie",
    "activites": [
     "Accueillir et installer le patient",
     "Réaliser l’examen prescrit",
     "Conserver les clichés dans le dossier du patient"
    ],
    "indicateurs": [
     "100 % des examens réalisés avec une prescription",
     "Délai d’attente inférieur à 24 heures sur rendez-vous"
    ],
    "numerosActivites": [
     "1",
     "2",
     "3"
    ]
   },
   {
    "numero": "2",
    "mission": "Rédiger et remettre les comptes rendus",
    "activites": [
     "Rédiger le compte rendu",
     "Signer et remettre le résultat",
     "Prévenir le prescripteur en cas de résultat urgent"
    ],
    "indicateurs": [
     "Compte rendu remis dans l’heure suivant l’examen",
     "100 % des résultats urgents signalés immédiatement"
    ],
    "numerosActivites": [
     "4",
     "5",
     "6"
    ]
   },
   {
    "numero": "3",
    "mission": "Entretenir le matériel",
    "activites": [
     "Nettoyer la sonde et le matériel entre deux patients",
     "Signaler les pannes",
     "Veiller à la maintenance de l’appareil"
    ],
    "indicateurs": [
     "Appareil disponible plus de 95 % du temps"
    ],
    "numerosActivites": [
     "7",
     "8",
     "9"
    ]
   },
   {
    "numero": "4",
    "mission": "Tenir le registre d’activité",
    "activites": [
     "Enregistrer chaque examen",
     "Transmettre l’activité mensuelle à la Direction"
    ],
    "indicateurs": [
     "Registre à jour à 100 %"
    ],
    "numerosActivites": [
     "10",
     "11"
    ]
   }
  ],
  "missionsAcompleter": false,
  "relationsInternesEntites": "Directeur Médical\nMédecins généralistes\nSages-femmes\nSecrétaires médicaux\nGestionnaire de stock",
  "relationsInternesMoyens": "Contacts physiques\nTéléphone\nMessagerie interne\nNotes de service",
  "relationsExternesEntites": "Patients et familles\nFournisseur du matériel d’imagerie",
  "relationsExternesMoyens": "Contacts physiques\nTéléphone\nMessagerie électronique\nCourriers",
  "environnementLieux": "Salle d’échographie",
  "environnementMoyens": "Échographe, sondes, gel, ordinateur, imprimante, logiciel de gestion de la clinique",
  "diplomes": "Doctorat en médecine avec formation en échographie, ou diplôme équivalent reconnu",
  "savoirFaire": "Maîtrise de l’échographie abdomino-pelvienne et obstétricale\nRédaction de comptes rendus\nMaîtrise de l’outil informatique",
  "savoirEtre": "Respect de la hiérarchie\nRespect du secret professionnel\nCourtoisie avec les collègues et les usagers\nPonctualité et assiduité\nTravail en équipe et sous pression\nSens de la précision et de la confidentialité",
  "source": "Contenu rédigé le 02/12/2026 sur décision de la Direction (tout renseigner et valider) : aucune description de poste n’a été remise pour ce poste, la fiche est standard du métier en clinique, à confirmer et à ajuster par la Direction ; indicateurs : cibles proposées, à valider"
 },
 "PST013": {
  "intitule": "Laborantins",
  "redigee": true,
  "elaboration": "2026-12-02",
  "miseAJour": "2026-12-02",
  "archivage": "FP/CNT/013",
  "rattachement": "Laboratoire",
  "niveauN": "Laboratoire d’analyses médicales",
  "niveauSup": "Directeur Médical",
  "niveauInf": "Aucun",
  "statutTitulaire": "Employé",
  "textes": "Code du travail du Bénin (loi n° 98-004 du 27 janvier 1998)\nContrat de travail\nRèglement intérieur de la clinique\nRèglement sur la biosécurité en laboratoire",
  "resume": "Réaliser les prélèvements et les analyses biologiques prescrits, valider et remettre les résultats dans les délais.",
  "missions": [
   {
    "numero": "1",
    "mission": "Réaliser les prélèvements",
    "activites": [
     "Accueillir le patient et vérifier son identité",
     "Effectuer le prélèvement",
     "Identifier et acheminer les échantillons"
    ],
    "indicateurs": [
     "0 erreur d’identification d’échantillon",
     "100 % des prélèvements tracés"
    ],
    "numerosActivites": [
     "1",
     "2",
     "3"
    ]
   },
   {
    "numero": "2",
    "mission": "Réaliser les analyses",
    "activites": [
     "Réaliser les analyses selon les procédures",
     "Contrôler la qualité par des contrôles internes",
     "Valider et saisir les résultats"
    ],
    "indicateurs": [
     "Délai de rendu des examens courants inférieur à 2 heures",
     "100 % des séries avec contrôle qualité"
    ],
    "numerosActivites": [
     "4",
     "5",
     "6"
    ]
   },
   {
    "numero": "3",
    "mission": "Remettre et transmettre les résultats",
    "activites": [
     "Remettre les résultats au patient ou au prescripteur",
     "Prévenir immédiatement en cas de valeur critique"
    ],
    "indicateurs": [
     "100 % des valeurs critiques signalées immédiatement"
    ],
    "numerosActivites": [
     "7",
     "8"
    ]
   },
   {
    "numero": "4",
    "mission": "Gérer le matériel et les réactifs",
    "activites": [
     "Suivre le stock de réactifs",
     "Entretenir les appareils",
     "Éliminer les déchets biomédicaux selon les règles"
    ],
    "indicateurs": [
     "0 rupture de réactif sur les examens courants",
     "Maintenance préventive mensuelle faite"
    ],
    "numerosActivites": [
     "9",
     "10",
     "11"
    ]
   }
  ],
  "missionsAcompleter": false,
  "relationsInternesEntites": "Directeur Médical\nMédecins généralistes\nInfirmiers\nGestionnaire de stock\nSecrétaires médicaux",
  "relationsInternesMoyens": "Contacts physiques\nTéléphone\nMessagerie interne\nNotes de service",
  "relationsExternesEntites": "Patients et familles\nFournisseurs de réactifs\nLaboratoires de référence",
  "relationsExternesMoyens": "Contacts physiques\nTéléphone\nMessagerie électronique\nCourriers",
  "environnementLieux": "Laboratoire\nSalle de prélèvement",
  "environnementMoyens": "Paillasse, automates et microscope, réactifs, centrifugeuse, réfrigérateur, ordinateur, logiciel de gestion de la clinique",
  "diplomes": "Diplôme de technicien supérieur de laboratoire ou de biologie médicale",
  "savoirFaire": "Techniques de prélèvement et d’analyse\nContrôle qualité\nBiosécurité\nMaîtrise de l’outil informatique",
  "savoirEtre": "Respect de la hiérarchie\nRespect du secret professionnel\nCourtoisie avec les collègues et les usagers\nPonctualité et assiduité\nTravail en équipe et sous pression\nRigueur et sens de la précision",
  "source": "Contenu rédigé le 02/12/2026 sur décision de la Direction (tout renseigner et valider) : aucune description de poste n’a été remise pour ce poste, la fiche est standard du métier en clinique, à confirmer et à ajuster par la Direction ; indicateurs : cibles proposées, à valider"
 },
 "PST014": {
  "redigee": true,
  "intitule": "Infirmier Général (IG)",
  "elaboration": "2023-10-26",
  "archivage": "213/10/CNT/DA/2023",
  "rattachement": "Soins infirmiers",
  "niveauN": "Exécutant",
  "niveauSup": "Directeur Médical",
  "niveauInf": "Sages-femmes, Aide-soignante",
  "textes": "Convention collective du travail\nContrat de travail\nNote de service portant nomination de l’IG",
  "resume": "Contrôler le personnel, superviser les soins, produire les statistiques, régler les conflits.",
  "anomalie": "Le document numérote deux fois « Activité 8 » (surveiller l’utilisation du portable, puis faire la visite des patients) et saute les activités 17 à 19 ; la case « mise à jour » est un tiret (non renseignée). Numéros relevés tels quels.",
  "missions": [
   {
    "numero": "1",
    "mission": "Contrôler le personnel",
    "activites": [
     "Contrôler et superviser l’exécution des soins prescrits par les Médecins/Sages-femmes",
     "Vérifier le bon remplissage des documents de transfusion sanguine",
     "Veiller au bon remplissage des différents registres en vigueur",
     "Contrôler la bonne tenue des documents médicaux",
     "Veiller au port des tenues réglementaires",
     "Veiller à l’exécution des programmes nationaux",
     "Surveiller les retards, les sorties et les absences non autorisées",
     "Surveiller l’utilisation de portable durant le service"
    ],
    "numerosActivites": [
     "1",
     "2",
     "3",
     "4",
     "5",
     "6",
     "7",
     "8"
    ],
    "indicateurs": [
     "100 % des documents de TS sont vérifiés et corrigés /mois",
     "100 % des registres sont contrôlés /mois",
     "100 % des agents sont en tenue réglementaire",
     "95 % des retards constatés et notifiés"
    ]
   },
   {
    "numero": "2",
    "mission": "Participer aux soins",
    "activites": [
     "Faire la visite des patients avec les Médecins",
     "Superviser les soins infirmiers aux patients",
     "Informer les médecins et chirurgien des cas réputés graves"
    ],
    "numerosActivites": [
     "8",
     "9",
     "10"
    ],
    "indicateurs": []
   },
   {
    "numero": "3",
    "mission": "Commander les registres à mettre à la disposition du personnel",
    "activites": [
     "Collecter les données pour les statistiques",
     "Transmettre les statistiques à la zone sanitaire à bonne date"
    ],
    "numerosActivites": [
     "11",
     "12"
    ],
    "indicateurs": [
     "100 % des statistiques mensuelles transmises à bonne date"
    ]
   },
   {
    "numero": "4",
    "mission": "Régler les conflits entre agents et avec les usagers",
    "activites": [
     "Écouter les agents en conflit et faire la réconciliation",
     "Faire la médiation entre usagers en conflit"
    ],
    "numerosActivites": [
     "13",
     "14"
    ],
    "indicateurs": [
     "Au moins 75 % des conflits réglés"
    ]
   },
   {
    "numero": "5",
    "mission": "Représenter la clinique au besoin aux différentes réunions avec la DDS, Zone Sanitaire etc. Faire le planning de travail du personnel paramédical",
    "activites": [
     "Conseiller l’administration sur les améliorations à apporter pour la bonne marche du travail",
     "Servir d’intermédiaire entre l’administration et le personnel",
     "Signaler les pannes, défectuosités constatées sur les matériels mis à disposition du personnel",
     "Participer aux réunions et aux prises de décisions pour la clinique",
     "Participer à l’élaboration des protocoles de soins de la CNT",
     "Faire des staffs cliniques avec les Infirmiers et Sages-femmes",
     "Veiller à l’hygiène"
    ],
    "numerosActivites": [
     "15",
     "16",
     "20",
     "21",
     "22",
     "23",
     "24"
    ],
    "indicateurs": [
     "80 % de suggestions faites à l’administration",
     "100 % des pannes sont signalées",
     "Au moins 12 staffs cliniques effectués/an"
    ]
   }
  ],
  "relationsInternes": "Clinique Nassièra Too\nTous les secteurs de la CNT",
  "contactsInternes": "Contacts physiques\nCorporate ou non\nMails\nCourriers",
  "relationsExternes": "DDS\nZone Sanitaire Nati\nMS\nUsagers",
  "contactsExternes": "Contacts physiques\nCorporate ou non\nMails\nCourriers",
  "environnementLieux": "CNT\nSecteur soins",
  "environnement": "Mobilier de bureau, armoire, brasseur, PC, imprimante, connexion internet, corporate, oxymètre de pouls, stéthoscope, tensiomètre.",
  "diplomes": "Diplôme d’Infirmier d’État",
  "savoirFaire": "Expérience professionnelle d’au moins 02 ans\nMaîtrise de la déontologie médicale\nConnaissances des textes réglementaires\nFacilité à communiquer et habileté diplomatique\nTravail en équipe et sous pression\nMaîtrise minimale de l’outil informatique et de l’internet",
  "savoirEtre": "Respect de la hiérarchie\nCourtoisie avec les collègues\nCourtoisie avec les usagers\nÉviction des actes immoraux : ivresse, propos déplacés, vol…",
  "source": "Description de poste du 26/10/2023 ; rattachement, niveaux N+1 et N−1 alignés le 02/12/2026 sur l’organigramme de la clinique",
  "statutTitulaire": "Employé",
  "missionsAcompleter": false
 },
 "PST015": {
  "intitule": "Sages-Femmes",
  "redigee": true,
  "elaboration": "2026-12-02",
  "miseAJour": "2026-12-02",
  "archivage": "FP/CNT/015",
  "rattachement": "Maternité",
  "niveauN": "Maternité et soins obstétricaux",
  "niveauSup": "Infirmiers",
  "niveauInf": "Aucun",
  "statutTitulaire": "Employé",
  "textes": "Code du travail du Bénin (loi n° 98-004 du 27 janvier 1998)\nContrat de travail\nRèglement intérieur de la clinique\nCode de déontologie des sages-femmes\nTextes sur la santé de la reproduction",
  "resume": "Assurer le suivi des grossesses, les accouchements et les soins de la mère et du nouveau-né, dans le respect des protocoles de la clinique.",
  "missions": [
   {
    "numero": "1",
    "mission": "Assurer le suivi des grossesses",
    "activites": [
     "Réaliser les consultations prénatales",
     "Dépister les grossesses à risque",
     "Conseiller les femmes enceintes"
    ],
    "indicateurs": [
     "100 % des consultations prénatales renseignées au dossier",
     "Grossesse à risque orientée le jour du dépistage"
    ],
    "numerosActivites": [
     "1",
     "2",
     "3"
    ]
   },
   {
    "numero": "2",
    "mission": "Assurer les accouchements",
    "activites": [
     "Surveiller le travail avec le partogramme",
     "Réaliser l’accouchement et la délivrance",
     "Appeler le médecin en cas de complication"
    ],
    "indicateurs": [
     "100 % des accouchements avec partogramme",
     "Appel du médecin en moins de 10 minutes en cas de complication"
    ],
    "numerosActivites": [
     "4",
     "5",
     "6"
    ]
   },
   {
    "numero": "3",
    "mission": "Prendre en charge la mère et le nouveau-né",
    "activites": [
     "Surveiller les suites de couches",
     "Réaliser les soins du nouveau-né",
     "Établir les déclarations de naissance"
    ],
    "indicateurs": [
     "100 % des nouveau-nés avec score d’Apgar enregistré",
     "Déclaration de naissance remise avant la sortie"
    ],
    "numerosActivites": [
     "7",
     "8",
     "9"
    ]
   },
   {
    "numero": "4",
    "mission": "Gérer la salle d’accouchement",
    "activites": [
     "Préparer et entretenir le matériel",
     "Suivre les consommables",
     "Tenir le registre de la maternité"
    ],
    "indicateurs": [
     "Registre de la maternité à jour à 100 %",
     "0 rupture de consommable en salle d’accouchement"
    ],
    "numerosActivites": [
     "10",
     "11",
     "12"
    ]
   }
  ],
  "missionsAcompleter": false,
  "relationsInternesEntites": "Infirmiers\nMédecins généralistes\nÉchographiste\nLaborantins\nDispensatrices",
  "relationsInternesMoyens": "Contacts physiques\nTéléphone\nMessagerie interne\nNotes de service",
  "relationsExternesEntites": "Patientes et familles\nStructures de référence obstétricale",
  "relationsExternesMoyens": "Contacts physiques\nTéléphone\nMessagerie électronique\nCourriers",
  "environnementLieux": "Maternité\nSalle d’accouchement",
  "environnementMoyens": "Matériel obstétrical, table d’accouchement, doppler fœtal, matériel de réanimation néonatale, ordinateur",
  "diplomes": "Diplôme d’État de sage-femme",
  "savoirFaire": "Surveillance du travail et accouchement\nSoins du nouveau-né\nGestes d’urgence obstétricale\nTenue du dossier obstétrical",
  "savoirEtre": "Respect de la hiérarchie\nRespect du secret professionnel\nCourtoisie avec les collègues et les usagers\nPonctualité et assiduité\nTravail en équipe et sous pression\nEmpathie et disponibilité",
  "source": "Contenu rédigé le 02/12/2026 sur décision de la Direction (tout renseigner et valider) : aucune description de poste n’a été remise pour ce poste, la fiche est standard du métier en clinique, à confirmer et à ajuster par la Direction ; indicateurs : cibles proposées, à valider"
 },
 "PST016": {
  "intitule": "Aide-Soignante",
  "redigee": true,
  "elaboration": "2026-12-02",
  "miseAJour": "2026-12-02",
  "archivage": "FP/CNT/016",
  "rattachement": "Soins infirmiers",
  "niveauN": "Soins de base",
  "niveauSup": "Infirmiers",
  "niveauInf": "Aucun",
  "statutTitulaire": "Employé",
  "textes": "Code du travail du Bénin (loi n° 98-004 du 27 janvier 1998)\nContrat de travail\nRèglement intérieur de la clinique",
  "resume": "Assister les infirmiers dans les soins de base, le confort, l’hygiène et la surveillance des patients hospitalisés.",
  "missions": [
   {
    "numero": "1",
    "mission": "Assurer les soins de base et le confort",
    "activites": [
     "Aider à la toilette, à l’habillage et aux repas",
     "Installer et mobiliser les patients",
     "Refaire les lits"
    ],
    "indicateurs": [
     "100 % des patients dépendants aidés à la toilette chaque jour",
     "Lit refait dans l’heure suivant la sortie"
    ],
    "numerosActivites": [
     "1",
     "2",
     "3"
    ]
   },
   {
    "numero": "2",
    "mission": "Surveiller les patients",
    "activites": [
     "Relever les constantes sur demande",
     "Signaler toute anomalie à l’infirmier",
     "Répondre aux appels des patients"
    ],
    "indicateurs": [
     "100 % des anomalies signalées immédiatement",
     "Appel patient pris en charge en moins de 5 minutes"
    ],
    "numerosActivites": [
     "4",
     "5",
     "6"
    ]
   },
   {
    "numero": "3",
    "mission": "Assurer l’hygiène du service",
    "activites": [
     "Participer au bio-nettoyage du matériel de soins",
     "Trier le linge et les déchets",
     "Réapprovisionner les chariots"
    ],
    "indicateurs": [
     "0 chariot de soins incomplet",
     "Respect de 100 % des protocoles d’hygiène des mains"
    ],
    "numerosActivites": [
     "7",
     "8",
     "9"
    ]
   },
   {
    "numero": "4",
    "mission": "Accompagner les patients et les familles",
    "activites": [
     "Accueillir les familles",
     "Transporter les patients dans la clinique",
     "Transmettre les informations à l’équipe"
    ],
    "indicateurs": [
     "100 % des transmissions faites à la relève"
    ],
    "numerosActivites": [
     "10",
     "11",
     "12"
    ]
   }
  ],
  "missionsAcompleter": false,
  "relationsInternesEntites": "Infirmiers\nSages-femmes\nMédecins généralistes\nAgents d’entretiens",
  "relationsInternesMoyens": "Contacts physiques\nTéléphone\nMessagerie interne\nNotes de service",
  "relationsExternesEntites": "Patients et familles",
  "relationsExternesMoyens": "Contacts physiques\nTéléphone\nMessagerie électronique\nCourriers",
  "environnementLieux": "Hospitalisation\nChambres\nSalle de soins",
  "environnementMoyens": "Chariot de soins, matériel de toilette, tensiomètre et thermomètre, équipements de protection individuelle",
  "diplomes": "Diplôme d’aide-soignant ou certificat équivalent",
  "savoirFaire": "Soins d’hygiène et de confort\nMobilisation des patients\nConnaissance des règles d’hygiène",
  "savoirEtre": "Respect de la hiérarchie\nRespect du secret professionnel\nCourtoisie avec les collègues et les usagers\nPonctualité et assiduité\nTravail en équipe et sous pression\nPatience et empathie",
  "source": "Contenu rédigé le 02/12/2026 sur décision de la Direction (tout renseigner et valider) : aucune description de poste n’a été remise pour ce poste, la fiche est standard du métier en clinique, à confirmer et à ajuster par la Direction ; indicateurs : cibles proposées, à valider"
 }
};
