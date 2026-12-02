/* =============================================================================
 * EXTRACTION DES RÉFÉRENTIELS DE LA MAQUETTE — source unique pour la cible
 * -----------------------------------------------------------------------------
 * La maquette est l'exécutable de référence : tout ce que la cible (Flutter, Laravel) doit
 * reprendre est EXTRAIT d'elle par ce script, jamais recopié à la main.
 *
 *   node build/extraire.js            tout
 *   node build/extraire.js rbac       matrice des droits + manifeste de navigation
 *   node build/extraire.js jetons     jetons de design (+ jetons.dart pour packages/domaine)
 *
 * Le navigateur (Playwright, déjà présent sur le poste de rédaction) charge les scripts de la maquette
 * sur un gabarit généré, avec le magasin amorcé par `data-seed.js` : on interroge `SIGH.nav` — la
 * fonction même qu'appelle le ruban — plutôt que d'interpréter le manifeste en théorie.
 * Sorties (versionnées, ENGENDRÉES : ne pas les éditer à la main) :
 *   packages/rbac/data/rbac.json · packages/referentiels/data/manifeste.json
 *   docs/design/design-tokens.json · packages/domaine/lib/src/design/jetons.dart
 * ========================================================================== */
'use strict';
const fs = require('fs');
const path = require('path');
const ROOT = path.resolve(__dirname, '..');
const REPO = path.resolve(ROOT, '..');
const SCRIPTS = (() => {
  const src = fs.readFileSync(path.join(__dirname, 'gen-pages.js'), 'utf8');
  const m = /const SCRIPTS = \[([\s\S]*?)\];/.exec(src);
  return Array.from(m[1].matchAll(/'([^']+)'/g)).map((x) => x[1]);
})();

function ecrire(rel, objet) {
  const f = path.join(REPO, rel);
  fs.mkdirSync(path.dirname(f), { recursive: true });
  fs.writeFileSync(f, typeof objet === 'string' ? objet : JSON.stringify(objet, null, 1) + '\n');
  console.log('  écrit : ' + rel);
}

/** Ouvre un gabarit minimal qui charge TOUS les scripts de la maquette, servi par le serveur PHP du banc
 *  (base JETABLE `sigh_prototype_test`, jamais la base de travail) : le magasin n'est plus une source
 *  navigateur, il vient de la base, amorcé par `data-seed.js` au premier accès après ouverture de session. */
async function ouvrirMaquette() {
  const BANC = require('./_banc');
  const { chromium } = require('playwright');
  const demarrage = await BANC.demarrerPhp(ROOT);
  if (!demarrage.php) throw new Error('serveur PHP du banc indisponible : ' + demarrage.raison);
  const rep = await BANC.banc('reinitialiser');
  if (rep && rep.erreur) throw new Error('base jetable inaccessible : ' + rep.erreur + ' — ' + (rep.detail || ''));
  const jeton = (await BANC.connecter(BANC.SESSION_BANC.identifiant) || {}).jeton;
  if (!jeton) throw new Error('connexion du banc refusée');
  const gabarit = path.join(ROOT, '_extraction.html');
  fs.writeFileSync(gabarit, '<!doctype html><html lang="fr" data-root=""><head><meta charset="utf-8"><link rel="stylesheet" href="assets/css/tailwind.css"></head><body>\n'
    + SCRIPTS.map((s) => `<script src="assets/js/${s}"></script>`).join('\n') + '\n</body></html>');
  const navigateur = await chromium.launch();
  /* Les vecteurs sont engendrés en UTC (les tests Dart tournent sous TZ=UTC) : Chrome sous Windows ignore la variable TZ, on fixe donc le fuseau de la page. */
  const contexte = await navigateur.newContext(process.env.TZ === 'UTC' ? { timezoneId: 'UTC' } : {});
  const page = await contexte.newPage();
  const erreurs = [];
  page.on('pageerror', (e) => erreurs.push(String(e && e.message || e)));
  await page.addInitScript(([session, j]) => {
    localStorage.setItem('sigh-cnt:session', JSON.stringify(session));
    localStorage.setItem('sigh-cnt:jeton', j);
  }, [BANC.SESSION_BANC, jeton]);
  /* L'HORLOGE D'EXTRACTION (E2284) : les fiches d'écran se relèvent « au 30/10/2026 », la date que les tests du poste posent (`aujourdhui` de
     `m14_aide.dart`, horloge de `m11_parite_test`). Sans ce décalage, une régénération faite un autre jour écrivait le mois et les jours de la
     semaine du jour dans les fiches, et les parités N1 du poste échouaient sans qu'aucun écran n'ait changé. */
  await page.addInitScript(([h]) => {
    var Reel = window.Date;
    var decalage = new Reel(h.annee, h.mois, h.jour, 12, 0, 0).getTime() - Reel.now();
    function maintenant() { return Reel.now() + decalage; }
    function Decalee() {
      if (!(this instanceof Decalee)) return String(new Reel(maintenant()));
      if (arguments.length === 0) return new Reel(maintenant());
      return new (Function.prototype.bind.apply(Reel, [null].concat(Array.prototype.slice.call(arguments))))();
    }
    Decalee.prototype = Reel.prototype; Decalee.now = maintenant; Decalee.UTC = Reel.UTC; Decalee.parse = Reel.parse;
    window.Date = Decalee;
  }, [{ annee: 2026, mois: 9, jour: 30 }]);
  await page.goto(`http://127.0.0.1:${BANC.PORT_PHP}/_extraction.html`);
  await page.waitForFunction(() => window.SIGH && SIGH.nav && SIGH.store, null, { timeout: 15000 });
  /* Hydratation, puis premier accès : c'est lui qui sème (la session est posée). */
  await page.evaluate(async () => { await SIGH.store.hydraterServeur(); SIGH.store.collection('patients', { module: 'M1' }).all(); });
  return { page, erreurs, fermer: async () => {
    await navigateur.close();
    try { fs.unlinkSync(gabarit); } catch (e) { /* déjà retiré */ }
    try { demarrage.php.kill(); } catch (e) { /* déjà arrêté */ }
  } };
}

