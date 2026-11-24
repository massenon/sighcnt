# PLAN : petites corrections issues de sighcbg (lot PETITES-CORR)

Source : section BL de `docs/decisions/DECISIONS-A-VALIDER.md`, point 6 (reprise validée par la Direction le 23/11/2026) ; documents de `sighcbg` : `sigles-collisions-son-23-11.md`, `oeil-mot-de-passe.md`, `validations-retraits-23-11.md`, `cadres-certificats-natures-specialites-23-11.md` (lus en entier).
Estimation : aucune (aucune base mesurée). Chaque étape est bornée par sa vérification.
Branche : à décider (les documents sont sur `claude/sess-caisse-docs`).
`VERSION` du schéma de la maquette : AUCUNE montée. Aucune forme de donnée ne change.

## Résultat attendu

Quatre défauts corrigés au poste et au relais, chacun prouvé par un test qui échoue sur l'arbre d'avant puis passe : le test du son ne dit plus « émis » quand rien n'a joué ; tout champ mot de passe a l'œil afficher et masquer, au poste et au relais ; l'activation du mode mère refuse nommément une adresse qui est celle de ce poste ; un sigle n'est plus enregistré sans comparaison avec l'existant.

## Mesure de l'existant (faite avant d'écrire ce plan)

| Correction de sighcbg | Dans sighcnt | Décision |
|---|---|---|
| Test du son sans son | PRÉSENT, même défaut : `apps/poste/lib/modules/cfg/cfb_notifications.dart` lance PowerShell en `ProcessStartMode.detached` (ligne 30) et `tester` rend `joue: true` dès que le processus est lancé (lignes 48 à 51). Le son passe par `SystemSounds`, donc dépend du thème Windows. | Étape 1 |
| Œil sur tout champ mot de passe | PARTIEL : œil seulement à la connexion (`acces:oeil`, `acc_ecrans.dart:330`). Champs `obscureText` sans œil : `kit/formulaire.dart:343` (tout `TypeChamp.motDePasse`), `acc_gabarit.dart:230`, `mere/mrc_commun.dart:209`, `reglages_poste.dart` (lignes 134, 140, 181), `core/demarrage_cle.dart:95`. Relais : aucun composant ; 4 vues portent un mot de passe (`panneau/connexion`, `livewire/panneau/consultation`, `parametres`, `superadmin`). | Étapes 2 et 3 |
| Refus d'activation de la mère avec une adresse locale | ABSENT : `apps/poste/lib/mere/activation.dart` poste `/mere/activer` sans contrôle de l'adresse. La capture de la Direction montre l'erreur brute pour `192.168.8.101:9000`, l'adresse de la machine. | Étape 4 |
| Plein écran non imposé à la connexion | DÉJÀ FAIT : `SIGH_PLEIN_ECRAN` vaut `non` par défaut (`main.dart:81`, décision de la Direction du 02/11/2026) et aucun appel `definirPleinEcran` n'existe dans `apps/poste/lib`. F11 et la barre supérieure basculent toujours. | RETIRÉ du lot, un seul test de non régression (étape 5) |
| Sigle unique, « Résoudre les collisions » | ABSENT : aucun `sigleUnique` ni `SIGLE_DOUBLON`. Le mot « collision » existe pour les types de pièces (`cfg/cfa_pieces.dart`, `m1/pieces.dart`). | Étape 6, derrière une question |

## Étapes

Les étapes 1 à 5 se livrent seules, dans n'importe quel ordre. L'étape 6 est la plus lourde et la seule à dépendre d'une réponse.

