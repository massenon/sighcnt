# Conformité du poste et du relais de CNT au manuel « Configuration du poste mère et des postes fileuls »

Date : 29/11/2026. Source : le manuel de SIGH-CBG (206 pages, `Manuel-Configuration-Mere-et-Fileuls-SIGH-CBG.pdf`, édition du 26/11/2026, source HTML `docs/manuels/src/configuration/manuel.html`). Ce tableau sert de base au manuel de CNT : une ligne par exigence, avec son état et sa preuve. Aucune valeur de CBG n'y est reprise (nom, adresse, IFU, agents) : tout ce qui est propre à la clinique vient de la configuration de CNT.

L'adresse du relais de production de CNT est `https://sigh.nassieratoo.com`. Elle n'est écrite en dur nulle part dans le code (règle 6) : c'est une valeur de configuration (`config-clinique.json`, clé `relais`, ou réglage de clinique saisi à l'activation de la mère). Elle peut servir d'exemple dans le manuel de CNT.

États : **conforme** (le code de CNT fait déjà ce que dit le manuel) ; **implémenté** (écart comblé dans ce lot) ; **écart voulu** (CNT diffère, décision de la Direction ou de CBG postérieure au manuel, à dire dans le manuel de CNT) ; **non porté** (absent, raison dite) ; **non vérifié** (aucun essai possible ici).

## Ce qui est vérifié, et ce qui ne l'est pas