async function extraireRbac() {
  console.log('▶ RBAC et manifeste');
  const m = await ouvrirMaquette();
  try {
    const r = await m.page.evaluate(() => {
      const N = SIGH.nav; const propre = (x) => JSON.parse(JSON.stringify(x));
      /* seeding : toute lecture de collection amorce le magasin ; on force l'amorçage avant de lire les droits */
      try { SIGH.store.collection('rbac').all(); } catch (e) { /* le fallback lit quand même */ }
      /* `nav.js` lit la matrice AVANT que le magasin soit amorcé : on vide ses caches, comme le fait la page
         après hydratation (store.invaliderManifeste). Sans cela, TOUTE la couche de surcharges serait morte. */
      N.invaliderRbac(); N.invaliderModules(); N.appliquerRenommages();
      const roles = Object.keys(N.ROLES).map((id) => Object.assign({}, propre(N.ROLES[id]), { archive: !!N.roleArchive(id) }));
      const modules = []; const vus = new Set();
      const domaines = N.NAV.map((d) => ({ nom: d.domain, icone: d.icon || null }));
      N.NAV.forEach((d) => d.modules.forEach((mod) => {
        modules.push({ domaine: d.domain, code: mod.code, label: mod.label, icone: mod.icon || null, alias: !!mod.alias, secondaire: !!mod.secondaire,
          roles: mod.roles === undefined ? 'ALL' : propre(mod.roles), ecrans: mod.items.map((i) => i.id),
          /* Le libellé que la RANGÉE donne à un écran quand il diffère du canonique (rangées alias : « Référentiel tarifaire public » pour
             `cfg-tarifs`). Le plan du site l'affiche tel quel (E1083). Absent quand aucun libellé ne diffère. */
          libellesEcrans: (() => { const acc = {}; mod.items.forEach((i) => { const c = N.get(i.id); if (c && i.label && i.label !== c.label) acc[i.id] = i.label; }); return Object.keys(acc).length ? acc : undefined; })() });
        vus.add(mod.code);
      }));
      const codes = Array.from(new Set(Object.values(N.INDEX).map((e) => e.module)));
      const ecrans = N.ids().map((id) => {
        const e = N.get(id);
        return { id, label: e.label, icone: e.icon || null, module: e.module, moduleLabel: e.moduleLabel, domaine: e.domain, hub: !!e.hub, standalone: !!e.standalone,
          universel: !!e.universel, servant: e.servant || null, parGeste: e.parGeste || undefined, parGesteEcriture: e.parGesteEcriture || undefined, sousReglage: e.sousReglage || undefined, jeuImport: e.jeuImport || undefined,
          /* Une PAGE DE JEU d'import est visible de qui détient le droit VOIR du jeu (`jeuImport`) : le domaine Dart ne connaît pas ce drapeau (lot IMP-C), il lit donc `roles`. On exporte
             ici les rôles qui détiennent le jeu (pas l'union du module), de sorte que le calcul du poste à partir du manifeste égale la matrice de la maquette aux défauts. Un réglage
             `droitsImport` de la fiche d'un rôle n'est pas encore lu par le poste : limite du lot IMP-C, consignée. */
          roles: e.jeuImport ? Object.keys(N.ROLES).filter((r) => (e.jeuImport === '*' ? N.importsVisibles(r).length > 0 : N.droitImport(r, e.jeuImport).voir)) : propre(e.roles) };
      });
      /* Droits EFFECTIFS : ce que chaque rôle voit réellement, écran par écran (même appel que le ruban). */
      const matrice = {}; const parRole = {};
      roles.forEach((ro) => {
        matrice[ro.id] = {};
        codes.forEach((c) => { const d = N.droits(ro.id, c); matrice[ro.id][c] = d.horsMatrice ? { horsMatrice: true } : { voir: !!d.voir, editer: !!d.editer, annuler: !!d.annuler }; });
        parRole[ro.id] = {};
        ecrans.forEach((e) => {
          if (e.hub) return;
          const entree = N.get(e.id);
          let visible = false; try { visible = !!N.can(ro.id, { roles: entree.roles, module: entree.module, id: e.id, universel: entree.universel, servant: entree.servant }); } catch (x) { visible = false; }
          if (!visible) return;
          /* Une PAGE DE SAISIE porte les droits du registre qu'elle alimente (`servant`, comme `app.droits` à l'exécution) : lire les siens sur son
             module donnait au caissier l'écriture de la feuille d'inventaire qu'il lit, et retirait à l'échographiste celle du compte rendu. */
          const cible = N.ecranDesDroits(entree); const regle = (cible && N.get(cible)) || entree;
          const d = N.droitsEcran(ro.id, cible, regle.module);
          parRole[ro.id][e.id] = [d.voir ? 1 : 0, d.editer ? 1 : 0, d.annuler ? 1 : 0];
        });
      });
      /* LE DROIT D'IMPORT PAR JEU (lot IMP-A) : la déclaration du manifeste, puis ce que chaque rôle détient réellement (même appel que le bouton, `N.droitImport`), puis les deux
         faits dérivés de la matrice dont le poste aura besoin : qui SUPERVISE les lots (droit d'annuler sur chaque jeu) et qui détient la CAPACITÉ PAIE (colonne « Salaire de base »). */
      const importJeux = propre(N.IMPORTS).map((j) => ({ id: j.id, libelle: j.libelle, ecran: j.ecran, module: j.module, hotes: j.hotes, sensibilite: j.sensibilite,
        collections: j.collections, doublon: j.doublon,
        /* La matrice D'ORIGINE du jeu (V voir, I importer, A annuler) : le poste superpose à chaud les fiches RBAC (`droitsImport`) à ce défaut, comme `N.droitImport`. */
        defaut: j.rolesDefaut }));
      const importParRole = {};
      roles.forEach((ro) => {
        importParRole[ro.id] = {};
        N.IMPORTS.forEach((j) => { const d = N.droitImport(ro.id, j.id); importParRole[ro.id][j.id] = [d.voir ? 1 : 0, d.importer ? 1 : 0, d.annuler ? 1 : 0]; });
      });
      const importSupervision = roles.filter((ro) => N.superviseImport(ro.id)).map((ro) => ro.id);
      const importPaie = roles.filter((ro) => N.capacitePaie(ro.id)).map((ro) => ro.id);
      /* LES GESTES RÉSERVÉS (lot B) : la déclaration du manifeste, puis ce que chaque rôle détient réellement (même appel que la commande, `N.droitGeste`). */
      const gestesDef = propre(N.GESTES).map((g) => ({ id: g.id, libelle: g.libelle, module: g.module, ecran: g.ecran, rolesDefaut: g.rolesDefaut, defautSiEcritSur: g.defautSiEcritSur || null }));
      const gestesParRole = {};
      roles.forEach((ro) => { gestesParRole[ro.id] = {}; N.GESTES.forEach((g) => { gestesParRole[ro.id][g.id] = N.droitGeste(ro.id, g.id) ? 1 : 0; }); });
      return { roles, domaines, raccourcis: propre(N.RACCOURCIS), modules, ecrans, matrice, parRole, version: SIGH.store.VERSION || null,
        gestes: { jeux: gestesDef, parRole: gestesParRole },
        importation: { jeux: importJeux, parRole: importParRole, superviseurs: importSupervision, capacitePaie: importPaie } };
    });
    const total = Object.values(r.parRole).reduce((a, o) => a + Object.keys(o).length, 0);
    console.log(`  ${r.roles.length} rôles · ${r.modules.length} rangées · ${r.ecrans.length} entrées d'index · ${total} droits écran×rôle`);
    if (m.erreurs.length) console.log('  (avertissements de chargement : ' + m.erreurs.length + ')');
    ecrire('packages/rbac/data/rbac.json', {
      _doc: 'ENGENDRÉ par prototype_html/build/extraire.js — ne pas éditer. Source unique des droits : lue par le service de la mère, le poste, le mobile et le panneau. parRole[rôle][écran] = [voir, éditer, annuler].',
      roles: r.roles, matriceModules: r.matrice, parRole: r.parRole,
      gestes: Object.assign({ _doc: 'Gestes réservés par droit (lot B) : parRole[rôle][geste] = 1 si le rôle détient le geste d\'origine. Une surcharge de fiche (`droitsGestes`) accorde autant qu\'elle restreint ; elle se superpose à chaud, comme `droitsImport`.' }, r.gestes),
      import: Object.assign({ _doc: 'Droit d\'import par jeu : parRole[rôle][jeu] = [voir, importer, annuler]. superviseurs : droit d\'annuler sur CHAQUE jeu (lisent tous les lots). capacitePaie : écriture dans M11 (colonne Salaire de base).' }, r.importation) });
    ecrire('packages/referentiels/data/manifeste.json', {
      _doc: 'ENGENDRÉ par prototype_html/build/extraire.js — manifeste de navigation de la maquette (domaines, rangées, écrans).',
      domaines: r.domaines, raccourcis: r.raccourcis, modules: r.modules, ecrans: r.ecrans });
    return r;
  } finally { await m.fermer(); }
}

