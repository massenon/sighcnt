# PRD : session de caisse, fond de caisse, clôture, remboursements et crédit patient (lot SESS-CAISSE)

Version 1, 23/11/2026. Statut du document : brouillon pour relecture de la Direction. Rien n'est codé.

## 1. Objet et lecteurs

Objet : définir ce que le logiciel doit faire pour qu'un caissier ouvre, tienne et clôture une vacation de caisse avec un fond déclaré, un solde théorique, un écart, des remboursements validés et, si la Direction le confirme, un crédit patient.

Lecteurs et ce qu'ils décident :
- la Direction : périmètre, politique des écarts, règle du crédit patient ;
- la Directrice Administrative et le comptable : validation de clôture, comptes d'écart et de coffre ;
- l'ingénierie : ordre des travaux (maquette, vecteurs, domaine, poste, synchronisation).

Statuts utilisés : DOCUMENTÉ (une source écrite le porte), PROPOSÉ (attend une validation nommée), ARBITRÉ (la Direction a tranché, avec date).

## 2. Sources

| Réf. | Document | Nature | Autorité | Lu |
|---|---|---|---|---|
| S1 | Texte fourni par la Direction le 23/11/2026 : typologie des reliquats et remboursements, ouverture de caisse, modèle `SessionCaisse`, règles de sécurité | Description générale de pratiques de logiciels hospitaliers, non contractuelle | Inspire, ne décide pas | Oui, en entier |
| S2 | Section BK de `docs/decisions/DECISIONS-A-VALIDER.md`, 23 points, réponses de la Direction du 23/11/2026 | Décisions | Fait foi (une remarque l'emporte sur la case) | Oui |
| S3 | Section BI et BJ (paiement par versements, rapprochement mobile money) | Décisions du 20 et 23/11/2026 | Fait foi, sauf amendement en S2 | Oui |
| S4 | `docs/prd/EVALUATION-catalogue-externe-vs-existant-23-11-2026.md` | Mesure de présence d'écrans | Information | Oui |
| S5 | `CLAUDE.md` (RG-01 à RG-14, règles de méthode) | Cadre du dépôt | Fait foi | Oui |
| S6 | Cahier des charges technique, rapport de cadrage | Contractuels | Faisant foi | NON relus pour ce PRD : le CDCT n'a pas été confronté à la caisse ici (les PDF de `docs/` sont des scans) |

Hiérarchie : une décision datée (S2, S3) l'emporte sur le texte S1. S1 emploie le vocabulaire d'un autre produit : il est confronté avant d'être appliqué.

## 3. Contexte et existant (mesuré)

- Aucune session de caisse n'existe : ni ouverture, ni fond déclaré, ni billetage, ni écart de clôture, ni brouillard de caisse (recherche dans la maquette, le domaine et le poste).
- Existent : versements par modalité et opérateur (collection `versementsCaisse`, lots PAIE-V et PAIE-V2), état de caisse journalier ventilé par modalité, rapprochement mobile money, écran « Remboursements & annulations », factures d'avoir, journal d'audit, gestes réservés de la fiche RBAC (`poste_caisse`, `poste_pharmacie`).
- Le module M8 est ouvert aux rôles caissier, comptable, DAF, gestionnaire de stock, directeur médical, administrateur, Direction.
- Le mot « reliquat » désigne déjà le RESTE DÛ d'une facture (écran « Reliquats »). Il garde ce sens (ARBITRÉ, EX-01).
- Le rôle `pharmacien` était ARCHIVÉ (section AC) ; la Direction l'a ROUVERT le 23/11/2026 (section BL point 3). Pharmacie et caisse restent séparables par la fiche RBAC.
- Non mesuré : le contenu fonctionnel exact de l'écran « Remboursements & annulations » (à lire avant de le raccorder), et la présence d'une catégorie (médicament, consommable, acte) sur chaque ligne de facture.

## 4. Périmètre

1. Session de caisse par guichet et par agent, statuts, billetage, fond reporté, solde théorique, écart, clôture et validation.
2. Blocage de l'encaissement sans session ouverte.
3. Brouillard de caisse (état de clôture) par modalité, et par catégorie si la mesure le permet.
4. Remboursements : validation préalable, lien obligatoire avec le reçu d'origine, file « Remboursements à effectuer ».
5. Crédit patient (rattaché au dossier, sans péremption).
6. Alimentation de caisse depuis le coffre, alerte de liquidité.
7. Écriture d'écart éditée et validée par le comptable.
8. Synchronisation de la session vers la mère, numérotation, rejeu.
9. Paramètres en base (coupures, seuils), gestes réservés, journalisation.

## 5. Hors périmètre

| Sujet | Mention | Motif |
|---|---|---|
| Appel à un opérateur de mobile money ou lecture automatique de relevé | Hors périmètre | Décidé en BI : référence saisie à la main, jamais d'appel à un opérateur |
| Envoi d'une donnée de caisse vers un téléphone | Hors périmètre | RG-13 |
| Matériel (tiroir-caisse, imprimante) autre que ce qui est déjà réglé au lot MECEF-M | Plus tard | Non vérifié sous Windows |
| Certification du boîtier MECeF des remboursements | Plus tard | Le fournisseur n'a pas répondu (BI point 6) |
| Autres modules du catalogue externe (S4, tableau 3) | Hors périmètre | Voir S4 |
| Import du relevé d'opérateur | Plus tard | Déjà noté non fait en BJ |

## 6. Invariants (déclarés une fois, numérotés, le reste y renvoie)

- **INV-01** Toute écriture comptable est équilibrée avant validation (RG-10).
- **INV-02** Toute action est journalisée : utilisateur, date, heure, entité, ancienne et nouvelle valeur, motif ; aucune action anonyme (RG-12).
- **INV-03** Rien ne se supprime : on archive, annulable (RG-14).
- **INV-04** Une pièce émise ou une session close ne se réécrit jamais : une correction est une version datée, signée, motivée.
- **INV-05** « Non calculable » n'est pas zéro. Un montant inconnu rend le total inconnu.
- **INV-06** Une commande interdite est ABSENTE, jamais grisée ; le moteur refuse aussi.
- **INV-07** Tout ce qui est paramétrable est en base avec un défaut semé, daté, jamais une constante du code ; vide quand aucune source n'existe.
- **INV-08** Aucun nom de rôle en dur dans un moteur ou un écran : droits par gestes réservés de la fiche RBAC.
- **INV-09** Rien de ce lot ne part vers un téléphone (RG-13).
- **INV-10** L'agent d'une action est toujours celui de la session, jamais saisi.
- **INV-11** Un refus se nomme (code, motif, geste de correction).

## 7. Exigences

Format : identifiant, énoncé, source, statut.

### 7.1 Vocabulaire

**EX-01** « Fond de caisse reporté » désigne les espèces laissées dans le tiroir à la clôture précédente ; « crédit patient » désigne une somme due au patient ; « reliquat » garde son sens de reste dû.
Source : S2, BK 1. Statut : ARBITRÉ (Direction, 23/11/2026).

### 7.2 Session

**EX-02** Une session est une fiche par vacation portant : identifiant, agent de la session, guichet (caisse ou pharmacie), dates et heures d'ouverture et de fermeture, montant d'ouverture déclaré, montant théorique de fermeture CALCULÉ, montant réel compté, écart CALCULÉ, statut OUVERTE, EN_ATTENTE_VALIDATION ou CLOTUREE.
Source : S1 (modèle de données), S2 BK 2. Statut : ARBITRÉ.

**EX-03** Par défaut, un agent n'a qu'UNE session active et un guichet qu'UNE session OUVERTE ; refus nommé sinon. Un réglage de clinique en base permet plusieurs sessions par guichet (défaut : une seule).
Source : S2 BK 3. Statut : ARBITRÉ.

**EX-04** Une session close ne se réécrit jamais (INV-04).
Source : S2 BK 2. Statut : ARBITRÉ.

### 7.3 Ouverture

**EX-05** À l'ouverture, le caissier déclare le fond par billetage (nombre de billets et de pièces par coupure) ; le total se calcule.
Source : S1, S2 BK 5. Statut : ARBITRÉ.

**EX-06** Les coupures sont un paramètre de clinique daté. Défaut semé validé : billets de 10 000, 5 000, 2 000, 1 000 et 500 francs ; pièces de 500, 250, 100, 50, 25, 10 et 5 francs.
Source : S2 BK 5. Statut : ARBITRÉ (la Direction a validé la liste proposée ; aucune source du dépôt ne la donnait).

**EX-07** À l'ouverture le système compare le fond déclaré au fond reporté de la clôture précédente du même guichet et dit l'écart. L'écart est nommé et motivé par le caissier, il ne bloque jamais l'ouverture. Au-delà d'un seuil de clinique (vide par défaut, « non évalué » dit) la DAF est alertée. Sans clôture précédente : « fond d'origine inconnu » (INV-05).
Source : S1, S2 BK 6. Statut : ARBITRÉ.

**EX-08** Sans session OUVERTE sur le guichet, l'encaissement est ABSENT et le moteur le refuse (`SESSION_CAISSE_ABSENTE`). Périmètre : la caisse, la vente de la pharmacie ET la facturation (créer une pièce). AMENDEMENT du 23/11/2026 (section BL point 1) : BK 4 laissait la facturation permise ; la Direction a tranché pour le verrouillage de la facturation aussi, comme `sighcbg`.
Source : S1, S2 BK 4 amendé par S2 BL 1. Statut : ARBITRÉ (le plus récent l'emporte).

**EX-09** À l'ouverture, les remboursements validés mais non encore payés sont proposés au caissier dans la file « Remboursements à effectuer ».
Source : S1, S2 BK 15. Statut : ARBITRÉ.

### 7.4 Pendant la session

**EX-10** Chaque versement, encaissement et remboursement porte l'identifiant de la session. Les pièces d'avant le lot sont « non rattachées à une session », jamais comptées à zéro, jamais réattribuées.
Source : S2 BK 9. Statut : ARBITRÉ.

**EX-11** Solde théorique de fermeture = fond d'ouverture, plus les encaissements en ESPÈCES, moins les remboursements et décaissements en espèces, plus les alimentations du coffre, moins les versements au comptable. Mobile money et TPE ne sont pas dans le tiroir : ils figurent au brouillard par modalité. Un montant inconnu rend le solde « Non calculable ».
Source : S1 (tableau d'impact), S2 BK 8. Statut : ARBITRÉ.

**EX-12** Alerte de liquidité : si le fond est faible face aux remboursements en attente, le système alerte (seuil de clinique, vide par défaut).
Source : S1, S2 BK 17. Statut : ARBITRÉ.

**EX-13** Alimentation de caisse depuis le coffre : mouvement interne de trésorerie, tracé, signé, équilibré (compte de caisse 571000 d'un côté, compte du coffre de l'autre), geste réservé `approvisionner_caisse`, défaut DAF et comptable.
Source : S1, S2 BK 17, BK 19. Statut : ARBITRÉ pour le principe ; le compte du coffre est une QUESTION OUVERTE (Q2).

### 7.5 Clôture

**EX-14** À la clôture, le caissier saisit le comptage physique ; l'écart est calculé ; un écart non nul se motive ; l'état de clôture est édité (encaissements par modalité, décaissements, écart).
Source : S1, S2 BK 10. Statut : ARBITRÉ.

**EX-15** Le caissier peut clôturer SEUL : la session passe EN_ATTENTE_VALIDATION, puis CLOTUREE par une validation (geste réservé `valider_cloture_caisse`, défaut DAF et comptable) qui peut venir APRÈS. L'agent qui a tenu la session ne valide pas sa propre clôture.
Source : S2 BK 10 (remarque de la Direction), réponses Q1 et Q4 du 23/11/2026. Statut : ARBITRÉ. Une session EN_ATTENTE_VALIDATION n'empêche PAS d'ouvrir la suivante sur le guichet (Q4). Personne, comptable compris, ne valide sa propre session (Q1).

**EX-16** Le caissier dit le montant laissé dans le tiroir ; le reste est versé au comptable ou au régisseur (versement tracé, signé). Le fond reporté devient le fond attendu de la session suivante.
Source : S1, S2 BK 7. Statut : ARBITRÉ.

**EX-17** Brouillard de caisse : recettes par modalité (lues sur les versements) ET par catégorie (médicaments, consommables, actes) ; « catégorie non renseignée » dite, jamais répartie au hasard ; impression rouleau 80 mm et A4 avec en-tête officiel, total CALCULÉ.
Source : S1, S2 BK 11. Statut : ARBITRÉ pour le principe, la catégorie est sous réserve de mesure (Q6).

**EX-18** Un écart non nul produit une écriture équilibrée (INV-01), que l'écart soit un excédent ou un manquant. Le COMPTABLE édite et valide cette écriture ; les comptes d'écart sont réglés par lui en base.
Source : S2 BK 12 (remarque de la Direction). Statut : ARBITRÉ pour le principe, comptes à fixer (Q2).

### 7.6 Remboursements

**EX-19** Un caissier ne décaisse qu'un remboursement dont le bon de retour ou l'avoir a été PRÉALABLEMENT validé, par un geste réservé `valider_remboursement`.
Source : S1, S2 BK 13, réponse Q3 du 23/11/2026. Statut : ARBITRÉ. Défaut : gestionnaire de stock, Directrice Administrative et comptable ; le rôle « pharmacien » est ROUVERT par la Direction le 23/11/2026 (BL 3) et s'ajoute aux valideurs. Réglable par la fiche RBAC.

**EX-20** Tout remboursement référence la pièce et le versement d'origine ; le cumul des remboursements d'un versement ne dépasse jamais ce versement (`REMBOURSEMENT_SUPERIEUR_AU_VERSE`, `REMBOURSEMENT_ORIGINE_ABSENTE`) : pas de double remboursement.
Source : S1 (`id_transaction_origine`), S2 BK 14. Statut : ARBITRÉ.

**EX-21** Payer un remboursement sort des espèces de la session, ou de la modalité d'origine pour mobile money et TPE.
Source : S2 BK 15. Statut : ARBITRÉ.

### 7.7 Crédit patient

**EX-22** Un crédit patient est une fiche rattachée au DOSSIER du patient, jamais au caissier ni à la session (pour ne pas fausser l'écart). Il est utilisable à une prochaine facture sans mouvement d'espèces, remboursable par le circuit EX-19 à EX-21, SANS péremption (il reste au dossier tant qu'il n'est ni utilisé ni remboursé, INV-03).
Source : S1 (reliquat patient), S2 BK 16. Statut : ARBITRÉ.

**EX-23** AMENDEMENT : BI point 8 disait qu'un trop-perçu se rend et ne s'enregistre pas. Avec EX-22, un trop-perçu peut rester au crédit du patient ; le rendre reste possible. Contradiction signalée, non résolue seule : voir Q5.
Source : S3 BI 8 (20/11/2026), S2 BK 16 (23/11/2026), réponse Q5 du 23/11/2026. Statut : ARBITRÉ. Le caissier CHOISIT, de façon tracée : rendre le trop-perçu en espèces (comme BI 8) ou le laisser au crédit patient ; le patient récupère un crédit par le circuit de remboursement validé (EX-19 à EX-21). Reste ouvert : le crédit solde-t-il une facture pour la sortie d'hospitalisation (RG-06) ? (Q5b)

**EX-28** Un crédit patient peut servir à solder une facture, y compris celle d'un séjour avant la sortie d'hospitalisation (RG-06), par un geste d'UTILISATION explicite, tracé (INV-02), qui débite le crédit sans mouvement d'espèces. Le solde de la facture se calcule toujours de façon autonome ; un crédit ne solde jamais une pièce sans ce geste. L'acompte non affecté de BI 7 reste un autre concept, lié à sa pièce.
Source : réponses Q5b et Q8 du 23/11/2026. Statut : ARBITRÉ. Les refus nommés (crédit insuffisant, crédit d'un autre patient) sont PROPOSÉS, à valider.

**EX-29** La ligne de facture porte une catégorie parmi `medicament`, `analyse`, `imagerie`, `acte`, `consommable`. Les lignes d'avant le lot sont « catégorie non renseignée ».
Source : réponse Q6b du 23/11/2026. Statut : ARBITRÉ. La liste des constructeurs de lignes à modifier reste à relever.

**EX-30** L'écran « Remboursements & annulations » est étendu : session, versement d'origine, statut (à valider, validé, payé), valideur, date de paiement. L'historique existant est conservé tel quel (RG-14).
Source : réponse Q7 du 23/11/2026. Statut : ARBITRÉ.

### 7.8 Synchronisation, droits, paramètres, journal

**EX-24** Une session vit sur UN poste. Elle voyage vers la mère (famille A, identité par le contenu : guichet, agent, date d'ouverture), jamais vers un téléphone (INV-09). Son numéro `SC-AAAA-nnnn` suit la fabrique unique `C.referenceAnnuelle` ; rang provisoire par poste puis rang de la mère. La mère refuse au rejeu un encaissement daté d'une session déjà clôturée sur ce guichet.
Source : S2 BK 18. Statut : ARBITRÉ.

**EX-25** Gestes réservés : `ouvrir_session_caisse` et `cloturer_session_caisse` (caissier), `valider_cloture_caisse` (DAF, comptable), `valider_remboursement` (voir Q3), `approvisionner_caisse` (DAF, comptable), `regler_coupures_caisse` et seuils (administrateur, DAF). Réglables par la fiche RBAC (INV-08).
Source : S2 BK 19. Statut : ARBITRÉ.

**EX-26** Paramètres en base, datés, motivés, vides par défaut quand aucune source n'existe : coupures, seuil d'écart d'ouverture, seuil d'écart de clôture, seuil de liquidité, nombre de sessions par guichet.
Source : S2 BK 20, BK 3. Statut : ARBITRÉ.

**EX-27** Journalisation (INV-02) de l'ouverture, du comptage, de la clôture, de la validation, de la correction, du remboursement et de l'alimentation.
Source : S1, S2 BK 21. Statut : ARBITRÉ.

## 8. Rôles et habilitations

| Geste | Défaut proposé | Source |
|---|---|---|
| Ouvrir, clôturer une session | Caissier | BK 19 |
| Valider une clôture | DAF, comptable (jamais l'agent de la session) | BK 10, 19 |
| Valider un remboursement | Gestionnaire de stock, DAF, comptable, pharmacien (rôle rouvert, BL 3) | BK 13, BL 3 |
| Alimenter la caisse | DAF, comptable | BK 17, 19 |
| Éditer et valider l'écriture d'écart | Comptable | BK 12 |
| Régler coupures et seuils | Administrateur, DAF | BK 19 |

Un rôle sans fiche RBAC obtient tous les droits : toute fiche des rôles ci-dessus doit être semée avec ces défauts (règle du dépôt).

## 9. Critères de recette (parcours exécutables par quelqu'un qui n'a pas écrit le produit)

- **P1 Vacation complète.** Un caissier ouvre une session avec billetage, encaisse une facture en espèces et une en mobile money, clôture avec un comptage. Attendu : le solde théorique n'inclut que les espèces, l'écart est calculé, la session est EN_ATTENTE_VALIDATION ; la DAF la valide ; le brouillard ventile par modalité.
- **P2 Blocage.** Sans session ouverte, l'encaissement est absent à l'écran et refusé par le moteur avec le code `SESSION_CAISSE_ABSENTE`, la facturation reste permise.
- **P3 Report de fond.** Clôture avec 25 000 francs laissés ; la session suivante s'ouvre avec 24 000 francs déclarés. Attendu : écart de 1 000 nommé, motif demandé, ouverture non bloquée.
- **P4 Remboursement.** Un remboursement sans validation préalable est refusé ; avec validation et pièce d'origine, il sort des espèces de la session ; un second remboursement du même versement au-delà du versé est refusé (`REMBOURSEMENT_SUPERIEUR_AU_VERSE`).
- **P5 Crédit patient.** Un trop-perçu est laissé au crédit du patient ; il n'apparaît pas dans l'écart de la session ; il est utilisé sur une nouvelle facture sans mouvement d'espèces ; non utilisé en fin de journée il reste au dossier.
- **P6 Écart en comptabilité.** Un manquant produit une écriture équilibrée éditée et validée par le comptable.
- **P7 Poste fileul hors ligne.** Un fileul coupé de la mère clôture sa session ; au rejeu la mère refuse un encaissement daté d'une session déjà clôturée sur ce guichet et nomme le refus.
- **P8 Pièces d'avant le lot.** Elles s'affichent « non rattachées à une session », jamais à zéro.
- **P9 Jamais vers un téléphone.** Aucune fiche de session, de remboursement ni de crédit n'est présente dans ce qu'un téléphone reçoit.

Chaque parcours s'accompagne, avant livraison, de vecteurs tirés de l'écran réel de la maquette, d'un test qui échoue sur l'arbre d'avant puis passe, et d'une mutation rouge avec fichier restauré à l'identique. Rien n'est vérifié sous Windows ni sur le matériel de caisse à ce jour.

## 10. Questions ouvertes (chacune avec son destinataire)

| Id | Question | Qui tranche |
|---|---|---|
| Q1 | RÉSOLUE le 23/11/2026 (Direction) : personne, comptable compris, ne valide sa propre session | Direction |
| Q2 | Comptes comptables de l'écart (excédent, manquant) et du coffre ; le comptable les règle, mais le plan de comptes doit être signé par lui | Comptable (professionnel nommé) |
| Q3 | RÉSOLUE le 23/11/2026 (Direction) : valideurs d'un retour de médicament = gestionnaire de stock, DAF, comptable | Direction |
| Q4 | RÉSOLUE le 23/11/2026 (Direction) : une session en attente de validation n'empêche pas d'en ouvrir une autre | Direction |
| Q5 | RÉSOLUE le 23/11/2026 (Direction) : le caissier choisit rendre ou créditer, tracé ; le patient récupère un crédit par le circuit de remboursement validé. **Q5b RÉSOLUE** : un crédit patient PEUT servir à solder une facture, y compris pour la sortie d'hospitalisation (RG-06), par un geste d'utilisation tracé (voir EX-28) | Direction |
| Q6 | RÉSOLUE le 23/11/2026 (Direction) : on AJOUTE la valeur `consommable` aux catégories de ligne de facture (`medicament`, `analyse`, `imagerie`, `acte`, `consommable`). Changement de forme de donnée : `VERSION` de la maquette à incrémenter, constructeurs de lignes à revoir (vente de pharmacie et caisse manuelle non relus), lignes d'avant le lot « catégorie non renseignée » (jamais déduites à tort) | Direction (fait) ; ingénierie pour la revue **Relevé de l'étape 1 (23/11/2026)** : (a) `construireLignes` de `parcours.js` (appels `ajouter`) pose `medicament`, `analyse`, `acte` ; (b) la facture d'imagerie construit ses lignes à part avec `imagerie` ; (c) la facture manuelle (`m8-facturation.js`, calcul de la répartition) lit `l.categorie || 'autre'` : il existe donc déjà une cinquième valeur d'attente, `autre`, pour une ligne sans catégorie ; (d) `m9-assurances.js` lit aussi `categorie` pour la prise en charge (RG-09). Conséquence : ajouter `consommable` touche aussi le moteur de répartition assureur (`PR.repartir`) et les plafonds par catégorie des garanties ; à vérifier avant l'étape 2. |
| Q7 | RÉSOLUE le 23/11/2026 (Direction) : on ÉTEND l'écran existant « Remboursements & annulations » (session, versement d'origine, statut à valider, validé, payé), collection gardée (RG-14) | Direction **Relevé de l'étape 1** : `remboursement.dart` (157 lignes) est le port de la modale `m8-remboursements`. Natures : « Remboursement » (rend un trop-perçu, la facture n'est pas touchée), « Facture avoir » (appelle le moteur unique `emettreAvoir`), « Annulation » (facture remise impayée, MECeF « rejeté », jamais supprimée). Référence `RB-NNNNN` lue sur les opérations existantes. Il n'a aucune notion de session, de validation préalable, de versement d'origine ni de statut. Étendre ce port suppose de garder ces trois natures telles quelles. |
| Q8 | RÉSOLUE le 23/11/2026 (Direction) : DEUX concepts. L'acompte non affecté vit dans une pièce non soldée ; le crédit patient naît d'un trop-perçu et survit à la pièce | Direction |
| Q9 | Valeur des seuils d'écart d'ouverture, de clôture et de liquidité | Direction (vides tant qu'aucune valeur n'est donnée) |
| Q10 | Confrontation au cahier des charges (RG, EF, UC de la caisse) non faite pour ce PRD | Ingénierie, avant validation du PRD |

## 11. Anomalies et contradictions conservées

1. S1 appelle « reliquat » trois choses différentes ; le produit nomme déjà « reliquat » un reste dû. Conservé : vocabulaire séparé en EX-01.
2. BI point 8 (20/11/2026) et BK 16 (23/11/2026) se contredisent sur le trop-perçu. L'arbitrage le plus récent s'applique pour le crédit patient, BI 8 reste écrit tel quel et amendé par EX-23 (Q5).
3. S1 donne le « pharmacien » comme valideur ; le rôle est archivé dans le produit (Q3).
4. BK 3 (une session par guichet par défaut, plusieurs possibles par réglage) et BK 10 (clôture sans validation immédiate) laissent un cas non tranché (Q4).

## 12. Journal des arbitrages

| Date | Décision | Auteur | Référence |
|---|---|---|---|
| 23/11/2026 | Vocabulaire fond de caisse reporté, crédit patient, reliquat inchangé | Direction | BK 1 |
| 23/11/2026 | Une session par agent et par guichet par défaut, plusieurs par réglage | Direction | BK 3 |
| 23/11/2026 | Blocage de l'encaissement sur caisse et pharmacie | Direction | BK 4 |
| 23/11/2026 | Coupures du franc validées | Direction | BK 5 |
| 23/11/2026 | Caissier clôture seul, validation après | Direction | BK 10 |
| 23/11/2026 | Comptable édite et valide l'écriture d'écart | Direction | BK 12 |
| 23/11/2026 | Crédit patient créé, sans péremption, amendement de BI 8 | Direction | BK 16 |
| 23/11/2026 | Autres points BK 2, 6 à 9, 11, 13 à 15, 17 à 22 : d'accord | Direction | BK |
| 23/11/2026 | Évaluer l'existant avant d'intégrer les autres modules du catalogue, puis PRD | Direction | BK 23 |
| 23/11/2026 | Valideurs d'un retour de médicament : gestionnaire de stock, DAF, comptable | Direction | PRD Q3 |
| 23/11/2026 | Une session en attente de validation n'empêche pas d'en ouvrir une autre | Direction | PRD Q4 |
| 23/11/2026 | Trop-perçu : le caissier choisit rendre ou créditer, tracé ; le crédit se récupère par le remboursement validé | Direction | PRD Q5 |
| 23/11/2026 | Personne ne valide sa propre session, comptable compris | Direction | PRD Q1 |
| 23/11/2026 | Le crédit patient peut solder une facture (y compris la sortie d'hospitalisation), par un geste d'utilisation | Direction | PRD Q5b |
| 23/11/2026 | Catégorie `consommable` ajoutée aux lignes de facture | Direction | PRD Q6b |
| 23/11/2026 | Écran Remboursements & annulations étendu, non remplacé | Direction | PRD Q7 |
| 23/11/2026 | Acompte non affecté et crédit patient : deux concepts | Direction | PRD Q8 |

## 13. Étapes suivantes (proposées, non engagées)

1. Relecture de ce PRD par la Direction : reste Q9 (seuils). Q10 (cahier des charges) est à faire par l'ingénierie.
2. Relever les constructeurs de lignes de facture à modifier pour la catégorie `consommable` (vente de pharmacie, caisse manuelle).
3. Plan de lots (maquette d'abord, `VERSION` à incrémenter), puis vecteurs, domaine Dart, poste, synchronisation. Aucune estimation de charge n'est donnée : elle n'a pas de base mesurée.
