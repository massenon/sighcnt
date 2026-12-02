# Moteur OCR local Tesseract (parité avec la clinique sœur, 30/11/2026)

Demande de la Direction : « ajouter l'OCR au projet ». Le texte médical ne quitte jamais la clinique : le moteur est un exécutable local lancé en processus par le poste, aucun service externe.

## Provenance et licence

- Moteur : Tesseract 5.4.0.20240606, build Windows de la communauté UB Mannheim (`tesseract-ocr-w64-setup-5.4.0.20240606.exe`, SHA-256 `c885fff6998e0608ba4bb8ab51436e1c6775c2bafc2559a19b423e18678b60c9`), licence Apache 2.0. Ses DLL (Leptonica, ICU, etc.) sont dans le même dossier.
- Données de langue : `tessdata_fast` 4.1.0, `fra.traineddata` (SHA-256 `ced037562e8c80c13122dece28dd477d399af80911a28791a66a63ac1e3445ca`) et `eng.traineddata` (SHA-256 `7d4322bd2a7749724879683fc3912cb542f19906c83bcc1a52132556427170b2`), licence Apache 2.0.
- Le dossier `apps/poste/installer/ocr/` (165 Mo) n'est jamais versionné. Il a été copié le 30/11/2026 depuis `C:\Projects\sighcbg\apps\poste\installer\ocr` (produit par le même script) ; le script `tools/ocr/telecharger-tesseract.mjs` (`--verifier` sans réseau, sinon téléchargement avec empreintes épinglées, 7-Zip requis) le reconstruit.

## Comportement

- `build_windows.bat` prépare le dossier (étape après le runtime Visual C++) ; `SIGH_OCR=aucun` construit un installateur sans moteur. `sigh_poste.iss` copie `installer\ocr` sous `{app}\ocr`.
- Au démarrage, `OcrPoste.detecterTesseract()` cherche `{app}\ocr\tesseract.exe` (ou la variable `SIGH_OCR_TESSERACT`). Absent : la raison est dite à l'écran « Lecture des scans (OCR) », la lecture reste désactivée, aucun texte n'est inventé.
- Défaut de poste (à valider par la Direction) : sans réglage posé (aucune version datée `ocr.*`) et moteur détecté, la lecture est active. Un réglage de la clinique (geste réservé, motif, version datée) l'emporte, y compris pour désactiver. Le texte lu par machine est toujours « à vérifier » ; la correction signée reste le geste réservé `corriger_texte_ocr`.
- Sortie TSV demandée par `-c tessedit_create_tsv=1` : l'archive embarquée n'a pas `tessdata/configs`, la configuration nommée `tsv` échoue (« Can't open tsv »).

## Non vérifié

Exécution dans l'installateur construit, sous un poste Windows neuf, charge, qualité sur de vrais scans de la clinique.
