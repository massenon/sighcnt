#!/usr/bin/env node
// GÉNÈRE TOUS LES MANUELS de SIGH-CNT, puis les CONTRÔLE.
//   node docs/manuels/generer-tous.mjs --livraison    écrit dans livraison/manuels/ (dossier ignoré par git), couverture neutre
//   node docs/manuels/generer-tous.mjs --controle     ne génère rien : contrôle final des PDF présents
// Ordre : catalogue des écrans (dépend des captures), guide général, manuel utilisateur, administrateur, profils, configuration mère et fileuls.
// Contrôle final : présent, nombre de pages, aucune page blanche, aucune image de capture absente des sources, guide de 100 pages au plus, aucun texte interdit.
import { spawnSync, execFileSync } from 'node:child_process';
import { mkdirSync, existsSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { controler as textesInterdits } from '../../tools/manuel/controle-textes-interdits.mjs';

const ici = dirname(fileURLToPath(import.meta.url));
const racine = resolve(ici, '..', '..');
const sortie = join(racine, 'livraison', 'manuels');
mkdirSync(join(sortie, 'profils'), { recursive: true });
const flag = ['--livraison', '--neutre'];
const profils = JSON.parse(readFileSync(join(ici, 'profils.json'), 'utf8')).profils;
const lancer = (nom, script, args = []) => {
  console.log(`\n=== ${nom}`);
  const r = spawnSync(process.execPath, [join(ici, script), ...args], { stdio: 'inherit', cwd: racine });
  if (r.status !== 0) console.error(`ÉCHEC : ${nom} (code ${r.status})`);
  return r.status === 0;
};
let ok = true;
if (!process.argv.includes('--controle')) {
  ok = lancer('catalogue des écrans', 'generer-catalogue.mjs') && ok;
  ok = lancer('guide général', 'generer-guide.mjs', flag) && ok;
  ok = lancer('manuel utilisateur', 'generer-contenu-utilisateur.mjs') && ok;
  ok = lancer('manuel utilisateur (PDF)', 'generer.mjs', [...flag, join(ici, 'src/utilisateur'), join(sortie, 'Manuel-utilisateur-SIGH-CNT.pdf')]) && ok;
  ok = lancer('manuel administrateur', 'generer-admin.mjs', flag) && ok;
  ok = lancer('manuels par profil', 'generer-profils.mjs', flag) && ok;
  if (existsSync(join(ici, 'generer-configuration.mjs'))) ok = lancer('configuration mère et fileuls', 'generer-configuration.mjs', flag) && ok;
}

const attendus = [
  ['Guide-general-simplifie-SIGH-CNT.pdf', 100, join(ici, 'src/general')],
  ['Manuel-utilisateur-SIGH-CNT.pdf', 0, join(ici, 'src/utilisateur')],
  ['Manuel-administrateur-SIGH-CNT.pdf', 0, join(ici, 'src/admin')],
  ['Manuel-Configuration-Mere-et-Fileuls-SIGH-CNT.pdf', 0, null],
  ...profils.map((p) => [`profils/${p.fichier}`, 0, join(ici, 'src/profils', p.id)]),
];
function pagesBlanches(pdf) {
  const txt = execFileSync('pdftotext', ['-enc', 'UTF-8', '-layout', pdf, '-'], { maxBuffer: 512 * 1024 * 1024 }).toString('utf8');
  const pages = txt.split('\f');
  if (pages.length && !pages[pages.length - 1].trim()) pages.pop();
  const blanches = [];
  pages.forEach((p, i) => {
    const sans = p.replace(/Page\s+\d+\s*\/\s*\d+/g, '').replace(/SIGH-CNT[^\n]*/g, '').replace(/\s+/g, '');
    if (sans.length < 15) blanches.push(i + 1);
  });
  return { n: pages.length, blanches };
}
function imagesManquantes(dossier) {
  const f = join(dossier, 'manuel.html');
  if (!existsSync(f)) return [];
  const html = readFileSync(f, 'utf8');
  const noms = new Set();
  for (const m of html.matchAll(/<img[^>]+src="([^"#?]+)"/g)) if (!/^(https?:|data:)/.test(m[1])) noms.add(m[1]);
  const inclus = [...html.matchAll(/INCLURE\s+([^\s>]+)/g)].map((m) => join(dossier, m[1]));
  for (const i of inclus) if (existsSync(i)) for (const m of readFileSync(i, 'utf8').matchAll(/<img[^>]+src="([^"#?]+)"/g)) noms.add(m[1]);
  return [...noms].filter((n) => !existsSync(resolve(dossier, n)));
}
console.log(`\n=== CONTRÔLE FINAL (${sortie})`);
const resume = {};
for (const [fichier, max, src] of attendus) {
  const pdf = join(sortie, fichier);
  if (!existsSync(pdf)) { console.error(`  ABSENT : ${fichier}`); ok = false; continue; }
  const { n, blanches } = pagesBlanches(pdf);
  const manq = src ? imagesManquantes(src) : [];
  resume[fichier] = n;
  const pb = [];
  if (blanches.length) pb.push(`pages blanches ${blanches.join(',')}`);
  if (manq.length) pb.push(`images manquantes ${manq.length} (${manq.slice(0, 3).join(',')})`);
  if (max && n > max) pb.push(`plafond ${max} dépassé`);
  const interdits = textesInterdits(pdf);
  if (interdits.length) pb.push(`textes interdits ${interdits.map((x) => `« ${x.libelle} » ×${x.n}`).join(', ')}`);
  console.log(`  ${pb.length ? 'ÉCHEC' : 'ok   '} ${fichier} : ${n} pages${pb.length ? ` : ${pb.join(' ; ')}` : ''}`);
  if (pb.length) ok = false;
}
writeFileSync(join(sortie, 'pages.json'), `${JSON.stringify(resume, null, 1)}\n`);
process.exit(ok ? 0 : 1);
