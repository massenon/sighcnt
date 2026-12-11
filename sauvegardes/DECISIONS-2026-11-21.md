
Source : consignes écrites de la Direction à la session de travail. **Elles font foi.**

| # | Décision | Application |
|---|---|---|
| E1 | « Je valide toutes les décisions, plus de décision ouverte encore. » Toutes les décisions proposées jusqu'ici sont validées en l'état de leur proposition. | Les notes qui disaient « à confirmer par la Direction » pour une décision déjà proposée sont mises à jour (ex. question 65 de l'assistant : lecture des lits ouverte à l'aide-soignante, ambulancier refusé, comme décidé). Les VALEURS officielles (taux, comptes, tarifs, grilles) restent marquées « à valider » jusqu'à ce que l'écran de validation correspondant les confirme, avec auteur, date et motif : une décision ne remplace pas la trace d'une validation. |
| E2 | Aucun prix provisoire ne reste dans le jeu livré ni dans le code ; on peut tous les valider en lot. | Jeu livré sans prix ; « Valider les prix provisoires » (`docs/prd/DECISIONS-2026-11-21-VALIDATION-EN-LOT.md`). |
| E3 | Le régime de TVA de l'identité fiscale est un champ de sélection : exonéré, ou pas d'exonération (TVA incluse, taux lu du paramètre daté). | Écran « Paramètres fiscaux (IFU / RCCM) ». |
| E4 | Les bandeaux explicatifs des écrans « Activité des modules » et « Identité fiscale » sont supprimés ; les textes « non vérifié », « non testé » quittent le manuel ; la police du manuel est agrandie. | Code des deux écrans ; manuel administrateur. |
| E5 | L'administrateur système peut valider les taux fiscaux, l'AIB et les fiches d'aide de l'assistant ; l'auteur d'une fiche ne la valide jamais lui-même. | Gestes `fiscal_confirmer`, `fiches_aide_valider`. |

## Validations du 23/11/2026

| Sujet | Décision de la Direction |
|---|---|
| Régime de TVA | Libellés « Assujetti à la TVA » et « Exonéré de TVA » : VALIDÉS ; exonéré par défaut. |
| Régime d'imposition | Liste réel normal, réel simplifié, synthétique : VALIDÉE. |
| Verrou de session | 10 mots de passe erronés au verrou : déconnexion complète ; réglage unique synchronisé. |
| Caisse | Plusieurs versements, total exactement égal aux lignes cochées ; écran de réglage des modalités, état de caisse par jour et par modalité, rapprochement mobile money par référence : À FAIRE (agent `tr-caisse`). |

## Décisions du 23/11/2026 (mise à jour du logiciel, SMS)