function extraireJetons() {
  console.log('▶ Jetons de design');
  const cfg = require(path.join(ROOT, 'tailwind.config.js')).theme.extend;
  const css = fs.readFileSync(path.join(ROOT, 'src/input.css'), 'utf8');
  const composants = {};
  for (const m of css.matchAll(/^\s*\.([a-z0-9-]+(?:\s*,\s*\.[a-z0-9-]+)*)\s*\{\s*@apply\s+([^;]+);/gm)) composants[m[1].replace(/\s+/g, '')] = m[2].trim().replace(/\s+/g, ' ');
  const jetons = {
    _doc: 'ENGENDRÉ par prototype_html/build/extraire.js depuis tailwind.config.js et src/input.css — ne pas éditer. Aucune couleur en dur hors de ce fichier (PRD Flutter P0-3).',
    police: cfg.fontFamily, couleurs: cfg.colors, ombres: cfg.boxShadow, animations: cfg.animation,
    tailleMinimalePt: 11, composants,
  };
  ecrire('docs/design/design-tokens.json', jetons);
  /* Dart : entiers ARGB, utilisables par un ThemeData sans importer de bibliothèque. */
  const argb = (hex) => '0xFF' + hex.replace('#', '').toUpperCase();
  let d = '// ENGENDRÉ par prototype_html/build/extraire.js — NE PAS ÉDITER.\n'
    + '// Jetons de design de la maquette (tailwind.config.js). Aucune couleur en dur ailleurs.\n'
    + '// ignore_for_file: constant_identifier_names\n\n'
    + '/// Palettes (nuance -> ARGB). Utilisation : `Color(JetonsSigh.navy[900]!)`.\n'
    + 'class JetonsSigh {\n  JetonsSigh._();\n';
  for (const [nom, nuances] of Object.entries(cfg.colors)) {
    d += `  static const Map<int, int> ${nom} = {\n` + Object.entries(nuances).map(([k, v]) => `    ${k}: ${argb(v)},`).join('\n') + '\n  };\n';
  }
  d += `  static const List<String> policeSans = [${cfg.fontFamily.sans.map((x) => `'${x}'`).join(', ')}];\n`;
  d += `  static const List<String> policeMono = [${cfg.fontFamily.mono.map((x) => `'${x}'`).join(', ')}];\n`;
  d += '  /// Taille de texte minimale (CDCT) : 11 pt équivalent.\n  static const double tailleMinimalePt = 11;\n}\n';
  ecrire('packages/domaine/lib/src/design/jetons.dart', d);
  console.log(`  ${Object.keys(cfg.colors).length} palettes · ${Object.keys(composants).length} composants CSS recensés`);
  return jetons;
}

module.exports = { ouvrirMaquette, ecrire, REPO, ROOT };
if (require.main === module) (async () => {
  const quoi = process.argv[2] || 'tout';
  if (quoi === 'rbac' || quoi === 'tout') await extraireRbac();
  if (quoi === 'jetons' || quoi === 'tout') extraireJetons();
})().catch((e) => { console.error(e); process.exit(1); });
