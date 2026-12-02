#!/usr/bin/env node
// MANUEL ADMINISTRATEUR de SIGH-CNT : même structure que celui de la clinique sœur (quatre parties : installer, configurer, le relais web, les annexes A à N),
// écrit d'après le code RÉEL de CNT. Les chapitres sont des fragments HTML relus un par un (src/admin/ch-*.html) ; les listes de gestes et de paramètres
// (annexes L et M) sont ENGENDRÉES du code (src/admin/references.json, par src/admin/outils/extraire_references.dart). L'annexe O reprend les fiches du
// catalogue des écrans (domaines Système, Poste mère et Relais en ligne) avec leurs captures.
//   node docs/manuels/generer-admin.mjs [--sans-pdf] [--livraison]
// Ce fichier écrit src/admin/manuel.html (engendré : ne pas l'éditer) à partir de avis.html, tdm-intro.html, corps.html et des chapitres.
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { join } from 'node:path';
import { spawnSync } from 'node:child_process';
import { ici, racine, ouverture, fermeture, ecranParId, manifeste, rbac, rolesActifs, libelleRole, titreEcran, esc } from './commun.mjs';

const args = process.argv.slice(2);
const livraison = args.includes('--livraison');
const DOMAINES = ['Système', 'Poste mère', 'Relais en ligne'];
const dossier = join(ici, 'src/admin');
const lire = (f) => readFileSync(join(dossier, f), 'utf8');
const cat = readFileSync(join(ici, 'src/utilisateur/catalogue.html'), 'utf8');
const jetons = [...cat.matchAll(/<h2 id="[^"]*">[\s\S]*?<\/h2>|<h3 id="[^"]*">[\s\S]*?<\/h3>|<section class="cat-fiche" id="ecran-([^"]+)">[\s\S]*?<\/section>/g)];
const fiches = [];
let h2 = null, h3 = null, nb = 0;
const pousse = () => { if (h2) fiches.push(h2); if (h3) fiches.push(h3); h2 = h3 = null; };
for (const m of jetons) {
  const s = m[0];
  if (s.startsWith('<h2')) { h2 = s; h3 = null; } else if (s.startsWith('<h3')) { h3 = s; } else {
    const e = ecranParId[m[1]];
    if (e && DOMAINES.includes(e.domaine)) { pousse(); fiches.push(s); nb++; }
  }
}
const annexeO = `<h1 class="chap annexe" id="ann-p"><span class="no">P.</span> Les écrans d’administration, un par un</h1>
<p class="chapo">Cette annexe présente ${nb} écrans : le domaine Système, le groupe Poste mère (la console de la mère) et le groupe Relais en ligne. Pour chacun : son titre exact, son chemin, son rôle, les rôles qui y ont accès et une capture. Les procédures pas à pas sont dans les chapitres 3 à 8 ; les droits de chaque rôle sont à l’annexe O.</p>
${fiches.join('\n')}`;

