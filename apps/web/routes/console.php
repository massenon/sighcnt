<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

/* Purge quotidienne de l'AUDIT (jamais des enveloppes). Sur cPanel, c'est le cron d'une minute `schedule:run` qui la déclenche. */
Illuminate\Support\Facades\Schedule::command('relais:purger --oui')->dailyAt('03:10');

/* Surveillance chaque minute : marque le passage du cron (écran Hébergement) et lève ou résout les alertes. */
Illuminate\Support\Facades\Schedule::command('relais:surveiller')->everyMinute();

/* ADR-0010 : nettoyage quotidien des BOÎTES d'appareil accusées par la mère (jamais le journal de la mère) et des demandes d'accès échues. */
Illuminate\Support\Facades\Schedule::command('relais:nettoyer --oui')->dailyAt('03:20');

/* Export quotidien de la base du relais. */
Illuminate\Support\Facades\Schedule::command('relais:exporter')->dailyAt('03:00');

/* Lot SMS-R (ADR-0008) : les SMS arrivés à l'heure, chaque minute, sans chevauchement (verrou de 10 minutes si un passage meurt). */
Illuminate\Support\Facades\Schedule::command('relais:sms-envoyer')->everyMinute()->withoutOverlapping(10);
