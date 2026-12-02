#!/usr/bin/env node
// CONTRÔLE DES CODES INTERNES DANS LES TEXTES D'ÉCRAN (Direction, 30/11/2026 : « j'avais dit de tout enlever, tous mots clés genre RG-NN »).
// Parcourt les LITTÉRAUX de chaîne (jamais les commentaires) du poste (apps/poste/lib), du mobile (apps/mobile/lib), du domaine (packages/domaine/lib) et les
// gabarits du relais web (apps/web/resources) et ÉCHOUE (code 1) si l'un d'eux porte un code interne : « RG-12 », « ADR-0010 », « E1234 », « lot MECEF-M »,
// « R49 », « PRD ». Les commentaires de code et la doctrine gardent ces références. Les références de notes de service (« NS 131/07/... ») restent à l'écran
// (décision de la Direction du 26/11/2026).
//
//   node tools/manuel/controle-codes-internes-ecran.mjs
import { readdirSync, readFileSync, statSync, existsSync } from 'node:fs';
import { resolve, join, dirname, relative, extname, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const BARRE = String.fromCharCode(92);
const racine = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..');
const DOSSIERS = [
  ['apps/poste/lib', ['.dart']],
  ['apps/mobile/lib', ['.dart']],
  ['packages/domaine/lib', ['.dart']],
  ['apps/web/resources', ['.php', '.js']],
];
// Fichiers engendrés dont le texte vient d'une autre source (corrigée à la source).
const IGNORES = [/\.g\.dart$/];

export const INTERDITS = [
  ['RG-NN', /\bRG[- ]?\d{1,3}\b/],
  ['ADR-NNNN', /\bADR[- ]?\d{2,4}\b/],
  ['ENNNN', /\bE(?!164\b)\d{3,4}\b/],
  ['lot XYZ', /\blots? (?!FEFO\b|CUMP\b|ET\b|OU\b)(?:[A-Z][A-Z0-9]*-[A-Za-z0-9-]+|[A-Z]+[0-9]+[A-Z0-9-]*|[A-Z]{3,})(?![a-zé])/],
  ['lot RNN', /\blots? R\d{1,3}\b/],
  ['RNN', /\bR\d{2,3}(?:-[A-Z0-9]+)?\b/],
  ['PRD', /\bPRD\b(?![-$\d])/],
];

/** Extrait les littéraux de chaîne d'un source Dart, sans les commentaires, y compris ceux imbriqués dans une interpolation `${...}`. Retourne [{ligne, texte, debut, fin}] (offsets du contenu brut). */
export function litteraux(src) {
  const sortie = [];
  const n = src.length;
  const lignes = [0];
  for (let k = 0; k < n; k++) if (src[k] === '\n') lignes.push(k + 1);
  const ligneDe = (pos) => { let lo = 0, hi = lignes.length - 1; while (lo < hi) { const m = (lo + hi + 1) >> 1; if (lignes[m] <= pos) lo = m; else hi = m - 1; } return lo + 1; };
  // Lit un littéral commençant au guillemet j ; rend l'indice après sa fermeture.
  function chaine(j, brut) {
    const q = src[j];
    const triple = src[j + 1] === q && src[j + 2] === q;
    const delim = triple ? q + q + q : q;
    let k = j + delim.length;
    const debut = k;
    let txt = '';
    let fin = -1;
    while (k < n) {
      if (!brut && src[k] === BARRE) { txt += src[k + 1] ?? ''; k += 2; continue; }
      if (src.startsWith(delim, k)) { fin = k; break; }
      if (!triple && src[k] === '\n') { fin = k; break; }
      if (!brut && src[k] === '$' && src[k + 1] === '{') {
        let prof = 1; k += 2;
        while (k < n && prof > 0) {
          const c = src[k];
          if (c === "'" || c === '"') { k = chaine(k, false); continue; }
          if (c === '{') prof++;
          else if (c === '}') prof--;
          k++;
        }
        txt += '#';
        continue;
      }
      txt += src[k]; k++;
    }
    if (fin < 0) fin = k;
    sortie.push({ ligne: ligneDe(debut), texte: txt, debut, fin });
    return fin + delim.length;
  }
  let i = 0;
  while (i < n) {
    const c = src[i];
    if (c === '/' && src[i + 1] === '/') { while (i < n && src[i] !== '\n') i++; continue; }
    if (c === '/' && src[i + 1] === '*') { i += 2; while (i < n && !(src[i] === '*' && src[i + 1] === '/')) i++; i += 2; continue; }
    if (c === 'r' && (src[i + 1] === "'" || src[i + 1] === '"') && !/[A-Za-z0-9_$]/.test(src[i - 1] || ' ')) { i = chaine(i + 1, true); continue; }
    if (c === "'" || c === '"') { i = chaine(i, false); continue; }
    i++;
  }
  return sortie;
}

/** Gabarits PHP, Blade, JS : les lignes de texte hors commentaires. */
export function lignesTexte(src) {
  const sortie = [];
  const lignes = src.split(/\r?\n/);
  let dansBloc = false;
  lignes.forEach((l, idx) => {
    let t = l;
    if (dansBloc) { const f = t.indexOf('*/'); if (f < 0) return; t = t.slice(f + 2); dansBloc = false; }
    t = t.replace(/\{\{--.*?--\}\}/g, '').replace(/\/\*.*?\*\//g, '').replace(/<!--.*?-->/g, '');
    const d = t.indexOf('/*'); if (d >= 0) { dansBloc = !t.includes('*/', d); t = t.slice(0, d); }
    t = t.replace(/(^|\s)\/\/.*$/, '').replace(/^\s*#.*$/, '').replace(/^\s*\*.*$/, '');
    if (t.trim()) sortie.push({ ligne: idx + 1, texte: t });
  });
  return sortie;
}

function* fichiers(dossier, exts) {
  if (!existsSync(dossier)) return;
  for (const nom of readdirSync(dossier)) {
    const p = join(dossier, nom);
    const st = statSync(p);
    if (st.isDirectory()) { if (['vendor', 'node_modules', 'storage', 'build'].includes(nom)) continue; yield* fichiers(p, exts); }
    else if (exts.includes(extname(p)) && !IGNORES.some((re) => re.test(p.split(sep).join('/')))) yield p;
  }
}

export function controler() {
  const trouves = [];
  for (const [d, exts] of DOSSIERS) {
    for (const f of fichiers(join(racine, d), exts)) {
      const src = readFileSync(f, 'utf8');
      const items = extname(f) === '.dart' ? litteraux(src) : lignesTexte(src);
      for (const { ligne, texte } of items) {
        // Une chaîne Dart sans espace ni apostrophe est un identifiant technique (clé, code), pas un texte d'écran.
        if (extname(f) === '.dart' && !/[ ’']/.test(texte)) continue;
        for (const [lib, re] of INTERDITS) {
          if (re.test(texte)) { trouves.push({ fichier: relative(racine, f).split(sep).join('/'), ligne, lib, extrait: texte.trim().slice(0, 140) }); break; }
        }
      }
    }
  }
  return trouves;
}

const estPrincipal = process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (estPrincipal) {
  const t = controler();
  for (const x of t) console.log(`${x.fichier}:${x.ligne} [${x.lib}] ${x.extrait}`);
  console.log(t.length ? `ECHEC : ${t.length} littéral(aux) d'écran portent un code interne.` : "OK : aucun code interne dans les textes d'écran.");
  process.exit(t.length ? 1 : 0);
}
