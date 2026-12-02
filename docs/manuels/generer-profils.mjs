#!/usr/bin/env node
// MANUELS PAR PROFIL DE SIGH-CNT : un PDF par profil, assemblé à partir de profils.json (profil vers rôle), des droits du poste (rbac.json), du manifeste (manifeste.json)
// et des fiches du catalogue des écrans (src/utilisateur/catalogue.html, engendré par generer-catalogue.mjs : une source, jamais deux).
//   node docs/manuels/generer-profils.mjs [--sans-pdf] [--neutre] [--livraison] [profil…]
// Sortie : livraison/manuels/profils/ avec --livraison, sinon docs/manuels/profils/ ; les PDF sont aussi copiés à plat dans le dossier parent par generer-tous.mjs.
import { readFileSync, writeFileSync, mkdirSync, existsSync, rmSync } from 'node:fs';
import { join } from 'node:path';
import { spawnSync } from 'node:child_process';
import { ici, racine, ouverture, fermeture, esc, ancre, manifeste, rbac, libelleRole, ecranParId, titreEcran, gestes } from './commun.mjs';

const args = process.argv.slice(2);
const seulement = args.filter((a) => !a.startsWith('--'));
const livraison = args.includes('--livraison');
const sortie = livraison ? join(racine, 'livraison', 'manuels', 'profils') : join(ici, 'profils');
const config = JSON.parse(readFileSync(join(ici, 'profils.json'), 'utf8')).profils;

