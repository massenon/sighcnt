<?php

namespace App\Relais;

/**
 * Adresse d'un fichier statique du panneau suivie de `?v=` et d'une empreinte de son CONTENU : un correctif de feuille de style repart chez le navigateur
 * sans vider son cache, et un fichier inchangé garde la même adresse (donc reste en cache). Le relais tourne sur un cPanel sans npm : pas de manifeste de build.
 */
class AssetVersionne
{
    public static function url(string $chemin): string
    {
        $fichier = public_path($chemin);
        $empreinte = is_file($fichier) ? substr((string) md5_file($fichier), 0, 10) : '0';

        return asset($chemin).'?v='.$empreinte;
    }
}