Vérifié par des essais exécutés le 29/11/2026 (résultats réels) :
- `packages/sync_dart` : `console_exploitation_mere_test` (9), `reinit_archivage_mere_test` + `fenetre_reinit_test` (12), `cle_empreinte_mere_test` (2), `code_appairage_refus_relais_test` (5), `validite_code_appairage_test` (5), `silence_par_poste_e2e_test` (chaîne mère, VRAI relais Laravel `php -S`, SQLite, vrai poste fileul : 1), plus une régression de 18 fichiers existants (supervision, synchro, appairage par le relais seul, demande d'accès, mobiles, hors site, SMS, SMTP) : tous verts.
- `packages/domaine` : `mrb_regles_test`, `adresse_relais_test`, `parametres_test`, `parametres_service_test`, `synchro_sante_test`, `synchro_fileuls_test` : verts après mise à jour des essais.
- `apps/poste` (Flutter) : 207 essais verts sur `mra_ecrans_test`, `mere_b_test`, `mere_indicateurs_clinique_test`, `activation_test`, `activation_relais_test`, `activation_refus_relais_test`, `installation_ecrans_test`, `port_mere_test`, `installateur_reseau_test`, `notifications_appairage_test`, `demande_acces_ecrans_test`, `reprise_poste_ecran_test`, `recuperation_cle_test` ; une passe antérieure a vérifié aussi `console_test`, `console_code_affiche_test`, `mere_c_test`, `mere_sms_test`. `flutter analyze lib` : aucune erreur (la seule erreur de `analyze test`, `hospitalisation_sync_poste_test.dart`, existait avant ce lot).
- `apps/web` : `PanneauCompletTest` (14 essais, dont la carte « SMS du relais ») : verts.
- Mutations rouges, fichier restauré à l'identique (SHA-256 relu) : ordre du journal des opérations, garde `relais_non_configure`, mode par défaut de la réinitialisation, retour d'un appareil silencieux (essai de bout en bout), titre de la carte SMS du relais, code `relais_adresse_de_la_mere`, motif obligatoire de l'archivage : chacune fait échouer l'essai prévu.

NON vérifié : Windows (installateur Inno Setup, règle de pare-feu, tâche planifiée, connexion automatique de session), SQLCipher, deux machines réelles, le débit du réseau de la clinique (estimations du manuel, à relever sur place), un fournisseur de SMS réel, un serveur SMTP réel.

## 1. Principe et données de la clinique

| Section | Exigence du manuel | État | Preuve |
|---|---|---|---|
| 1 | Une mère, des fileuls, un relais web (rôles) | conforme | `apps/poste/lib/core/profil_poste.dart` (identique à CBG) |
| 1.1 | Adresse du relais web = donnée de configuration, jamais en dur | conforme | `apps/poste/lib/core/config_clinique.dart` (clé `relais`), `apps/poste/installer/sigh_poste.iss` (page et `/RELAIS=`) |
| 1.1 | Port de la mère 9000 par défaut, réglé à l'installation | conforme | `apps/poste/lib/core/port_mere.dart` (identique à CBG), `apps/poste/test/port_mere_test.dart` |
| 1.1 | Codes d'appairage : à usage unique, annulables, sans expiration par défaut (`mere.validiteCodeAppairageMinutes` = 0) | conforme | `packages/domaine/lib/src/parametres/definitions_appairage.dart`, `packages/sync_dart/test/validite_code_appairage_test.dart` (copié de CBG, 5 essais verts) |
| 1.1 | « NE JAMAIS FAIRE » : port non ouvert vers Internet, une seule mère, ne pas désinstaller pour mettre à jour | conforme (texte du manuel de CNT) | règle du relais : `apps/web/tests/Feature/MereUniqueTest.php` |
| 1.2 | Installateur : pages relais, rôle, port, réseau (pare-feu, démarrage automatique) | conforme | `apps/poste/installer/sigh_poste.iss` (même code que CBG hors noms), `apps/poste/test/installateur_reseau_test.dart` |
| 1.2 | Options silencieuses `/MERE=1 /PORT=9000 /PAREFEU=0 /DEMARRAGE=0 /RELAIS=https://...` | conforme | `sigh_poste.iss` (paramètres `{param:...}`) ; non exécuté sous Windows |
| 1.2 | Nom du fichier d'installation | écart voulu | le manuel de CBG cite `SIGH_Poste_Setup_0.1.0.exe` : CNT cite son propre nom de fichier (`AppName` = SIGH-CNT Poste) |

## 2. Mettre la clinique en réseau

| Section | Exigence | État | Preuve |
|---|---|---|---|
| 2.1, 2.9 | Réseau local d'abord, relais en secours ; réglage daté `sync.cheminFileul` (les_deux, relais, local) | conforme | `packages/domaine/lib/src/mere/reprise_poste_regles.dart`, `definitions_appairage.dart` ; `packages/sync_dart/test/fileul_relais_e2e_test.dart` |
| 2.9 | Réglages `sync.fenetreRelaisFileul` (20) et `sync.trancheRelaisFileul` (300), valeurs d'attente à valider | conforme | `definitions_appairage.dart` |
| 2.9 | Les scans ne passent que par le réseau local | conforme | `packages/sync_dart/lib/src/fichiers_mere.dart` (route des scans réservée au réseau local) |
| 2.2, 2.3, 2.12, 2.13 | Choix de la machine, adresse fixe, ce qu'on ne sait pas, démarrage de la mère seule (tâche planifiée `--reduit`) | conforme (texte) ; tâche planifiée : non vérifié sous Windows | `sigh_poste.iss` (tâche « SIGH-CNT, poste mère »), `apps/poste/lib/core/lancement_poste.dart` |
| 2.4 | Port de 1024 à 65535, sinon `PORT_INVALIDE`, défaut 9000 ; `PORT_OCCUPE` réessayé chaque minute ; `service_non_demarre` à l'activation | conforme | `core/port_mere.dart`, `mere/activation.dart`, `apps/poste/test/port_mere_test.dart`, `activation_test.dart` |
| 2.4 | Refus `relais_adresse_de_la_mere` quand l'adresse saisie est celle de la mère | implémenté | `packages/domaine/lib/src/mere/adresse_relais.dart` (le code s'appelait `RELAIS_EST_CE_POSTE`), tests `packages/domaine/test/adresse_relais_test.dart`, `apps/poste/test/activation_test.dart` |
| 2.5 | Écran « Réseau local » : port et source, service (à l'écoute, n'écoute pas, machine seule), tableau des adresses avec origine et Copier, test depuis la machine, carte pare-feu | conforme | `apps/poste/lib/modules/mere/mrc_plateforme.dart` (diff de 2 lignes avec CBG : le nom de la règle) |
| 2.5 | Refus `PORT_INCONNU`, `AUCUNE_ADRESSE_RESEAU`, `mere_injoignable` | conforme | `mrc_plateforme.dart`, `mrc_sources.dart` |
| 2.6 | Règle de pare-feu « SIGH-CNT, poste mère (port N) », entrante, TCP, profil Privé, supprimée à la désinstallation | conforme ; non vérifié sous Windows | `sigh_poste.iss`, `mrcNomReglePareFeu` |
| 2.7 | Route publique `GET /acces/cle` (empreinte de la clinique, aucun secret) | conforme | `packages/sync_dart/lib/src/demande_acces.dart` |
| 2.8 | Poste fileul : adresse du relais écrite par l'installateur ; clé `mere` préposable ; empreinte vérifiée (`CLINIQUE_NON_RECONNUE`) ; `CLINIQUE_INJOIGNABLE` ; `ADRESSE_CLINIQUE_ABSENTE` | conforme | `core/config_clinique.dart`, `core/demande_acces_poste.dart`, `apps/poste/test/demande_acces_ecrans_test.dart` |
| 2.10 | Débits du réseau (estimations, à relever sur place) | texte seul | rien à coder ; à reprendre dans le manuel de CNT avec « à vérifier sur place » |
| 2.11 | Tableau de dépannage : `mere_injoignable`, `mere_ne_repond_pas`, messages de « Rejoindre », `code_expire`/`code_utilise`/`code_invalide`, `relais_adresse_de_la_mere`, `service_non_demarre`, `PORT_OCCUPE`, `PORT_INVALIDE`, `PORT_INCONNU`, `AUCUNE_ADRESSE_RESEAU`, `relais_injoignable` | conforme | `packages/sync_dart/lib/src/fileul.dart`, `core/service_installation.dart`, `mere/activation.dart` |

