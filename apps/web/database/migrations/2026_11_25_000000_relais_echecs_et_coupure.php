<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * ADR-0010 : le relais LIT les codes d'appairage (créés à la mère) et peut en COUPER un d'urgence (la date de coupure suffit, jamais de création ici) ; il compte par jour les échecs
 * de dépôt nommés et les renvois (identifiants d'appareil, sens, code, nombre : jamais un contenu). Même forme que la migration du relais de la clinique sœur.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('relais_codes', function (Blueprint $t) {
            $t->unsignedBigInteger('coupe_le')->nullable();
        });
        Schema::create('relais_echecs_depot', function (Blueprint $t) {
            $t->string('appareil', 64);
            $t->string('dir', 16);
            $t->string('code', 32);
            $t->string('jour', 10);
            $t->unsignedInteger('nombre')->default(0);
            $t->unsignedBigInteger('premier');
            $t->unsignedBigInteger('dernier');
            $t->primary(['appareil', 'dir', 'code', 'jour']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('relais_echecs_depot');
        Schema::table('relais_codes', function (Blueprint $t) {
            $t->dropColumn('coupe_le');
        });
    }
};
