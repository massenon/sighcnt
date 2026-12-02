<?php

return [
    /*
    | Le RELAIS est opaque : il ne détient AUCUNE clé. Ce secret n'authentifie que la mère de la clinique auprès
    | du relais (déposer dans les boîtes, relever les enveloppes des mobiles, révoquer). À poser dans .env.
    */
    'secret_mere' => env('RELAIS_SECRET_MERE', ''),

    // Crochet du BANC : honoré seulement quand les crochets du banc sont ouverts (RELAIS_BANC). En production, le silence qui lève l'alerte « battement » est le réglage en base « mère silencieuse »
    // (Reglages::seuilBattementMs, 5 minutes par défaut, borné) : jamais cette constante.
    'seuil_battement_ms' => (int) env('RELAIS_SEUIL_BATTEMENT_MS', 300000),

    // Crochets réservés au banc d'essai (altérer / retirer une enveloppe). JAMAIS en production.
    'banc' => (bool) env('RELAIS_BANC', false),

    // Crochet du BANC (alerte de silence par poste, 24/11/2026) : honoré seulement quand les crochets du banc sont ouverts (RELAIS_BANC). En production, les délais sont les
    // réglages DATÉS par type d'appareil (App\Relais\Synchro\Silences, page Alertes du panneau), jamais cette valeur.
    'silence_ms_banc' => (int) env('RELAIS_SILENCE_MS_BANC', 0),

    // Lot 5 (ADR-0007) : le dossier des blocs opaques de la sauvegarde hors site (sur disque, jamais en base). Les limites (quota, etc.) sont EN BASE, réglables au panneau.
    'sauvegardes_dir' => env('RELAIS_SAUVEGARDES_DIR', storage_path('app/sauvegardes')),

    // ADR-0010 (postes fileuls par le relais) : les BOÎTES d'appareil (`vers_mere`, `vers_mobile`) ont une taille maximale d'enveloppe et un quota d'octets en attente (non accusés) ;
    // le nettoyage planifié `relais:nettoyer` retire ce que la mère a ACCUSÉ et qui est plus vieux que la rétention. Le journal de la mère, les journaux pair et les copies ne sont jamais
    // bornés ni nettoyés. Valeurs d'attente, à ajuster à l'hébergement (taille maximale d'une requête : `post_max_size` de PHP).
    'enveloppe_octets_max' => (int) env('RELAIS_ENVELOPPE_OCTETS_MAX', 4194304),
    'quota_boite_octets' => (int) env('RELAIS_QUOTA_BOITE_OCTETS', 67108864),
    'retention_boites_jours' => (int) env('RELAIS_RETENTION_BOITES_JOURS', 7),
    // Demande d'accès par le relais : taille maximale (octets) du CORPS d'une requête du canal d'accès, refusée sans être décodée. Les bornes de gestion (validité,
    // plafond des demandes en attente, cadence par adresse, taille du chiffré) sont les réglages datés de la MÈRE, publiés avec sa clé : jamais ici. Rétention après échéance ou
    // clôture : `retention_boites_jours` (nettoyage `relais:nettoyer`).
    'acces_corps_octets_max' => (int) env('RELAIS_ACCES_CORPS_OCTETS_MAX', 16384),
    // Fenêtre (jours) des échecs de dépôt et des renvois montrés au panneau (Boîtes, Synchronisation).
    'echecs_jours' => (int) env('RELAIS_ECHECS_JOURS', 7),
    // Limitation des tentatives par minute (blocage temporaire journalisé) : codes d'appairage, dépôts et relèves d'un appareil (la mère n'est pas limitée).
    'debit_appairage_par_minute' => (int) env('RELAIS_DEBIT_APPAIRAGE_PAR_MINUTE', 10),
    'debit_appareil_par_minute' => (int) env('RELAIS_DEBIT_APPAREIL_PAR_MINUTE', 600),

    /*
    | Lot SMS-R (ADR-0008) : la passerelle SMS. Les IDENTIFIANTS du fournisseur ne vivent que dans le .env (RELAIS_SMS_*), jamais en base, jamais dans le dépôt, jamais rendus par une route ou par le panneau
    | (qui dit seulement « défini » ou « non défini »). Les limites (plafond du jour, tentatives, péremption, conservation) sont EN BASE (relais_meta, clés reglage.sms.*), réglables au panneau.
    */
    'sms' => [
        'fournisseur' => env('RELAIS_SMS_FOURNISSEUR', 'twilio'),
        'expediteur' => env('RELAIS_SMS_EXPEDITEUR', ''),
        'twilio_sid' => env('RELAIS_SMS_TWILIO_SID', ''),
        'twilio_token' => env('RELAIS_SMS_TWILIO_TOKEN', ''),
        'vonage_key' => env('RELAIS_SMS_VONAGE_KEY', ''),
        'vonage_secret' => env('RELAIS_SMS_VONAGE_SECRET', ''),
        // Jour du plafond : l'heure du Bénin.
        'fuseau' => env('RELAIS_SMS_FUSEAU', 'Africa/Porto-Novo'),
    ],

    // Tableau de bord de la clinique (ADR-0007 de CBG) : indicateurs agrégés NON nominatifs publiés par la mère, sur interrupteur ouvert côté poste.
    // Nombre d'instantanés conservés (les plus anciens sont purgés à chaque réception).
    'indicateurs_clinique_max' => (int) env('RELAIS_INDICATEURS_CLINIQUE_MAX', 500),
    // Plancher de l'alerte « instantané trop ancien » : l'alerte se lève au-delà du plus grand de ce seuil et de trois fois l'intervalle observé.
    'seuil_indicateurs_clinique_ms' => (int) env('RELAIS_SEUIL_INDICATEURS_CLINIQUE_MS', 3600000),
    // Taille maximale du corps d'un instantané (octets) : un instantané est petit, un corps volumineux est refusé sans être lu.
    'indicateurs_clinique_octets_max' => (int) env('RELAIS_INDICATEURS_CLINIQUE_OCTETS_MAX', 16384),

    // Conservation du journal d'audit (jours). Les enveloppes ne sont JAMAIS purgées par le relais.
    'retention_audit_jours' => (int) env('RELAIS_RETENTION_AUDIT_JOURS', 365),

    // Espace disque libre (en %) sous lequel l'alerte « disque » se lève.
    'seuil_disque_pct' => (int) env('RELAIS_SEUIL_DISQUE_PCT', 10),

    // Silence du cron (schedule:run) au-delà duquel l'alerte « cron » se lève.
    'seuil_cron_ms' => (int) env('RELAIS_SEUIL_CRON_MS', 300000),

    // Règles d'alerte du relais. Une alerte porte un type, une heure, un détail technique : jamais un contenu métier.
    'alertes' => [
        ['type' => 'battement', 'libelle' => 'Battement manquant', 'canal' => 'Courriel + panneau', 'active' => true],
        ['type' => 'appareil_bloque', 'libelle' => 'Appareil bloqué', 'canal' => 'Courriel + panneau', 'active' => true],
        ['type' => 'disque', 'libelle' => 'Espace disque faible', 'canal' => 'Courriel', 'active' => true],
        ['type' => 'cron', 'libelle' => 'Tâche cron non exécutée', 'canal' => 'Panneau', 'active' => true],
        // Lot RLS-SYNC : seuils réglés en base (écran Paramètres), pas ici.
        ['type' => 'fileul_jamais_vu', 'libelle' => 'Fileul appairé jamais vu', 'canal' => 'Panneau', 'active' => true],
        ['type' => 'fileul_silencieux', 'libelle' => 'Fileul silencieux', 'canal' => 'Panneau', 'active' => true],
        ['type' => 'mobile_silencieux', 'libelle' => 'Mobile silencieux', 'canal' => 'Panneau', 'active' => true],
        ['type' => 'boite_grossit', 'libelle' => 'Boîte aux lettres qui grossit', 'canal' => 'Panneau', 'active' => true],
    ],
];