// Les fiches du catalogue, rangées par domaine puis rangée, dans l'ordre du ruban.
const cat = readFileSync(join(ici, 'src/utilisateur/catalogue.html'), 'utf8').replace(/src="\.\.\/captures\//g, 'src="../../captures/');
const jetons = [...cat.matchAll(/<h2 id="[^"]*">[\s\S]*?<\/h2>|<h3 id="[^"]*">[\s\S]*?<\/h3>|<section class="cat-fiche" id="ecran-([^"]+)">[\s\S]*?<\/section>/g)];

function manuel(p) {
  const roles = p.roles.filter((r) => rbac.parRole[r]);
  const droit = (id) => {
    let voir = false, ecrire = false;
    for (const r of roles) {
      const d = rbac.parRole[r][id];
      if (d && d[0]) { voir = true; if (d[1]) ecrire = true; }
    }
    return { voir, ecrire };
  };
  const ouvert = (e) => {
    if (p.modules && !p.modules.includes(e.module)) return false;
    if (e.hub) return manifeste.ecrans.some((x) => !x.hub && x.module === e.module && droit(x.id).voir && (!p.modules || p.modules.includes(x.module)));
    if (e.domaine === 'Poste mère' || e.domaine === 'Relais en ligne') return false;
    return droit(e.id).voir;
  };
  const mes = manifeste.ecrans.filter(ouvert);
  const nom = roles.map((r) => libelleRole[r]).join(' et ');
  const lignes = mes.filter((e) => !e.hub).map((e) => {
    const d = droit(e.id);
    return `<tr><td>${esc(e.domaine)}</td><td>${esc(e.moduleLabel)}</td><td><b>${esc(titreEcran(e))}</b></td><td>${d.ecrire ? 'Lecture et écriture' : 'Lecture seule'}</td></tr>`;
  });
  const mesGestes = gestes.filter((g) => (g.rolesDefaut || []).some((r) => roles.includes(r)));
  const accueil = roles.map((r) => rbac.roles.find((x) => x.id === r)?.home).filter(Boolean).map((h) => (ecranParId[h] ? titreEcran(ecranParId[h]) : h));

  // Les fiches retenues, avec leurs en-têtes de domaine et de rangée quand elles en gardent au moins une.
  const corps = [];
  let h2 = null, h3 = null, nb = 0;
  const pousse = () => { if (h2) corps.push(h2); if (h3) corps.push(h3); h2 = h3 = null; };
  const sortant = [];
  for (const m of jetons) {
    const s = m[0];
    if (s.startsWith('<h2')) { h2 = s; h3 = null; } else if (s.startsWith('<h3')) { h3 = s; } else {
      const e = ecranParId[m[1]];
      if (e && ouvert(e)) { pousse(); corps.push(s); nb++; sortant.push(e.id); }
    }
  }
  const manquantes = sortant.filter((id) => !existsSync(join(ici, 'src/captures', `${id}.png`)));
  const html = ouverture({ titre: `Manuel ${p.titre} SIGH-CNT`, titreLong: `Manuel ${esc(p.titre)}<br>SIGH-CNT`, sousTitre: p.resume }) + `
<h1 class="chap" id="profil">1. Votre profil</h1>
<p>Ce manuel est celui du profil <b>${esc(nom)}</b>. Il ne présente que les écrans que ce rôle ouvre d’après la matrice des droits livrée avec le poste (${nb} écran(s) avec leur fiche).</p>
<p class="petit">${esc(p.resume)}</p>
<table class="tableau"><thead><tr><th style="width:36%">Rôle</th><th>Écran d’arrivée</th></tr></thead><tbody>${roles.map((r) => `<tr><td><b>${esc(libelleRole[r])}</b></td><td>${esc(ecranParId[rbac.roles.find((x) => x.id === r).home] ? titreEcran(ecranParId[rbac.roles.find((x) => x.id === r).home]) : '')}</td></tr>`).join('')}</tbody></table>
<div class="encadre info" data-titre="Commandes présentes et absentes"><p>Une commande absente veut dire « pas le droit » : le poste ne grise jamais une commande interdite, il la retire. Les captures de ce manuel sont prises sous le rôle Administrateur système, qui voit tout ; votre écran montre moins de commandes. L’administrateur peut ajuster les droits d’un rôle : la liste ci-dessous donne les droits d’origine.</p></div>
<h2 id="gestes-profil">1.1 Gestes réservés que ce rôle détient d’origine</h2>
${mesGestes.length ? `<ul>${mesGestes.map((g) => `<li>${esc(g.libelle.replace(/\s*\(RG-\d+\)/g, ''))}</li>`).join('')}</ul>` : '<p>Aucun geste réservé n’est détenu d’origine par ce rôle.</p>'}
<h1 class="chap" id="ecrans-profil">2. Vos écrans en un coup d’œil</h1>
<table class="tableau"><thead><tr><th style="width:15%">Domaine</th><th style="width:27%">Rangée</th><th>Écran</th><th style="width:18%">Accès</th></tr></thead><tbody>${lignes.join('')}</tbody></table>
<h1 class="chap" id="fiches">3. Les écrans, un par un</h1>
<p>Pour chaque écran : son titre exact, son chemin dans le ruban, son rôle, les rôles qui y ont accès et une capture.</p>
${corps.join('\n')}
` + fermeture;
  return { html, nb, manquantes };
}

mkdirSync(sortie, { recursive: true });
let ok = true;
for (const p of config) {
  if (seulement.length && !seulement.includes(p.id)) continue;
  const dossier = join(ici, 'src/profils', p.id);
  mkdirSync(dossier, { recursive: true });
  const { html, nb, manquantes } = manuel(p);
  writeFileSync(join(dossier, 'manuel.html'), html.replace('../../../../apps/poste/assets/img/logo.png', '../../../../../apps/poste/assets/img/logo.png'));
  console.log(`${p.id} : ${nb} écran(s)${manquantes.length ? `, ${manquantes.length} sans capture` : ''}`);
  if (args.includes('--sans-pdf')) continue;
  const r = spawnSync(process.execPath, [join(ici, 'generer.mjs'), ...(args.includes('--neutre') ? ['--neutre'] : []), ...(livraison ? ['--livraison'] : []), dossier, join(sortie, p.fichier)], { stdio: 'inherit', cwd: racine });
  if (r.status !== 0) { ok = false; console.error(`ÉCHEC : ${p.id}`); }
}
process.exit(ok ? 0 : 1);