// Les chapitres sont assemblés ici (pas par la directive INCLURE du moteur) : un écran que le manuel de la clinique sœur décrit et que le poste de CNT n'a pas (encore)
// reçoit un encadré qui le dit, jamais un texte qui ferait croire qu'il existe. Le repère `<!--ECRAN-ABSENT id | autre chemin-->` est levé dès que l'écran est au manifeste.
const idsManifeste = new Set(manifeste.ecrans.map((e) => e.id));
const traiterAbsents = (t) => t.replace(/<!--ECRAN-ABSENT ([^ ]+) \| ([\s\S]*?)-->/g, (_, id, autre) => (idsManifeste.has(id) ? '' : `<div class="encadre attention" data-titre="Écran absent du poste de CNT à ce jour"><p>Le manuel de la clinique sœur décrit ici un écran que le poste de CNT n’a pas encore : ce qui suit décrit son comportement prévu, à confirmer quand l’écran sera ajouté. ${autre}</p></div>`));
const inclure = (t) => t.replace(/<!--\s*INCLURE\s+([^\s>]+)\s*-->/g, (_, nom) => traiterAbsents(lire(nom)));
// Annexe P : les droits par rôle sur les écrans d'administration, lus de la matrice des droits livrée avec le poste (rbac.json), jamais recopiés à la main.
const COLONNES = [['admin', 'ADM'], ['da', 'DAF'], ['direction', 'DIR'], ['dm', 'DM'], ['comptable', 'COM'], ['aide_comptable', 'ACO'], ['assistant_comptable', 'ADD'], ['stock', 'STK'], ['caissier', 'CAI'], ['reception', 'REC'], ['agentadmin', 'AAD'], ['laborantin', 'LAB'], ['responsable_radiologie', 'RAD']].filter(([id]) => rbac.parRole[id]);
const lettres = (id, ecran) => { const d = (rbac.parRole[id] || {})[ecran]; return d && d[0] ? `V${d[1] ? 'E' : ''}${d[2] ? 'A' : ''}` : ''; };
const ecransAdmin = manifeste.ecrans.filter((e) => DOMAINES.includes(e.domaine));
const universel = ecransAdmin.filter((e) => rolesActifs.every((r) => lettres(r.id, e.id)));
const propres = ecransAdmin.filter((e) => !universel.includes(e));
const parGroupe = new Map();
for (const e of propres) {
  const g = manifeste.modules.find((m) => !m.alias && m.ecrans.includes(e.id));
  const cle = `${e.domaine} ➔ ${g ? g.label : e.moduleLabel}`;
  if (!parGroupe.has(cle)) parGroupe.set(cle, []);
  parGroupe.get(cle).push(e);
}
const enTete = COLONNES.map(([, ab]) => `<th>${ab}</th>`).join('');
const tableauGroupe = (liste) => `<table class="tableau droits"><thead><tr><th style="width:36%">Écran</th>${enTete}</tr></thead><tbody>${liste.map((e) => `<tr><td>${esc(titreEcran(e))}</td>${COLONNES.map(([id]) => `<td>${lettres(id, e.id)}</td>`).join('')}</tr>`).join('')}</tbody></table>`;
const annexeP = `<h1 class="chap annexe" id="ann-o"><span class="no">O.</span> Les droits par rôle sur les écrans d’administration</h1>
<p class="chapo">Cette annexe est lue de la matrice des droits livrée avec le poste. Une case dit ce que le rôle peut faire sur l’écran : <b>V</b> voir, <b>E</b> éditer, <b>A</b> annuler ; une case vide veut dire que l’écran est <b>absent</b> pour ce rôle. La matrice se règle à l’écran « Rôles &amp; permissions » (annexe B) : une surcharge accorde autant qu’elle retire. Les colonnes sont les rôles qui ont des droits sur ces écrans ; les autres rôles n’ouvrent que les écrans communs.</p>
<table class="tableau"><thead><tr><th style="width:12%">Colonne</th><th>Rôle</th></tr></thead><tbody>${COLONNES.map(([id, ab]) => `<tr><td><b>${ab}</b></td><td>${esc(libelleRole[id] || id)}</td></tr>`).join('')}</tbody></table>
<p>${universel.length} écrans sont ouverts à tous les rôles actifs (profil, notifications, aide, contact de l’éditeur…) : ils ne figurent pas dans les tableaux.</p>
${[...parGroupe.entries()].map(([groupe, liste]) => `<h2>${esc(groupe)}</h2>${tableauGroupe(liste)}`).join('\n')}`;

const html = ouverture({
  titre: 'Manuel administrateur SIGH-CNT',
  titreLong: 'Manuel administrateur<br>SIGH-CNT',
  sousTitre: 'Installer, configurer et surveiller le logiciel SIGH-CNT : le poste mère, les autres postes, la configuration de la clinique et le relais web.',
  css: ['manuel.css'],
  avis: lire('avis.html'),
  tdmIntro: lire('tdm-intro.html'),
}) + '\n' + inclure(lire('corps.html')).replace('<!--CATALOGUE-->', `${annexeP}\n${annexeO}`) + fermeture;
mkdirSync(dossier, { recursive: true });
writeFileSync(join(dossier, 'manuel.html'), html);
console.log(`admin : ${nb} fiches d'écran en annexe O`);
if (!args.includes('--sans-pdf')) {
  const sortie = join(racine, livraison ? 'livraison/manuels' : 'docs/manuels', 'Manuel-administrateur-SIGH-CNT.pdf');
  const r = spawnSync(process.execPath, [join(ici, 'generer.mjs'), ...(livraison ? ['--livraison'] : []), dossier, sortie], { stdio: 'inherit', cwd: racine });
  process.exit(r.status ?? 1);
}
