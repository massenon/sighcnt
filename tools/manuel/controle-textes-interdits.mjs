#!/usr/bin/env node
// CONTRÔLE DES TEXTES INTERDITS DANS LES PDF DES MANUELS (Direction, 25/11/2026). Lit le TEXTE EXTRAIT de chaque PDF (`pdftotext`) et ÉCHOUE (code 1) si l'un des textes
// retirés des écrans, ou bannis des manuels remis aux agents, y figure encore :
//   - mentions de note de service : « NS 131 », « NS 132 », « (NS … » ;
//   - numéros de règle « RG-xx », le mot « SAGE », « décision de la Direction du … » ;
// Le texte est normalisé (apostrophes, espaces insécables, coupures de ligne et de mot) : une phrase coupée en fin de ligne est quand même trouvée.
//
//   node tools/manuel/controle-textes-interdits.mjs [pdf…]
//   (sans argument : tous les PDF de docs/manuels/ et de docs/manuels/profils/)
import { readdirSync, existsSync } from 'node:fs';
import { resolve, join, dirname, basename, relative } from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const racine = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..');
const dManuels = join(racine, 'docs', 'manuels');

// [libellé, expression] : les expressions portent sur le texte normalisé (apostrophe droite, espaces simples).
export const INTERDITS = [
  ['NS 131', /\bNS ?131\b/],
  ['NS 132', /\bNS ?132\b/],
  ['(NS …)', /\(NS ?\d/],
  ['RG-xx', /\bRG-\d/],
  ['SAGE', /\bSAGE\b/],
  ['décision de la Direction du', /d[ée]cision de la Direction du/i],
  ['Baguidi', /Baguidi/i],
  ['Parakou', /Parakou/i],
  ['CBG', /CBG/],
  ['AS DU CŒUR', /AS DU C(Œ|OE)UR/i],
  ['tiret cadratin', /[—–]/],
];

export function normaliser(t) {
  return t
    .replace(/[’‘ʼ]/g, "'")
    .replace(/[   ]/g, ' ')
    .replace(/\f/g, '\n')
    .replace(/(\p{L})-\n\s*(\p{Ll})/gu, '$1$2') // mot coupé en fin de ligne
    .replace(/\s+/g, ' ');
}

export function controler(pdf) {
  const brut = execFileSync('pdftotext', ['-enc', 'UTF-8', pdf, '-'], { maxBuffer: 512 * 1024 * 1024 }).toString('utf8');
  const texte = normaliser(brut);
  const trouves = [];
  for (const [libelle, re] of INTERDITS) {
    const g = new RegExp(re.source, re.flags.includes('g') ? re.flags : `${re.flags}g`);
    const m = [...texte.matchAll(g)];
    if (m.length) trouves.push({ libelle, n: m.length, extrait: texte.slice(Math.max(0, m[0].index - 60), m[0].index + 80) });
  }
  return trouves;
}

const estPrincipal = process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (estPrincipal) {
  let pdfs = process.argv.slice(2).filter((a) => !a.startsWith('--')).map((p) => resolve(p));
  if (!pdfs.length) {
    for (const d of [dManuels, join(dManuels, 'profils')]) if (existsSync(d)) for (const f of readdirSync(d)) if (f.endsWith('.pdf')) pdfs.push(join(d, f));
  }
  let echec = false;
  for (const pdf of pdfs) {
    const t = controler(pdf);
    const nom = relative(racine, pdf).replace(/\\/g, '/');
    if (!t.length) {
      console.log(`  ok    ${nom}`);
      continue;
    }
    echec = true;
    console.error(`  ÉCHEC ${nom} : ${t.map((x) => `« ${x.libelle} » ×${x.n}`).join(' ; ')}`);
    for (const x of t) console.error(`        « ${x.libelle} » : …${x.extrait}…`);
  }
  console.log(`${pdfs.length} PDF contrôlé(s) : ${echec ? 'TEXTES INTERDITS TROUVÉS' : 'aucun texte interdit'}.`);
  process.exit(echec ? 1 : 0);
}
