# Vérification de la fusion du 23/11/2026 (SURV, TIERS, MAJ, PAIE-V, PAIE-V2, RELAIS-UI)

Ce document décrit, étape par étape, comment rejouer en local la vérification complète de la branche `claude/sighcnt-monorepo-offline-first-i0v3v9` après la fusion des lots PAIE-V, PAIE-V2 et RELAIS-UI (commits `2d30f658` et `a091e8e9`, au-dessus de `49be32f4`).

Règles : un seul banc à la fois ; `rapport-tests.json` et `rapport-controle.json` sont réécrits par les bancs, les restaurer par `git checkout --` et ne jamais les commiter ; dire ce qui n'est pas vérifié.

## 0. Préparation

```bash
cd <racine du dépôt>
export PATH=/tmp/flutter-dl/flutter/bin:$PATH     # SDK Flutter (voir .claude/skills/sigh-flutter si absent)
service postgresql start                          # avant tout banc de la maquette ou du relais
git status --short                                # l'arbre doit être propre
git log --oneline -3                              # a091e8e9, 2d30f658, 951c66cb
```

Les bundles Dart du banc (`packages/sync_dart/build/*_bundle`) ne sont pas versionnés : les recompiler pour que `SIGH_MERE=dart` teste le code courant.

```bash
cd packages/sync_dart && ./construire.sh mere fileul mobile
```

## 1. Domaine et moteur (rapide)

| Étape | Commande | Attendu |
|---|---|---|
| Domaine | `cd packages/domaine && dart test` | tout vert (4966 mesurés par PAIE-V2 avant fusion) |
| Moteur | `cd packages/sync_dart && dart test` | tout vert |
| Droits | `cd packages/rbac && node --test` | tout vert |

## 2. Synchronisation et relais

| Étape | Commande | Attendu |
|---|---|---|
| Banc de protocole (~140 s) | `npm run banc:sync` | 490 vérifications, 55 scénarios, dont PAIEV1 et PAIEV2 |
| Mère, fileuls, mobile Dart contre le relais Laravel | `npm run banc:cible` | tout vert |
| Relais | `cd apps/web && php artisan test` | tout vert |
| Jetons CSS du relais | `cd apps/web && php artisan relais:jetons-css --verifier` | conforme (fichier engendré non édité) |