| Réf. | Sujet | Décision de la Direction |
|---|---|---|
| BG 1 | Ancienneté maximale de la copie vérifiée avant migration ou import (`maj.ageMaxCopieHeures`) | 24 h |
| BG 2 | Écart de version de format toléré mère / fileul (`maj.ecartVersionTolere`) | Une version (défaut), portée à DEUX pendant un déploiement (voir BG 5) |
| BG 3 | Droit du parcours de mise à jour | Un seul droit `lancer_mise_a_jour` (administrateur, Directrice Administrative) |
| BG 4 | Lancement d'une migration de format | Explicite partout (le démarrage ne migre jamais seul) |
| BG 5 | Erreur 426 : mère non migrée / fileul neuf | Tolérer DEUX versions pendant le déploiement |
| BG 6 | Migration M002 (champs nuls retirés, noms archivés) | La garder |
| BG 7 | Export portable hors de la clinique | Jamais lisible sans la clé de la clinique |
| BG 8 | Fenêtre de mise à jour du logiciel | La nuit (arrêt maximal toléré : à donner) |
| BG 9 | Retour arrière visé | Moins de 30 minutes (valeur confirmée ; mesure sur le matériel de la clinique à faire) |
| BG 10 | Taille totale des scans | 20 Mo (déclaré, non mesuré) |
| BG 11 | Journal de mise à jour `maj/journal.jsonl` versé au journal d'audit au démarrage suivant | D'accord |
| BG 12 | Commandes du relais `relais:mise-a-jour` et `relais:relire-export --restaurer` | D'accord |
| BG 13 | Restauration de la clé | Au démarrage ET dans Paramètres système |
| BG 14 | Resynchronisation d'un fileul après import : finie après un tour complet de plus de 20 s suivi de l'écriture du magasin | D'accord |
| BG 15 | Contrôle planifié de la copie hors site avec alerte ; mise à jour guidée des fileuls depuis la mère | À planifier |
| BG 16 | Paramètres de la famille `clinique` : `maj.ageMaxCopieHeures` 24, `maj.retourArriereMinutes` 30, `maj.ecartVersionTolere` 1 (bornes 1–168, 5–480, 0–5) | D'accord |
| AU 1 | Envois SMS automatiques | Désactivés par défaut (la Direction a validé les heures, le consentement et les modèles, pas l'activation) |
| AU 3 | Rendez-vous pris tardivement | Les rappels peuvent partir À TOUT MOMENT : aucune restriction d'heure |
| SMS | Premier fournisseur de la recette sur site | Twilio |
| Recherche | Résultats de la recherche globale | Toute recherche (patient, personnel, fournisseur, compagnie d'assurance, facture, médicament, acte, certificat/attestation, résultat de laboratoire) atterrit sur la FICHE de l'élément, avec ses historiques ; fiches à créer si absentes |
| Notification | Son d'alerte | Accompagné d'une modale de notification, même écran verrouillé ; à la reprise, la modale s'affiche d'elle-même |

## Décisions du 23/11/2026 (factures à un tiers, équipe du Surveillant)

| Réf. | Sujet | Décision de la Direction |
|---|---|---|
| BE 1 | Droits des factures à un tiers | `emettre_facture_tiers` : administrateur, caissier, Directrice Administrative, comptable ; `corriger_facture_tiers` (avoir, lettrage) : administrateur, comptable, DAF. Le caissier propose et émet, il ne décide jamais de l'AIB. Gardé ainsi. |
| BE 2 | Montant dû et AIB | RÉGLAGE SYSTÈME à deux modes (net à payer = base + AIB, comme le moteur MECeF ; ou AIB soustrait du montant versé) : la clinique active celui qu'elle veut. Défaut d'attente à confirmer. |
| BE 4 | Patients par pièce | PLUSIEURS patients par pièce autorisés (facture mensuelle d'une entreprise) ; une prestation reste pour un seul tiers. |
| BE 6 | Écritures comptables de la facture à un tiers | Faire les écritures MAINTENANT (clients, produit, AIB) ; l'avoir de la facture à un tiers suit la même voie. À vérifier contre D4 (aucune écriture d'AIB subi). |
| BE 7 | Créance d'un tiers | Net moins lettrages, par tiers, tranches de la balance âgée en base (30 et 90 jours), échéance = date de la pièce + délai du tiers (sans délai : « non calculable ») ; un trop-perçu reste non lettré. Gardé. |
| BE 8 | Numéro FT-AAAA-nnnn | Rang PROVISOIRE attribué par le poste émetteur, puis rang DÉFINITIF donné par la mère. |
| BE 9 | Tiers de type assureur / factures mensuelles m9-* | FAIRE CONVERGER les deux circuits. |
| BE 11 | Caisse et part d'un tiers | Le tiers est facturé AVANT l'encaissement ; la caisse n'encaisse que la part du patient. |
| BE 12 | Avoirs | UNE SEULE collection d'avoirs (le registre MECeF `mecef-avoirs` la lit). |
| BF 1 | Équipe du Surveillant | Il OUVRE LA FICHE COMPLÈTE de l'agent, avec les champs de paie (salaire, CNSS, assurance, primes) masqués côté domaine. |
| BF 2 | Rattachement | Le Surveillant peut avoir PLUSIEURS services ; son équipe = les agents de ces services, sans lui-même ; sans fiche de personnel : refus nommé. |
| BF 3 | Droits du Surveillant | Ouvrir la fiche d'équipe, régler le planning personnalisé de son équipe ET le régime individuel ; valeurs d'attente : administrateur et DAF seulement. |

**Statut du portage de BE (23/11/2026, branche `tr-tie`) :** fait dans cette réplique (domaine, poste, synchronisation, droits, écran `m8-factures-tiers`, caisse, convergence avec M9) ; voir `docs/modifications/factures-tiers-23-11.md` pour le détail, les limites et les sept décisions encore à prendre (dont D4 pour le mode « AIB soustrait »).

## Décisions du 23/11/2026 reprises du projet d'origine (plan annuel AY, planning individuel AW, suite de BF)

Ces décisions viennent du flux de décisions du projet d'origine (la réplique les reprend à l'identique). Les fonctions correspondantes (plan annuel d'actions, planning personnalisé, équipe du Surveillant, factures à un tiers) ne sont PAS dans ce dépôt à ce jour : rien n'est codé ici, les décisions sont consignées pour le jour où elles seront portées.

| Réf. | Sujet | Décision |
|---|---|---|
| BF 4 | Rôles qui lisent déjà tout le personnel (administrateur, DAF, Direction) | Aucun périmètre d'équipe, pas de limite |
| BF 5 | Droit de planning sans lecture complète ni fiche d'équipe | Refusé (`FICHE_EQUIPE_RESERVEE`) |
| BF 6 | Valeur d'attente (salaire, catégorie, date d'embauche, CNSS) | Ni lue ni confirmée depuis la portée d'équipe (`VALEUR_ATTENTE_HORS_PORTEE`) |
| BF 7 | Vacations (poser, retirer, appliquer un modèle) | À convertir en geste réservé au lot DROITS |
| AY | Champs figés à l'adoption du plan | Contenu (libellé, axe, trimestres, responsable, budget prévu, ligne Budgets, indicateur, cible) figé par version datée ; suivi (état, pourcentage, réalisé, observations) libre |
| AY | Reconduire | Copie datée des actions non réalisées d'un exercice précédent, suivi remis à zéro, une fois par action, jamais vers un plan adopté |
| AY | Trimestres | Quatre trimestres de trois mois depuis le premier jour de l'exercice (civil) |
| AY | Alerte de retard | `plan.graceRetardJours`, défaut 0, bornes 0 à 90 (`regler_parametres_clinique`) |
| AY | Budget | Le réalisé est LU EN COMPTABILITÉ (le prévu se saisit sur l'action ; « non renseigné », jamais zéro) |
| AY | Signataires | Réglage daté (fonction par référence à un poste de l'organigramme, défaut DAF et Directeur Médical), titulaire lu à l'impression |
| AY | Axes et états d'avancement | Référentiels en base (9 axes, 3 états) ; écran d'édition À LIVRER |
| AY | Numéro PA-AAAA-NNN | Attribué par chaque poste (doublon possible hors ligne, comme les budgets) ; la maquette sème 12 actions, le poste aucune |
| AY 35 | Qui adopte | Direction et DAF |
| AW | Mode « remplace » | Exige les vacations ET le repos ; cycle, honoraire et périodicité non dits restent « non défini » |
| AW | Application d'un planning personnalisé | Vacations écrites VALIDÉES par celui qui applique |
| AW | Jour déjà occupé ou refusé par la grille | Jamais écrasé, dit et nommé, sans bloquer les autres jours |
| AW | Durée maximale d'application | 366 jours (un an) (`PERIODE_TROP_LONGUE`), date d'effet jamais passée |
| AW | Semaine lue en boucle, mois non | Accepté |
| AW | Valeurs d'attente du jeu de démonstration | Les quatre valeurs de tous les agents marquées « valeur d'attente » ; un agent créé sans valeur n'en porte aucune ; la confirmation exige un motif |
| AW | Synchronisation | Le planning personnalisé voyage entre postes ; les régimes individuels voyagent aussi (lot à part) |

## Réponses de la Direction du 23/11/2026 (nuit) : arbitrages, périmètre, BB, M, L, AA, O, S, P

| Réf. | Sujet | Décision |
|---|---|---|
| Tiers | Sortie d'hospitalisation avec une part de tiers en créance | À TRAITER |
| Tiers | Tiers facturé après l'encaissement | Refusé (gardé) |
| Tiers | Avoir partiel | Ne rétablit pas la part du patient ; seul l'avoir total le fait (gardé) |
| Tiers | Fileul jamais rattaché | Rang PROVISOIRE seulement tant qu'il n'est pas rattaché |
| Tiers | Numéro de pièce | 4 chiffres (comme décidé) |
| Tiers | Défaut du montant dû | base + AIB |
| Tiers | D4 (pas d'écriture d'AIB subi) | GARDÉ (aucune écriture d'AIB subi, y compris en mode « AIB soustrait ») |
| Caisse | Pharmacien et bons de retour | On lui OUVRE l'écran des bons |
| Caisse | Nature « consommable » | À CRÉER |
| Caisse | Paramètres de caisse (compte du coffre, fond fixe, coupures, réserve de liquidité) | À CRÉER : écran de paramétrage, réglé par le RBAC |
| Caisse | Contre-passation d'un règlement par le comptable | Rattachée à sa session s'il en a une, sans verrou (confirmé) |
| Caisse | Seuil de remise exceptionnelle nécessitant autorisation | Une PROPOSITION est posée (paramètre daté « à valider ») |
| Caisse | Session de caisse, écran « Reliquats » des crédits patients, reliquat patient (avoir utilisable plus tard), alimentation de caisse depuis le coffre | À IMPLÉMENTER / COMPLÉTER (imputation du crédit sur la prochaine pièce, écran de crédits patients) |
| RH | BF 3 | Aucun rôle écrit en dur dans le code (lecture ni écriture) : tout par le RBAC |
| RH | Agent sans catégorie ni CNSS | Reste « à renseigner » AVEC une notification listant les choses à renseigner |
| RH | P 4 (personnel dans une demande de fileul) | Droit paie EXIGÉ de l'auteur, refus nommé sinon |
| Mobile | Validation depuis le téléphone | OUVERTE aussi sur le portable (décision signée appliquée par la mère) |
| Mobile | Canal chiffré et interrupteur de publication | Le canal chiffré SUIT l'interrupteur de publication |
| Mobile | `consulter_tableau_mobile` | Élargi à d'autres rôles par le RBAC |
| Mobile | Ventilations non nominatives supplémentaires | À publier |
| Notifications | Modale de notification | Affichée MÊME SANS SON |
| Sigles | Résoudre les collisions | Geste réservé DISTINCT pour la Direction |
| Messages | Trois notes proches des cadres retirés | À RETIRER (« Le formulaire déposé ne se recoupe pas partout… », notes de l'ouverture des comptes, « Grille de la note NS 132 ») |
| AF | `catalogueTarifs` | GARDER (la Direction a demandé pourquoi le retirer) |
| Jeu | Écran « Réinitialisation de production » (`mere-reinit`) | À RETIRER du build sans jeu |
| Périmètre | Quatre modules hospitaliers, lots restants des réglages, mise à jour du logiciel, écran de collecte | OUI, à lancer : bloc opératoire, poste de soins, pointage des vacations, rapports de satisfaction ; import de produits par un fileul, projection du jour, identité commune, numéros par la mère, modération des commentaires, appréciation du personnel ; fonction de mise à jour (BG) |
| BB 1-3 | Commande de stock gros | Identité par le contenu gardée ; rang provisoire BC-<année>-P<poste>-nnnn gardé ; la MÈRE numérote aussi par le service (pas de simple marquage) |
| Q | Comparatif du laboratoire | Trois antériorités, ordre de la date de la demande, une seule sur la fiche imprimée (gardé) |
| AB | Taille maximale d'un fichier | 10 Mio par défaut (100 Kio à 64 Mio), `TAILLE_DEPASSEE` pour un scan et `FICHIER_TROP_GROS` pour les lignes : garder les deux noms |
| S | Sauvegarde des fichiers du poste | Une passe par heure, copie incrémentale vérifiée ; ALERTE au centre de notifications quand la destination disparaît |
| B Q1 | Texte réglementaire (communiqué DGI de septembre 2026) | Rien à demander : la proposition est déjà validée |
| B Q5 | AIB sur les écritures d'achat | DIFFÉRER (le comptable choisit d'abord le compte d'acompte) |
| M | Documents numérisés | Droit de dépôt = droit de l'écran ; zones : identité et carte d'assurance en zone 1, huit autres types en zone 2 ; un fichier par fiche avec remplacement ; vue unifiée : AJOUTER les comptes rendus de maternité et les fiches de consultation |
| L | Demande d'import | Famille A ; RETIRER la mention « Non porté au poste » ; stock initial et bon de transfert par le gestionnaire de stock (confirmé) ; lignes en clair jusqu'au verdict, jeu restreint jamais en demande |
| AA | Sauvegarde hors site | Désactivée par défaut (activée par administrateur ou DAF) ; bloc 1 Mio (64 Kio–4 Mio) ; rotation magasin 7, fichiers 14, plancher 2, plafond 60 ; quota 5 Gio (placeholder), limite par copie 1 Gio, blocs non rattachés 72 h ; espace manquant : libérer les blocs non rattachés puis purger les copies archivées sans toucher aux 2 plus récentes ; pas de SFTP (dossier monté suffit) ; restauration dans un dossier neuf ; contrôle de nuit (10 blocs au hasard) ; reprise après sinistre à BLANC avant la mise en service ; nonce dérivé du clair accepté ; droit : administrateur et DAF |
| O | Destination et conservation | Une destination pour le magasin et les fichiers ; fréquence horaire pour les fichiers, contrôle de nuit ; fichiers sans rotation, magasin 7 jours, manifestes sans limite, orphelins signalés jamais supprimés |
| P 5 | Lignes d'un import en clair dans la demande jusqu'au verdict | Accepté |

## Validations du 23/11/2026 (caisse)

| Sujet | Décision |
|---|---|
| Rôle Pharmacien | À ROUVRIR dans la matrice (l'écran des bons de retour s'ouvre à lui) |
| Imputation d'un crédit patient | Débit 411 / crédit 706 : VALIDÉ |
| Consommable : catégorie de garantie | En attente (explication demandée : garder « médicament » ou créer une catégorie « Consommable » distincte) |

## Décisions du 23/11/2026 (caisse BK) et consommable

| Réf. | Sujet | Décision |
|---|---|---|
| BK 1 | Vocabulaire | « reliquat » = reste dû d'une facture ; « fond de caisse reporté » = espèces laissées au tiroir ; « crédit patient » = somme due au patient |
| BK 4 | Verrou | Sans session OUVERTE, l'encaissement est absent et refusé : caisse ET vente de la pharmacie |
| BK 5 | Coupures du franc CFA | Billets 10 000, 5 000, 2 000, 1 000, 500 ; pièces 500, 250, 100, 50, 25, 10, 5 (graine « à valider » ; à rapprocher de la liste BCEAO : pièces de 200 et de 1 franc) |
| BK 16 | Crédit patient | CRÉER le crédit patient (rattaché au dossier, jamais au caissier) |
| BK 2 | Session | Une fiche par vacation ; une fiche close ne se réécrit jamais |
| BK 3 | Unicité | UNE session par agent et par guichet par défaut ; plusieurs sessions par guichet permises par un RÉGLAGE de clinique |
| BK 6-7 | Ouverture et fond reporté | Écart d'ouverture nommé et motivé, jamais bloquant, alerte DAF au-delà d'un seuil (vide) ; le caissier déclare le fond laissé, le reste est versé au comptable/régisseur (tracé, signé) |
| BK 8-9 | Solde théorique et rattachement | Espèces seulement (mobile money et TPE au brouillard) ; « Non calculable » si un montant est inconnu ; pièces d'avant le lot « non rattachées à une session » |
| BK 10 | Clôture | Le caissier CLÔTURE SEUL (statut EN_ATTENTE_VALIDATION) ; la validation par la DAF ou le comptable (`valider_cloture_caisse`) peut venir APRÈS, jamais l'agent de la session |
| BK 11 | Brouillard | Par modalité et par catégorie, rouleau 80 mm et A4 |
| BK 12 | Écart de caisse | Le COMPTABLE peut éditer et valider l'écart (excédent ou manquant) ; écriture équilibrée |
| BK 13-15 | Remboursements | Bon de retour ou avoir préalablement validé (`valider_remboursement` : pharmacien, DAF, comptable) ; référence obligatoire au reçu d'origine, cumul jamais supérieur ; file « Remboursements à effectuer » à l'ouverture |
| Consommable | Catégorie de garantie | CRÉER une catégorie « Consommable » distincte : pas de contrôle d'allergie, péremption suivie seulement s'il existe une date, taux de couverture réglé séparément dans les conventions des assureurs |
| Crédit patient (23/11/2026) | Écritures | OPTION A, imputation Dr 4191 / Cr 706, la Direction le 23/11/2026 ; remplace la version 4191/411 ; option B (produit constaté à la facturation) écartée pour l'instant. Annulation Dr 706 / Cr 4191 ; avoir non remboursé en espèces Dr 706 / Cr 4191 puis remboursement Dr 4191 / Cr 571 (aucun 411 pour un patient) |

## Validations une à une du 23/11/2026 (nuit)

| Sujet | Point | Décision |
|---|---|---|
| Crédit patient | Écritures | VALIDÉES : trop-perçu Dr 571 / Cr 4191 ; imputation Dr 4191 / Cr 411 (jamais 706) ; remboursement du crédit Dr 4191 / Cr 571 (remplace la décision « 411 / 706 » du soir) |
| Sessions de caisse | Plusieurs sessions par guichet | VALIDÉ : une session par agent et par guichet par défaut ; plusieurs par un réglage de clinique, chaque session avec son propre TIROIR |
| Écart de caisse | Circuit comptable | VALIDÉ : compte d'attente 471, puis qualification par le comptable en régularisation datée et motivée (manquant 658, excédent 758) ; session close jamais réécrite |
| Bloc opératoire | Intervention sans consentement signé | REFUSÉE sauf urgence (signalée) |
| Bloc opératoire | Textes de consentement | Rédigés et validés par le MÉDECIN RESPONSABLE (versionnés) |
| Poste de soins | Service d'un patient | L'AILE de la chambre d'admission |
| Poste de soins | Constante périmée | 4 heures (réglage de clinique « à valider ») |
| Poste de soins | Écran « Mon service » sur mobile | OUI, à lancer |
| Pharmacien | Périmètre | Pharmacie et stock, lecture des dossiers utiles, bons de retour ET CAISSE PHARMACIE (session de caisse requise) |
| Mise à jour | Migration au démarrage | Gardée par le secret d'administration |
| Mise à jour | Schéma de données | PASSER À LA VERSION 2 (migration d'exemple dans la chaîne de production) |
| Mise à jour | Arrêt maximal toléré (BG 8) | 1 HEURE (réglage de clinique) |
| Personnel | Demande d'un fileul (P 4) | FAIRE VOYAGER le personnel dans la demande, droit paie exigé de l'auteur, relu par la mère (remplace « jeu restreint jamais en demande » pour le personnel) |
| Pointage | Tolérances et seuils | RÉGLABLES (valeurs d'attente à valider par la clinique) |
| Import produits (AF) | Référentiel produits par un fileul | OUI, à lancer : tout fileul qui a le droit peut déposer ; vérification et validation AUTOMATIQUES ; la mère applique EN UN SEUL BLOC |
| Sauvegarde locale | Scans de la mère | Copie incrémentale TOUTES LES HEURES (comme la copie hors site) |

## Dossier de la clinique d'origine (PRD session de caisse) rapproché, 23/11/2026

Écart assumé : la clinique d'origine a archivé le rôle pharmacien (valideurs : gestionnaire de stock, DAF, comptable) ; ici le pharmacien est rouvert (D. du 23/11) et valide aussi, les autres valideurs se règlent par RBAC.

| Réf. | Sujet | Décision |
|---|---|---|
| BK Q1/Q4 | Validation et enchaînement | Personne ne valide sa propre session ; une session en attente de validation n'empêche pas d'en ouvrir une autre |
| BK Q5 | Trop-perçu | Le caissier CHOISIT, tracé : rendre en espèces ou laisser au crédit patient ; pas de péremption (état de vieillissement pour le comptable) |
| BK Q5b | Crédit patient et sortie d'hospitalisation | Le crédit peut solder une facture, sortie comprise (RG-06 : seul le solde change) ; refus nommés crédit insuffisant / autre patient |
| BK Q6b | Catégorie de ligne | Ajouter `consommable` (brouillard par catégorie) |
| BK Q7 | Écran Remboursements & annulations | ÉTENDU (session, versement d'origine, à valider / validé / payé), collection gardée |
| BK Q8 | Acompte non affecté / crédit patient | Deux concepts |
| BK 17-18 | Alimentation de caisse, synchronisation | `approvisionner_caisse` (DAF, comptable), alerte de liquidité (seuil vide) ; session sur un poste, numéro SC-AAAA-nnnn, jamais au téléphone, rejeu refusé dans une session clôturée |
| BK 23 | Modules du catalogue externe | Écartés : Power BI, interfaçage assureurs, ERP externes, résultats de laboratoire par courriel ; à mesurer : consentement/complétude du dossier, planning des salles du bloc, majorations horaires des tarifs |

## Demandes du 23/11/2026 (suites hospitalisation et mobile)

| Sujet | Point | Décision |
|---|---|---|
| Hospitalisation fileul → mère | Règles de fusion | IMPLÉMENTER : soins, ordres, prescriptions et administrations d'un fileul remontent à la mère avec des règles de fusion |
| Mobile | Écran de synchronisation | Le mobile a AUSSI un écran de synchronisation |
| Appairage | Téléphone déjà appairé sans service | OUI : afficher à l'utilisateur un message lui demandant de RÉAPPAIRER |
| Administration | Exécutant retrouvé par le nom d'appairage, sinon « exécutant inconnu » | OUI (gardé) |
| Certificats médicaux (ruban Soins) | Contenu texte éditable ou non selon les rôles | À VÉRIFIER (audit demandé le 23/11/2026) |

| Modèles de rapports | Téléchargeables et éditables ? Éditeur de texte riche type Quill | Constat : 4 modèles FIXES (nom, destinataire, sections), téléchargeables en PDF, NON éditables ; aucun éditeur de texte riche dans le logiciel. DEMANDE : modèles éditables + éditeur de texte riche (type Quill) |

| Installation d'essai | Ordre | La Direction : ne construire l'installateur et ne réinstaller (désinstaller, supprimer les données `%LOCALAPPDATA%\SIGHCBG`, réinstaller) QU'APRÈS la fin de tous les agents et la fusion complète du travail ; le « go » est donné pour cette étape (23/11/2026) |

## Demandes du 24/11/2026 (suites de l'installation d'essai)

| Sujet | Point | Décision |
|---|---|---|
| Validation en masse | Paramètres fiscaux (IFU / RCCM) : numérotation des pièces | UN SEUL bouton valide toutes les numérotations et met à jour leur statut ; plus de validation ligne par ligne ; chercher d'autres écrans où la validation en masse accélère |
| Textes retirés | Relais et caisse | Retirer « dans le fichier .env du relais » (aide du secret de la mère) ; supprimer les bandeaux ELTRADE CC300 (4 : Boîtier physique…, « une machine, deux fonctions » ×2, « Ce réglage DÉCRIT… »), « L'assurance ne couvre pas les certificats… » et « Chaque pièce reçoit un numéro d'ordre… » (images 127 à 133) |
| Adaptateur ELTRADE CC300 | Recherche | À FAIRE : recherche sur le protocole du boîtier et l'adaptateur |
| Jeux de données | Export xlsx et vidage complet | TOUT exporter en xlsx (prix des prestations, analyses, imageries, catalogue tarifaire…) puis VIDER : on voyait encore des données dans « Tarifs et prix » et « Catalogue tarifaire » du build sans jeu |
| Types de pièces certifiantes | Édition et création | Créer et éditer une pièce avec l'ÉDITEUR DE TEXTE RICHE, texte en vigueur avec VARIABLES ; aussi dans « Tarifs certificats et attestations » et « Certificats et attestations » |
| Boutons d'accès rapide (héros) | Trois boutons par écran | Le bouton « Types de pièces certifiantes » manque ; revoir les boutons selon l'écran, et prévoir un bouton d'IMPORTATION parmi les trois quand l'écran gère l'import |
| Barre supérieure | Synchronisation | Icône de synchronisation avec une modale du statut : Envoi, Échec, À jour ; boutons Actualiser, Envoyer, Recevoir, Envoi sur tous les postes fileuls (chez la mère) et Détails |
| Corrections demandées | Constats du pilotage | Pastille « Hors ligne » alors que la mère est activée ; compteur « Comptes utilisateurs » du tableau de bord à 0 ; double facteur de l'administrateur « Non requis » ; avatar du compte de secours |
| Pilotage | Étape 2 puis code d'appairage | Valider l'étape 2 de l'assistant, puis générer le code d'appairage du second PC |

## Demandes du 24/11/2026 (suite, images 134 à 139)

| Sujet | Point | Décision |
|---|---|---|
| Textes retirés (suite) | Bandeaux | Retirer le bandeau « Facture d'un patient : normalisée MECeF sans acheteur ni AIB (le patient paie le total, décision de la Direction du 16/11/2026) » (image 134) et TOUS les textes visibles qui citent « décision de la Direction du 16/11/2026 » ; supprimer les deux bandeaux de la caisse (session de caisse, image 138 ; crédit patient, image 139) |
| Éditeur du logiciel | « Contactez l'éditeur » et « Aide & À propos » | Renseigner nom, fonction (« Éditeur du logiciel SIGH-CBG »), courriels et téléphone de l'éditeur (images 135 et 137 ; valeurs saisies à l'installation, jamais écrites dans le dépôt public) ; les horaires ne sont pas donnés : la ligne reste absente |
| Manuels par profil | 11 manuels d'utilisation | Créer un manuel d'utilisation PAR PROFIL : Comptable, Gestionnaire de stock, RH, Direction, Accueil, Caisse-Pharmacie (avec sa session de caisse), Laborantin/Biologiste, Médecin, Sage-femme, Infirmier, Administration |
| Relais web | Journaux | Supprimer les logs du relais (fait le 24/11/2026) |
| Application mobile | APK | Construire et lancer l'APK |
| Appairage | Bug | On n'arrive pas à appairer un poste ni le mobile : rien ne s'enregistre dans le tableau ; détecter le bug ; on doit pouvoir appairer des postes pour les profils Comptable, Gestionnaire de stock, RH, Direction, Accueil, Caisse-Pharmacie, Laborantin/Biologiste, Médecin, Sage-femme, Infirmier |

## Demandes du 24/11/2026 (suite, images 140 à 144)

| Sujet | Point | Décision |
|---|---|---|
| Jeux vidés (arbitrage) | Grille de primes, barème des sanctions, objectifs de pilotage | ON LES GARDE (ils restent modifiables) : retirés de la table de vidage |
| Jeux de données | Catalogue des analyses ; Parc technique et maintenance | À VIDER aussi (exporter puis vider) |
| Rechargement des classeurs | Essai réel | À FAIRE : recharger un classeur de tarifs par l'écran d'import sur l'installation d'essai (et tester l'ouverture des classeurs) |
| Textes retirés (suite) | Bandeaux des images 140 à 144 | Supprimer : seuils de variation brutale (laboratoire) ; « Les bornes dépendent du réactif… » ; « Les familles viennent du document… » (Grand Stock) ; « Ce prototype fonctionne intégralement hors ligne… » ; aide « Oui : le boîtier MECeF est AUSSI l'imprimante de caisse… Source : Décision de la Direction de Baguidi du 17/11/2026… » |

## Demandes du 24/11/2026 (suite, images 145 à 149)

| Sujet | Point | Décision |
|---|---|---|
| Manuels | Détaillé par utilisateur ET général simplifié | Manuels DÉTAILLÉS pour chaque profil (en cours) ET UN MANUEL D'UTILISATION GÉNÉRAL SIMPLIFIÉ de 100 pages MAXIMUM |
| Textes retirés (suite) | Bandeaux des images 145 et 146 ; toute mention « Direction » avec une date ; tout bandeau contenant le mot SAGE | SUPPRIMER (source du ticket de caisse « décision de la Direction de Baguidi du 16/11/2026… » ; « Source : Inventaire SAGE 100 « Grand Stock »… ») |
| Reprise du Grand Stock (SAGE) | Données de test et écrans | VIDER TOUTES les données de test de « Articles repris » et « Points à traiter » (image 147) ; SUPPRIMER tout ce qui est SAGE (bandeau des 32 articles sans prix de revient, carte « Lot de migration IMPORT-SAGE-20260715 », images 148 et 149) |
| Contrôle d'identité | Exemption du nom de l'éditeur | CONFIRMÉE : seule la forme complète du nom de l'éditeur (constante `IDENTITE_EDITEUR` du contrôle) est exemptée, le nom seul reste signalé |
| Coordonnées de l'éditeur | Dépôt public | SAISIES À L'INSTALLATION (pas dans le dépôt) : graine vide dans le code, saisie dans l'assistant de première installation |
| Valeurs en dur | Énumérations du protocole e-MCF | RIEN NE DOIT RESTER EN DUR : types de facture, groupes de taxe et modes de paiement se lisent d'un référentiel/paramètre daté, plus de plafond toléré |
| Installation | Ordre | Reconstruire l'installateur et réinstaller QUAND LES AGENTS ONT FINI ET LES MANUELS SONT FAITS |

## Demande du 24/11/2026 (image 150)

| Sujet | Point | Décision |
|---|---|---|
| Fiche prescripteur / exécutant | Design ergonomique (image 150) | REPRENDRE le design de l'écran (aujourd'hui un simple « Aucun élément enregistré ») |
| Ruban RH | Prescripteurs, Exécutants de soins, Fiche prescripteur | DÉPLACER du ruban SYSTÈME vers le ruban RH (Ressources humaines) |

## Demande du 24/11/2026 (affectation de poste, rémunération, statistiques RH)

| Sujet | Point | Décision |
|---|---|---|
| Module Affectation de poste (RH) | Affecter un employé à un poste | IMPLÉMENTER : historique et traçabilité de chaque affectation ; PRD et plan rédigés avec l'existant, puis réalisation |
| Rémunération | Augmentation de salaire | Possible, avec TRACE et HISTORIQUE du salaire, de l'ancienneté, des postes occupés et de l'évolution de carrière |
| Pilotage | Statistiques RH | AJOUTER « Statistiques RH » dans le ruban Pilotage |

## Demandes du 24/11/2026 (suite, images 151 et 152)

| Sujet | Point | Décision |
|---|---|---|
| Reprise de stock par fichier | Mécanisme générique | OUI, ON LE GARDE avec des noms neutres (confirmé le 24/11/2026) |
| Écrans « Fiche … » vides | Design (image 151 : Fiche certificat / attestation, « Aucun élément enregistré ») | REPRENDRE le design de TOUS les écrans « Fiche … » ouverts sans sélection (même refonte que la fiche prescripteur : sélecteur, états vides utiles) |
| Assistant (fiches d'aide) | Les 9 fiches attendues (Q4, Q29, Q58, Q64, Q68, Q80, Q84, Q94, Q99 ; image 152) | ÉCRIRE puis VALIDER les 9 fiches : tant qu'aucune n'est validée, l'assistant répond « pas de fiche validée » ; Q94 (check-list du bloc) se valide par un professionnel nommé, les huit autres par la Direction ; validation possible en masse |
| Module RH (affectation de poste) | Questions ouvertes | La Direction attend le retour de l'agent de cadrage, puis tranche les questions une à une |

## Demandes du 24/11/2026 (suite, images 153 et 154)

| Sujet | Point | Décision |
|---|---|---|
| Module RH : réponses | Affectation de poste, rémunération | PLUSIEURS postes libres pour un agent ; GRILLE SALARIALE existante et RÉGLABLE (valeurs par défaut proposées en expert RH, « à valider ») ; prime d'ancienneté, seuil, congés éventuels, primes, ancienneté : tout PARAMÉTRABLE et RÉGLABLE ; ancienneté : une formule, sans déduction des interruptions ; validation d'une augmentation par RH, DAF ou Direction (jamais l'auteur) ; rétroactivité permise sauf sur une paie validée ; UN SEUL droit de consultation de la rémunération, réglable ; rôle RH ROUVERT |
| Appairage | CRUD poste fileul et mobile | Vérifier que créer, lire, modifier, révoquer un appairage fonctionne et s'affiche dans la liste AVEC notification ; le modal « Appairer un poste » liste le champ « utilisateur système fileul » auquel le code est attribué ; une fois le fileul connecté, il télécharge sa configuration par la synchronisation (relais) |
| Ruban Accueil | Déplacer depuis Hospitalisation (images 153 et 154) | Déplacer « Visites aux hospitalisés », « Sorties d'hospitalisation », « Sortie contre avis médical », « Plan des lits », « Chambres & lits » vers le ruban ACCUEIL ; les rôles qui font l'hospitalisation voient le ruban Accueil avec ces liens |

## Module RH : réponses de la Direction du 24/11/2026

| Sujet | Point | Décision |
|---|---|---|
| RH · postes | Un agent peut-il occuper plusieurs postes ? | OUI, PLUSIEURS postes libres (plusieurs affectations principales possibles) ; plusieurs titulaires par poste |
| RH · grille salariale | Grille et échelons | La grille EXISTE et est RÉGLABLE : STRUCTURE proposée (catégories, échelons, coefficients relatifs, règles de passage d'échelon) « à valider », SANS montants inventés : le montant de base (valeur du point ou salaire minimum) est saisi par la clinique |
| RH · ancienneté et primes | Taux, seuil, congés, primes | TOUT PARAMÉTRABLE et réglable (prime d'ancienneté, seuil, congés éventuels, primes) ; ancienneté : UNE formule, sans déduction des interruptions |
| RH · augmentation | Validation, rétroactivité, rappels, comptabilité | Proposée par un rôle avec le droit paie, VALIDÉE par RH, DAF ou Direction (jamais son auteur) ; rétroactive permise SAUF sur une paie validée ; rappel de salaire PLUS TARD ; PAS d'écriture comptable propre (la paie comptabilise) |
| RH · salaire de foi | Quel salaire fait foi | La LIGNE de rémunération validée en vigueur à la date de la paie (le champ du contrat devient un rappel aligné par migration) |
| RH · droits | Consultation de la rémunération ; rôle RH | UN SEUL droit de consultation, réglable ; rôle RH ROUVERT (sans droit paie par défaut) |
| RH · dossier du personnel | Champs et poste affiché | Date de naissance, date et motif de sortie FACULTATIFS ; le champ « Poste » est LU de l'affectation en cours (valeurs actuelles migrées en première affectation) |
| RH · statistiques | Seuil et visibilité | Petit effectif : masquage sous 5 agents ; visibles par Direction, DAF, RH et administrateur (réglable) ; masse salariale et salaire moyen exigent en plus le droit de consultation de la rémunération |

## Demandes du 24/11/2026 (suite, image 155)

| Sujet | Point | Décision |
|---|---|---|
| Manuel utilisateur | Blocs des écrans déplacés (Accueil) | À CORRIGER après la régénération du catalogue (les blocs restent dans la section Hospitalisation tant que `generer-catalogue.mjs` n'est pas relancé) |
| Dossier opératoire | Écran vide (image 155) | REPRENDRE l'écran avec son design et son contenu : sélecteur d'intervention, pré/per/post-opératoire, consentement, CPA, check-lists, comptes rendus ; sans bandeaux explicatifs |

## Décisions du 24/11/2026 (appairage : utilisateur attribué, relais, vecteurs RH)

| Sujet | Point | Décision |
|---|---|---|
| Indicateurs RH corrigés | Vecteurs de la maquette | Les vecteurs de la maquette ne doivent PLUS garder l'ancienne valeur des trois indicateurs corrigés : corriger les vecteurs et rétablir la comparaison (plus d'écart déclaré) |
| Appairage : utilisateur attribué | Poste fileul et mobile | Le poste fileul ET l'application mobile TIENNENT COMPTE de l'utilisateur attribué ; un poste fileul ne reçoit PLUS les empreintes des mots de passe des autres comptes (seulement le compte attribué) ; le poste attribué se connecte avec le CODE D'APPAIRAGE puis peut CHANGER son mot de passe, sauvegardé au poste ; le compte créé par la mère se synchronise |
| Synchronisation des postes fileuls | Chemin | PAR LE RELAIS (et non plus seulement le réseau local) : décision de la Direction du 24/11/2026 ; à instruire par une ADR (relais opaque, chiffrement de bout en bout, volumes, révocation) |

## Précisions du 24/11/2026 (ordre des lots, adresse du relais)

| Sujet | Point | Décision |
|---|---|---|
| Module RH : ordre des lots | Lots 4 et 5b | On NE LES LANCE PAS en parallèle maintenant : attendre la fusion du lot 3 (magasin, schéma 3, écrans d'affectation) |
| Relais web de production | Adresse | https://sighcbg.digitonpro.com (hébergement mutualisé : pas de processus permanent, pas de WebSocket) ; saisie à l'activation de la mère, jamais écrite en dur dans le code |

## Réponses de la Direction du 24/11/2026 (relais : déploiement, sécurité, interface)

| Sujet | Point | Décision |
|---|---|---|
| Relais : paquet de déploiement | Quand le préparer | APRÈS la fin du transport par le relais (une seule fois) ; le dépôt sur le serveur est fait par la Direction |
| Relais : sécurité de production | Accès au panneau d'administration | OUI : consignes de sécurité du relais en production, dont la restriction de l'accès au panneau d'administration (adresses autorisées), HTTPS obligatoire, en-têtes de sécurité, limitation des tentatives |
| Relais : interface | Synchronisation et appairage | Panneau du relais étendu aux postes fileuls et à la mère (réception, envoi, renvoi, échecs et statuts, relances, retard, dernier échange, file) ; codes créés à la mère, le relais lit et coupe ; relais OPAQUE (métadonnées seulement) |

## Réponses de la Direction du 24/11/2026 (droits RH, réattribution)

| Sujet | Point | Décision |
|---|---|---|
| RH et rémunération | Droits d'origine du rôle RH | RH PROPOSE, VALIDE (jamais l'auteur) ET CONSULTE la rémunération d'origine ; réglable par la fiche de rôle |
| Poste fileul attribué | Changement d'attribution | NOUVEAU CODE D'APPAIRAGE à usage unique pour le nouvel utilisateur, qui définit son mot de passe à sa première connexion |
| Poste partagé (comptes) | Empreintes envoyées | Tous les comptes mais AUCUNE empreinte de compte archivé ni de compte attribué à un autre poste fileul (tranché par l'agent, confirmé) |

## Demandes du 24/11/2026 (suite : limites à corriger, droits RH, manuels)

| Sujet | Point | Décision |
|---|---|---|
| Jeu de démonstration (RH) | Agents repris par la migration | À CORRIGER : les 8 agents du jeu doivent avoir une affectation (le second agent de la Direction reste hors affectation faute de poste à l'organigramme) |
| Poste fileul | Écriture d'une affectation | À CORRIGER : un fileul écrit des affectations (lot 6 : synchronisation du module RH) |
| Rôle RH | Droits | TOUS les droits du domaine RH dans son rôle (écrans M10 et paie M11, tous les gestes rh_*, droit paie), réglable |
| Réattribution et téléphones | Nouveau code ; anciens téléphones | Confirmé : réappairage avec un NOUVEAU CODE ; les téléphones appairés avant le lot gardent le code PIN jusqu'à un réappairage |
| Manuels | Par rôle, général simplifié, page de garde | LANCER les manuels d'utilisation PAR RÔLE et le manuel général simplifié (100 pages maximum) ; la PREMIÈRE PAGE (garde) porte : ÉDITEUR (nom, fonction, deux téléphones, deux courriels : valeurs du fichier local) + l'éditeur additionnel, MAÎTRISE D'ŒUVRE (valeurs du fichier local) et « Version 1.0.0 — Novembre 2026 » ; les coordonnées viennent d'un fichier LOCAL non versionné (dépôt public) |

## Décisions du 24/11/2026 (garde-fou de couverture, chemin par défaut des fileuls)

| Sujet | Point | Décision |
|---|---|---|
| Manuels : page de garde | Garde-fou | ENLEVÉ : la page de garde réelle (fichier hors dépôt) est celle de TOUS les manuels, versionnés compris ; sans fichier, couverture neutre sans échec |
| Synchronisation des fileuls | Chemin par défaut (réseau local de la clinique avec PC central) | `les_deux` : LOCAL D'ABORD (direct avec le PC central, marche sans Internet), RELAIS EN SECOURS (mère injoignable, poste à distance) ; une seule file idempotente ; réglable par clinique ; le relais sert aussi aux téléphones et à la copie hors site |

## Décision du 24/11/2026 (demande d'accès d'un fileul)

| Sujet | Point | Décision |
|---|---|---|
| Rattachement d'un fileul installé avant l'appairage | « Rejoindre une clinique » avec choix du rôle | DEMANDE D'ACCÈS APPROUVÉE À LA MÈRE : le fileul saisit nom, rôle souhaité (rôles par défaut), identifiant et mot de passe (jamais en clair) ; la demande attend l'approbation de l'administrateur à la mère (qui peut changer le rôle ou refuser) ; à l'approbation le compte est créé, le poste est appairé et reçoit sa configuration ; d'ici là le poste est « en attente de rattachement » ; PAS d'inscription libre |

## Demandes du 24/11/2026 (circuit RH, limites du relais, manuels PDF)

| Sujet | Point | Décision |
|---|---|---|
| Rôle RH | Étapes du circuit | DONNER AUSSI au RH les étapes du circuit (`rh_etape_surveillant`, `rh_etape_daf`) : tous les gestes `rh_*` (la séparation des tâches avec le Surveillant et la DAF est à la charge de la fiche de rôle : réglable) |
| Relais : limites à corriger | Banc, scans et baux, téléphone, silence, TOTP | À CORRIGER : scénario FILEUL-RELAIS stable (ports libres, plus de collision) ; scans et baux de stock par le relais ; message dédié sur le téléphone ; alerte de silence par poste ; QR de la clé TOTP ; essai sur un vrai cPanel et dans un navigateur à faire à l'installation |
| Manuels | PDF | CONVERTIR TOUS les manuels en PDF et les placer dans `docs/manuels` (à plat) ; polices des pages de garde AU MOINS 12 pt (10,5 pt jugé petit) ; guide général simplifié : MAXIMUM 100 pages |

## Décisions du 24/11/2026 (routes de la demande d'accès, build avant la suite complète)

| Sujet | Point | Décision |
|---|---|---|
| Demande d'accès par le relais | Routes Laravel du dépôt | À CRÉER : routes opaques du relais pour le dépôt, l'interrogation et l'annulation d'une demande d'accès par un poste qui ne joint jamais la mère en réseau local |
| Ordre de livraison | Build Windows avant la suite complète | OUI : construire l'installateur Windows maintenant (état courant), puis refaire une version finale après la suite complète, les manuels à jour et le paquet de déploiement du relais |

## Demandes du 24/11/2026 (demande d'accès : formulaire, relance, notes retirées ; images 159 à 161)

| Sujet | Point | Décision |
|---|---|---|
| Rejoindre une clinique | Notes (images 159 et 160) | SUPPRIMER les deux notes « Le code ne sert qu'une fois et vaut le temps que la mère annonce… » et « Le code et la clé ne servent qu'une fois… » |
| Demande d'accès : formulaire (image 161) | Champs à enlever | ENLEVER l'adresse de la clinique et l'empreinte de la clinique (et leurs aides) : l'adresse du relais vient de la configuration posée à l'INSTALLATION ; ENLEVER l'option « Administrateur système » de la liste des rôles proposés |
| Demande d'accès : relance | Alerte et bouton de la barre supérieure | Le poste fileul peut s'inscrire et accéder au logiciel (après approbation) ; ALERTE MODALE DE RELANCE et BOUTON dans la barre supérieure pour les demandes d'accès en attente (à la mère : pastille avec le nombre ; au poste demandeur : état de sa demande) |
| Priorité | Ordre | PRIORITÉ sur ces changements de la demande d'accès |

## Demandes du 24/11/2026 (manuels Radiologie et Assurance, échecs du poste, installation)

| Sujet | Point | Décision |
|---|---|---|
| Manuels | Agent Radiologie et Agent Assurance | AJOUTER le manuel d'utilisation de l'Agent Radiologie et celui de l'Agent Assurance, en PDF, à plat dans `docs/manuels` |
| Suite de tests | 28 échecs du poste | À CORRIGER tous (échecs réels, reproduits fichier par fichier) avant le build final |
| Installation d'essai | Ordre | Après la fusion de tous les lots : désinstaller, supprimer `%LOCALAPPDATA%\SIGHCBG`, reconstruire et installer |

## Décision du 24/11/2026 (création des rôles Agent Radiologie et Agent Assurance)

| Sujet | Point | Décision |
|---|---|---|
| Rôles | Agent Radiologie et Agent Assurance | CRÉER les deux rôles `agent_radiologie` et `agent_assurance` (agents placés sous le Responsable Radiologie et le Responsable Assurance, comme l'Agent Administratif sous son responsable), avec leurs fiches de droits, leur accueil, leur poste dans l'organigramme et leurs manuels PDF à plat dans `docs/manuels` |

## Correction du 24/11/2026 (manuels des Responsables Radiologie et Assurance ; pas de rôles Agent)

| Sujet | Point | Décision |
|---|---|---|
| Rôles | Correction : pas de rôles « Agent » | ANNULE la création des rôles `agent_radiologie` et `agent_assurance` (demande mal comprise) : la Direction parlait du RESPONSABLE RADIOLOGIE et du RESPONSABLE ASSURANCE, qui existent déjà. AUCUN rôle « Agent Radiologie » ni « Agent Assurance » n'est créé, pour éviter la confusion |
| Manuels | Responsable Radiologie et Responsable Assurance | ÉCRIRE le manuel d'utilisation du Responsable Radiologie (`responsable_radiologie`) et celui du Responsable Assurance (`responsable_assurance`), en PDF à plat dans `docs/manuels` |

## Décisions du 24/11/2026 (écrans du rôle RH, installation en parallèle de la suite)

| Sujet | Point | Décision |
|---|---|---|
| Rôle RH | Écrans de la matrice des droits | OUI : DONNER au rôle RH les écrans de son domaine RH dans la matrice des droits, AVEC la fiche du personnel (`m10-personnel`) et les écrans RH ajoutés par le poste (affectations, propositions à valider, grille salariale, statistiques RH, import de la grille), sans aucun droit comptable ni paramètre hors RH |
| Installation d'essai | En même temps que la suite | Désinstaller, supprimer `%LOCALAPPDATA%\SIGHCBG`, construire, installer (la construction attend la correction de la matrice du RH) |

## Constats du 24/11/2026 (serveur et réseau de la clinique, OCR de l'installateur ; images 162 à 164)

| Sujet | Point | Constat |
|---|---|---|
| Matériel de la clinique | Photos du serveur et de la baie réseau (images 162 à 164) | CONSTATS : un serveur HP en tour (modèle lisible à confirmer sur l'étiquette ; gamme ProLiant ML310e probable), lecteur DVD, 4 ports USB en façade ; une baie réseau fermée avec au moins deux commutateurs TP-Link 24 ports « 10/100 Mbps » et un D-Link « 10/100 », câblage non étiqueté. Réseau local en FAST ETHERNET (100 Mbit/s) : les sauvegardes, les scans et la première synchronisation d'un poste sont à dimensionner pour ce débit. Système, mémoire et disques du serveur : À RELEVER sur place avant de fixer le poste mère |
| Installateur | OCR | L'installateur d'essai est construit SANS moteur de lecture des scans (`SIGH_OCR=aucun`) : la lecture automatique des scans est désactivée. Livraison : à construire AVEC le moteur (Node et 7-Zip requis) si la Direction veut l'OCR |

## Décisions du 24/11/2026 (boîtier en USB, pastille, tests, installateur avec OCR)

| Sujet | Point | Décision |
|---|---|---|
| Boîtier ELTRADE CC300 | Mode de connexion | USB (la référence du boîtier est celle des recherches du 24/11/2026). L'adaptateur doit se brancher par USB (port série virtuel ou pilote local), l'adresse ou le port se réglant à l'installation, jamais en dur |
| Pastille de synchronisation | Fileul fraîchement appairé | À CORRIGER : tant qu'un fileul appairé n'a pas fait son premier échange réussi avec la mère, la pastille ne dit pas « Synchronisé » mais « En attente du premier échange » |
| Tests | Stabilité | À CORRIGER : les deux tests sensibles à la charge (`silence_par_poste_e2e`, `assistant_mesure_test`) ne dépendent plus de la charge de la machine ; suite complète relancée après les corrections |
| Installateur | OCR | Reconstruire AVEC le moteur de lecture des scans (OCR) ; essai piloté demandé (« go ») ; les décisions en suspens se valident une à une |

## Validations du 24/11/2026 (décisions en suspens)

| Sujet | Point | Décision |
|---|---|---|
| Paie | Validation de la paie | VALIDÉ : le RH valide la paie (droit d'écrire `m11-validation`, comme sa fiche le prévoit) ; le comptable la lit seulement. Réglable par la fiche de rôle |
| Responsable Assurance | Geste `emettre_facture_tiers` | VALIDÉ : OUI, avec l'écran « Factures à un tiers » (règlements, lettrage) et la commande « Émettre la facture à l'entreprise » ; son manuel est complété |
| Fiche du personnel | Naissance, sortie, motif de sortie | VALIDÉ : réservés au RH, à la DAF et à la Direction ; l'équipe ne les voit pas (titre médical et numéro d'ordre restent visibles) |
| Demande d'accès | Délais de relance 30, 60 et 120 minutes | VALIDÉS comme valeurs par défaut, réglables (réglages datés) |
| Assistant | Neuf fiches d'aide | RESTENT « à valider » : seul le professionnel nommé peut les valider (Q94) |
| AIB | Taux de 1 % et 3 % | NON TRANCHÉS : restent « non arrêtés » ; 0 % appliqué, refus de vente à un acheteur à IFU actif conservé |

## Corrections demandées le 24/11/2026 (essai piloté : console de la mère, bandeaux, compte créé ; image 167)

| Sujet | Point | Décision |
|---|---|---|
| Console de la mère | Appareils et appairage : compteurs « non disponible » | À CORRIGER (bloquant, constaté à l'essai piloté du 24/11/2026 sur l'installateur neuf, service de la mère à l'écoute sur le port 9000) : la console doit obtenir l'état de son propre service, afficher les appareils, émettre un code d'appairage de poste et de mobile |
| Appareils et appairage | Compteur « Horloge à vérifier » (image 167) | ENLEVER ce compteur de l'écran |
| Bandeaux | Écrans « Utilisateurs » et « Appareils et appairage » | ENLEVER les bandeaux explicatifs « Aucun compte partagé… » et « Ce module n'existe que sur le poste mère… » (règle générale : aucun bandeau explicatif) |
| Utilisateurs | Compte tout juste créé | CORRIGER : un compte créé sans double facteur n'affiche pas « Double facteur : Activé » ; un compte jamais connecté n'affiche aucun « dernier accès » (« jamais connecté ») |

## Décisions du 24/11/2026 (routes de la console, bandeaux, deux textes, tests ; images 168 et 169)

| Sujet | Point | Décision |
|---|---|---|
| Console de la mère | Trois écrans sans route | CRÉER les routes du service de la mère et brancher la console pour « Plages de numéros et baux de stock », « Journal des opérations » et « Lots de tournée (mobiles) » : ils affichent les vraies données, plus de « non disponible » |
| Bandeaux | Environ 15 écrans de la mère | SUPPRIMER tous les bandeaux explicatifs restants des écrans de la mère (liste de `docs/modifications/console-mere-correctifs-24-11.md`) ; un message d'ÉTAT utile (refus nommé, état de liaison) n'est pas un bandeau explicatif et reste |
| Rejoindre une clinique (images 168, 169) | Deux textes | SUPPRIMER : « Avec le code d'appairage affiché sur la console de la mère (réseau de la clinique ou relais), ou en demandant l'accès à l'administrateur de la clinique. » et « Votre demande est envoyée à la clinique ; un administrateur l'approuve (il peut changer le rôle) ou la refuse. Votre mot de passe est chiffré sur ce poste : il ne voyage jamais en clair. » |
| Tests | Deux tests de synchronisation fragiles sous charge | CORRIGER `export_portable_test` et `utilisateur_attribue_mere_test` : indépendants de la charge de la machine |

## Constats de l'essai piloté du 24/11/2026 (soir)

| Sujet | Point | Décision |
|---|---|---|
| Essai piloté du 24/11/2026 (installateur avec OCR) | Émission d'un code d'appairage de mobile | À CORRIGER (bloquant) : le code généré à la console est « annulé » avec le motif « relais injoignable : code jamais émis » ; le relais (joignable) ne reçoit AUCUNE requête de la mère après l'activation : le pont de la mère vers le relais ne fonctionne plus (régression des lots récents sur le relais) |
| Reprise de la mère après réinstallation | Remplacement d'une mère silencieuse | À CORRIGER : le dialogue « Activer la mère » refuse (« Une mère est déjà active… ») sans proposer le remplacement d'une mère silencieuse que le relais accepte pourtant (reprise après sinistre) ; offrir « Remplacer la mère » quand l'ancienne ne bat plus, avec confirmation renforcée |

## Demandes du 25/11/2026 (tableau d'appairage, textes d'aide, import Grand Stock, modales de modification, éditeur riche, mention NS ; images 171 à 179)

| Sujet | Point | Décision |
|---|---|---|
| Appareils et appairage (image 171) | Tableau trop large | RÉDUIRE les colonnes : ne garder par défaut que les colonnes importantes (appareil, type, utilisateur système, profil et fonction, état, dernier échange, retard) ; les autres (code émis le, appairé le, première connexion, mot de passe défini, échéance ou motif, chemin, horloge, version) restent au choix par le bouton « Colonnes » |
| Dialogues d'appairage (images 172 à 176) | Textes d'aide sous les champs | SUPPRIMER les cinq textes d'aide : « Le code d'appairage est ATTRIBUÉ à cet utilisateur… » (poste et mobile), « Le service est fixé par ce code… », « La fonction est fixée par ce code… », « Le profil est fixé par ce code… » |
| Importation du Grand Stock (image 178) | Design de l'affichage | VÉRIFIER le design (onglets « Articles repris », « Points à traiter », « Rapprochement au catalogue tarifaire » et leur état vide) contre le système de design du kit : carte, espacements, états vides uniformes |
| Tarifs de consultation, types de pièces certifiantes | Modifier un prix ouvre « Nouvelle prestation » | À CORRIGER : l'action « Modifier » de la colonne Actions ouvre la modale d'ÉDITION (ou de modification de prix), jamais « Nouvelle prestation » ; vérifier les AUTRES écrans pour le même défaut |
| Types de pièces certifiantes | Éditeur de texte moderne disparu de la modale de modification | À CORRIGER : l'éditeur de texte riche de type Quill s'affiche de nouveau dans la modale de modification ; vérifier les autres écrans ; AUDITER les zones de texte libre (consultation, laboratoire, échographie, formulaires modaux) et remplacer par l'éditeur riche celles qui en ont besoin |
| Mention « — NS 131/07/DM/DA/CBG/2026 » (image 179) | Tous les écrans | ENLEVER cette mention de TOUS les écrans |

## Demandes du 25/11/2026 (suite : mentions NS, KPI, manuels)

| Sujet | Point | Décision |
|---|---|---|
| Mentions « (NS xxxx) » (image 181) | Tous les écrans et manuels | SUPPRIMER toute mention du type « (NS 131) », « NS 131/07/… » : écrans, intitulés, tableaux, manuels, aides ; la donnée de base peut rester |
| KPI (image 182) | Alignement, marges, proportions | CONTRÔLER sur tous les écrans à rangée de KPI : même HAUTEUR pour toutes les cartes d'une rangée (une carte avec sous-texte n'allonge pas ses voisines), marges et espacement réguliers entre le message d'état et la rangée, alignements et proportions du kit ; test de cohérence |
| Manuels administrateur et utilisateur | Mise à jour et mise en page | METTRE À JOUR `docs/manuels/Manuel-administrateur-SIGH-CBG.pdf` et `Manuel-utilisateur-SIGH-CBG.pdf` à l'état final ; REVOIR les légendes de figure (« Figure 2.1 · L'écran Installation du poste d'un poste neuf » est coupée mot à mot sur plusieurs lignes) ; aucun « (NS xxxx) » |

## Constats de l'essai piloté du 25/11/2026

| Sujet | Point | Décision |
|---|---|---|
| Console de la mère : émission d'un code d'appairage | Le code n'est pas affiché à l'écran | À CORRIGER (bloquant, constaté à l'essai piloté du 25/11/2026) : après « Générer le code », la fenêtre de saisie se ferme, la ligne passe à « Code émis (expire …) » et le compteur « Codes en attente » augmente, la cloche dit « Le code n'est affiché qu'une fois, à l'émission », mais AUCUN code n'est montré : la fenêtre d'affichage du code (code, clé, QR, Copier, Imprimer) ne s'ouvre pas. Le service de la mère émet pourtant bien le code (`POST /admin/code-mobile`) |
| Essai piloté du 25/11/2026 | Remplacement de la mère, pont vers le relais | VALIDÉS à l'essai : « Remplacer la mère » (confirmation par le nom de l'ancienne mère), pont de la mère vers le relais (synchronisation 1647 → 0 en attente, pastille « Synchronisé »), émission de code de mobile par le service |

## Résultat de l'essai piloté du 25/11/2026 (installateur final avec OCR)

| Sujet | Point | Décision |
|---|---|---|
| Essai piloté du 25/11/2026 (installateur final avec OCR) | Résultat | VALIDÉ de bout en bout : installation neuve, administrateur, remplacement de la mère, pont vers le relais (synchronisé), code de téléphone AFFICHÉ (code, clé, Copier, Imprimer), tableau d'appairage réduit, appairage de l'émulateur Android avec l'utilisateur attribué, code de première connexion, mot de passe refusé avec la règle nommée puis accepté, session « Ma tournée » ouverte |
| Téléphone appairé sans service | Soignant sans « Mon service » | À TRANCHER / CORRIGER : un code de soignant émis avec « Aucun service » donne un téléphone connecté mais inutilisable (« Cet appareil doit être réapparié : demandez un nouveau code qui nomme votre service ») ; rendre le service obligatoire à l'émission pour le profil soignant, ou dire dès l'émission que le téléphone n'aura aucune tournée |
| Première connexion du téléphone | Nom répété | CORRIGER : « ADMIN Essai » s'affiche deux fois (libellé en gras puis ligne répétée) sous « Téléphone attribué à » |
| Barre supérieure | Pendant la synchronisation | CORRIGER : « Rechercher un p… » et « Administrateu… » sont tronqués quand la pastille s'allonge (« Synchronisation… · depuis 42 s · 543 en attente ») |
| Assistant « Configurations à faire » | Mise à jour | CORRIGER : l'étape « Configurer la clinique » ne se met pas à jour toute seule quand un écran est réglé |
| Fenêtre du code d'appairage | Éléments à confirmer | À CONFIRMER : le QR de la clé indique « non disponible, la clé s'affiche en texte » (le téléphone la saisit à la main) ; la clé affichée mélange I, l, 1 : proposer le QR ou une police sans ambiguïté |

## Demandes du 25/11/2026 (suite 2 : défauts de l'essai, simulations, tarifs, éditeur, pilotage, grille, textes ; images 183 à 190)

| Sujet | Point | Décision |
|---|---|---|
| Défauts de l'essai piloté | Les cinq défauts | CORRIGER LES CINQ : (1) service obligatoire à l'émission d'un code de soignant (ou refus nommé à l'émission) ; (2) « ADMIN Essai » une seule fois à la première connexion du téléphone ; (3) barre supérieure sans troncature pendant la synchronisation ; (4) l'assistant « Configurations à faire » se met à jour tout seul ; (5) QR code de la clé de la clinique AFFICHÉ à l'émission du code d'un mobile (et police sans ambiguïté I, l, 1 pour la saisie à la main) |
| Simulations et essais demandés | Parcours à éprouver | ÉPROUVER par des essais automatisés, puis à l'essai piloté : appairage d'un poste fileul ; configuration des paramètres fiscaux, comptables et obligations ; aide de l'assistant ; test du relais web ; affichage du code d'appairage d'un mobile avec QR ; écran « Clé de la clinique » (empreinte) ; écran « Plages de numéros et baux de stock » ; réseau local ; MANUELS mis à jour |
| Types de pièces sans tarif (image 183) | Bandeau « 8 type(s) de pièce sans tarif au catalogue » | CORRIGER : ce bandeau ne s'affiche pas quand le catalogue « Tarifs et prix » est vide (rien à comparer) ; avec un catalogue rempli, il ne liste que les types réellement sans tarif ; la liste ne vient jamais d'un texte écrit en dur |
| Coordonnées de l'éditeur (image 184) | Valeurs par défaut | Les coordonnées de l'ÉDITEUR, de l'éditeur additionnel et de la MAÎTRISE D'ŒUVRE sont PRÉREMPLIES à partir du fichier privé hors dépôt `~/.sigh-cbg/couverture.json` lors de la CONSTRUCTION de chaque livrable (poste, relais web, application mobile, manuels) ; le dépôt public n'en contient RIEN ; l'écran les montre déjà saisies, modifiables |
| Pilotage et analyse (image 185) | Statistiques RH | AJOUTER « Statistiques RH » au méga-menu « Pilotage & analyse » (en plus de sa place actuelle) |
| Grille salariale | Modifier et valider | AJOUTER les commandes de la colonne Actions de l'écran « Grille salariale » : Modifier (nouvelle version datée), Valider, Rejeter avec motif, selon les gestes `rh_regler_grille` et `rh_valider_remuneration` (absentes sans droit) ; dire dans le manuel comment s'édite et se valide la grille |
| Bandeau des effectifs (image 186) | À supprimer | SUPPRIMER le bandeau « Les effectifs énoncés par la Direction — 3 médecins, 3 sages-femmes, 7 infirmiers… » |
| Besoins de fournitures (images 187 et 188) | DAF et DA | REMPLACER « DAF » et « DA » par « Direction » dans les deux textes (« La Direction arbitre… », « validation Direction ») et dans les autres textes d'écran du même circuit |
| Relevé & facture mensuelle assureur (images 189 et 190) | Design system | VÉRIFIER le design (titre, état vide « Aucune prestation assurée… », carte, espacements) contre le kit, comme pour les autres écrans |

## Validations et décisions du 25/11/2026 (assistant, pièces imprimées, grille RH, éditeur riche, coordonnées de l'éditeur, journal)

| Sujet | Point | Décision |
|---|---|---|
| Assistant : fiches d'aide | Q4, Q29, Q58, Q64, Q68, Q80, Q84, Q99 | VALIDÉES par la Direction le 25/11/2026, telles quelles : livrées à l'état « validée » (validée par : Direction, le 25/11/2026) ; l'assistant les cite |
| Assistant : fiche Q94 (check-liste du bloc) | Professionnel nommé | RESTE « écrite, en attente de validation » : seule la validation du professionnel nommé la rend citable |
| Pièces imprimées (note de service) | Fiche d'évaluation, note de service, notification de sanction, état des primes, répartition des secteurs | RETIRER la référence de la note de service de TOUTES les pièces imprimées : plus aucune mention à l'écran ni sur papier ; la donnée de base reste |
| RH : import de la grille salariale | Droit d'importer | OUI : le rôle RH reçoit le droit d'importer la grille salariale, elle seule (ni le personnel ni les autres jeux) ; la validation reste à la Direction |
| Éditeur de texte riche | Champs de texte libre restants | PASSENT à l'éditeur riche : tous les documents rédigés, cliniques (anesthésie, consultation pré-anesthésique, laboratoire, TOUTES les spécialités) et administratifs (procès-verbaux, fiches de poste, notes de service, etc.) ; les champs courts, motifs et libellés restent simples |
| Coordonnées de l'éditeur et de la maîtrise d'œuvre | Où elles apparaissent | À METTRE dans le LOGICIEL POSTE, le RELAIS WEB, l'APPLICATION MOBILE et TOUS LES MANUELS, mais JAMAIS dans git ; pas de clé « maîtrise d'ouvrage » séparée : le texte de la maîtrise d'œuvre porte lui-même la mention du projet ; données lues du fichier privé `~/.sigh-cbg/couverture.json` à la construction de chaque livrable |
| Journal des modifications | Exhaustivité | ACTUALISER `docs/baguidi/JOURNAL-MODIFICATIONS.md` de TOUTES les actions et tâches de la session, sans en oublier aucune (contrôle contre l'historique git) |

## Décisions du 25/11/2026 (suite : grille DAF, fiches toutes validées, types de pièces certifiantes)

| Sujet | Point | Décision |
|---|---|---|
| RH : import de la grille salariale | DAF | OUI : la DAF garde aussi le droit d'importer la grille (origine du geste `rh_importer_grille` : RH, DAF, administrateur ; réglable par la fiche de rôle) |
| Assistant : fiches d'aide | TOUTES validées | TOUT DOIT ÊTRE VALIDÉ, AUCUNE fiche « proposée à valider » : la Q94 (check-liste du bloc) est livrée validée comme les huit autres (validée par la Direction le 25/11/2026) ; l'écran dit « 9 rédigées, 9 validées » |
| Types de pièces certifiantes | Jeu livré | EXPORTER les types de pièces (et leurs textes) en classeur dans `docs/donnees-livrees/` puis VIDER le jeu livré ; le mécanisme d'importation reste ; aucune liste de types en dur dans le code |
| Types de pièces certifiantes : modifier | Texte | « Modifier » un type permet de modifier son TEXTE (éditeur riche, version datée, motif) ; à vérifier sur tous les types |
| Types de pièces certifiantes : « Nouvelle pièce certifiante » | Variables | Le champ éditeur de texte du formulaire d'ajout est accompagné de l'EXPLICATION des variables utilisables (liste des variables, ce que chacune insère, exemple) ; la liste vient du moteur de variables, jamais d'un texte écrit en dur |
| Écran « Certificats et attestations » (ruban Accueil) | Liste | L'écran liste toujours les types de pièces COURANTS : un type ajouté, modifié ou archivé à « Types de pièces certifiantes » apparaît ou disparaît AUTOMATIQUEMENT ; AUCUNE liste en dur dans le code ; avec un jeu vidé, l'écran est vide avec son état vide |

## Décision du 25/11/2026 (rôle Responsable Bloc Opératoire)

| Sujet | Point | Décision |
|---|---|---|
| Rôle du bloc opératoire | Professionnel du bloc | CRÉER le rôle « Responsable Bloc Opératoire » (`responsable_bloc`), sur le modèle du Responsable Radiologie et du Responsable Assurance : accueil, poste d'organigramme, fiche de droits ; il détient le geste `valider_ref_bloc` (check-listes d'entrée et de sortie, échelles, textes de consentement) et les écrans du bloc ; l'administrateur y affecte la personne nommée ; AUCUNE personne fictive ni compte créé d'office ; la fiche Q94 reste validée (décision du 25/11/2026) et ce rôle est celui qui la relit ; son manuel d'utilisation en PDF comme les autres rôles |

## Demandes du 25/11/2026 (réseau local, tableaux de bord des trois responsables)

| Sujet | Point | Décision |
|---|---|---|
| Réseau local | Mise en réseau de la clinique | DÉCRIRE dans un MANUEL (chapitre de l'administrateur, aussi résumé dans le guide d'installation) : sur QUELLE MACHINE s'installe le poste mère (le serveur de la clinique, allumé en permanence, adresse IP fixe), comment CONNAÎTRE le port utilisé (9000 par défaut) et l'ADRESSE à saisir sur les autres postes, la règle de pare-feu, le test, la bascule vers le relais, les refus et leurs gestes ; l'écran « Réseau local » de la mère montre l'adresse complète à saisir (avec « Copier ») |
| Tableaux de bord | Responsables Radiologie, Assurance et Bloc Opératoire | CRÉER le tableau de bord de chacun des trois responsables (accueil du rôle) : indicateurs du métier, liste du jour, alertes, accès rapides ; aucune valeur inventée ; mêmes composants du kit que les autres tableaux de bord |

## Décisions du 25/11/2026 (réseau : port réglable, pare-feu, démarrage automatique)

| Sujet | Point | Décision |
|---|---|---|
| Réseau local : port de la mère | Port 9000 écrit en dur | RÉGLABLE : le port du service de la mère se règle (réglage lu de `config-clinique.json` et saisi à la page de l'installateur « Port du service de la mère », défaut 9000 proposé « à valider ») ; un port invalide ou déjà pris est refusé avec un refus nommé et le geste ; les postes fileuls le lisent dans l'adresse de la mère (`http://ip:port`) |
| Réseau local : pare-feu | Règle du pare-feu Windows | D'ACCORD : l'installateur POSE la règle de pare-feu entrante pour le port de la mère, profil Privé seulement, à la demande de l'administrateur (case à cocher « Autoriser les autres postes de la clinique à joindre cette mère », décochée sur un poste fileul), nommée et supprimée à la désinstallation ; la commande exacte reste documentée |
| Réseau local : démarrage de la mère | Service qui démarre seul | SUIT LA RECOMMANDATION : DÉMARRAGE AUTOMATIQUE de la mère à l'ouverture de session de la machine du serveur (tâche planifiée « à l'ouverture de session » posée par l'installateur, option cochée sur le poste mère, relance en cas d'arrêt, fenêtre réduite), avec dans le manuel la connexion automatique de la session du serveur et l'onduleur ; le vrai service Windows (mère sans interface) reste un chantier de réserve, noté dans les décisions |

## Confirmations du 25/11/2026 (hébergement du relais, historique, rôle du bloc, DAF et DA, Q94)

| Sujet | Point | Décision |
|---|---|---|
| Relais web : hébergement | Adresse de déploiement | Le paquet du relais est déposé sur l'hébergement DE LA CLINIQUE (domaine du relais fourni par la Direction, au lieu de l'adresse provisoire d'essai) ; l'adresse n'est écrite NULLE PART dans le code ni la documentation versionnée : elle est saisie à l'activation de la mère et préremplie, à la construction des livrables, depuis le fichier privé hors dépôt (installateur, paquet du relais, application mobile) |
| Historique du dépôt | Noms de l'éditeur et courriel dans l'historique | CONFIRMÉ : PAS d'envoi forcé ; LIVRAISON FINALE en un seul commit sans historique, après accord explicite de la Direction (décision D6) ; aucun envoi (push) d'ici là |
| Rôle Responsable Bloc Opératoire | Geste, couleur, organigramme | CONFIRMÉS : le geste « annuler une intervention » (`bloc_annuler`), la couleur du rôle et la place du poste RBO dans l'organigramme, tels que proposés |
| Textes « DAF » et « DA » restants | Textes d'écran | REMPLACER par « Direction » dans tous les textes d'écran, boutons, états et manuels qui décrivent une validation ou un arbitrage (ex. « Valider (DA) ») ; les libellés qui nomment le RÔLE lui-même dans la matrice des droits restent |
| Fiche d'aide Q94 | Relecture | CONFIRMÉ : livrée validée par la Direction, avec la mention d'information « relue par le professionnel nommé : à confirmer » |
| Fonctions et services des agents | Administration (25/11/2026) | La liste des fonctions d'un agent et celle des services ne sont plus figées : la Direction les crée, les renomme et les archive à l'écran « Organisation » (onglets « Fonctions » et « Secteurs »), et le dossier d'un agent n'oblige plus à une fonction de la liste d'origine. Les fonctions de départ comprennent désormais ressources humaines, assurance, radiologie et bloc opératoire ; les services livrés couvrent l'organigramme. |
| Agents et comptes de la mise en service | Comptes système (25/11/2026) | Les douze agents remis par la Direction reçoivent chacun un compte système (identifiant, mot de passe provisoire à changer à la première connexion, rôle selon son poste) ; les identifiants et mots de passe sont remis dans un classeur Excel confidentiel hors dépôt, l'installateur ne portant que les empreintes. Matricule, date d'embauche et rémunération restent à renseigner par la Direction. |
| Verrou après échecs de connexion | Levé (26/11/2026) | Le compte ne se verrouille plus après trois échecs : durée de verrou réglée à 0 par défaut (0 = aucun verrou). Chaque tentative reste journalisée. La Direction peut rétablir un verrou en réglant une durée par une nouvelle version datée. |
| Codes d'appairage | Sans expiration (26/11/2026) | Les codes n'expirent plus (poste et mobile), restent à usage unique et annulables ; un code clos se retire de la liste avec motif sans être effacé (RG-14). |
| Boîtier MECeF | Test au poste de caisse (26/11/2026) | Le boîtier étant branché au poste de caisse, l'écran « Boîtier de ce poste » (geste `tester_boitier_mecef`) permet au caissier de le tester sans accès à la configuration fiscale. |
| Assistant | Tiroir (27/11/2026) | L'assistant s'ouvre en panneau latéral au-dessus de l'écran en cours, sans le quitter. |
| Code PIN du mobile | Blocage levé (27/11/2026) | Même décision que pour le poste : aucune attente après des essais erronés. |
| Signatures imprimées | « La Direction » (27/11/2026) | Aucune pièce imprimée ne porte « La Directrice Administrative » ni « La Directrice de l'Administration et des Finances » : la signature est « La Direction ». |
| Facture normalisée A4 | Bloc fiscal e-MECeF (27/11/2026) | La facture normalisée imprime le cadre fiscal (NIM-TC, code MECeF, QR, contenu du QR, date de normalisation) ; un exemplaire de démonstration est filigrané « ÉCHANTILLON — SANS VALEUR FISCALE ». |
| Ticket de caisse | Modèle de la clinique (27/11/2026) | Le ticket reprend la présentation du ticket du système existant de la clinique. |
| Fiches de référence et de contre-référence | Format du formulaire (27/11/2026) | Elles s'impriment à l'identique du formulaire papier fourni ; la contre-référence commence sa propre page. |
| États financiers | Format de la liasse (27/11/2026) | Bilan (actif, passif), compte de résultat, flux de trésorerie, notes et fiche de synthèse s'impriment comme les pages de la liasse déposée aux Impôts. |
| Dossier de maternité imprimé | Format du dossier papier (27/11/2026) | L'impression du dossier obstétrical produit les cinq pages du dossier papier (dossier obstétrical, soins préventifs et CPN, nouveau-né et délivrance, surveillance intégrée, partographie), remplies de ce que le dossier porte. |

| Demande d'accès : durée de validité | Sans expiration par défaut (29/11/2026) | Le réglage `mere.validiteDemandeAccesHeures` vaut 0 par défaut (0 = sans expiration, comme le code d'appairage) : une demande en attente n'expire pas ; une durée en heures reste réglable (1 à 720). Le relais reçoit cent ans en heures. |
| Inventaire des rubans | Fait (29/11/2026) | `docs/architecture/INVENTAIRE-RUBANS.md` et `.csv` : chaque ruban, ses méga-menus et ses menus, avec l'état de chaque écran et sa réalisation dans le poste, pour la comparaison et le portage vers SIGH-CNT. |
| Suppression définitive d'une fiche archivée | OUI (29/11/2026) | Option « Suppression définitive » dans l'onglet « Archivés » de chaque registre, pour une ou plusieurs fiches archivées : administrateur seul (geste `systeme_administrer`), motif obligatoire, avertissement irréversible, sauvegarde chiffrée écrite et relue avant, refus d'une fiche encore utilisée par une autre, poste rattaché refusé (la mère diffuse). La fiche devient une pierre tombale (données mises à null, identité et marques gardées) qui voyage par la synchronisation et n'est vue nulle part. Lève RG-14 pour ce seul geste ; l'archivage reste la règle. Avertissement ajouté à la fenêtre d'archivage. |
| Description de poste | Suit le document remis (29/11/2026) | Création, édition et impression de la fiche de poste suivent les deux descriptions remises : identification (élaboration, mise à jour, intitulé, numéro d'archivage, structure, niveaux N, N+1, N−1, statut du titulaire, textes, résumé), missions avec activités numérotées en continu et résultats attendus, relations internes et externes, environnement, compétences. Chaque poste de l'organigramme a sa fiche en base (créée au démarrage, « à rédiger », contenu jamais inventé). Les deux documents remis servent de modèle de forme ; leur contenu n'est pas repris. |
| Feuille de température | Suit le formulaire remis (29/11/2026) | Impression de la feuille papier de la clinique : cartouche d'identité, grille de sept jours (matin, midi, soir), échelles TA, pouls, T, FR, diurèse, lignes libres, nom de l'infirmier ; les relevés du patient s'y reportent. Créneaux : matin avant 11 h, midi de 11 h à 16 h 59, soir dès 17 h (à valider). L'ancien tableau reste sous « Imprimer le tableau ». |
| Caisse, droits et textes du 30/11/2026 | OUI (30/11/2026) | Caisse : bouton dans la barre du haut, clôture par un seul champ « Fond de caisse », plusieurs sessions par guichet activé, refus de session supprimés, délivrance validée d'office au règlement pour Caisse-Pharmacie. Droits : le médecin et l'anesthésiste ne voient plus Pharmacie & Stocks ; le rôle pharmacien est gardé archivé (la pharmacie est rattachée à la caisse : Caisse-Pharmacie). Textes : « Information restreinte », plus de bandeaux d'origine ni d'éditeur dans les manuels. |
| ~~Taux de l'AIB saisi par l'administrateur~~ | ~~OUI (01/12/2026)~~ | ~~L'administrateur système (geste réservé `fiscal_confirmer`) TAPE le taux de l'AIB dans un champ numérique (écran « Acompte sur impôt (AIB) », pourcentage entier de 0 à 100, date d'effet, source et motif obligatoires) ; la version saisie s'applique à sa date d'effet. Plus de liste de taux proposés (1 %, 3 %, 5 %), plus de statut « non arrêté, à valider », plus d'onglet « Barème AIB » ni de « Arrêter ce taux » ni de « Confirmer » d'une version : le taux peut évoluer par une nouvelle version datée, le passé ne se réécrit pas. Le jeu livré ne sème plus que le 5 % sans IFU actif (07/09/2026). Une version « non arrêtée » héritée d'un poste antérieur reste sans effet et le dit ; elle s'archive. Sans taux en vigueur : 0 % et refus de vente à un acheteur à IFU actif (D1, D8, inchangés).~~ Remplacée le même jour par la ligne suivante. |
| AIB : où elle s'applique, qui saisit le taux | OUI (01/12/2026) | Les PATIENTS (internes comme externes) ne paient JAMAIS d'AIB : aucune AIB sur leurs factures, aucun IFU demandé (le dossier du patient n'est plus lu pour l'IFU client). L'AIB ne s'applique qu'à trois opérations : (1) le PAIEMENT DES SALAIRES — un taux général (paramètre daté `aib.tauxSalaires`) s'applique d'office à chaque bulletin, sur le brut après sanction, et réduit le net ; il se modifie sur le bulletin d'un agent tant qu'il est à valider ; l'IFU de l'agent se saisit à sa fiche, sans obligation ; (2) le PAIEMENT DES PRESTATIONS DE SERVICE EXTERNES — un taux général (`aib.tauxPrestations`) proposé d'office à chaque retenue sur facture fournisseur, modifiable ; l'AIB facturée par un fournisseur (AIB subi) est gardée ; (3) le RÈGLEMENT DES PARTS ASSURÉES — l'agent saisit le taux à chaque facture à un assureur et dit qui la porte : la clinique l'ajoute à sa facture, ou l'assureur la retient au règlement (tous ne la retiennent pas). Taux DÉCIMAUX permis (deux décimales). Plus de barème, plus aucun taux semé (pas même le 5 %), plus de validation ni d'arrêt, plus de branchement IFU ni de taux de repli. SUPPRIMÉES : D1 et D8 (« sans taux arrêté, 0 % et refus de vente à un acheteur à IFU actif »). L'IFU d'un tiers payeur n'est plus exigé. Taux réglés par : comptable, DAF, RH, assurance, caisse (à l'opération) ; taux généraux à l'écran « Acompte sur impôt (AIB) ». |
| AIB : compléments (limites levées) | OUI (01/12/2026) | (1) L'IFU de l'agent est un champ FACULTATIF de sa fiche (13 chiffres s'il est saisi). (2) La pièce de paie porte l'AIB retenue sur les salaires : crédit du compte de l'AIB retenu (dette envers l'État, compte lu aux Paramètres de l'AIB), la pièce reste équilibrée. (3) Quand l'assureur RETIENT l'AIB, la facture est passée en comptabilité : débit Clients du montant dû (base − AIB), débit AIB subi (créance sur l'État), crédit prestations et TVA ; l'avoir contre-passe au prorata. L'ancienne règle D4 (« aucune écriture d'AIB subi ») ne s'applique plus à ce cas ; une pièce émise avant le 01/12/2026 sans écriture garde son état. (4) Trois taux généraux, réglés là où l'on travaille, par qui écrit l'écran : salaires (Bulletins de paie, RH), prestations de service (Factures fournisseurs), parts assurées (Factures aux tiers payeurs, caisse et assurance) ; tous aussi à l'écran « Acompte sur impôt (AIB) ». Chacun est proposé d'office et se modifie à l'opération. |

## Décision du 01/12/2026 (règlement différé à l'émission : précision de la règle « pas de différé multi-jours » du §13)

| Sujet | Point | Décision |
|---|---|---|
| Règle « pas de différé multi-jours » (DECISIONS-16-11-ASSISTANT-AI-AK.md §13, point 2) | Un règlement différé est-il permis ? | PRÉCISÉE, pas supprimée : le règlement MIXTE (plusieurs versements, modes différents) reste d'UN SEUL JOUR ; le DIFFÉRÉ est le reste dû d'une facture, porté par un ENGAGEMENT DE PAIEMENT daté posé à l'émission (à « Nouvelle facture »), au même format que l'engagement de l'écran « Reliquats » ; la facture naît partielle ou impayée comme avant |
| Qui l'accorde | Droit | Geste réservé « Accorder un règlement différé » (`caisse_accorder_differe`), origine : administrateur, Directrice Administrative et Direction ; une fiche de rôle accorde ou retire ; absent, la case n'apparaît pas et le moteur refuse (`DIFFERE_RESERVE`) |
| Durée et plafond | Paramètres | Deux paramètres datés (« Paramètres de caisse ») : durée maximale du différé, 30 jours (valeur d'attente, à valider ; refus `DIFFERE_TROP_LONG`) ; plafond du reste dû par facture, aucun par défaut (0 = illimité ; refus `DIFFERE_AU_DESSUS_DU_PLAFOND`) |
| Patient | Dossier | Un différé exige un dossier patient : la vente au comptoir (client libre, opération détachée du dossier) ne peut pas être à crédit (refus `DIFFERE_SANS_PATIENT`) |
| Prestations | Blocage | Inchangé (§13, point 3) : une prestation n'est débloquée que lorsque sa ligne est entièrement payée ; le formulaire le dit quand le différé est coché |

## Remises (Direction, 05/12/2026)

| Sujet | Question | Décision |
|---|---|---|
| Remises | Remise au personnel ou aux clients (demandée par le cahier des charges de la clinique) | **AUCUNE remise, ni au personnel ni aux clients.** Confirme la décision du 01/12/2026 (« On ne fait pas de remise ») : le formulaire de facturation ne porte aucun champ de remise ; le moteur existant reste inactif, aucun écran ne l'expose. Les points imprimés ne montrent donc que la part assurée et la part patient. |
| MECeF | Quel montant normaliser (le cahier dit « paiements cash ») ? | ~~**La part payée par le patient, QUEL QUE SOIT le mode** (espèces, Mobile Money, chèque…). La part assureur n’st pas normalisée à l'encaissement : elle se règle par la facture périodique (par exemple mensuelle) adressée à la compagnie, qui regroupe les factures, consultations et actes pris en charge de tous ses assurés ; la compagnie paie sa part avec ou sans retenue d'AIB (décision AIB du 01/12/2026). Confirme le comportement existant.~~ **Remplacée le 06/12/2026 : la facture entière est normalisée (voir « Normalisation MECeF et modes de règlement »).** |

## Prise en charge du personnel (Direction, 06/12/2026)

| Sujet | Question | Décision |
|---|---|---|
| Soins du personnel de la clinique | Comment traiter la part prise en charge du personnel (`partPersonnel`) ? | **Les soins du personnel sont GRATUITS (06/12/2026).** La part prise en charge N'EST PAS IMPUTÉE EN COMPTABILITÉ : ni chiffre d'affaires, ni créance, ni charge, ni écriture. Une pièce mixte n'écrit que ce qui est encaissé (et la part de l'assureur) ; une pièce entièrement prise en charge n'écrit rien. Le chiffre d'affaires des états de recettes, de caisse et de pilotage est le montant imputé (total de la pièce moins la part du personnel). Un avoir ne contre-passe que la part imputée (refus `AVOIR_PART_PERSONNEL` au-delà). MECeF : inchangé, seule la part réglée par le patient est normalisée. |
| Traçabilité | Peut-on retrouver ce qui a été servi gratuitement ? | **OUI** : état « Prises en charge du personnel » (rangée « Facturation & Caisse », droits de lecture de « Recettes par période », lecture seule), par période, par agent, par service et par type de prestation, avec la valeur au tarif ; export et impression. Une prestation servie dont le prix n'est pas encore valorisé y figure sans valeur (elle n'est pas comptée pour zéro). Aucune remise n'est créée (décision du 05/12/2026 inchangée). |

## Normalisation MECeF et modes de règlement (Direction, 06/12/2026)

| Sujet | Question | Décision |
|---|---|---|
| MECeF | Normaliser la part patient (décision du 05/12) ou la facture entière ? | **La FACTURE ENTIÈRE (montant brut total) est normalisée dès le passage en caisse** (option b, 06/12/2026, d'après les tickets réels de la clinique) ; le ticket détaille les lignes et les groupes de taxe, puis l'encadré Part assureur / Part assuré. Le tiers-payant est un mode de financement, pas une réduction : la part assureur devient une créance sur la compagnie. Remplace la décision du 05/12/2026. |
| Facture mère / facture compagnie | Se normalise-t-elle encore ? | **Non : relevé récapitulatif de créances NON re-normalisé** (numéros et codes MECeF des factures individuelles déjà signées) ; jamais une seconde normalisation du même chiffre d'affaires. Le règlement avec ou sans AIB reste. |
| Modes de règlement | Chèque et virement ? | **Patient au guichet : espèces, Mobile Money (MTN, Moov, Celtis), TPE/carte, crédit patient. Chèque et virement : réservés aux assureurs et aux tiers** (créances assurances, factures à un tiers). |
| Double assurance (rang 2) | La facture complémentaire se normalise-t-elle ? | Proposition à valider : non (sa base, le ticket modérateur, est déjà dans la facture n°1 normalisée) ; elle porte la référence et le code MECeF de la facture n°1. **Qui tranche : Direction.** |
| Soins du personnel | La facture d'un agent (part personnel) se normalise-t-elle ? | **Non (06/12/2026).** La prise en charge du personnel et de sa famille (M10) est un avantage interne : BON DE PRISE EN CHARGE PERSONNEL — NON FISCALISÉ, aucun appel e-MCF, aucun code MECeF/NIM/compteur consommé, aucune écriture de vente, aucune créance ; ticket interne avec QR de contrôle interne (identifiant du bon, matricule, date) ; déstockage FEFO normal valorisé au PAMP (RG-02) ; registre statistique M10. |

## Client libre, ayants droit et assurance du personnel (Direction, 06/12/2026)

| Sujet | Question | Décision |
|---|---|---|
| Client libre | Règles | Paiement comptant INTÉGRAL (aucun reliquat, aucun différé) ; multi-modes permis (espèces, MTN, Moov, Celtis, TPE ; ni chèque ni virement) ; ni crédit patient, ni avance, ni caution ; facture normalisée sur le brut total ; nom saisi ou « Client libre » ; avoir FA = remboursement direct en caisse (jamais un crédit) ; « Convertir en dossier patient » tant que la facture n'est pas normalisée ; aucune prise en charge assurance ; libellés neutres (« aucun code patient consommé »). Comptabilité : tiers générique sur 411110, 706000, trésorerie paramétrée, lettrage immédiat. |
| Ayant droit externe | Enfant ou conjoint sur la carte d'assurance d'un parent | Dossier patient propre ; couverture rattachée à la police du parent (compagnie, n° police, adhérent principal, lien de parenté, qualité « ayant droit ») ; cascade de la police du parent ; facture normalisée normalement ; le ticket et le relevé nomment l'adhérent et le bénéficiaire ; un changement de compagnie du parent s'applique aux ayants droit rattachés. |
| Assurance du personnel (M10) | Écrans et règles | Quatre écrans (tableau de bord, répertoire agents et ayants droit, fiche agent et famille, émission et registre des bons) ; ayant droit = dossier patient propre rattaché à un seul agent actif ; quotas (conjoints, enfants, âge limite) et justificatif paramétrables ; plafond annuel foyer ou individuel ou illimité (paramètre, aucune valeur inventée), consommation = tarif des actes + PAMP des médicaments ; dépassement : blocage ou dérogation horodatée par un profil habilité ; départ de l'agent : clôture en cascade à la date, plus aucun bon, dossiers médicaux conservés, retour au parcours ordinaire normalisé. |

## Catalogues d'imagerie et de laboratoire livrés (Direction, 06/12/2026)

| Sujet | Question | Décision |
|---|---|---|
| Livraison sans jeu | Les listes « Examen » (« Nouveau compte rendu » d'échographie, radiographie, mammographie, scanner, IRM) et « Analyse demandée » (laboratoire) s'affichaient vides sur un poste installé. Livre-t-on les catalogues ? | **OUI (06/12/2026).** `examensImagerie`, `variablesImagerie`, `examensLabo`, `variablesLabo` et `plagesReactif` sortent de la table des collections vidées à la livraison (`cfbCollectionsLivreesVides`) : ils sont livrés tels que le jeu les porte, sans rien inventer (une valeur « à valider » le reste), modifiables à « Configuration > Imagerie » et « Laboratoire > Catalogue des analyses », rechargeables par l'import. Complète l'exception du 02/12/2026 (tarifs d'imagerie et d'analyses déjà livrés) ; le reste de la décision du 24/11/2026 est inchangé. Un catalogue vide se DIT à l'écran, avec le lien vers sa configuration. Prescripteurs (imagerie et laboratoire) : soignants habilités à prescrire et personnel actif médecin, infirmier ou sage-femme saisi en RH, sans doublon ; le prescripteur extérieur reste proposé en dernier, sans exemple de nom de personne. |

## Normalisation : crédit patient et annulation avant émission (Direction, 06/12/2026)

| Sujet | Question | Décision |
|---|---|---|
| Facture à crédit patient | Normaliser dès l'émission ou au paiement ? | **Dès l'émission**, sur le total ; la part non encaissée (patient ou assureur) est déclarée en paiement CREDIT (code à confirmer par le comptable avec la DGI). |
| Facture jamais normalisée puis annulée | Statut fiscal ? | **« Sans objet »** ; « Rejeté » est réservé aux refus et erreurs renvoyés par la DGI / l'e-MCF. |

## Ressources humaines : écrans hybrides (Direction, 06/12/2026)

| Sujet | Question | Décision |
|---|---|---|
| Sanctions, événements, frais de participation, sécurité & entretien | L'existant ne fait pas ce que dit la spécification : remplacer ou compléter ? | **Garder l'existant et AJOUTER** : sanctions = calcul des retenues conservé + saisie disciplinaire (avertissement, blâme, mise à pied, motif, date des faits, courrier PDF, réponse de l'agent) ; événements = cotisations conservées + promotion, retraite, fin de contrat, alerte RH, « Ajouter comme ayant droit M10 » depuis un mariage ou une naissance ; frais de participation = onglet Cotisations (montant PARAMÉTRÉ, plus de 1 000 F en dur) + onglet Formations & congrès (demandé, approuvé, payé, pièce) ; sécurité & entretien = planning rotatif conservé + opérations d'hygiène (bionettoyage, DASRI, rondes, checklist, incidents). |
| Valeurs en dur RH | 1 000 F de cotisation, badge valable 24 mois | Paramètres réglables (montant de cotisation par défaut, durée de validité du badge en mois), aucune valeur figée. |
| AIB sur salaire et vacations | Aide du champ IFU | « Le taux d'AIB est saisi lors de chaque règlement (aucun taux automatique). » |
| Textes propres à une clinique | « gabarit remis par la clinique », « Organigramme de la clinique » | Formulations neutres ou nom de l'établissement lu dans l'identité. |

## Recouvrement : seuil de perte sur créance (Direction, 06/12/2026)

| Sujet | Question | Décision |
|---|---|---|
| Perte sur créance | Qui décide au-delà du seuil ? | **En dessous du seuil paramétré (`recouvrement.seuilAutorisationPerte`), le comptable solde ; au-delà, le geste de validation de la Direction est exigé** (proposé par l'équipe, CONFIRMÉ sans réserve par la Direction le 06/12/2026). Le seuil reste réglable, vide tant qu'il n'est pas fixé. |

## Pharmacie & stocks (Direction, 06/12/2026)

| Sujet | Question | Décision |
|---|---|---|
| Prix de vente / marge | La spécification parlait de « prix de vente public », « marge », « valeur de vente potentielle » | **RG-02 maintenue et verrouillée** : cession au prix d'achat (PAMP), zéro marge ; ni marge ni prix majoré sur la fiche produit, le suivi des ventes ou le point du stock (valorisation unique au PAMP). |
| Prix de cession | Décalage entre PAMP et prix facturé | Le PAMP de la dernière réception validée est le prix de cession IMMÉDIAT (aucun décalage entre la pharmacie et la pièce de caisse). |
| Transferts gros → détail | Garder le transfert direct en un geste ? | **Non** : double validation seule (expédition par le magasinier, réception par une autre personne) ; le stock gros baisse à l'expédition, le détail monte à la réception. |
| Mouvements de stock | Journal modifiable ? | **Inaltérable** (piste d'audit : ni modification ni archivage ; une erreur se corrige par un mouvement inverse tracé). |

## Assurance du personnel M10 : règles de calcul (Direction, 06/12/2026)

| Sujet | Question | Décision |
|---|---|---|
| Âge limite d'un enfant | Jusqu'à quand est-il couvert ? | **La couverture cesse le jour même où l'enfant atteint l'âge limite paramétré.** |
| Départ de l'agent | Le jour du départ est-il couvert ? | **Oui : le jour du départ est le dernier jour couvert** (expiration le lendemain), pour l'agent et ses ayants droit. |
| Justificatif manquant | Bloquer ou avertir ? | **Avertissement non bloquant par défaut** ; le blocage reste activable en réglage. |
| « Vérifier un bon » | Qui peut vérifier ? | Laboratoire, imagerie **et caissier** (comptoir du dispensaire tenu par la caissière-dispensatrice, le rôle pharmacien étant archivé). |

## Caisse : validation des remboursements (Direction, 06/12/2026)

| Sujet | Question | Décision |
|---|---|---|
| Superviseur d'un remboursement / annulation | Créer un rôle « Superviseur » ? | **Non** : le caissier propose avec motif ; seul un profil détenant le droit « annuler » de l'écran (Direction, comptable, administrateur) approuve ou refuse. Aucun rôle ajouté à la matrice. |

## Paie, constantes, consultation, badges (Direction, 06/12/2026, soir)

| Sujet | Question | Décision |
|---|---|---|
| AIB sur salaires et vacations | Taux général automatique ou saisi ? | **Saisi à chaque opération / bulletin** (aucun taux appliqué automatiquement ; un taux général éventuel n'est qu'une proposition modifiable, jamais appliqué sans saisie). Les salariés permanents relèvent de l'ITS/VPS ; l'AIB vise surtout prestataires et vacataires. |
| N° employeur CNSS | Où ? | Champ de l'IDENTITÉ de chaque clinique (obligatoire pour éditer les bulletins et états CNSS). |
| Majoration des heures supplémentaires | Valeurs ? | Grille paramétrable, **graine proposée par la Direction (à valider)** : +12 % de la 41e à la 48e heure, +35 % au-delà, +50 % nuit / dimanche / férié, +100 % nuit de dimanche / férié ; modifiable par l'administrateur. |
| Plafond des avances | 3 mois de salaire ? | Paramètre `plafond_avance_mois_salaire`, **3 par défaut**, modifiable par la Direction ; contrôle bloquant à la saisie (en plus du plafond du net acquis du mois). |
| IMC | Décimales ? | **1 décimale** (norme OMS) : 75 kg / 1,75 m → 24,5. La recette « 24,49 » est corrigée en 24,5. |
| Bornes vitales | Valeurs ? | Paramètre réglable par le médecin chef, **graine OMS** : fièvre ≥ 38,0 °C, HTA ≥ 140/90 mmHg, SpO₂ < 95 %, tachycardie > 100 bpm. |
| Tarif de consultation par défaut (3 000) | Garder ? | **Retiré du moteur** : sans tarif configuré, refus nommé « Tarif de consultation non configuré » (comme labo/imagerie). Le vecteur de la maquette qui figeait 3 000 est un écart voulu. |
| Dossier `AppData\Local\SIGHCBG` absent sur le PC de développement | Anomalie ? | **Non** : CBG n'y tourne qu'en mode développement depuis la dernière réinstallation ; le dossier sera créé au premier lancement de l'installateur CBG. |
| Clé de signature des badges | Diffuser ? | **Oui, aux seuls postes de la clinique (desktop)**, comme configuration chiffrée de la mère ; **jamais** vers les téléphones. |
| Gestes RH | Discipline, lot des primes ? | Sanctions : gestes RH existants, signature du courrier par la Direction. **Nouveau geste `valider_lot_primes`** (Direction ou chef comptable), refusé à celui qui a préparé le lot. |

## Espace patient et accueil (Direction, 07/12/2026)

| Date | Décision | Conséquence |
|---|---|---|
| 07/12/2026 | Pas d'écran « Espace patient », pas de consultation de résultats par le patient, pas de futur portail web. | L'écran `dash/tbb_patient.dart` est retiré de la navigation et des accès, de façon réversible (code conservé, principe 3). Les options « borne locale » et « portail » de la spécification du 07/12 sont écartées. |
| 07/12/2026 | Le compteur « Venues du jour » est rétabli sur `m2-dossiers-consultation`. | Il compte les passages datés du jour. Le retrait antérieur n'était pas voulu. |

## Référentiel comptable SYSCOHADA (Direction, 07/12/2026)

Texte de règles SYSCOHADA révisé transmis par la Direction le 07/12/2026. Il n'est pas signé par le comptable. Statut : **défauts paramétrables, à valider par le comptable**. Chaque compte est réglable, versionné par date, et n'est écrit dans aucune logique.

| Sujet | Défaut retenu | Remarque |
|---|---|---|
| Espèces | 571 (caisse) | Jamais par 521. |
| Chèque reçu (tiers, assureurs) | 513 (chèques à encaisser), puis 521 à la remise en banque | Chèque réservé aux tiers et assureurs (décision du 06/12). |
| TPE / carte | 515, puis 521 à la télécollecte ; commission en 631 | |
| Mobile Money (MTN, Moov, Celtis) | Sous-compte de monnaie électronique (55x), un par opérateur | Distinct de 571 et de 521. |
| Virement | 521, un sous-compte par banque | |
| Vente (facture normalisée) | Crédit 706 (brut, hors bons M10 et part du personnel) ; débit créance patient et créance compagnie | Défauts proposés : 411110 patient, 411120 compagnie. Le code mélange aujourd'hui 411110 et 411200 : à clarifier. |
| Rejet reporté sur le patient | Transfert créance compagnie → créance patient | Ce n'est pas une nouvelle vente. |
| Rejet en recours / litige | Reclassement en 416 (4161 litigieuse) | |
| Perte sur créance | 6511 (courante) ; 831 (HAO) seulement sur décision tracée | Jamais « remise » (décision du 05/12). |
| Pertes et péremptions de stock | 603 ou 658 (au choix du paramètre) contre 31/32, avec procès-verbal | Le code passait la perte de stock en 651100 (pertes sur créances) : erreur à corriger. |
| Valorisation des stocks | CMP / PAMP (RG-02) | |
| AIB retenu par la clinique | Crédit 447 (sous-compte AIB) | |
| AIB subi | Débit 449 | |
| Journaux | VE, AC, CA, BQ, OD, AN par défaut, documentés, paramétrables | Les codes techniques existants sont gardés et mis en correspondance. |
| Écriture validée | Intangible ; correction par contrepassation | Articles 19 et 20 de l'AUDCIF. |
| Export | Gabarit Sage Saari paramétrable (journal, date, pièce, compte, tiers, libellé, débit, crédit) | Pas de format FEC imposé au Bénin. |

Questions encore ouvertes pour le comptable : confirmation de chaque compte ; numéros des sous-comptes par banque et par opérateur ; choix 603 ou 658 pour les pertes de stock ; gabarit exact de son Sage Saari.

Point 6 ajouté pour le comptable : une créance en litige (416) revient au compte de la compagnie (411120) dès que le recours est accepté par l'assureur ou réintégré dans un bordereau suivant avec pièce justificative ; elle est soldée directement si elle est encaissée.

## Certificats, droits du comptable, visa des chefs de service (Direction, 07/12/2026)

| Sujet | Décision | Précisions |
|---|---|---|
| Numéro des certificats | Le segment « /DA/ » devient « /DIR/ » pour les numéros futurs (ex. CERT-2026/DIR/0001) | Les certificats déjà émis gardent leur numéro (une pièce émise ne se réécrit pas). Aucune mention « DA » à l'écran ni à l'impression. |
| Rôle comptable : accès complet | Comptabilité SYSCOHADA (journaux, écritures, grand livre, balances, AIB, états financiers), rapprochement des paiements (caisse M8), lettrage et rejets (assurances M9), validation des factures fournisseurs (achats), validation de la paie, approbation des remboursements de caisse | Il ne modifie jamais une écriture validée (contrepassation seulement). |
| Rôle comptable : pertes sur créances | Il solde directement une perte courante (651100) sous un seuil paramétré ; au-delà, ou pour un passage en 831 (HAO), validation de la Direction obligatoire | Seuil : paramètre en base, daté, sans valeur par défaut chiffrée tant que la Direction ne l'a pas fixé (« à valider »). Pas d'auto-validation d'une perte au-dessus du seuil. |
| Rôle comptable : lecture seule | Dossiers financiers des patients, registre et bordereaux MECeF, valorisation des stocks (PAMP) | Séparation des tâches. Les tableaux de bord de la Direction (dash-da, dash-croise), le coût par agent et la rentabilité des groupes ne font pas partie de son périmètre. |
| Visa des chefs de service | Visa hiérarchique intermédiaire, activable par paramètre, avant la validation finale Direction ou RH | Expressions de besoins (achats) ; propositions de planning, heures supplémentaires et congés (RH) ; PV de réception des réactifs : visa technique du biologiste ou chef de laboratoire. Le visa est un geste réservé (`viser_service`), lié au service de l'agent ; refus nommé si l'agent n'est pas chef du service concerné. |

## Cartes de chiffres (Direction, 07/12/2026)

Quatre cartes KPI au plus par écran, sans exception : la règle du 01/12 l'emporte sur les spécifications du 06/12 qui en demandaient davantage. Les indicateurs en surplus passent dans le tableau ou dans une rangée secondaire non cartée.

## Arbitrages de clôture avant les installateurs (Direction, 07/12/2026)

| Sujet | Décision | Précisions |
|---|---|---|
| Facture de rang 2 (double assurance) | Jamais normalisée à nouveau | Elle reprend le numéro, le code MECeF et le NIM de la facture n° 1, qui a normalisé 100 % du brut. La question ouverte est close. |
| Compte de la caution | Encaissement : 4191 (clients, avances et acomptes reçus) au crédit, trésorerie du mode au débit. À la sortie : 4191 au débit, en déduction du 411110 | Paramètre « à valider par le comptable ». |
| Pertes de stock | 6031 / 6032 (variation des stocks) contre 31 / 32, ou 658 selon le choix du comptable ; jamais 651100 | Paramètre « à valider par le comptable ». |
| Seuil de perte sur créance | Pas de montant tant que la Direction ne l'a pas saisi : toute perte passe par la Direction | Saisie dans Configuration, Règles métier versionnées. |
| Chefs de service et de pôle | Nommés par la Direction au démarrage dans Organisation & organigramme, puis le visa est activé | Aucun chef désigné dans la livraison. |
| Cotisation des événements | Un seul paramètre (fusion avec la « participation standard par agent ») ; défaut vide, « à valider » ; le 1 000 F de la maquette ne sert plus de défaut | L'historique des versions est conservé. |
| Avant les installateurs | À raccorder : prix de cession au PAMP dès la validation de la réception (RG-02) ; blocage au laboratoire des réactifs non visés par le biologiste ; normalisation dès l'émission de la facture à crédit patient ; dernières mentions « Directrice Administrative » ; filtre « Période » des relances d'assurance | |
| Validations métier au démarrage | Direction : cotisation, seuil de perte, délais de relance (avec le comptable). Comptable : groupes de taxe, sous-comptes 552x, référentiel SYSCOHADA. Directeur médical : codes CIM-10, bornes des constantes. Radiologue : BI-RADS. Sage-femme : délai de perte de vue en CPN (30 jours). | |

## Prix de cession des articles (Direction, 07/12/2026)

Le PAMP immédiat sans marge (RG-02) vise strictement les médicaments. Consommables, carnets, accessoires et dispositifs médicaux gardent le circuit de proposition de prix datée à valider, qui peut différer du prix d'achat. Client libre : aucune option de paiement différé ni de reliquat (l'absence de la case « différé » est le comportement voulu).
