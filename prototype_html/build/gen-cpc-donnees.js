/* =============================================================================
 * ENGENDRE les objectifs de pilotage du poste pour M12 depuis `assets/js/data.js` — jamais recopiés à la main. La liasse déposée et le classeur de l'exercice de référence ne sont PLUS
 * engendrés dans le code : ce sont des documents importés en base (`documents_fiscaux.dart`, écran « Import de la liasse fiscale »).
 *   node build/gen-cpc-donnees.js
 * Sortie (ENGENDRÉE, ne pas éditer) : packages/domaine/lib/src/comptabilite/cpc_donnees.dart
 * ========================================================================== */
'use strict';
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const ROOT = path.join(__dirname, '..');
const OUT = path.join(ROOT, '..', 'packages/domaine/lib/src/comptabilite');
const JS = (f) => path.join(ROOT, 'assets/js', f);

function charger(fichiers) {
  const w = { SIGH: {} };
  w.window = w; w.global = w; w.console = console;
  vm.createContext(w);
  fichiers.forEach((f) => vm.runInContext(fs.readFileSync(JS(f), 'utf8'), w, { filename: f }));
  return w;
}
function clair(x) { return JSON.parse(JSON.stringify(x)); }
function dart(nom, json) {
  const s = JSON.stringify(json);
  if (s.includes("'''")) throw new Error('triple apostrophe dans ' + nom);
  return `const String ${nom} = r'''${s}''';\n`;
}

const data = fs.readFileSync(JS('data.js'), 'utf8');
function extraire(nom) {
  const i = data.indexOf('var ' + nom + ' = ');
  if (i < 0) throw new Error('introuvable : ' + nom);
  const w = {};
  vm.createContext(w);
  const fin = data.indexOf('\n  ];', i);
  vm.runInContext(data.slice(i, fin + 5).replace(/^var /, 'this.R = '), w);
  return clair(w.R);
}
const objectifs = extraire('OBJECTIFS_PILOTAGE');
fs.writeFileSync(path.join(OUT, 'cpc_donnees.dart'),
  "// Les OBJECTIFS DE PILOTAGE (propositions marquées à valider, BFR_TABLEAU.txt) : semence de la collection `objectifsPilotage`, repli d'un poste dont elle est vide.\n"
  + "// La liasse déposée et le classeur 2025 ne sont PLUS ici : ce sont des documents importés en base (`documents_fiscaux.dart`).\n"
  + dart('cpcObjectifsPilotageJson', objectifs));
console.log('OK', objectifs.length, 'objectifs');