Dans un worktree dont `vendor` est un lien, `php artisan test` teste le dépôt principal (voir le piège de `APP_BASE_PATH` dans l'historique). Lancer dans l'arbre principal.

## 3. Poste Flutter

```bash
cd apps/poste && flutter analyze          # attendu : aucune remarque
```

La suite complète dure environ 17 minutes. La lancer en tâche de fond, dans un journal, et attendre par une boucle :

```bash
cd apps/poste
setsid nohup flutter test > /tmp/poste-test.log 2>&1 &
until grep -q "All tests passed\|Some tests failed" /tmp/poste-test.log; do sleep 30; done; tail -3 /tmp/poste-test.log
```

Si le conteneur ou la machine redémarre souvent : découper en lots de 20 fichiers (`find apps/poste/test -name "*_test.dart" | sort | split -l 20 -d - lot-`), lancer `flutter test $(cat lot-NN)` pour chaque lot et noter le lot terminé.

Lors de la vérification du 23/11 : les 12 lots du poste sont sortis verts (code 0) sur `49be32f4`. Après la fusion, cible en priorité : `versements_poste_test.dart`, `versements_sync_test.dart`, `rapprochement_poste_test.dart`, `modalites_*`, les tests de manifeste, de parité et de droits.

## 4. Maquette

À lancer depuis `prototype_html/`. Isoler les ports et la base pour ne pas heurter un autre passage :

```bash
cd prototype_html
export SIGH_PORT_PHP=9881 SIGH_BASE_TEST=sigh_test_vf SIGH_PORT_TEST=9882 \
       CHROME_PATH=/opt/pw-browsers/chromium \
       SIGH_FICHIERS_DIR=/tmp/vf/f SIGH_SAUVEGARDES_DIR=/tmp/vf/s
mkdir -p /tmp/vf/f /tmp/vf/s
ps aux | grep "[p]hp -S"                  # aucun serveur PHP résiduel avant de commencer
```

Piège rencontré le 23/11 : deux passages simultanés se disputent le port (`EADDRINUSE`), l'audit RBAC plante et un script naïf le compte « fait ». Toujours vérifier le code de sortie, jamais la seule présence d'un marqueur.

| Étape | Commande | Attendu |
|---|---|---|
| Lint | `npm run lint` | 0 erreur (gardes comprises : rôles en dur, tableaux, listes de prix) |
| Construction | `npm run build` | pages, safelist, Tailwind (compiler la CSS par `node node_modules/tailwindcss/lib/cli.js -i src/input.css -o assets/css/tailwind.css --minify`) |
| Audit RBAC | `npm run audit-rbac` | 0 promesse, 0 lecture non dite, sur le passage COMPLET (non rejoué après le dernier correctif de la sonde de PAIE-V2) |
| Contrôle | `npm run check` | 385 pages, 0 erreur JS, 0 lien cassé |
| Scénarios (~60 min) | `npm test` | tout vert, 355 vagues environ, nombre à relever tel que mesuré |

Passage ciblé d'un scénario : `node build/test-fonctionnel.js --seul=<fragment>` avec les mêmes variables d'environnement. Rejouer au moins `PAIEV1`, `PAIEV2`, les vagues 350 à 355 et les voisines de la caisse (82 à 340), derrière des scénarios voisins (une sonde isolée peut cacher une dépendance d'ordre).

Deux points à surveiller dans le passage complet : la vague 139 (« Aucune fiche LIV ») et le CAS 4 du Grand Stock, réparés par `4dee1b88` et `49be32f4` mais jamais revus en passage complet.

## 5. Visuel du relais (RELAIS-UI)

```bash
cd apps/web
node tests/navigateur/visuel.cjs          # mesure aux 4 formats (bureau, portable, tablette, mobile)
```

Contrôler à l'œil : barre latérale verticale de 17 rem, tiroir sous 1024 px, marges et alignements, aucune barre de défilement horizontale au format mobile. Non vérifié : appareil tactile réel, Safari, Firefox, lecteur d'écran, police Inter non embarquée (section BH).

## 6. Mutations (preuve que les tests mordent)

Pour chaque mutation : sauvegarder la SHA-256 du fichier, muter, constater le rouge, restaurer, comparer la SHA-256. Liste de PAIE-V et PAIE-V2 (PRD §10) :

- écart de rapprochement accepté sans motif (maquette et domaine) ;
- référence différente acceptée au rapprochement (maquette et domaine) ;
- versement déjà rapproché repointé (maquette et domaine) ;
- pointage réécrit au lieu d'une nouvelle version (maquette) ;
- total des versements différent des lignes cochées accepté (maquette et domaine) ;
- pièce d'avant le lot comptée zéro dans l'état de caisse (maquette) ;
- pointage envoyé à un téléphone (domaine et mère) ;
- droit `rapprocher_mobile_money` ignoré (poste, `rapprochement_poste_test`).

Une mutation qui bloque un scénario (délai de 15 minutes) n'est pas un rouge propre : la rejouer au poste.

## 7. Nettoyage

```bash
ps aux | grep "[p]hp -S"                  # arrêter tout serveur résiduel
git checkout -- prototype_html/rapport-tests.json prototype_html/rapport-controle.json
```

Supprimer les bases `sigh_test_*` et les dossiers `/tmp/vf` (disque serré, environ 4 Go).

## 8. Ce qui n'est PAS vérifié

Windows ; SQLCipher ; relais cPanel réel ; deux machines distinctes ; charge à 18 000 dossiers ; boîtier MECeF réel (le type de paiement dans la requête de vente est inconnu, rien n'est envoyé) ; imprimante ; SMS réels ; recette d'acceptation sur site.

## 9. Validations et questions encore en attente de la Direction

- Section BH (RELAIS-UI) : 5 points, dont la police Inter non embarquée.
- Section BI : points 1 à 9 et 13 d'accord, point 4 option A (23/11/2026). Reste le point 6 (MECeF) : la case dit « ne rien envoyer au boîtier tant que le fournisseur n'a pas répondu », interprétation de l'ingénierie à confirmer, réponse du fournisseur attendue.
- Section BJ : 9 points d'accord (23/11/2026).
- Autres questions ouvertes : fenêtre de mise à jour du logiciel, compte Twilio ou Vonage pour les SMS, date d'effet du RCCM, section BG (16 points du lot MAJ).
