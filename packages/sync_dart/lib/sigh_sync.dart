/// Moteur de synchronisation SIGH-CNT : poste mère, poste fileul, mobile.
library;

export 'src/commun.dart' show arg, uuid7, Err, delaiReponseDefautMs, versionProtocole;
export 'src/synchro_sante.dart' show etatSynchronisationMere, releverSynchronisation, liaisonRelaisMere, demanderSynchroFileuls;
export 'src/demande_acces.dart' show DemandesAccesMere, DemandeAccesLocale, ClientDemandeAcces, RefusDemandeAcces, PaireAcces, accesEmpreinteLisible, accesNormaliserEmpreinte, accesKid, accesVersion, accesNormaliserAdresse, accesAdresseValide, accesOrigineRelais, accesJetonSuivi;
export 'src/mere.dart' show Mere, ConfigMere, collectionsFichiersJamaisMobile, familles;
export 'src/fichiers_mere.dart' show FichiersMere, chargerMatriceRbac;
export 'src/fileul.dart' show Fileul, ConfigFileul, CanalRelaisFileul;
export 'src/mobile.dart' show Mobile, ConfigMobile;
export 'src/pair.dart' show FileulPair, ConfigPair, delaiReponsePairDefautMs;
export 'src/sms_mere.dart' show SmsMere, ErreurSms, collectionsSmsSurveillees;
export 'src/indicateurs_clinique.dart' show PublicationIndicateurs;
export 'src/smtp.dart' show ConfigSmtp, EtapeSmtp, ResultatSmtp, envoyerSmtp;
export 'src/stockage_fichiers.dart' show StockageFichiers, ErreurFichier, FichierRange, MetaFichier, EtatLocalFichier;
// La sauvegarde, le contrôle et la restauration des fichiers numérisés d'un poste (lot D5, étape 7) : copie incrémentale vérifiée, jamais tournante, destination jamais créée.
export 'src/sauvegarde_fichiers.dart'
    show
        dossierSauvegardeFichiers,
        cheminSousOuEgal,
        verifierDestinationSauvegarde,
        sauvegarderFichiers,
        controlerSauvegardeFichiers,
        restaurerFichiers,
        RapportSauvegardeFichiers,
        RapportControleSauvegarde,
        RapportRestaurationFichiers;
// La sauvegarde hors site (lot 5, ADR-0007) : blocs opaques chiffrés par la clé de la clinique, relais web ou dossier distant monté, restauration vérifiée avant d'écrire.
export 'src/sauvegarde_horssite.dart'
    show
        ErreurSauvegarde,
        BlocScelle,
        ChiffreurSauvegarde,
        DestinationSauvegarde,
        DestinationRelais,
        DestinationDossier,
        ElementASauver,
        ElementIllisible,
        IndexBlocs,
        ResultatDepot,
        ResultatRestauration,
        sauvegarderHorsSite,
        restaurerHorsSite,
        controlerHorsSite;
