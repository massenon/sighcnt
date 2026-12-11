# Passe d'intégration du 08/12/2026 : relevé des résultats

Objet : après les chantiers parallèles du 08/12/2026, remettre toutes les suites à zéro échec sans revenir sur une décision, et prouver les contrôles comptables demandés par l'expert-comptable de la Direction. Le même relevé existe dans le dépôt de l'autre installation, avec les mêmes corrections à l'identité près.

Toutes les commandes lourdes ont tourné une à une, sous le verrou de la machine, avec `flutter test -j 1` et sans `SIGH_JEU` dans l'environnement. D'autres agents modifiaient le code pendant la passe (maternité, bloc, assurances, caisse et remises). Un résultat n'est donc valable qu'à l'heure de sa mesure.

## 0. Incident : jeu livré réécrit

Le générateur `apps/poste/tool/generer_jeu_baguidi.dart` a été lancé sur ce dépôt vers 11 h 38. Son README annonce un jeu « engendré », ce qui est faux ici : le jeu de cette installation porte ses propres données et il a été réécrit (163 fichiers). Exemples :

- grille de prix : 131 versions, dont 55 prix de départ du 03/12, réduites à 0 ;
- plan comptable : 112 comptes remplacés par 1 465 ;
- banques : de 4 à 1 ;
- produits : de 184 à 150.

L'agent de la passe ne l'a pas restauré, car la consigne interdit de réécrire un fichier existant. Un agent dédié le restaure avec l'accord de l'utilisateur. Sources disponibles :

- `sauvegardes/clone-2026-12-06-2259/apps/poste/assets/donnees/jeu`, état du 06/12 ;
- `apps/poste/build/windows/x64/runner/Release/data/flutter_assets/assets/donnees/jeu`, 68 fichiers du 08/12 à 01 h 42, mais en version de livraison sans jeu.

**Les essais qui lisent le jeu livré sont EN ATTENTE DE RESTAURATION.** Ils seront rejoués ensuite : `tarifs_sans_prix_livre_test`, `separation_pharmacie_caisse_test`, `mob_droits_test`, `ouvertures_lecture_16_11_test`, et côté poste tout essai qui ouvre le jeu livré. Le jeu doit garder les comptes validés 571100 et 447000. Il les porte depuis la régénération ; il faudra les reposer à la main après la restauration.

## 1. Résultats par suite

