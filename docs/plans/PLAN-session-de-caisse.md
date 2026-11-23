# PLAN : session de caisse, fond, clôture, remboursements étendus, crédit patient (lot SESS-CAISSE)

Source : `docs/prd/PRD-M8-session-de-caisse-fond-cloture-remboursements.md` (EX-01 à EX-30), section BK de `docs/decisions/DECISIONS-A-VALIDER.md`, évaluation `docs/prd/EVALUATION-catalogue-externe-vs-existant-23-11-2026.md`.
Estimation : aucune. Aucune base mesurée ne permet d'en donner une honnête ; chaque étape est bornée par sa vérification, non par une durée.
Branche : à décider (la branche courante est `claude/sighcnt-monorepo-offline-first-i0v3v9`).
Version courante du schéma de la maquette : 101. Section BL (reprise de sighcbg) : le rôle pharmacien est rouvert, la facturation est verrouillée sans session, la prescription sans prix d'achat est refusée (retour sur AL 2) : ces trois points sont à mesurer à l'étape 1 avant l'étape 2. Ce plan en fait UNE montée, à 102 (voir « Schéma et données »).

## Résultat attendu

Un caissier ouvre une session avec un fond déclaré par billetage, encaisse (espèces, mobile money, TPE), rembourse avec une validation préalable et un lien au reçu d'origine, clôture avec un comptage et un écart calculé ; la DAF ou le comptable valide ensuite. Un trop-perçu se rend ou devient un crédit patient utilisable pour solder une facture. Chaque parcours P1 à P9 du PRD est exécutable de bout en bout et prouvé par un scénario.

## Ce qui existe et se réutilise (inventaire fait avant d'écrire)

- Versements par modalité : `packages/domaine/lib/src/caisse/versements.dart`, `encaissement.dart`, collection `versementsCaisse`, `build/vecteurs-versements.js`.
- Remboursements : `packages/domaine/lib/src/caisse/remboursement.dart` et `avoir.dart` existent déjà au domaine ; écran de la maquette `m8-remboursements` dans `modules/m8-facturation.js` ; écran du poste `apps/poste/lib/modules/m8/remboursements.dart`. À lire AVANT d'étendre (PRD Q7).
- État de caisse du jour : écran `m8-caisse`, poste `apps/poste/lib/modules/m8/caisse.dart`.
- Fabrique unique des numéros annuels : `C.referenceAnnuelle` (maquette), `referenceAnnuelle` (domaine). Aucune nouvelle fabrique.
- Lignes de facture : `construireLignes` dans `parcours.js`, champ `categorie` déjà présent (quatre valeurs).
- Gestes réservés : `packages/rbac/data/rbac.json` (clé `gestes`), garde `build/garde-roles-en-dur.js`.
- Rapprochement mobile money : modèle de collection signée et versionnée à reprendre pour la forme (`pointagesMobileMoney`).

## Étapes

Chaque étape laisse le dépôt vert. La maquette passe d'abord ; le domaine, le poste et la synchronisation ne démarrent qu'après vecteurs.

### Étape 1 : lire, mesurer, confronter (aucun code)
- Fichiers lus : `modules/m8-facturation.js` (écrans `m8-caisse`, `m8-remboursements`, `m8-paiements`), `parcours.js` (`PR.encaisser`, constructeurs de lignes), `packages/domaine/lib/src/caisse/remboursement.dart`, `apps/poste/lib/modules/m8/remboursements.dart`.
- Ce qu'on fait : (a) relever tous les constructeurs de lignes de facture (vente de pharmacie, caisse manuelle) pour la catégorie `consommable` ; (b) dire ce que fait déjà `remboursement.dart` ; (c) confronter le PRD au cahier des charges technique (question Q10, PDF à rendre en images par `node build/_pdf2png.js`).
- Pièges : un PDF scanné sans couche texte se lit visuellement ; ne rien déduire d'un résumé.
- Vérification : une note de relevé ajoutée au PRD (section Q6 et Q10) ; le PRD est mis à jour des écarts trouvés.
- Peut être livrée seule : oui.

