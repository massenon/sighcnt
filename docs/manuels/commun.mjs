// OUTILS COMMUNS AUX GÉNÉRATEURS DE CONTENU DES MANUELS SIGH-CNT (couverture, données du poste lues, aides de rédaction).
// Source des faits : apps/poste/assets/donnees (manifeste.json, rbac.json, ecrans-descriptions.json), jamais un texte recopié d'une autre clinique.
import { readFileSync } from 'node:fs';
import { resolve, join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

export const ici = dirname(fileURLToPath(import.meta.url));
export const racine = resolve(ici, '..', '..');
const donnees = join(racine, 'apps/poste/assets/donnees');
const lire = (f) => JSON.parse(readFileSync(f, 'utf8'));
export const manifeste = lire(join(donnees, 'manifeste.json'));
export const rbac = lire(join(donnees, 'rbac.json'));
export const descriptions = lire(join(donnees, 'ecrans-descriptions.json')).ecrans;
export const EDITION = '30 novembre 2026';

export const esc = (s) => String(s ?? '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
export const ancre = (s) => s.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');

export const rolesActifs = rbac.roles.filter((r) => !r.archive);
export const libelleRole = Object.fromEntries(rbac.roles.map((r) => [r.id, r.label]));
export const titreEcran = (e) => {
  const t = descriptions[e.id]?.titre;
  return typeof t === 'string' && t.trim() ? t.trim() : e.label;
};
export const ecranParId = Object.fromEntries(manifeste.ecrans.map((e) => [e.id, e]));

/** Le HTML d'ouverture d'un manuel : couverture, sommaire engendré, début de <main>. */
export function ouverture({ titre, titreLong, sousTitre, pied = 'SIGH-CNT, Manuel d’utilisation', css = [], avis = '', tdmIntro = '' }) {
  return `<!doctype html>
<html lang="fr">
<head>
<meta charset="utf-8">
<title>${esc(titre)}</title>
<meta name="pied" content="${esc(pied)}">
<link rel="stylesheet" href="../commun/manuel.css">
${css.map((c) => `<link rel="stylesheet" href="${c}">`).join(' ')}
<style>
.cat-fiche { margin: 0 0 1.4em; padding-top: 0.2em; border-top: 1px solid var(--gris-200); }
.cat-tete { break-inside: avoid; break-after: avoid; }
.cat-capture { break-inside: avoid; margin: 0.4em 0 0.3em; }
.cat-fiche h4 { font-size: 10.9pt; margin: 0.6em 0 0.25em; color: var(--sante-900); }
.cat-chemin, .cat-desc, .cat-acces { font-size: 9.1pt; margin: 0 0 0.3em; }
.cat-role { display: inline-block; font-size: 8pt; border: 1px solid var(--sante-100); background: var(--sante-50); color: var(--sante-900); border-radius: 3px; padding: 0 0.35em; margin: 0.08em 0; white-space: nowrap; }
.cat-note, .cat-hors { color: var(--gris-600); font-style: italic; }
.cat-nb { font-weight: 400; color: var(--gris-600); font-size: 0.75em; }
.cat-capture img { width: 78%; margin: 0 auto; height: auto; display: block; border: 1px solid var(--gris-200); border-radius: 5px; }
.cat-capture figcaption { text-align: center; font-size: 7.7pt; color: var(--gris-600); font-style: italic; margin-top: 0.25em; }
.cat-id { font-size: 7.7pt; color: var(--gris-400); margin: 0; }
.cat-fiche .encadre { font-size: 8.9pt; margin: 0.4em 0 0.5em; padding-top: 0.5em; padding-bottom: 0.5em; }
.cat-compte td { font-size: 11.8pt; text-align: center; }
</style>
</head>
<body>

<section class="couverture">
  <div class="bandeau"></div>
  <div class="contenu">
    <img class="logo" src="../../../../apps/poste/assets/img/logo.png" alt="Logo de la clinique">
    <div class="clinique">CLINIQUE NASSIERA TOO SARL</div>
    <div class="ville">Natitingou, Bénin</div>
    <div class="devise">Votre santé, notre raison de vivre</div>
    <div class="titre-manuel">${titreLong}</div>
    <div class="sous-titre">${esc(sousTitre)}</div>
    <div class="filets"></div>
  </div>
  <div class="meta">
    <span>SIGH-CNT · Système intégré de gestion hospitalière</span>
    <span>Édition du ${EDITION}</span>
  </div>
</section>

${avis}
<nav class="tdm">
  <h1 id="sommaire">Sommaire</h1>
  ${tdmIntro}
  <ol id="tdm-liste"></ol>
</nav>

<main>
`;
}
export const fermeture = '\n</main>\n</body>\n</html>\n';

export const tableauRoles = () => `<table class="tableau"><thead><tr><th style="width:42%">Rôle (libellé à l’écran)</th><th>Écran d’arrivée</th><th style="width:16%">Écrans visibles</th></tr></thead><tbody>${rolesActifs
  .map((r) => `<tr><td><b>${esc(r.label)}</b></td><td>${esc(ecranParId[r.home] ? titreEcran(ecranParId[r.home]) : r.home)}</td><td>${Object.values(rbac.parRole[r.id] || {}).filter((v) => v[0]).length}</td></tr>`)
  .join('')}</tbody></table>`;

export const tableauDomaines = () => `<table class="tableau"><thead><tr><th style="width:26%">Domaine du ruban</th><th style="width:14%">Écrans</th><th>Rangées</th></tr></thead><tbody>${manifeste.domaines
  .map((d) => {
    const rangees = [...new Set(manifeste.modules.filter((m) => m.domaine === d.nom && !m.alias).map((m) => m.label))];
    return `<tr><td><b>${esc(d.nom)}</b></td><td>${manifeste.ecrans.filter((e) => e.domaine === d.nom).length}</td><td>${rangees.map(esc).join(' ; ')}</td></tr>`;
  })
  .join('')}</tbody></table>`;

export const gestes = rbac.gestes.jeux;
export const tableauGestes = (liste = gestes) => `<table class="tableau"><thead><tr><th style="width:55%">Geste réservé</th><th>Rôles qui le détiennent d’origine</th></tr></thead><tbody>${liste
  .map((g) => `<tr><td>${esc(g.libelle.replace(/\s*\(RG-\d+\)/g, ''))}</td><td>${(g.rolesDefaut || []).length ? g.rolesDefaut.map((r) => esc(libelleRole[r] || r)).join(', ') : '<i>suit la lecture de l’écran</i>'}</td></tr>`)
  .join('')}</tbody></table>`;
