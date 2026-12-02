# Outil des spécimens d'impression

Produit le dossier `presentation/poste/` (à la racine du dépôt ; le reste de `presentation/` vient de la maquette et n'est jamais touché) : un PDF de chaque document imprimable de chaque module, à l'identité de la clinique. **Ne tourne jamais dans la suite normale** :
`test/specimens_ignores_test.dart` vérifie que chaque cas porte `skip: !actif`.

```bash
# depuis apps/poste
rm -rf ../../presentation/poste
SIGH_SPECIMENS=1 SIGH_SPECIMENS_SORTIE=../../presentation/poste TZ=UTC flutter test --no-pub tool/specimens/generer_specimens_test.dart
python3 tool/specimens/finaliser.py ../../presentation/poste     # tampon SPÉCIMEN, INDEX.md, README.md
python3 tool/specimens/controler.py ../../presentation/poste     # identité (aucune trace de l'autre clinique, identité de CNT présente), PDF lisibles
```

Variables : `SIGH_SPECIMENS=1` (obligatoire), `SIGH_SPECIMENS_SORTIE` (défaut `../../presentation/poste`), `SIGH_SPECIMENS_ECRANS` (préfixes d'écrans à rejouer, `-` = aucun),
`SIGH_SPECIMENS_RECETTES` (préfixes d'identifiants de pièces par fabrique), `SIGH_BAVARD=1` (trace chaque clic de l'explorateur). Un rejeu partiel **fusionne** avec le dossier existant.

## Deux voies, qui se complètent

1. **L'explorateur** (`explorateur.dart`) ouvre chaque écran du manifeste (tableaux de bord exceptés des liens) sous un rôle qui y a droit, le poste habituel du module
   d'abord (`noms.dart`, `rolesParModule`), sur le **jeu livré** (`assets/donnees/jeu`), puis tape les commandes d'édition (vue, lignes ouvertes, tiroirs, onglets, commandes d'icône de chaque ligne),
   clique « Enregistrer en PDF » dans l'aperçu et **capture le PDF par le crochet `ImpressionPoste.enregistrer`**. Rien n'est écrit sur le disque par l'application.
2. **`directs.dart`** produit ce que le balayage n'atteint pas : *recettes* (la fabrique d'impression publique appelée dans le contexte réel d'un écran, avec une fiche du jeu), *alimentations* (un
   registre VIDE au jeu livré reçoit une fiche d'exemple dans un magasin éphémère, puis l'écran est exploré comme les autres), *gestes* (choisir la compagnie avant d'éditer un relevé). Ce qui est bâti pour le spécimen est dit au README du dossier.

`noms.dart` écrit `presentation/poste/<module>/<document>.pdf` : **un spécimen par document** (une même pièce vue depuis un tableau de bord et depuis son écran garde celle de l'écran du module ; les titres qui
portent une donnée, journal, mois, sont ramenés au titre du gabarit ; les « Sélection » suivies du nom d'un registre forment un gabarit unique dans `transverse/`).

L'horloge du poste simulé est fixée au 20/11/2026 à midi (`generer_specimens_test.dart`) : les pièces du jeu gardent leur propre date, et l'identité imprimée suit la règle « une pièce lit l'identité de SA date ».

## Pièges appris

- **`Magasin.depuisDossier(collectionsDuJeu)` lit la copie de test des bancs de parité** (`test/fixtures/jeu_reference`), pas le jeu livré : `magasinLivre()` passe `assets/donnees/jeu`.
- **Les messages (« PDF enregistré ») recouvrent les commandes de ligne** en haut à droite : l'explorateur les retire (`ToastsSigh.viderPourTests`) après chaque geste.
- **Un tiroir glisse depuis la droite** : tant qu'il n'est pas en place ses boutons sont hors écran ; l'explorateur laisse quatre images avant de chercher dedans. Une modale ou un tiroir ouvert **ne laisse compter
  que ses propres commandes** (celles de la page sont recouvertes par le voile).
- **Un bouton peut être un raccourci de navigation** (« Relevé & facture mensuelle ») : les libellés du ruban sont exclus, et un changement d'écran inattendu rouvre l'écran d'origine.
- **Un état de plus d'une page échouait** : le gabarit PDF plaçait le tableau dans une `Column`, que `MultiPage` ne sait pas couper (voir le commit « fix(impression) »). Corrigé dans `lib/impression/pdf.dart`.
- Les erreurs **asynchrones** de fabrication d'un PDF sont recueillies (`runZonedGuarded`) et notées dans `couverture.json`, jamais jetées au banc.
- Le tampon « SPÉCIMEN » est posé par `tamponner.py` (PyMuPDF), **après** l'écriture : le gabarit d'impression n'est pas touché. Un PDF déjà tamponné n'est pas retamponné.

## Portage depuis le poste de la clinique sœur

Cet outil vient de `apps/poste/tool/specimens` du dépôt SIGH-CBG, adapté à CNT : dossiers de modules et intitulés lus du manifeste de CNT (`noms.dart`, écrits aussi dans `couverture.json`, clé `modules`, d'où
`finaliser.py` les lit : une seule source), aucun nom de personne ni de clinique écrit dans l'outil (les agents et la dénomination se lisent au jeu livré), contrôle d'identité renversé
(`controler.py` exige « NASSIERA » ou « CNT » dans chaque PDF et refuse toute trace de l'autre clinique, ainsi qu'un tiret cadratin dans les fichiers texte engendrés), sortie `presentation/poste/`.
Deux écarts de méthode : le jeu livré de CNT n'a ni avoir, ni donneur, ni inventaire (fiches d'exemple dans `directs.dart`), et une collection déclarée par le magasin mais absente du jeu
est lue vide dans une copie temporaire (`explorateur.dart`, `magasinLivre`) au lieu d'arrêter l'outil.
Les deux pièces **directes** des spécialités de CBG (visite de médecine du travail et sa fiche d'aptitude, consultation de spécialité) sont reprises (`directs.dart` importe `m2/sp_*` : l'outil ne compile que si ce module existe au poste de CNT).