### Étape 2 : déclarer toutes les formes de donnée et monter `VERSION` une seule fois
- Fichiers : `prototype_html/assets/js/store.js` (`VERSION` 101 vers 102, une seule fois), module `modules/_kit.js` si besoin, `packages/rbac/data/rbac.json`, `assets/js/nav.js`.
- Ce qu'on fait : déclarer les collections `sessionsCaisse`, `parametresCaisse` (coupures, seuils, nombre de sessions par guichet : versions datées), `creditsPatient`, les champs ajoutés à `remboursements` (session, versement d'origine, statut, valideur, date de paiement) et à `versementsCaisse` (identifiant de session), la valeur `consommable` de `categorie`, et semer les gestes réservés de EX-25 avec leurs défauts. Mesurer le coût au quota AVANT de semer (« une collection ajoutée au socle se mesure »). Semer le référentiel des coupures à l'endroit de l'écran qui le lit (un seul écran le lit : l'amorçage par cet écran).
- Pièges : les champs nuls ne s'écrivent plus (`'champ' in record`) ; une fiche RBAC semée s'écrit avec ses défauts, jamais « tous les droits » par oubli de fiche ; `gen-safelist.js` retire les commentaires (une apostrophe isolée dans un commentaire fait disparaître des classes).
- Vérification : `npm run lint` (garde de rôles en dur, garde de tableaux) ; `npm run build` ; taille du jeu relevée et notée dans le plan.
- Peut être livrée seule : oui (sans écran).

### Étape 3 : moteur de session dans la maquette (ouverture, unicité, blocage, rattachement)
- Fichiers : `parcours.js` (nouvelle API `PR.sessionCaisse` à côté de `PR.encaisser`), `store.js` (garde de collection).
- Ce qu'on fait : ouvrir une session (fond par billetage, comparaison au fond reporté, écart nommé et motivé, jamais bloquant), unicité par agent et par guichet (réglage du nombre de sessions), blocage de l'encaissement ET de la facturation sans session OUVERTE (`SESSION_CAISSE_ABSENTE`, caisse, vente de la pharmacie et création de pièce ; amendement BL 1 du 23/11/2026), rattachement de chaque versement, encaissement et remboursement à l'identifiant de session, pièces d'avant le lot « non rattachées ». L'agent est celui de la session (INV-10). Le moteur refuse aussi : masquer un bouton ne protège rien.
- Pièges : `var` déclaré avant `return` ; une écriture se déclare par `K.commande` ; une sonde se cherche par la référence d'une ligne, jamais par son rang.
- Vérification : un scénario `--seul=SESSION` qui échoue sur l'arbre d'avant puis passe ; refus nommés lus à l'écran ; 0 erreur JS.
- Peut être livrée seule : oui.

### Étape 4 : écrans d'ouverture, de clôture, de validation et état de clôture
- Fichiers : `modules/m8-facturation.js` (ou un module dédié chargé par `nav.js`), `assets/js/nav.js` (manifeste) puis `npm run pages`.
- Ce qu'on fait : écran d'ouverture avec billetage, écran de clôture (comptage, écart calculé, motif, montant laissé au tiroir, versement du reste), validation par `valider_cloture_caisse` (jamais l'agent de la session), état de clôture ventilé par modalité et par catégorie (« catégorie non renseignée » dite), impression rouleau 80 mm et A4 avec en-tête officiel et total CALCULÉ. Une session EN_ATTENTE_VALIDATION n'empêche pas l'ouverture de la suivante (Q4).
- Pièges : régénérer la safelist avant Tailwind ; le gabarit rouleau 80 mm n'est pas le gabarit A4 ; un total d'état est calculé par `somme`, jamais fourni ; le tableau des sessions reçoit les cases et l'export du moteur commun (`garde-tableaux.js`).
- Vérification : `npm run lint`, `npm run build`, `npm run check` (pages, 0 erreur JS, 0 lien cassé) ; scénario P1 et P3 du PRD.
- Peut être livrée seule : oui.

### Étape 5 : remboursements étendus et file « à effectuer »
- Fichiers : `modules/m8-facturation.js` (écran `m8-remboursements`), `parcours.js`.
- Ce qu'on fait : statuts à valider, validé, payé ; geste `valider_remboursement` (défaut gestionnaire de stock, DAF, comptable) ; lien obligatoire au versement d'origine et refus du dépassement du versé (`REMBOURSEMENT_SUPERIEUR_AU_VERSE`, `REMBOURSEMENT_ORIGINE_ABSENTE`) ; paiement hors espèces par la modalité d'origine ; file proposée à l'ouverture ; l'historique existant reste lisible (RG-14).
- Pièges : les remboursements d'avant le lot n'ont ni session ni versement d'origine : ils restent « non rattachés », jamais réécrits ; le geste est lu à chaud, jamais une liste de rôles.
- Vérification : scénario P4 ; mutation rouge (retirer le contrôle du cumul) puis fichier restauré à l'identique (SHA-256).
- Peut être livrée seule : oui.

### Étape 6 : crédit patient, utilisation pour solder, choix du trop-perçu
- Fichiers : `parcours.js`, écran de la facture, écran du dossier patient.
- Ce qu'on fait : le caissier choisit de rendre ou de créditer un trop-perçu (tracé) ; fiche `creditsPatient` rattachée au dossier, sans péremption ; geste d'UTILISATION tracé qui solde une facture, y compris pour la sortie d'hospitalisation (RG-06), sans mouvement d'espèces ; remboursement d'un crédit par le circuit de l'étape 5 ; refus nommés proposés (crédit insuffisant, crédit d'un autre patient). Amender BI point 8 dans le texte de la section.
- Pièges : l'acompte non affecté est un AUTRE concept, lié à sa pièce, à ne pas toucher ; le crédit ne fausse jamais l'écart de la session ; la sortie d'hospitalisation exige encore signatures et constat du gardien (RG-06 à RG-08), seul le solde change.
- Vérification : scénario P5 ; scénario RG-06 existant rejoué derrière (une sonde isolée peut cacher une dépendance d'ordre).
- Peut être livrée seule : oui.

### Étape 7 : alimentation de caisse, alerte de liquidité (derrière une question)
- Fichiers : `parcours.js`, écran de caisse.
- Ce qu'on fait : mouvement interne tracé et signé (`approvisionner_caisse`), alerte de liquidité sous un seuil de clinique. L'écriture comptable (caisse 571000 d'un côté, compte du coffre de l'autre) et l'écriture d'écart (éditée et validée par le comptable) ne sont écrites qu'après réponse à Q2.
- Pièges : une écriture équilibrée (RG-10) avant validation ; aucun compte inventé.
- Vérification : scénario P6 ; sans réponse à Q2, l'étape livre le mouvement et l'alerte SANS écriture, le dit à l'écran, et le plan s'arrête là.
- Peut être livrée seule : oui. Dépend de : Q2 (comptable), Q9 (seuils).

### Étape 8 : vecteurs tirés de l'écran réel
- Fichiers : nouveau `prototype_html/build/vecteurs-sessions-caisse.js` (piloté dans Chrome), fichiers engendrés (on régénère, on n'édite pas).
- Ce qu'on fait : figer les sorties de l'écran réel (billetage, solde théorique, écart, refus nommés, brouillard) en vecteurs. Une règle sans vecteur n'est pas portée.
- Vérification : le générateur tourne deux fois et donne le même contenu ; `build/parite.js` reste vert.
- Peut être livrée seule : oui.

### Étape 9 : domaine Dart
- Fichiers : nouveaux `packages/domaine/lib/src/caisse/session_caisse.dart`, `credit_patient.dart` ; extension de `remboursement.dart`, `versements.dart`, `encaissement.dart` ; tests dans `packages/domaine/test/`.
- Ce qu'on fait : règles portées une seule fois (une règle écrite en deux exemplaires diverge), horloge passée en paramètre, refus nommés identiques à la maquette, gestes lus par `gesDroit`.
- Pièges : aucune constante de paramétrage dans le code ; aucun nom de rôle (la garde voit aussi le domaine).
- Vérification : `cd packages/domaine && dart test` ; chaque vecteur de l'étape 8 rejoué ; un test qui échoue sur l'arbre d'avant puis passe.
- Peut être livrée seule : oui.

### Étape 10 : poste Flutter
- Fichiers : `apps/poste/lib/modules/m8/` (nouveaux écrans de session, extension de `remboursements.dart` et `caisse.dart`), droits par `rbac.json`, paramètres de la famille `clinique`, parité dans `apps/poste/assets/donnees/`.
- Ce qu'on fait : portage des écrans et des gestes, paramètres en base avec défaut semé, commandes absentes sans le geste.
- Pièges : un fileul ne règle pas les paramètres de clinique (comme PAIE-V2) ; jamais vers un téléphone.
- Vérification : `cd apps/poste && flutter analyze && flutter test` (environ 17 minutes, lancé en `setsid nohup` dans un journal, attente par boucle `until grep`).
- Peut être livrée seule : oui.

### Étape 11 : synchronisation, rejeu et banc de l'invariant à deux postes, hub coupé
- Fichiers : `packages/sync_dart`, `packages/sync`, `apps/poste/lib/sync/` (par exemple `fusion_activite.dart`), refus de rejeu.
- Ce qu'on fait : famille A, identité par le contenu (guichet, agent, date d'ouverture), numéro `SC-AAAA-nnnn` par la fabrique unique avec rang provisoire par poste puis rang de la mère, refus au rejeu d'un encaissement daté d'une session déjà clôturée sur ce guichet, jamais vers un téléphone.
- Pièges : deux postes coupés de la mère peuvent attribuer le même rang provisoire ; le doublon est MARQUÉ jusqu'au rang de la mère, jamais corrigé en silence ; une référence émise ne se réécrit pas.
- Vérification : `npm run banc:sync` (environ 140 s), `npm run banc:cible` ; scénario P7 ; mutation rouge sur la règle de rejeu. Jamais deux bancs à la fois.
- Peut être livrée seule : non (dépend des étapes 8 à 10).

### Étape 12 : preuve complète
- Ce qu'on fait : ajouter les scénarios P1 à P9, rejouer derrière les scénarios voisins ; `npm run audit-rbac` (0 promesse, 0 lecture non dite), `npm test`, `cd apps/web && php artisan test` si le relais est touché, `cd packages/rbac && node --test`.
- Pièges : restaurer `rapport-tests.json` et `rapport-controle.json` par `git checkout --`, jamais les commiter ; un scénario qui vide une collection ou change de rôle la RESTAURE ; isoler ports et base de chaque passage.
- Vérification : tous les contrôles verts ; la liste de ce qui n'est PAS vérifié est écrite (Windows, tiroir-caisse réel, deux machines physiques, charge).
- Peut être livrée seule : non.

### Étape 13 : documentation (dernière étape)
- Fichiers : `CLAUDE.md` (version du schéma 102, ligne du lot SESS-CAISSE avec son `grep`), `docs/architecture/HISTORIQUE-CLAUDE-MD.md`, `docs/architecture/ECARTS-MAQUETTE.md` (écarts numérotés à partir de E3151, après E3150), `docs/decisions/DECISIONS-A-VALIDER.md`, tableau des écrans par vague.
- Vérification : `npm run lint` ; le nombre de scénarios et de sondages RBAC écrit est celui MESURÉ.

## Schéma et données

- Une seule montée de `VERSION`, de 101 à 102, à l'étape 2, avec toutes les formes déclarées d'avance : `sessionsCaisse`, `parametresCaisse`, `creditsPatient`, champs de `remboursements` et de `versementsCaisse`, valeur de catégorie `consommable`, fiches RBAC semées.
- Migration : les pièces d'avant le lot restent telles quelles, marquées « non rattachées à une session » et « catégorie non renseignée », jamais déduites.
- Collections semées : coupures dans `parametresCaisse` (par l'écran qui les lit), gestes dans `rbac.json`. Taille du jeu et quota du poste mesurés à l'étape 2.

## Synchronisation

- Famille A : `sessionsCaisse`, `creditsPatient`, `remboursements` étendus. Identité par le contenu. Jamais vers un téléphone (RG-13).
- Invariants vérifiés au hub : un encaissement daté d'une session close est refusé au rejeu ; un remboursement ne dépasse pas le versement d'origine, même avec deux fileuls qui remboursent hors ligne ; le rang d'une session est unique à la mère.
- Banc à deux postes, hub coupé, à l'étape 11.

## Hors périmètre de ce plan

- Import du relevé d'opérateur de mobile money (déjà noté non fait en BJ).
- Certification MECeF des remboursements (BI point 6, fournisseur sans réponse).
- Matériel (tiroir-caisse, imprimante) hors ce qui est réglé au lot MECEF-M ; Windows non vérifié.
- Autres modules du catalogue externe : tableau 3 de l'évaluation.
- Planning des salles du bloc, consentement et complétude du dossier, interface tablette, majorations horaires : à mesurer avant tout PRD (tableau 2 de l'évaluation).

## Risques

| Risque | Signal précoce | Parade |
|---|---|---|
| Le crédit patient solde une facture de séjour et contourne un contrôle de sortie (RG-06 à RG-08) | Un scénario de sortie passe sans signature ou sans constat du gardien | Le crédit ne change que le solde ; les contrôles de signature restent ; scénario RG-06 rejoué à l'étape 6 |
| La catégorie `consommable` casse un total ou un état existant | Un état de recettes change de total après le semis | Pièces d'avant « non renseignée », jamais déduites ; comparaison des totaux avant et après à l'étape 2 |
| Deux fileuls hors ligne attribuent le même rang de session | Doublon visible à la mère | Marquage, jamais correction silencieuse ; banc de l'étape 11 |
| Les comptes d'écart et de coffre ne sont pas arrêtés | Q2 sans réponse à l'étape 7 | Livrer sans écriture, le dire à l'écran, s'arrêter là |
| Les seuils sont posés à vide et ne protègent rien | Aucune alerte jamais levée | Valeurs d'attente marquées, « non évalué » dit, jamais zéro ; Q9 à la Direction |
| Écart entre le PRD et le cahier des charges | Étape 1 trouve une règle contradictoire | Ne rien renverser seul : signaler les deux versions et leurs dates |
| Un banc planté passe pour réussi | Port occupé, `ps aux | grep "[p]hp -S"` non vide | Un banc à la fois, ports et base isolés |

## Définition de « fini »

- `npm run lint`, `npm run build`, `npm run check`, `npm test`, `npm run audit-rbac` verts.
- `cd packages/domaine && dart test`, `cd packages/sync_dart && dart test`, `cd apps/poste && flutter analyze && flutter test`, `npm run banc:sync`, `npm run banc:cible`, `cd packages/rbac && node --test` verts.
- Chaque parcours P1 à P9 a un scénario qui échoue sur l'arbre d'avant puis passe, avec une mutation rouge restaurée à l'identique (SHA-256).
- `CLAUDE.md`, l'historique, les écarts et la section BK à jour ; la liste de ce qui n'est PAS vérifié écrite.
