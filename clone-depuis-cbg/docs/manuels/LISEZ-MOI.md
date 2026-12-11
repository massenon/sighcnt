# Manuels PDF de SIGH-CNT (à plat)

Les 17 manuels sont dans ce dossier. Ils sont engendrés avec la page de garde **neutre** (aucune coordonnée personnelle). Les 14 manuels par profil et le guide général sont aussi dans `profils/` (même fichier, copié à plat par le générateur : une seule génération, aucun doublon de source).

| Manuel | Pour qui | Pages | Fichier |
|---|---|---|---|
| Administrateur | Installer, configurer, surveiller (poste mère, postes, configuration, relais web) | 612 | `Manuel-administrateur-SIGH-CNT.pdf` |
| Utilisateur (complet) | Tous les écrans et gestes du poste | 597 | `Manuel-utilisateur-SIGH-CNT.pdf` |
| Comptable | Comptabilité, facturation, assurances, paie | 49 | `Manuel-Comptable-SIGH-CNT.pdf` |
| Gestionnaire de stock | Pharmacie, stocks, achats | 30 | `Manuel-Gestionnaire-de-stock-SIGH-CNT.pdf` |
| Ressources humaines | Personnel, planning, affectations, rémunération, statistiques RH | 54 | `Manuel-RH-SIGH-CNT.pdf` |
| Direction | Pilotage, configuration, RH, hospitalisation, comptabilité | 44 | `Manuel-Direction-SIGH-CNT.pdf` |
| Accueil | Réception, patients, rendez-vous | 31 | `Manuel-Accueil-SIGH-CNT.pdf` |
| Caisse-Pharmacie | Caisse, dispensation, MECeF | 51 | `Manuel-Caisse-Pharmacie-SIGH-CNT.pdf` |
| Laborantin et biologiste | Laboratoire | 25 | `Manuel-Laboratoire-SIGH-CNT.pdf` |
| Médecin | Consultations, hospitalisation, maternité | 38 | `Manuel-Medecin-SIGH-CNT.pdf` |
| Sage-femme | Maternité, suivi, accouchements | 31 | `Manuel-Sage-femme-SIGH-CNT.pdf` |
| Infirmier | Soins, hospitalisation | 31 | `Manuel-Infirmier-SIGH-CNT.pdf` |
| Administration | Courriers, plan annuel, documents | 34 | `Manuel-Administration-SIGH-CNT.pdf` |
| Responsable Radiologie | Poste d'imagerie, comptes rendus, galerie des clichés | 35 | `Manuel-Responsable-Radiologie-SIGH-CNT.pdf` |
| Responsable Assurance | Cartes, prises en charge, factures assureur, créances, relances | 40 | `Manuel-Responsable-Assurance-SIGH-CNT.pdf` |
| Responsable Bloc Opératoire | Programmation du bloc, dossier opératoire, check-listes, consentement éclairé | 38 | `Manuel-Responsable-Bloc-Operatoire-SIGH-CNT.pdf` |
| **Guide général simplifié** | L'agent qui découvre le logiciel (100 pages au plus) | 36 | `Guide-general-simplifie-SIGH-CNT.pdf` |

Le détail par profil (rôles, écrans principaux) est dans `profils/LISEZ-MOI.md` ; les pages courantes sont écrites par le générateur dans `pages.json`.

## Régénérer

```bash
node docs/manuels/generer-tous.mjs --neutre     # les 17 manuels à plat, page de garde neutre
node docs/manuels/generer-tous.mjs --controle   # ne génère rien : contrôle final des PDF présents
node docs/manuels/generer-tous.mjs --livraison  # écrit dans livraison/manuels/ (dossier ignoré par git)
```

Prérequis : Node avec Playwright 1.50.x et son Chromium (sinon `NODE_PATH` vers une installation, et `CHROMIUM_EXE` vers un `chrome.exe` si le Chromium de Playwright manque), `pdftotext` (Poppler) dans le `PATH`, `TZ=UTC`. Un manuel seul : `node docs/manuels/generer.mjs [--neutre] <dossier-source> <pdf>` ; les profils : `node docs/manuels/generer-profils.mjs [--neutre] [profil…]`.

**Manuels personnels** : `node docs/manuels/generer-profils.mjs --agents <fichier.json>`. Le fichier, PRIVÉ et hors du dépôt, liste `{ "agents": [{ "n", "nom", "poste", "profil" }] }` ; chaque agent reçoit le manuel de son profil avec « Remis à <nom> — <poste> » en couverture, écrit dans le dossier `pdf/` voisin du fichier sous le nom `NN-<poste translittéré>-SIGH-…pdf`. Une sortie dans le dépôt est refusée ; rien n'est copié à plat ni inscrit dans `pages.json` ou `LISEZ-MOI.md`, et le dossier d'assemblage (qui porte le nom) est toujours supprimé. Les libellés de rôle affichés (« Rôle : … ») sont ceux du réglage par défaut de l'installation (`IdentiteClinique.libellesRolesDefaut`).

Le **contrôle final** (fin de `generer-tous.mjs`) vérifie pour les 17 PDF : présent, nombre de pages, aucune page blanche, aucune capture ou image absente des sources, guide général de 100 pages au plus, **aucun texte interdit** dans le texte extrait (`tools/manuel/controle-textes-interdits.mjs` : « NS 131 », « NS 132 », « (NS », « RG- », « SAGE », « décision de la Direction du », « Horloge à vérifier », les bandeaux et textes d'aide retirés des écrans) ; le code de sortie est 1 au moindre manquement. Le contrôle seul : `node tools/manuel/controle-textes-interdits.mjs [pdf…]`. À la génération, un élément plus large que la page est nommé (« ATTENTION largeur ») : il ferait réduire tout le manuel ; une légende de figure de plus de deux lignes est nommée aussi (« ATTENTION légendes de plus de deux lignes »).

## Page de garde de livraison (avec l'éditeur et la maîtrise d'œuvre)

La page de garde porte l'éditeur, l'éditeur additionnel, la maîtrise d'œuvre et la version, lus d'un fichier **hors du dépôt** (le dépôt est public) :

1. Copier `couverture.exemple.json` (valeurs fictives) vers `~/.sigh-cnt/couverture.json` (sous Windows `C:\Users\<utilisateur>\.sigh-cnt\couverture.json`) et y mettre les vraies valeurs ; ou désigner le fichier par la variable `SIGH_COUVERTURE`.
2. Générer **sans** `--neutre` et **avec** `--livraison` : `node docs/manuels/generer-tous.mjs --livraison`. Les PDF à couverture réelle sont écrits dans `livraison/manuels/`, jamais dans ce dossier versionné.
3. Sans fichier, ou avec `--neutre`, la couverture est neutre et la console le dit.

Détails : `docs/modifications/manuels-couverture-livraison-24-11.md`, `docs/modifications/rh-etapes-circuit-et-manuels-a-plat-24-11.md` et `docs/modifications/manuels-etat-final-25-11.md` (état final du 25/11/2026). Police du texte courant : 10,5 pt pour le manuel administrateur, 10 pt pour les autres manuels (réduites d’un cran le 01/12/2026) ; les pages de garde utilisent des polices de 12 pt au moins (pied de page compris).
