# Évaluation du catalogue de modules externe face à l'existant (23/11/2026)

Source : texte fourni par la Direction le 23/11/2026, qui décrit les modules d'un autre produit hospitalier (eHospital Systems). Ce texte n'est pas une décision. Il sert à repérer ce qui manque ici, sans rien ajouter qui n'ait été demandé (décision BK 23 : évaluer l'existant, puis rédiger un PRD pour ce qui manque).

Méthode : lecture du manifeste de navigation de la maquette (`prototype_html/assets/js/nav.js`, source des écrans) et recherche de mots clés. Ce qui suit est une MESURE DE PRÉSENCE d'un écran, pas une vérification de sa complétude : un écran présent peut ne pas couvrir tout ce que le texte décrit. Rien n'a été relu écran par écran.

## 1. Déjà présent dans le périmètre (écran trouvé)

| Module du texte | Écran ou module de la maquette |
|---|---|
| Gestion de la pharmacie, stocks, lots, péremption | M6 Pharmacie & Stocks (FEFO, RG-05) |
| Gestion des stocks, achats, bons de commande | M6, M7 Achats & Fournisseurs (commande de stock gros, RG-04) |
| Gestion des consultants, consultations | M2 Consultations & prescriptions |
| Gestion de la sécurité, rôles, audit | M14 Sécurité & Utilisateurs (RBAC, journal d'audit, RG-12, RG-13) |
| Gestion des actifs | M12 Immobilisations & amortissements |
| Dossiers cliniques | M1 Patients & Dossier médical |
| Assurances et payeurs | M9 Assurances & Créances (RG-09) |
| Accueil, rendez-vous, constantes | M2 Rendez-vous & visites, M1 Constantes à l'accueil |
| Rapports et analyses | Module Rapports & Impression, générateur de rapports |
| Gestion des comptes, comptabilité | M12 Comptabilité SYSCOHADA, grand livre, dépenses |
| Maintenance des équipements | M13 Parc technique & maintenance |
| Courrier électronique (messagerie) | Réglage SMTP (`cfg-smtp`), rappels et messages |
| SMS | Lot SMS-R (passerelle tenue par le relais) |
| Gestion des services et tarifs | Tarifs et prix, versions datées, prix à deux colonnes |
| Ambulances | M13 Interventions ambulance, répertoire |
| Banque de sang | M5 Banque de sang, donneurs et transfusions, M3 Surveillance transfusionnelle |
| Retour d'information, satisfaction | Satisfaction des patients, lot SAT (formulaire en ligne) |
| Présences | M10 Présences et absences, taux de présence |
| Soins infirmiers | Tableau de bord infirmier, constantes, plans de soins du module M3 |
| Bloc opératoire | M3 Comptes rendus opératoires et d'anesthésie, check-listes du bloc, statistiques du bloc |

## 2. Absent ou partiel (candidats à un PRD, à confirmer)

| Sujet | Ce qui manque | Remarque |
|---|---|---|
| Session de caisse, fond, clôture, écart | Tout | Objet de la section BK de `DECISIONS-A-VALIDER.md` |
| Crédit patient | Tout | Décidé en BK 16, amende BI 8 |
| Alimentation de caisse depuis le coffre | Tout | Décidé en BK 17 |
| Remboursement validé avant décaissement, lié au reçu d'origine | À aligner sur l'écran « Remboursements & annulations » existant | BK 13 et 14 |
| Consentement du patient et complétude du dossier (gestion de l'information de santé) | À mesurer : seul le consentement SMS est tenu | Écran de suivi de complétude, signatures, consentements légaux : non trouvé |
| Planification du bloc (salles, équipes, occupation) | À mesurer : comptes rendus et check-listes existent, pas de planning de salle trouvé | |
| Poste de soins infirmiers adapté à la tablette | À mesurer : écrans infirmier présents, aucune interface tablette dédiée trouvée | L'application mobile passe par le relais seul |
| Majorations horaires (urgence, nuit, priorité) dans les tarifs | À mesurer | Les tarifs sont versionnés par date, pas par plage horaire |
| Pointeuse biométrique | Non trouvée | Matériel, hors cible actuelle |

## 3. Écarté, avec le motif

| Sujet | Motif |
|---|---|
| Tableaux de bord Power BI, BI avancée | Hors périmètre (CDCT §4.3) |
| Interfaçage automatisé avec les assureurs (autorisations préalables, demandes électroniques) | Hors périmètre (CDCT §4.3) |
| Transfert vers QuickBooks, SAP, NetSuite | La comptabilité SYSCOHADA est dans le produit, il remplace le parc cloisonné ; aucune demande d'ERP externe |
| Envoi des résultats de laboratoire et des documents cliniques par courrier électronique | Contredit la règle 8 : le texte médical ne quitte jamais la clinique |

## 4. Proposition pour la suite

1. Rédiger d'abord un PRD « Session de caisse » (BK, 23 réponses déjà consignées), avec ses vecteurs et son plan de lots.
2. Mesurer les trois « à mesurer » du tableau 2 (complétude du dossier et consentements, planning du bloc, majorations horaires) avant de décider d'un PRD, car la mesure peut montrer que tout ou partie existe.
3. Ne rien ajouter du tableau 3.

Non vérifié : la complétude fonctionnelle de chaque écran du tableau 1, Windows, l'usage réel par les agents.
