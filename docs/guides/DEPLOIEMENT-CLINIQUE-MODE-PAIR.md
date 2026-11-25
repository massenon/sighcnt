# Déploiement à la clinique : une configuration unique, tous les postes par le relais (mode pair)

Rédigé le 24/11/2026 pour la CLINIQUE NASSIERA TOO. Statut : **procédure proposée, jamais exécutée sur le matériel réel**. Source des faits : ADR-0006 (échanges entre pairs par le relais), écart E1381 (la mère n'écoute que `127.0.0.1`), `docs/guides/DEPLOIEMENT-CPANEL.md`, `docs/guides/PANNE-DE-CONNEXION.md`, `apps/poste/installer/sigh_poste.iss`, écran `cfg-pair` (`apps/poste/lib/modules/cfg/cfg_pair.dart`).

## 1. Principe

Chaque PC, la mère comprise, parle seulement à `https://sighcnt.nassieratoo.com` en HTTPS. Câble ou Wi-Fi ne change rien : il faut seulement Internet. Aucun réglage de switch (TP-Link TL-SG1016D) ni de partage réseau n'est nécessaire.

Pourquoi pas le réseau local : la mère ne sert que la boucle locale (E1381) et sert du HTTP simple. Un fileul d'une autre machine ne peut pas la joindre. Le correctif (adresse d'écoute en base et TLS, E1382) n'est pas fait.

## 2. Ce que la Direction fournit

| Élément | Qui le détient |
|---|---|
| Adresse du relais `https://sighcnt.nassieratoo.com` | publique |
| `RELAIS_SECRET_MERE` (fichier `.env` du relais, copié à la mère) | Direction, sous scellé |
| Clé unique de la clinique (générée sur la mère, affichée UNE fois) | Direction, copie papier sous scellé |
| Un nom par poste (exemples : `mere`, `direction`, `caisse-pharmacie`, `labo`) | Direction |
| Un code d'appairage à usage unique par poste | délivré par le relais |

## 3. Procédure

1. **Relais.** Déployer selon `DEPLOIEMENT-CPANEL.md`. Contrôle : la page de connexion du panneau s'ouvre en HTTPS.
2. **Installateur.** Sur chaque PC, installer `SIGH_Poste_Setup_<version>.exe` (droits administrateur). Les données sont dans `%LOCALAPPDATA%\SIGHCNT\donnees`, jamais dans le dossier du programme.
3. **Mère d'abord**, sous UN SEUL compte Windows dédié :
   - lancer en mode mère ;
   - console de la mère : adresse du relais et le même `RELAIS_SECRET_MERE` ;
   - écran « Échanges entre postes (mode pair) » : générer la clé de la clinique, la noter sur papier, la mettre sous scellé ;
   - contrôle : le tableau de bord du relais affiche « Poste mère · En ligne ».
4. **Chaque autre poste**, un par un : écran « Échanges entre postes (mode pair) », adresse du relais, nom du poste, code d'appairage, cocher « Activer », saisir la clé de la clinique.
5. **Pilote avant généralisation** (section 5). Ne pas équiper les 30 agents avant qu'il soit passé.

## 4. Points d'attention propres à la clinique