| Suite | Avant | Après | Remarque |
|---|---|---|---|
| `packages/domaine` : `dart test` | 9 échecs (7 157 réussis) | Les 9 sont corrigés. Mesure de fin de journée : 10 échecs, tous dans des chantiers en cours (§ 5) ; 7 423 réussis. | Mêmes 9 échecs et même cause que dans l'autre dépôt (§ 2). Une mesure intermédiaire a été faussée : un autre chantier exportait `caisse/remises.dart` avant d'avoir posé le fichier. |
| `packages/sync_dart` : `dart test` | 4 échecs sur 321 | 26 sur 26 au rejeu des 3 fichiers en `-j 1` | Instabilité réseau sous charge (connexion coupée à l'arrêt du serveur), pas une régression. |
| `packages/rbac` : `node --test` | 25 / 25 | 25 / 25 | |
| `inventaire-en-dur.mjs --cliquet` | conforme | conforme | A 0, B 0, C 8, D 24, E 0, G 0, H 2. |
| `panneau-jetons.test.mjs` | 31 / 31 | 31 / 31 | |
| `engendrer-jetons-relais.mjs --verifier` | à jour | à jour | |
| `controle-identite.mjs` | sans objet | sans objet | Dans ce dépôt, l'outil cherche l'identité de cette installation elle-même (286 traces, attendues). Contrôle inverse fait : aucun nom de l'autre installation dans `apps/poste/lib`, `apps/mobile/lib`, `packages/*/lib`, `apps/web` ni dans le jeu livré. |
| Jeu livré | — | INCIDENT (§ 0) | |
| `apps/poste` : rejeu ciblé des 15 fichiers corrigés (`-j 1`) | — | 101 réussis ; 6 échecs | Les 6 échecs : 2 dans `classeurs_rechargement` (classeurs `docs/donnees-livrees` à régénérer APRÈS la restauration du jeu par `SIGH_EXPORT_SORTIE=../../docs/donnees-livrees flutter test tool/exporter_jeu_xlsx.dart` — non lancé ici, l'outil lit le jeu) ; 2 dans `parite_ecrans` (Maternité) ; `textarea_documents_rediges` et `messages_supprimes` (chantiers en cours). SUITE COMPLÈTE du poste NON lancée sur ce dépôt : elle attend la restauration du jeu (§ 0) et la fin des chantiers en cours. |
| `apps/mobile` : `flutter test -j 1` | — | 163 réussis, 29 ignorés, 0 échec | |
| `apps/web` : `php artisan test` | — | 325 réussis, 7 ignorés, 0 échec | |
| Banc Node | — | 779 / 779, 74 scénarios | |
| Banc Dart (exécutables reconstruits) | — | 783 / 783, 74 scénarios | |

## 2. Corrections (cause, puis correction)

Ce sont les mêmes que dans l'autre dépôt :

- Comptabilité. Les vecteurs de la maquette portent 571000 et 521000 ; le jeu de référence porte les comptes validés 571100 et 521100. La lecture se fait par correspondance déclarée dans `cpa_comptabilite_test.dart` et `cpc_exercice_test.dart`.
- Poste, essais réalignés sur les décisions du 08/12 :
  - l'accueil a accès à « Assurés et cartes » (`barre_vecteurs_test`, `cfg_organisation_test`) ;
  - « Archiver la couverture » se fait dossier par dossier (`archivage_couverture_test`, exceptions motivées) ;
  - l'écran devient « Registre des certificats délivrés » (`cfg_pieces_test`) ;
  - « Responsable Maternité » est un écran fusionné, avec l'union des droits (`fermetures_baguidi_test`) ;
  - le catalogue des analyses s'importe dans `analyses` (`import_ecrans_references_test`, `classeurs_rechargement_test`) ;
  - l'AIB retenu passe en 447000 (`aib_validation_statuts_test`).
- Compilation : import manquant de `Fiche` dans `m9/rejets_contestations.dart` et `m9/encaissements_assureurs.dart`.
- Ajouts :
  - `packages/domaine/lib/src/caisse/rapprochement_mecef_compta.dart` (exporté) ;
  - `packages/domaine/test/controles_comptables_test.dart` (18 essais, réussis).

## 3. Contrôles comptables

Voir le relevé de l'autre dépôt : mêmes fichiers, mêmes preuves, mêmes réserves. Les réserves portent sur la numérotation entre postes, le brouillon manuel déséquilibré et le proposant qui serait aussi validateur d'un remboursement.

## 3 bis. Échecs laissés aux chantiers en cours (à rejouer)

Le jeu livré a été restauré dans l'après-midi par l'agent dédié. Les essais qui le lisent, cités au § 0, passent à la mesure de fin de journée.

Échecs du domaine en fin de journée, par chantier :

- **Assurances** :
  - `ass_recouvrement_test` (2) ;
  - `ass_reglement_tresorerie_test` (2) : la liste des modes admis par type de payeur ne contient plus « especes » ;
  - `ass_ventilation_test`.
- **Hospitalisation & Bloc** :
  - `hos_securite_test` : la mention « Adopté par la Direction » a remplacé « à valider » ;
  - `hos_mat_passerelles_test`.
- **Remises et dotations** :
  - `gestes_reserves_test` : nouveaux gestes ;
  - `listes_reference_test` : `listes.dotations.*` n'est pas dans une famille `listes_*`.
- **Plusieurs chantiers** : `roles_en_dur_global_test`, pour des littéraux de rôle dans `stock_dashboard.dart`, `gestes_reserves.dart` et `hos_securite.dart`.

Côté poste, chantiers Maternité, Hospitalisation & Bloc, Assurances, Caisse & remises, Dotations, Laboratoire et Spécialités : mêmes essais que dans l'autre dépôt (`messages_supprimes`, `textarea_documents_rediges`, `parite_ecrans`).

## 4. Questions ouvertes

Ce sont les mêmes que dans l'autre dépôt, plus une :

- Corriger le README du générateur, qui annonce un jeu engendré. **Le mainteneur.**
