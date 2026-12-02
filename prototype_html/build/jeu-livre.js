/* JEU LIVRÉ PAR L'INSTALLATEUR (Direction de CNT, 30/11/2026 : « Données de démonstration dans l'installateur : FAUT RETIRER »).
   Le jeu complet de la maquette (patients, factures, ordonnances, comptes, agents de démonstration…) n'est PLUS embarqué : il vit sous
   `apps/poste/test/fixtures/jeu_demo` et sert aux tests seulement. Le jeu livré ne garde que les RÉFÉRENTIELS et les données RÉELLES de la clinique
   (identité, grille de prix, plan comptable, rôles et droits, fiches de poste, assurances partenaires, barème NS 131, catalogue SAGE des produits,
   paramètres semés). Chaque collection qui n'y figure pas est livrée VIDE (le fichier existe : le magasin charge la liste complète des collections).
     node build/jeu-livre.js   : lit test/fixtures/jeu_demo, écrit assets/donnees/jeu. `gen-poste-jeu.js` appelle `pourLivraison` au lieu d'écrire le jeu complet. */
'use strict';
const fs = require('fs'), path = require('path');
const GARDEES = new Set(['actes', 'analyses', 'assureurs', 'baremeNS131', 'catalogueTarifs', 'centresCouts', 'comptes', 'echeancesFiscales', 'enquetes', 'examensImagerie', 'examensLabo',
  'exercices', 'fichesPoste', 'grillePrimes', 'identiteLegale', 'modalitesVersement', 'modelesBadge', 'modelesMessage', 'modulesActifs', 'modulesManifeste', 'naturesFacture',
  'objectifsPilotage', 'obligationsFiscales', 'pathologies', 'postes', 'rbac', 'referentielsPlan', 'reglagesPlan', 'regimesTravail', 'rolesBase', 'secteurs', 'specialites',
  'tarifs', 'typesPiece', 'unitesLabo', 'validationsReferentiels', 'variablesImagerie', 'variablesLabo', 'versionsTarif', 'produits', 'emplacements', 'banques', 'ambulances']);
/* Une collection gardée peut l'être en partie : `FILTRES[nom]` dit quelles fiches restent (aucune pour l'instant : les fournisseurs se saisissent ou s'importent). */
const FILTRES = {};
/* `pourLivraison(nom, lignes)` : les fiches qui partent à l'installateur pour cette collection. */
function pourLivraison(nom, lignes) {
  if (GARDEES.has(nom)) return lignes;
  if (FILTRES[nom]) return lignes.filter(FILTRES[nom]);
  return [];
}
module.exports = { pourLivraison, GARDEES };
if (require.main === module) {
  const racine = path.resolve(__dirname, '..', '..', 'apps', 'poste');
  const src = path.join(racine, 'test', 'fixtures', 'jeu_demo'), dst = path.join(racine, 'assets', 'donnees', 'jeu');
  for (const f of fs.readdirSync(src).filter((x) => x.endsWith('.json'))) {
    const nom = f.slice(0, -5), octets = fs.readFileSync(path.join(src, f)), brut = JSON.parse(octets.toString('utf8'));
    /* Une collection GARDÉE (et tout fichier qui n'est pas une liste) est recopiée OCTET POUR OCTET : la copie livrée reste identique à sa source (les copies embarquées du mobile la comparent). */
    const sortie = Array.isArray(brut) && !GARDEES.has(nom) ? pourLivraison(nom, brut) : null;
    fs.writeFileSync(path.join(dst, f), sortie === null ? octets : JSON.stringify(sortie));
    if (Array.isArray(brut)) console.log(`  ${nom} : ${brut.length} -> ${sortie === null ? brut.length : sortie.length}`);
  }
}