### Étape 1 : le test du son attend le code retour
- Fichiers : `apps/poste/lib/modules/cfg/cfb_notifications.dart` (l'injecteur `tester`, l'appel d'émission, le toast des lignes 198 à 200) ; test dans `apps/poste/test/`.
- Ce qu'on fait : lancer PowerShell SANS mode détaché, attendre la fin avec un délai maximal (processus tué au delà), lire le code retour, rendre succès seulement pour le code 0 ; sinon un refus nommé `SON_NON_JOUE` avec une raison courte et un geste (« vérifiez le volume et le périphérique de sortie »). Le fichier WAV est engendré par le poste, pour ne plus dépendre du thème « Aucun son » de `SystemSounds`. L'écran reste réactif (asynchrone). Le lanceur de processus reste injectable, et l'émission des alertes réelles passe par la même fonction.
- Pièges : `var` n'a rien à voir ici, mais un test ne joue JAMAIS de son (lanceur factice) ; un code 0 prouve que Windows a joué le flux, pas que le haut-parleur est branché, et le texte de l'écran ne doit pas promettre davantage.
- Vérification : `cd apps/poste && flutter test test/<fichier du son>` avec un faux lanceur (code 0, code 1, délai dépassé, canal indisponible) ; le test échoue d'abord sur l'arbre d'avant ; mutation rouge (remettre le retour immédiat) puis fichier restauré à l'identique (SHA-256).
- Non vérifié par principe : la lecture réelle sous Windows avec un haut-parleur.
- Peut être livrée seule : oui.

### Étape 2 : l'œil de la saisie, côté poste
- Fichiers : nouveau `apps/poste/lib/kit/oeil_mot_de_passe.dart` (exporté par le kit) ; `kit/formulaire.dart` ; `modules/auth/acc_gabarit.dart` et `acc_ecrans.dart` ; `modules/mere/mrc_commun.dart` ; `modules/reglages_poste.dart` (3 champs) ; `core/demarrage_cle.dart` ; l'écran de la base portable et celui de la clé de restauration (à retrouver par `grep obscureText`).
- Ce qu'on fait : un composant commun (masqué par défaut, bouton œil et œil barré, infobulle et libellé accessibles, clé de test `<clé du champ>:oeil`) ; tout `TypeChamp.motDePasse` le reçoit ; la clé `acces:oeil` de la connexion est conservée.
- Pièges : aucun comportement de saisie, de validation ni de sécurité ne change ; la valeur n'est jamais lue ni mise dans une infobulle ; l'état d'affichage est perdu à la réouverture de l'écran.
- Vérification : `cd apps/poste && flutter analyze` (aucune remarque) ; nouveaux tests du composant et des écrans d'accès ; l'ancien test de la connexion reste vert (clé conservée). Un seul lot de `flutter test` complet, en tâche de fond, à l'étape 5 (environ 17 minutes).
- Peut être livrée seule : oui.

### Étape 3 : l'œil de la saisie, côté relais web
- Fichiers : nouveau `apps/web/resources/views/panneau/_oeil.blade.php`, nouveau `apps/web/public/js/oeil-mdp.js`, `apps/web/public/css/panneau.css` (variables de jetons seulement) ; les quatre vues portant un mot de passe ; test JavaScript dans `apps/web/tests/js/`.
- Ce qu'on fait : bouton `type="button"` avec `aria-label`, `aria-pressed` et `title`, écouteur délégué qui rebascule en masqué au chargement et à la navigation Livewire ; sans JavaScript le bouton est caché et le champ reste masqué.
- Pièges : le fichier de jetons du panneau est ENGENDRÉ (`php artisan relais:jetons-css`), on ne l'édite pas ; aucune couleur en dur ; le nom accessible du champ ne doit pas contenir celui du bouton.
- Vérification : `php artisan relais:jetons-css --verifier` ; le test JavaScript du composant ; `cd apps/web && php artisan test` ; `node tests/navigateur/visuel.cjs` aux quatre formats (le tiroir mobile ne déborde pas).
- Non vérifié par principe : rendu dans un vrai navigateur du poste de la clinique.
- Peut être livrée seule : oui.

### Étape 4 : l'activation du mode mère refuse une adresse qui est celle de ce poste
- Fichiers : `apps/poste/lib/mere/activation.dart` et l'appelant `core/service_installation.dart` ; la règle pure au domaine (nouveau fichier de `packages/domaine/lib/src/mere/` ou `acces/`, à choisir selon l'existant) ; test.
- Ce qu'on fait : AVANT toute requête, refuser (code nommé, motif en français, geste « Saisissez l'adresse du site du relais web ») quand l'adresse désigne ce poste (`localhost`, `127.x`, `::1`, ou une adresse d'une interface réseau de la machine) avec le port du service de la mère (9000 par défaut, lu au paramétrage). Un relais local d'essai sur un autre port n'est pas touché. La liste des adresses de la machine est injectée (la règle reste pure et testable).
- Pièges : le refus n'écrit rien et n'appelle pas le réseau ; ne jamais coder l'adresse ou le port en dur dans le moteur ; ne pas confondre avec l'erreur brute actuelle (le message technique de l'écran est une question distincte, point 21 de BL, non traitée ici).
- Vérification : `cd packages/domaine && dart test` (cas : localhost, 127.0.0.2, `::1`, adresse d'interface, adresse distante, bon hôte et mauvais port) ; test du poste sur l'appelant ; mutation rouge sur la comparaison de l'adresse.
- Peut être livrée seule : oui.

### Étape 5 : preuve du bloc simple et non régression du plein écran
- Ce qu'on fait : ajouter un test qui prouve que le poste ne passe pas en plein écran au démarrage tant que `SIGH_PLEIN_ECRAN` ne vaut pas `oui`, et que F11 le bascule ; lancer `flutter analyze` et `flutter test` complets ; `cd packages/domaine && dart test` ; `cd packages/rbac && node --test` (aucun droit n'est modifié, la source des droits n'est pas touchée).
- Pièges : lancer `flutter test` en `setsid nohup` dans un journal et attendre par une boucle `until grep` ; jamais deux bancs à la fois.
- Vérification : tout vert ; la liste de ce qui n'est PAS vérifié est écrite (Windows, haut-parleur, navigateur du poste, deux machines).
- Peut être livrée seule : non (clôt les étapes 1 à 4).

### Étape 6 : un sigle n'est plus enregistré sans comparaison (derrière une question)
- Dépend de : la réponse de la Direction sur les badges « collision » (BL point 21d : les retirer ou les résoudre) et sur le droit du bouton « Résoudre les collisions » (suivre le droit d'écrire de l'écran, comme chez `sighcbg`, ou créer un geste réservé, ce qui modifierait la source des droits `rbac.json`).
- Fichiers (si la réponse est « résoudre ») : nouveau `packages/domaine/lib/src/` (règle `sigle_unique`, fonctions de comparaison normalisée, sigle suivant libre, résolution des collisions) ; kit du poste ; branchement des écrans (types de pièces certifiantes, natures de facture, secteurs, centres d'analyse, compagnies d'assurance, fournisseurs) ; MAQUETTE d'abord pour l'écran des types de pièces, puis vecteurs tirés de l'écran réel, puis domaine, puis poste (règle 2).
- Ce qu'on fait : un sigle ne se réutilise pas, archivé compris (la série du registre papier lui appartient, RG-14). Même sigle, même nom et même sens : doublon, refus nommé `SIGLE_DOUBLON`. Même sigle, élément différent : collision, l'enregistrement n'est pas bloqué, l'utilisateur est informé et le sigle libre suivant (`SIGLE-n`) est attribué. Un sigle inchangé à la modification n'est pas ré-examiné. Aucune pièce déjà délivrée n'est renumérotée.
- Pièges : une règle écrite en deux exemplaires diverge (domaine seul, les écrans l'appellent) ; les types de versement, modalités, opérateurs, codes tarifaires officiels, préfixes de numérotation et journaux comptables ne sont PAS des sigles saisis : ne pas les brancher ; la liste des écrans de sighcbg est à adapter, sighcnt n'a pas les mêmes écrans.
- Vérification : `dart test` du domaine avec un test par cas (doublon, collision, sens différent, suffixes consécutifs, archivés compris, modification) ; test d'écran ; scénario de la maquette ; mutation rouge.
- Si la réponse est « retirer les badges » : le lot s'arrête à l'étape 5 et cette étape est abandonnée, inscrite au journal des arbitrages.
- Peut être livrée seule : oui.

## Schéma et données

Aucune montée de `VERSION`. Aucune collection nouvelle. L'étape 6 réécrit des sigles existants (jamais d'une pièce délivrée) mais ne change aucune forme de donnée.

## Synchronisation

Aucune nouvelle opération pour les étapes 1 à 5. L'étape 6 écrit des fiches de configuration existantes : le renommage d'un sigle suit déjà le circuit de ces fiches ; à vérifier que deux postes qui attribuent `CMA-1` au même moment ne créent pas de doublon (comme les numéros de pièces, marquage jamais correction silencieuse). Cette vérification se joue au banc à deux postes, hub coupé, si l'étape 6 est faite.

## Hors périmètre de ce plan

- Le plein écran : déjà fait (voir la mesure).
- L'erreur technique brute de l'activation de la mère et le message « Aucun message n'est envoyé » du mot de passe oublié : reformuler ou retirer, question de la Direction (BL point 21c).
- Les captures ambiguës (icônes seules, écran blanc, badges, libellé tronqué) : BL point 21.
- Les bandeaux et textes à retirer : lot « textes » séparé (BL points 14, 17 à 20).
- Le lot SESS-CAISSE : plan `docs/plans/PLAN-session-de-caisse.md`.

## Risques

| Risque | Signal précoce | Parade |
|---|---|---|
| Le son reste « non joué » sans cause visible sous Windows | Le code retour est 1 sur le poste réel | Le refus nommé dit le périphérique à vérifier ; le test réel `SIGH_SON_REEL=1` est lancé à la main par la clinique |
| L'œil casse un test d'accès existant | Un test cherche l'ancienne clé ou un champ unique | Clé `acces:oeil` conservée ; analyser tout test qui compte les boutons d'une page |
| Un relais local d'essai est refusé à tort | Une adresse locale avec un autre port est bloquée | Le refus ne vaut que pour le port du service de la mère ; cas de test dédié |
| La résolution de collisions renumérote une pièce délivrée | Une pièce change de sigle | Un type déjà utilisé par une pièce délivrée garde son sigle ; test dédié ; mutation rouge |
| Les écrans listés par sighcbg ne correspondent pas à ceux de sighcnt | Un écran cité n'existe pas ici | Mesurer chaque écran avant de le brancher |

## Définition de « fini »

- `cd apps/poste && flutter analyze && flutter test`, `cd packages/domaine && dart test`, `cd apps/web && php artisan test`, `php artisan relais:jetons-css --verifier`, `cd packages/rbac && node --test` verts.
- Chaque correction a un test qui échoue sur l'arbre d'avant puis passe, avec une mutation rouge restaurée à l'identique (SHA-256).
- `CLAUDE.md` (ligne du lot, sans `VERSION`), `docs/architecture/HISTORIQUE-CLAUDE-MD.md`, `docs/architecture/ECARTS-MAQUETTE.md` (écarts numérotés après E3150, en tenant compte du lot SESS-CAISSE) et la section BL à jour ; la liste de ce qui n'est PAS vérifié écrite.

## Avancement (24/11/2026)

Branche `claude/petites-corrections`. Étapes 1 à 5 faites (24/11/2026). Étape 6 non commencée, derrière les réponses de la Direction.

| Étape | État | Preuve |
|---|---|---|
| 1 Test du son | Faite | 8 tests avec faux lanceur, 2 lectures réelles sous Windows (code 0 ; fichier absent : code 1), mutation rouge restaurée (SHA-256). Un correctif a suivi : le minuteur de 20 s est créé hors de la zone de test (régression trouvée par les écrans) |
| Aide `aide_polices.dart` sous Windows | Faite (hors plan, nécessaire pour tester) | Chemin Lucide valide sous Windows ; mutation rouge restaurée |
| 2 Œil, poste | Faite | 7 tests du composant, cas ajoutés aux écrans d'accès et aux réglages, mutation rouge restaurée ; 154 tests des écrans touchés verts |
| 3 Œil, relais | Faite, vérification visuelle manquante | 9 tests Node (rouges avant, verts après), mutation rouge restaurée, jetons CSS à jour ; `php artisan test tests/Feature` : 189 passent, 24 échouent (voir ci-dessous) |
| 4 Refus d'une adresse de relais qui est celle de ce poste | Faite | Règle pure `refusAdresseRelaisLocale` (`packages/domaine/lib/src/mere/adresse_relais.dart`, 6 tests), code `RELAIS_EST_CE_POSTE`, branchée AVANT toute requête dans `ActivationMere.activer` (2 tests du poste : refus sans appel réseau ni écriture ; relais d'essai sur un autre port permis) ; adresses de la machine et port injectés ; mutations rouges restaurées (SHA-256). La liste des interfaces réelles n'a été essayée sur aucune machine |
| 5 Plein écran | Faite | Défaut `non` et F11 déjà prouvés par `demarrage_poste_test` et `barre_gestes_test` ; garde ajoutée `plein_ecran_garde_test.dart` (3 tests : défaut, un seul appel de démarrage derrière `SIGH_PLEIN_ECRAN`, aucun `setFullScreen(true)` ailleurs) ; mutation rouge restaurée. Le plein écran réel n'a pas été essayé |

**Suite complète du poste (Windows, concurrence par défaut) : 3 035 passent, 4 ignorés, 51 échouent.** Tous expliqués :
- 30 passent au rejeu des fichiers concernés ensemble ;
- 20 passent quand les fichiers sont lancés un par un (`--concurrency=1`) : ce sont des conflits entre fichiers lancés en parallèle ;
- 1 échoue aussi sur l'arbre d'AVANT les changements (`m14_roles_test.dart`, « tentatives refusées : la barre d'alerte... », comparaison d'un horodatage `30/10/2026 à 09h05`), donc préexistant et sans lien avec le lot.
Sous Windows, lancer la suite avec `flutter test --concurrency=1` ; la suite complète ainsi n'a PAS été relancée.

**Relais, 24 échecs préexistants** : `SmtpTest` (12) et `RecuperationCleTest` (12), tous par `proc_open(/dev/null)` dans `tests/Concerns/AvecPuitsSmtp.php:38`, utilitaire propre à Linux. `php artisan test` sans argument échoue aussi : il cherche `tests/Unit`, qui n'existe pas.

**Non vérifié** : le rendu de l'œil aux quatre largeurs (`tests/navigateur/visuel.cjs` exige Playwright et Chromium, absents) ; la navigation clavier ; le haut-parleur ; la modale de la mère et les champs SMTP et compte n'ont pas de test d'écran propre ; Linux et macOS.