## 3. Poste mère et installation

| Section | Exigence | État | Preuve |
|---|---|---|---|
| 3.2 | « Installation du poste » (deux boutons), création de l'administrateur, code de secours de 25 caractères affiché une fois (Copier, Imprimer, case « J'ai rangé ce code en lieu sûr ») | conforme | `apps/poste/lib/modules/auth/ins_ecrans.dart`, `installation_ecrans_test.dart` |
| 3.3 | Connexion, mot de passe administrateur perdu (code de secours consommé, nouveau code), écran verrouillé après 15 minutes par défaut | conforme | `modules/auth/acc_ecrans.dart`, `donnees/verrou_secours_poste.dart` |
| 3.4 | Assistant « Configurations à faire avant l'utilisation » : 4 étapes détectées, « Faite », étapes suivantes grisées avec la raison, icône « liste de contrôle » | conforme | `core/service_assistant.dart`, `modules/auth/ins_modale.dart` |
| 3.4 | L'assistant écoute le magasin (détection relancée à chaque écriture d'une collection suivie, fenêtre fermée) | non porté | CBG : `core/service_assistant.dart` (`_suivreMagasin`) ; CNT détecte à l'ouverture et toutes les deux secondes fenêtre ouverte. À reprendre |
| 3.5 | Activer la mère : adresse du relais, secret (32 caractères), clé de clinique (16 caractères), nom du poste ; activation atomique ; refus nommés | conforme | `mere/activation.dart`, `activation_test.dart`, `activation_relais_test.dart` |
| 3.5 | Textes des refus : relais muet (« Le relais n'a pas répondu : l'activation exige de le joindre (une seule mère par clinique)... »), site qui n'est pas le relais (`relais_refuse`), secret refusé | implémenté | `mere/activation.dart` ; essai `apps/poste/test/activation_refus_relais_test.dart` |
| 3.5 | Mère déjà déclarée : `mere_deja_active` (nom, bat encore ou non), `mere_vivante`, « Remplacer la mère » avec confirmation du nom (`confirmation_remplacement_invalide`), journal du relais (`mere_remplacee`, `mere_remplacement_refuse`) | conforme | `mere/activation.dart`, `apps/web/app/Http/Controllers/RelaisController.php`, `apps/web/tests/Feature/MereUniqueTest.php` |
| 3.5 | Reporter l'activation, puis « Activer maintenant » | conforme | `core/service_assistant.dart` |
| 3.6 | Étape 2 : huit écrans (papier à en-tête, paramètres fiscaux, modules, tarifs, natures de facture, comptables, MECeF, rôles), « Configurée », « Vérifiée », « Validée / À valider » | conforme (structure) ; valeurs propres à CNT | `core/service_assistant.dart` |
| 3.6 | Valeurs du jeu livré citées par le manuel (IFU, RCCM, adresse) | écart voulu | ce sont celles de CBG ; le manuel de CNT cite celles de CNT (IFU 3201642748214, RCCM RB/NAT/2016-B-268, voir CLAUDE.md) |
| 3.7 | Étape 3 : un compte par agent, deux administrateurs actifs ayant un mot de passe pour clore ; refus « Un second administrateur est obligatoire » | conforme | `core/service_installation.dart` |
| 3.8 | Étape 4 : détectée dès qu'un appareil est appairé ; « Clore l'assistant » (journalisé, l'icône disparaît) | conforme | `core/etat_installation.dart` (identique à CBG) |
| 3.9 | Code d'appairage : 8 caractères, un seul usage | conforme | `packages/sync_dart/lib/src/mere.dart` (`codeAppairage`) |
| 3.9 | **Appairer un poste** : nom, **utilisateur système** (ou « Poste partagé »), **profil du poste partagé** (rôle de la matrice, un rôle archivé est refusé), « Générer le code » | implémenté | `apps/poste/lib/modules/mere/mra_affectation.dart` ; mère : `profilPoste` dans `packages/sync_dart/lib/src/mere.dart` ; essais `packages/sync_dart/test/code_appairage_refus_relais_test.dart` (profil fixé, `profil_invalide`, profil daté à la modification) |
| 3.9 | **Durée de validité du code choisie à l'émission** | écart voulu | la route de la mère l'accepte (`validite_min`, bornée par la définition, `validiteChoisieMs`) ; la FENÊTRE ne propose plus le champ : CBG l'a retiré le 29/11/2026 (décision de la Direction de CBG, code sans expiration par défaut, durée réglée dans les paramètres de la clinique). Le manuel de CBG (26/11) est antérieur. À faire trancher par la Direction de CNT |
| 3.9 | Fenêtre « Code d'appairage » : code, validité annoncée par la mère (« À usage unique, valable N minutes » ou « sans expiration »), Copier, Imprimer (fiche A4), Fermer ; le code ne se réaffiche pas | implémenté | `mere/console.dart`, `modules/mere/mra_supervision.dart` (`_afficherCode`), `repPhraseValiditeCode` du domaine ; `apps/poste/test/mra_ecrans_test.dart` (version de CBG, adaptée) |
| 3.9 | Fenêtre « Le code n'a pas été lu » : Réémettre un code (l'ancien est annulé), `code_non_affiche` | conforme | `modules/mere/affichage_code.dart`, `apps/poste/test/console_code_affiche_test.dart` |
| 3.9 | **Refus d'émission d'un code de téléphone** : `relais_non_configure` (aucun code créé), `relais_injoignable` / `relais_refuse_code` (le code jamais émis est annulé, motif au registre, aucun téléphone ne peut l'utiliser), fenêtre « Le code du téléphone n'a pas été émis » avec code, motif, geste | implémenté | mère : `codeMobile` de `packages/sync_dart/lib/src/mere.dart` ; fenêtre : `afficherRefusEmissionCode` de `mra_affectation.dart` ; essais `code_appairage_refus_relais_test.dart` (3 refus nommés, code annulé et non effacé) |
| 3.9 | Appairer un mobile : profil, fonction, service obligatoire pour « Mon service » (`SERVICE_REQUIS`), clé par groupes de 4 (chasse fixe, chiffres en bleu, zéro barré), QR (code, clé, adresse du relais) | implémenté (affichage de la clé et QR) ; conforme (service requis) | `kit/qr_code.dart` (`CleLisible` ajouté), `mra_supervision.dart` ; `apps/poste/test/mra_ecrans_test.dart` ; `SERVICE_REQUIS` : `packages/domaine/lib/src/mobile/mob_service.dart` |
| 3.9 | Profil « Direction » (téléphone de la Direction) | conforme | `mere/console.dart` (`mobProfilDirection`) |
| 3.9 | Poste hors du bâtiment (par le relais seul) : clé d'appairage de 44 caractères une fois, adresse du relais ; « Clé hors du bâtiment » | conforme | `modules/mere/mra_supervision.dart` (`_cleHorsBatiment`), `packages/sync_dart/test/appairage_relais_seul_e2e_test.dart` |
| 3.9 | Tourner la clé d'un poste (geste `gerer_appairage`, journal d'appairage, cloche) | conforme | route `/admin/appareil/tourner-cle` ; bouton « Tourner la clé » (poste relié au relais) |
| 3.9 | Changer de relais (éprouve le nouveau relais ; appareils « À réappairer » ; redémarrer le service) | conforme | `mra_supervision.dart` (`_changerRelais`), `mere.dart` (`changerRelais`) |
| 3.9 | **Tableau des appareils** : 7 colonnes par défaut (Appareil, Type, Utilisateur système, Profil et fonction, État, Dernier échange, Retard), menu « Colonnes » (Code émis le, Appairé le, Première connexion, Mot de passe défini, Échéance ou motif, Chemin, Horloge, Version), « Exporter » ; états (Code émis, Appairé, Révoqué, Bloqué, Silencieux, À réappairer, Code annulé avec son motif) | implémenté | `modules/mere/mra_supervision.dart` ; mère : `/admin/etat` rend désormais `service`, `version`, `profil_version` et la colonne `appareils.version` (format des données annoncé, `x-sigh-format`) ; essai `apps/poste/test/mra_ecrans_test.dart` |
| 3.9 | Quatre indicateurs : Appareils actifs, Postes fileuls, Mobiles, Codes en attente ; horloge qui dérive de plus de 2 minutes nommée | implémenté | `mra_supervision.dart` |
| 3.9 | Poste fileul : « Rejoindre une clinique » : adresse prérempli `http://`, **« Code d'appairage ou de reprise »** (minuscules acceptées), refus nommés (adresse invalide, code expiré / déjà servi / inconnu, mère injoignable, refus de la mère) | implémenté (libellé) ; conforme (refus) | `modules/auth/ins_ecrans.dart` ; textes : `core/service_installation.dart` |
| 3.9 | Écran « Réception de la configuration », « Poste rattaché », « Aller à la connexion » | conforme | `ins_ecrans.dart` |
| 3.9 | Demande d'accès (relais seul ou réseau local) : approbation, refus avec motif, blocage de l'expéditeur, cloche, alerte réglable, geste `gerer_appairage`, confirmation renforcée pour un rôle à privilèges élevés | conforme (autre chantier) | `modules/mere/mrd_demandes_acces.dart`, `packages/sync_dart/lib/src/demande_acces.dart`, `apps/poste/test/demande_acces_ecrans_test.dart` |
| 3.9 | Durée de validité d'une demande d'accès (72 h dans le manuel) | écart voulu | décision du 29/11/2026 : une demande n'expire jamais (« Sans limite », `mrd_demandes_acces.dart`) |
| 3.9 | Révoquer (motif obligatoire, données du poste gardées), Renvoyer vers tous, Débloquer | conforme | `mra_supervision.dart` |
| 3.9 | Réapparier un téléphone (« demandez un nouveau code qui nomme votre service »), `EXECUTANT_INCONNU`, `PUBLICATION_SUSPENDUE` | conforme (mère) ; écran du téléphone non revérifié | `packages/sync_dart/lib/src/mere.dart` ; `apps/mobile/lib/ui/appairage.dart` |
| 3.9 | Réattribuer un poste fileul à un autre utilisateur (code de première connexion à usage unique, l'ancien compte quitte le poste) | **non porté** | la mère ne l'émet pas (`emettreCodeReattribution` de CBG absent), le poste ne l'applique pas (`appliquerCodePremiereConnexion`, `surReattribution` de `core/service_installation.dart` de CBG). Chantier à part : rattachement |
| 3.9 | Remplacer un fileul : code de reprise, plages et baux passés, ancien poste révoqué, refus `appareil_inconnu`, `deja_repris`, `numero_hors_plage` | conforme (autre chantier) | `modules/mere/mrd_reprise_poste.dart`, `reprise_poste_regles.dart` |
| 3.10 | Domaine « Poste mère » : 27 écrans en cinq rangées | conforme | `apps/poste/assets/donnees/manifeste.json` : 28 écrans `mere-*` (CBG en a 26 ; CNT garde `mere-demandes-acces` et `mere-synchronisation`) |

## 3.11 à 3.15 : les écrans de la mère

| Écran | Exigence | État | Preuve |
|---|---|---|---|
| Supervision | Santé, époque, opérations, retard vers le relais ; contrôles ; « Sauvegarder maintenant », « Actualiser » | conforme | `modules/mere/mrb_*.dart`, `packages/sync_dart/lib/src/supervision.dart` |
| Synchronisation | Fileuls et téléphones jugés par des seuils réglés en base : `mere.synchroHistoriqueJours` 90 (30 à 365), `synchroIntervalleReleveMinutes` 10, `synchroMereEnRetardMinutes` 2, `synchroMereSilencieuseMinutes` 5, `synchroMobileEnRetardHeures` 12, `synchroMobileSilencieuxHeures` 48, `synchroBoiteEnveloppesMax` 200, `synchroFileulJamaisVuJours` 1 ; changements d'état au journal technique (source « synchro »), historique purgé | conforme | `packages/domaine/lib/src/parametres/definitions_synchro.dart`, `packages/sync_dart/lib/src/synchro_sante.dart` (identique à CBG), `packages/sync_dart/test/synchro_sante_test.dart` |
| Reprise d'un poste | trois indicateurs, tableau, « Générer un code de reprise » | conforme (autre chantier) | `mrd_reprise_poste.dart` |
| Conflits et doublons | Garder A, Garder B, « Ce n'est pas un doublon » | conforme | `modules/mere/mra_exploitation.dart` |
| « À traiter » consolidé | « non disponible » tant que la mère n'a pas de route pour lire les refus | conforme | `mra_exploitation.dart` (même état que CBG) |
| **Journal des opérations** | Séquence, appareil, type, collection, famille, fiche ; 4 filtres (Appareil, Collection, Famille, Période) appliqués par la mère ; « Opérations plus anciennes » (100 par page) ; « n opération(s) affichée(s) sur N » ; jamais le contenu | implémenté | route `GET /admin/operations` (`packages/sync_dart/lib/src/console_exploitation.dart`), écran `mra_exploitation.dart` ; essai `packages/sync_dart/test/console_exploitation_mere_test.dart` (filtres, pagination, contenu jamais rendu) |
| **Plages de numéros et baux de stock** | Plages par appareil, série, codes reçus, restants « au plus » ; baux (alloué, consommé, restant, stock de la mère, disponible hors baux, état) ; « non disponible » plutôt que zéro | implémenté, avec une limite | route `GET /admin/plages-baux` ; LIMITE : la table `plages` de CNT ne garde pas l'année, donc « Codes reçus » et « Restants » se disent « non disponible » (aucun compte inventé) ; baux complets. Essai `console_exploitation_mere_test.dart` |
| **Lots de tournée (mobiles)** | Appareil, dossiers (+ catalogue), déposé le (« non disponible » pour un lot ancien), expire le, remis au relais (Oui, En attente), saisies remontées (le retour) ; « Composer un lot » | implémenté | route `GET /admin/lots` ; le lot porte désormais sa date et sa séquence de dépôt (`pont.lot`, clés `le` et `seq`) ; essai `console_exploitation_mere_test.dart` |
| Journal technique | niveau, source, message ; filtres, recherche, « Exporter » ; lecture seule | conforme | `mrb_journal.dart` |
| Sauvegardes et restauration | 3 indicateurs, 3 onglets, « Sauvegarder maintenant », « Vérifier la dernière » ; sauvegarde chiffrée, 7 gardées | conforme | `mrb_sauvegardes.dart` |
| Clé de clinique | Empreinte SHA-256 (8 premiers), copie papier attestée (Détenteur, Scellé n°, Contrôlé par), QR de téléphone, « Faire tourner la clé » | implémenté (empreinte) | `GET /admin/cle/empreinte` ajoutée (`mere.dart`), lue par `mrb_source.dart` ; essai `packages/sync_dart/test/cle_empreinte_mere_test.dart` (la clé ne sort jamais) |
| Restaurer la clé | texte de la copie papier ou fichier `.cle`, empreinte du scellé, `EMPREINTE_DIFFERENTE` | conforme (autre chantier) | `mrd_cle_restauration.dart`, `apps/poste/test/recuperation_cle_test.dart` |
| Intégrité et altérations | appareils bloqués, Débloquer, Révoquer, fenêtre du comptage = réglage `mere.fenetreJournalAlterationsJours` (30) | implémenté | `mrb_integrite.dart`, `definitions_synchro.dart` |
| **Réinitialisation de production** | défaut ARCHIVE (rien n'est supprimé, l'époque ne bouge pas), motif obligatoire, nom de la clinique à l'identique, second profil, sauvegarde préalable ; fenêtre réglable `mere.fenetreReinitMinutes` (30, de 1 à 120) ; « Suppression physique » = porte distincte, confirmation explicite | implémenté | `reinitialiser` de `mere.dart` (avant : vidage physique par défaut, contraire à RG-14) ; écran `mrb_reinit.dart` ; essais `packages/sync_dart/test/reinit_archivage_mere_test.dart` (7) et `fenetre_reinit_test.dart` |
| Relais en ligne | Liaison, dernier battement, retard de réplication, enveloppes au relais ; « Tester la liaison » ; « Faire tourner le secret » | implémenté (battement et test) | `mrb_source.dart` (`dernierBattement`, `testerLiaison` branchés sur `/admin/synchro/...`) |
| Indicateurs publiés | aperçu, dernier envoi, interrupteur, fréquence | conforme | `mrb_indicateurs.dart`, `mere_indicateurs_clinique_test.dart` |
| Passerelle SMS, Journal des envois SMS | interrupteur fermé par défaut, plafond, journal avec numéro masqué | conforme (conception propre à CNT) | `mrb_sms.dart` ; CNT relève les statuts par `/admin/sms/manuel/*` |
| Service et démarrage | Mode, Service (En marche, Arrêté, Démarré ne répond pas), Démarrage automatique, Port ; Arrêter proprement, Redémarrer, Désactiver le mode mère (secret demandé, avertissement si le relais ne libère pas la place) | conforme | `mrc_plateforme.dart`, `mere/activation.dart` |
| Base de données locale, Planificateur, Notifications serveur | indicateurs, « non disponible » avec motif, « Exécuter » refusé en le disant | conforme | `mrc_*.dart` |
| Cycle de vie | Assistant de première mise en service (5 étapes), Mises à jour et compatibilité, Import de migration | conforme ; carte « Préparer la mise à jour » : voir 3.17 | `mrc_cycle.dart` |
| Garde d'accès | Écrans de la mère réservés à l'administrateur système et à la DAF, par le geste `systeme_administrer` (jamais un nom de rôle) | implémenté | `mrc_commun.dart`, `mrc_cycle.dart`, `mrc_exploitation.dart` (avant : liste de rôles `mrcRolesAdmin`) |
| Nom de la clinique exigé à la confirmation de la réinitialisation | une seule source, `IdentiteClinique.confirmationReinit` (avant : le littéral `NASSIERA TOO` écrit à la mère ET au poste) | implémenté | `packages/domaine/lib/src/impression/identite.dart`, `mere.dart` (`_clinique`), `mrb_source.dart` (`nomClinique`) |
| Indicateurs publiés | la version du protocole publiée est celle du moteur (`versionProtocole`), jamais « non disponible » | implémenté | `mrb_indicateurs.dart`, `apps/poste/test/mere_b_test.dart` |
| Code d'un téléphone affiché même si la console est reconstruite pendant l'attente du relais (reprise R92) | conservé dans la console reprise de CBG | conforme | `apps/poste/lib/mere/console.dart`, `apps/poste/test/console_code_affiche_test.dart` |
| Bandeaux explicatifs | Aucun bandeau « règle » en tête des écrans de la mère (Direction de CBG, 24/11/2026) | implémenté | `mra_commun.dart`, `mrb_journal.dart`, `mrb_relais.dart`, `mrb_sauvegardes.dart`, `mrb_cle.dart`, `mrb_integrite.dart` |

## 3.16 Les envois : relais, SMS, courriel

| Exigence | État | Preuve |
|---|---|---|
| Vérifier la liaison avec le relais (4 cartes, test, derniers échanges) | conforme | `mrb_relais.dart` |
| Relais : carte « SMS du relais » sur la page « Comptes superadmin » (compteurs de SMS en file puis envoyés, pilote en service, paramètres manquants, plafond, jamais un numéro ni un texte) | implémenté | `apps/web/app/Livewire/Panneau/Superadmin.php`, `resources/views/livewire/panneau/superadmin.blade.php` ; essai `apps/web/tests/Feature/Panneau/PanneauCompletTest.php` (la carte ne montre ni le numéro ni le texte) |
| Pilote « journal » (démonstration) du relais qui n'envoie rien | écart voulu | CNT n'a pas de pilote de démonstration : un fournisseur (Twilio, Vonage) ou « non configurée » ; le manuel de CNT le dit |
| Courriel de test : « Message de test envoyé », étapes (connexion, salutation, chiffrement, authentification, expéditeur, destinataire, envoi), échec nommé par son étape ; côté relais, page Paramètres | conforme | `apps/web/app/Relais/ReglagesSmtp.php`, `packages/sync_dart/lib/src/smtp.dart`, `apps/web/resources/views/livewire/panneau/parametres.blade.php` |

## 3.17 Procédures d'exploitation

| Procédure | État | Preuve |
|---|---|---|
| Désactiver le mode mère (secret demandé, place libérée au relais, avertissement sinon) | conforme | `mere/activation.dart` (`desactiver`, `oublierRelais`) |
| Sauvegarder la mère (locale chiffrée, copie hors site, export portable `.sghx`) | conforme (export portable : écran propre à CNT) | `mrb_sauvegardes.dart`, `packages/sync_dart/lib/src/horssite_mere.dart` ; la sauvegarde quotidienne attend maintenant le réglage `mere.delaiSauvegardeQuotidienneHeures` (20 h) au lieu d'un littéral |
| Restaurer la mère après une panne (copie hors site, dossier neuf, `BLOC_ALTERE`, `BLOC_MANQUANT`, `MANIFESTE_ALTERE`) | conforme | `packages/sync_dart/lib/src/sauvegarde_horssite.dart`, `horssite_mere_test.dart` |
| Remplacer une clé de clinique perdue | conforme (autre chantier) | `mrb_cle.dart`, `mrd_cle_restauration.dart` |
| Mettre à jour le logiciel : « Préparer la mise à jour », fichier d'autorisation de 4 h, l'installateur refuse sans lui (« Mise à jour BLOQUÉE », `AUTORISATION_ABSENTE`, `AUTORISATION_EXPIREE`, `AUTORISATION_ILLISIBLE`), geste `maj_lever_blocage`, `SCHEMA_PLUS_RECENT`, `META_ILLISIBLE` | **écart** | CNT a son propre service testé (`ServiceMiseAJour`, écran `m14-mise-a-jour`, geste `lancer_mise_a_jour`, refus `MAJ_SANS_SAUVEGARDE`, `DONNEES_PLUS_RECENTES`). Il n'écrit pas de fichier d'autorisation et l'installateur n'en exige pas : non porté. À faire trancher par la Direction (une garde à l'installateur est un changement de comportement non vérifiable ici sans Windows) |
| Mettre la clinique en production : archiver le jeu de démonstration | implémenté | voir « Réinitialisation de production » |
| Livraison « sans jeu » (build sans données de démonstration, `SIGH_JEU=aucun`) | non porté | `LivraisonJeu` de CBG absent ; la carte d'archivage est toujours visible à CNT |

## 4 à 7. PowerShell, fileul de A à Z, dépannage, liste de contrôle

| Exigence | État | Preuve |
|---|---|---|
| Commandes `ipconfig`, `netstat -ano \| findstr :9000`, `Get-NetFirewallRule`, `Test-NetConnection` | texte | rien à coder ; les résultats montrés par CBG (serveur « SERVEUR C », 192.168.1.64) sont ceux de CBG : le manuel de CNT montre ceux de son serveur, relevés sur place |
| Fileul de A à Z (8 étapes), dépannage (6 lignes), liste de contrôle (7 cases) | texte | à rédiger avec les valeurs de CNT |

## Graines propres à la clinique (installateur de CBG)

L'installateur de CBG pose deux fichiers de graine (`donnees-editeur.json`, `donnees-agents.json`) : les coordonnées de l'éditeur et les agents de CBG. Non portés : ils sont propres à la clinique ; CNT a ses agents et ses coordonnées d'éditeur dans sa propre configuration.

## Décisions à faire valider par la Direction de CNT

1. Durée de validité du code choisie à l'émission : champ retiré de la fenêtre par CBG le 29/11/2026, à rétablir ou non à CNT.
2. Garde de l'installateur lors d'une mise à jour (autorisation écrite par « Préparer la mise à jour ») : à adopter ou non, le service `ServiceMiseAJour` de CNT couvrant déjà le contrôle de la sauvegarde.
3. Réattribution d'un poste fileul à un autre utilisateur : à planifier (mère, pont, poste).
4. Plages de numéros par année : la table `plages` de CNT n'a pas de colonne d'année, d'où « non disponible » pour les restants.
5. Exemples d'adresse de relais dans l'interface et les tests : plusieurs textes de CNT citent encore `sighcnt.nassieratoo.com`, qui n'est pas l'adresse de production `https://sigh.nassieratoo.com` ; à unifier sur une valeur de configuration.