- **Bureau à distance.** Sert à ADMINISTRER la mère. Personne ne travaille dans une session Bureau à distance sur la mère : chaque compte Windows a sa propre base (`%LOCALAPPDATA%`) et la clé du poste est liée à la session. Travailler dans une autre session créerait une base vide, voire une seconde mère.
- **Postes en Wi-Fi** (Direction, caisse-pharmacie) : même procédure que les postes en câble. Une coupure du Wi-Fi se comporte comme une coupure d'Internet.
- **Coupures d'Internet** (constat de la Direction : stable, avec des interruptions par moments) : chaque poste continue à travailler en local et rattrape ensuite. Ce qui a été fait sans la mère reste **provisoire** jusqu'à son retour (ADR-0006). Pendant une coupure, un poste ne voit pas les saisies des autres.
- **Groupe électrogène.** Le démarrage automatique de la mère n'existe pas : l'installateur ne pose ni service Windows ni entrée de démarrage (`[Run]` ne fait que proposer de lancer le logiciel après installation), et l'écran « Plateforme » de la mère l'indique (E8). Après une coupure de courant, **quelqu'un doit rouvrir la session Windows de la mère et lancer le logiciel**. À traiter par un lot (section 7). Prévoir un onduleur pour laisser le temps d'un arrêt propre.
- **Sauvegarde.** `cle-poste.bin` se sauvegarde avec les données : sans elle, la base chiffrée est illisible.
- **Rythme de synchronisation.** Le moteur de pair interroge le relais au pas réglable `intervalleMs` (120 ms par défaut dans `packages/sync_dart/lib/src/pair.dart`). La mère relève le relais toutes les 10 à 15 secondes (`DEPLOIEMENT-CPANEL.md`). Le délai réel dépend d'Internet, il n'est pas mesuré.

## 5. Fiche de pilote (à cocher)

Matériel : la mère, le PC de la Direction (Wi-Fi) et un PC en câble.

| # | Test | Résultat attendu | Fait |
|---|---|---|---|
| 1 | Saisir une opération sur le PC câblé | elle apparaît sur le PC de la Direction | ☐ |
| 2 | Saisir sur le PC Wi-Fi | elle apparaît sur le PC câblé | ☐ |
| 3 | Couper Internet 10 minutes, saisir des deux côtés | chaque poste continue à travailler | ☐ |
| 4 | Rétablir Internet | les deux saisies convergent, rien perdu ni doublé | ☐ |
| 5 | Éteindre la mère, saisir, rallumer la mère | la mère reprend ce qui est provisoire | ☐ |
| 6 | Saisie contradictoire sur deux postes (même stock) | refus nommé ou collision signalée, jamais de stock négatif (RG-03) | ☐ |
| 7 | Redémarrer un PC | il reprend sans nouvel appairage | ☐ |
| 8 | Mesurer le délai réel de réponse du relais cPanel de la clinique : depuis le poste mère, vingt appels successifs à une requête simple du relais, chronométrés un à un, à deux moments de la journée (calme, pleine activité) ; noter le plus lent | le plus lent reste nettement sous le réglage `relais.delaiReponsePairMs` (mode pair, défaut 3 s ; `relais.delaiReponseMs`, défaut 1,5 s, est celui des modes mère et fileul) (proposition : sous la moitié) ; sinon l'augmenter à l'écran « Règles métier versionnées » (motif obligatoire, effet au PROCHAIN DÉMARRAGE du poste). Les défauts (3 s en mode pair, 1,5 s en mère et fileul) sont des propositions à valider : il n'a jamais été mesuré sur ce relais | ☐ |

Noter pour chaque ligne : date, poste, résultat réel, capture si échec.

## 6. Ce qui n'est PAS vérifié

- Aucun essai sur plusieurs machines réelles, ni sur l'hébergement `sighcnt.nassieratoo.com` (les bancs P1 et P2 sont sur une seule machine).
- Le comportement du Wi-Fi de la clinique, les délais réels, la charge à 30 agents.
- Le redémarrage de la mère après coupure de courant (non automatisé).
- Que la procédure de saisie de la clé sur un fileul soit aussi simple qu'indiquée en 3.4 : à confirmer au pilote.

## 7. Suites proposées (décisions de la Direction attendues)

| Lot | Contenu | Décision à prendre |
|---|---|---|
| MERE-DEMARRAGE | démarrage automatique de la mère à l'ouverture de session, avec relance en cas de plantage | session Windows dédiée, ouverture automatique de session ou non |
| MERE-RESEAU-LOCAL (facultatif) | adresse d'écoute réglable en base et TLS (E1381, E1382), pour garder les échanges par câble pendant une coupure d'Internet | confiance du certificat sans nom de domaine local |
