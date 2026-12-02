/* AUDIT DES ACTIONS PAR PROFIL — « VÉRIFIER TT LES ACTIONS DISABLE OU ABLE ».
 *
 * La question posée est simple et le contrôle habituel ne la pose jamais :
 * sur chaque écran, un profil qui n'a PAS le droit de modifier voit-il quand
 * même un bouton « Modifier » ? Un profil qui n'a pas le droit d'annuler
 * voit-il un bouton « Archiver » ?
 *
 * `npm run check` n'y répond pas : il ouvre les pages sous un seul profil et
 * ne lit pas les boutons. Cet audit ouvre CHAQUE écran sous CHAQUE profil qui
 * y a accès, relève les commandes d'écriture affichées, et les confronte aux
 * droits que le moteur RBAC accorde.
 *
 * DEUX FAUTES SYMÉTRIQUES, ET LA SECONDE EST LA PLUS GRAVE :
 *   - PROMETTRE : afficher « Modifier » à qui ne peut pas modifier. Le
 *     bouton mène à un refus, ou pire, à une modification qui ne s'enregistre
 *     pas.
 *   - CACHER : ne rien afficher à qui a le droit. L'agent croit le logiciel
 *     incomplet et ressaisit ailleurs.
 */
'use strict';
const fs = require('fs');
const path = require('path');
const BANC = require('./_banc');
const http = require('http');
const puppeteer = require('puppeteer');
const ROOT = path.resolve(__dirname, '..');
const PORT = Number(process.env.SIGH_PORT_AUDIT) || 8161;
function findBrowser() {
  const c = [process.env.CHROME_PATH, 'C:/Program Files/Google/Chrome/Application/chrome.exe',
    'C:/Program Files (x86)/Google/Chrome/Application/chrome.exe',
    'C:/Program Files/Microsoft/Edge/Application/msedge.exe'].filter(Boolean);
  for (const x of c) if (fs.existsSync(x)) return x;
  return null;
}
const MIME = { '.php': 'text/html; charset=utf-8', '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8', '.json': 'application/json', '.woff2': 'font/woff2',
  '.jpeg': 'image/jpeg', '.jpg': 'image/jpeg', '.png': 'image/png', '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon' };
function serve() {
  return new Promise((r) => {
    const s = http.createServer((req, res) => {
      if (req.url.indexOf('/api/') === 0) { BANC.relayer(req, res); return; }
      const rel = decodeURIComponent(req.url.split('?')[0]).replace(/^\/+/, '') || 'index.php';
      const f = path.join(ROOT, rel);
      if (!f.startsWith(ROOT) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) {
        res.writeHead(404); res.end('404'); return;
      }
      res.writeHead(200, { 'Content-Type': MIME[path.extname(f)] || 'application/octet-stream' });
      fs.createReadStream(f).pipe(res);
    });
    s.listen(PORT, () => r(s));
  });
}

/* Les profils sondés, avec la fonction métier réelle de chacun. */
const PROFILS = [
  ['reception', 'accueil'], ['medecin', 'medecin'], ['infirmier', 'infirmier'],
  ['laborantin', 'tsl'], ['caissier', 'caissiere'], ['stock', 'stock'],
  ['comptable', 'comptable'], ['da', 'direction'], ['dm', 'medecin'],
  ['aide_soignant', 'aide_soignant'], ['echographiste', 'medecin'],
  ['surveillant', 'infirmier'], ['assistant_comptable', 'comptable'],
  ['agentadmin', 'entretien'], ['ambulancier', 'chauffeur'],
  /* Ajoutés le 07/11/2026 : l'audit ne sondait que 15 des 22 rôles, et les trois créés à la phase 2 (31/08) n'avaient jamais été sondés. */
  ['direction', 'direction'], ['chirurgien', 'medecin'], ['anesthesiste', 'medecin'], ['aide_comptable', 'comptable'],
  /* Parité avec SIGH-CBG (29/11/2026) : les quatre rôles de responsable. */
  ['responsable_radiologie', 'medecin'], ['sage_femme', 'sage_femme'], ['responsable_assurance', 'comptable'], ['responsable_bloc', 'medecin'],
];

/* Ce qu'on considère comme une commande d'ÉCRITURE. */
/* « ÉDITER » N'EST PAS UNE ÉCRITURE — c'est une IMPRESSION. Relevé sur les
   vingt-quatre libellés du prototype : « Éditer l'état », « Éditer l'arrêté de
   caisse », « Éditer le bordereau », « Éditer la quittance »… tous produisent
   un document, aucun ne modifie une donnée. Le verbe d'écriture, ici, est
   « Modifier ». Compter le premier comme une écriture faisait signaler trois
   promesses là où il n'y en avait qu'une — et un audit qui crie au loup finit
   ignoré. */
const ECRITURE = /^(nouve|nouvel|créer|ajouter|enregistrer|saisir|modifier|valider|encaisser|prescrire|admettre|délivrer|transférer|déclarer|poser|émettre|inscrire|prélever|administrer)/i;
const ANNULATION = /^(archiver|supprimer|annuler|restaurer|clôturer)/i;

(async () => {
  const server = await serve();
  /* Le sondage se fait CONTRE LA BASE : un écran vide ne promet rien, et
     l'audit conclurait à zéro promesse sans avoir rien éprouvé. */
  const php = await BANC.demarrerPhp(ROOT);
  if (!php.php) {
    console.error('\n  ÉCHEC — ' + php.raison + '\n');
    process.exit(1);
  }
  const vidage = await BANC.banc('reinitialiser');
  if (vidage.erreur) {
    console.error('\n  ÉCHEC — base du banc : ' + (vidage.detail || vidage.erreur) + '\n');
    try { php.php.kill(); } catch (e) { /* déjà mort */ }
    process.exit(1);
  }

  const browser = await puppeteer.launch({ executablePath: findBrowser(), headless: true,
    args: ['--no-sandbox', '--disable-dev-shm-usage', '--disable-gpu'] });
  const page = await browser.newPage();
  await BANC.poserSession(page);
  page.setDefaultNavigationTimeout(180000);
  page.setDefaultTimeout(180000);
  await page.setViewport({ width: 1600, height: 1100 });
  const erreurs = [];
  page.on('pageerror', (e) => erreurs.push(String(e.message)));

  /* L'inventaire des écrans et de leur module, lu au manifeste. */
  await page.goto('http://127.0.0.1:' + PORT + '/pages/dash-admin.php', { waitUntil: 'domcontentloaded' });
      await page.waitForFunction(() => {
        const c = document.getElementById('page-content');
        return !!(window.SIGH && window.SIGH.store && c && c.children.length > 0);
      }, { timeout: 180000 }).catch(() => null);
  const ecrans = await page.evaluate(() => {
    const N = window.SIGH.nav;
    const out = [];
    (N.NAV || []).forEach((dom) => (dom.modules || []).forEach((mod) => {
      (mod.items || []).forEach((it) => out.push({ id: it.id, module: mod.code, label: it.label }));
    }));
    return out;
  });
  console.log('Écrans au manifeste : ' + ecrans.length);

  const promesses = [];   /* bouton affiché sans le droit */
  const cachees = [];     /* droit accordé, aucune commande */
  let sondes = 0;

  /* --roles=admin,da : ne sonder que ces profils (l'audit complet dépasse la demi-heure sous charge). */
  const SEULS = ((process.argv.find((a) => a.startsWith('--roles=')) || '').slice(8)).split(',').filter(Boolean);
  /* --pages=m2-pathologies,cfg-tarifs : ne sonder que ces écrans (lot touchant quelques écrans : l'audit complet n'a pas à être rejoué). */
  const PAGES = ((process.argv.find((a) => a.startsWith('--pages=')) || '').slice(8)).split(',').filter(Boolean);
  for (const [role, fonction] of PROFILS) {
    if (SEULS.length && SEULS.indexOf(role) < 0) continue;
    await page.evaluate((r, f) => localStorage.setItem('sigh-cnt:session', JSON.stringify({
      role: r, nom: 'Audit ' + r, nomComplet: 'Audit ' + r, identifiant: 'audit', fonction: f,
    })), role, fonction);

    /* DÉPART NEUF. La session vient de changer, mais la page courante a été
       rendue sous le rôle PRÉCÉDENT et le manifeste garde la matrice en
       cache : sonder sans recharger mesurerait l'état d'avant. On repasse
       donc par une page neutre, qui ré-hydrate et reconstruit le cache sous
       le nouveau rôle. */
    /* LA PAGE NEUTRE NE DOIT PAS REBONDIR (10/11/2026, E2336). `dash-admin` est fermée à presque tous les profils : le garde d'accès la renvoie à `error-403`
       APRÈS un premier rendu, ce qui faisait (1) attendre 180 s, à chaque profil, un `#page-content` que cette page autonome n'a jamais, et (2) détruire le contexte
       en plein relevé quand le rebond tombait entre deux attentes (« page instable » au profil dm sous charge). On passe directement par `error-403`, page autonome
       qui monte sans garde, ne rebondit pas, et ré-hydrate le magasin ; l'attente est celle de l'AUTORITÉ du magasin (`faitAutorite`), pas d'un contenu. */
    await page.goto('http://127.0.0.1:' + PORT + '/pages/error-403.php',
      { waitUntil: 'domcontentloaded' });
    await page.waitForFunction(() => !!(window.SIGH && window.SIGH.store && window.SIGH.nav && window.SIGH.store.faitAutorite()),
      { timeout: 120000 }).catch(() => null);

    /* Les écrans que ce profil peut ouvrir, et ses droits sur chacun. */
    /* Une page que le profil n'ouvre pas rebondit (403, son propre tableau) APRÈS le
       premier rendu : le contexte est alors détruit en plein évaluate. On
       attend la page d'arrivée et on réessaie, au lieu de faire tomber l'audit. */
    for (let essai = 0; essai < 5; essai++) {
      try { await page.evaluate(() => !!window.SIGH); break; }
      catch (e) { await new Promise((r) => setTimeout(r, 1500)); }
    }
    /* Le cadre peut être détaché par le rebond lui-même : l'attente lève alors de façon SYNCHRONE, que `.catch` ne rattrape pas. */
    for (let essai = 0; essai < 5; essai++) {
      try { await page.waitForFunction(() => !!(window.SIGH && window.SIGH.store && window.SIGH.nav), { timeout: 60000 }); break; }
      catch (e) { await new Promise((r) => setTimeout(r, 1500)); }
    }
    const sonderAccessibles = (r) => {
      const N = window.SIGH.nav;
      const out = [];
      (N.NAV || []).forEach((dom) => (dom.modules || []).forEach((mod) => {
        (mod.items || []).forEach((it) => {
          /* ON NOMME LE MODULE. `can()` ne consulte la surcharge que si
             l'appelant le lui donne, et l'item du manifeste ne le porte pas :
             l'audit sondait donc des écrans que le profil ne peut PAS ouvrir,
             tombait sur la page 403 — qui n'affiche évidemment aucune
             commande — et les comptait comme « écrans en lecture qui ne le
             disent pas ». Même défaut que sur les cartes de hub et les accès
             rapides, une troisième fois. */
          const entree = Object.assign({}, it, {
            module: mod.code,
            roles: it.roles || mod.roles,
          });
          if (!N.can(r, entree)) return;
          const d = N.droitsEcran ? N.droitsEcran(r, it.id, mod.code) : N.droits(r, mod.code);
          out.push({ id: it.id, module: mod.code, editer: !!d.editer, annuler: !!d.annuler });
        });
      }));
      return out;
    };
    let accessibles = null;
    for (let essai = 0; essai < 6 && accessibles === null; essai++) {
      try { accessibles = await page.evaluate(sonderAccessibles, role); }
      catch (e) { await new Promise((r) => setTimeout(r, 2000)); try { await page.waitForFunction(() => !!(window.SIGH && window.SIGH.nav), { timeout: 60000 }); } catch (e2) { /* cadre détaché par le rebond : on réessaie au tour suivant */ } }
    }
    if (accessibles === null) throw new Error('profil ' + role + ' : page instable, sondage impossible');

    for (const e of accessibles) {
      if (PAGES.length && PAGES.indexOf(e.id) < 0) continue;
      await page.goto('http://127.0.0.1:' + PORT + '/pages/' + e.id + '.php', { waitUntil: 'domcontentloaded' });
      await page.waitForFunction(() => {
        const c = document.getElementById('page-content');
        return !!(window.SIGH && window.SIGH.store && c && c.children.length > 0);
      }, { timeout: 180000 }).catch(() => null);
      await new Promise((r) => setTimeout(r, 130));
      sondes++;
      const vu = await page.evaluate((ecrit, annul) => {
        const re = new RegExp(ecrit, 'i'), ra = new RegExp(annul, 'i');
        /* Les commandes du CONTENU de la page — on exclut le ruban, la barre
           supérieure et les accès rapides, qui ne sont pas des actions de
           l'écran. */
        const zone = document.querySelector('#page-content, main, [data-page-content]') || document.body;
        const cmd = [...zone.querySelectorAll('button, a.btn')]
          .filter((b) => b.offsetParent !== null && !b.closest('#app-topbar, #app-ribbon, #page-actions'))
          /* UN ONGLET N'EST PAS UNE COMMANDE, ni un indicateur. « À encaisser »
             est un FILTRE : il montre une liste, il n'encaisse rien. Les
             compter faisait annoncer des promesses sur des libellés. */
          .filter((b) => b.getAttribute('role') !== 'tab'
            && !b.closest('[role="tablist"], .tabs, .kpi, .kpi-grid'))
          .map((b) => ({
            texte: (b.textContent || '').trim(),
            titre: b.getAttribute('title') || '',
            inerte: b.getAttribute('aria-disabled') === 'true' || b.disabled
              || /opacity-50/.test(b.className || ''),
          }))
          .filter((b) => b.texte || b.titre)
          /* Le bouton de VALIDATION d'un référentiel (K.boutonValider, titre « Valider « … »») n'est pas une écriture de la fiche : il se garde
             par le rôle de la famille et l'ouverture de l'écran (« signer n'est pas saisir »). La Vague 92 le sonde à part. */
          .filter((b) => !/^Valider «/.test(b.titre))
          /* La VALIDATION du circuit RH (lot L5 : pointage, congé, ordre de mission ; lot L6 : proposition de planning) est un droit PROPRE, tenu au moteur (VALIDATION_RESERVEE) :
             le surveillant OUVRE ces registres pour trancher sans les saisir (editer: false). La Vague 107 et la Vague 108 la sondent à part, rôle par rôle. */
          .filter((b) => !/^Valider (ce pointage|cette demande de congé|cet ordre de mission|cette proposition)/.test(b.titre));
        const nom = (b) => (b.texte || b.titre).trim();
        return {
          ecriture: cmd.filter((b) => re.test(nom(b)) && !b.inerte).map(nom),
          annulation: cmd.filter((b) => ra.test(nom(b)) && !b.inerte).map(nom),
          /* SUR LE DOCUMENT ENTIER, et non sur la seule zone de contenu : le
             bandeau de lecture seule est posé dans l'EN-TÊTE de page (vague
             35), au-dessus de `#page-content`. */
          lectureSeule: /lecture seule|ne modifie pas|sans les saisir|consulte .* sans/i
            .test(document.body.textContent || ''),
        };
      }, ECRITURE.source, ANNULATION.source);

      /* UN TABLEAU DE BORD NE MODIFIE RIEN : ses boutons sont des raccourcis
         de navigation vers un écran où le profil a, lui, le droit d'écrire.
         Les compter comme des promesses ferait signaler un défaut là où il
         n'y en a pas — et un audit qui crie au loup finit ignoré. */
      /* ET UN ÉCRAN D'ANALYSE NON PLUS : statistiques, points, baseline,
         grand livre, balance. Ils sont en lecture PAR NATURE, non par
         habilitation — y attendre un bandeau « lecture seule » ferait
         signaler un défaut là où il n'y en a pas. C'est la même liste que
         celle d'`ecranModifiable()` dans app.js : le jour où l'une change,
         l'autre doit suivre. */
      var navigation = /^(dash-|rapports-)/.test(e.id)
        || /-(stats|stats-[a-z]+|point-[a-z]+|baseline|analytique|grand-livre|balance)$/.test(e.id);
      if (!navigation && !e.editer && vu.ecriture.length) {
        promesses.push({ role, ecran: e.id, type: 'écriture', boutons: [...new Set(vu.ecriture)].slice(0, 3) });
      }
      if (!navigation && !e.annuler && vu.annulation.length) {
        promesses.push({ role, ecran: e.id, type: 'annulation', boutons: [...new Set(vu.annulation)].slice(0, 3) });
      }
      if (!navigation && !e.editer && !vu.ecriture.length && !vu.lectureSeule) {
        cachees.push({ role, ecran: e.id });
      }
    }
    process.stdout.write('  ' + role + ' : ' + accessibles.length + ' écran(s)\n');
  }

  /* ==========================================================================
   * SONDE DU DROIT D'IMPORT (PRD-IMP 7.6, lot IMP-A) : « Importer les données » est présent SI ET SEULEMENT SI le profil détient `droitImport(jeu).importer`.
   * Les deux fautes, comme pour les écritures : PROMETTRE un bouton sans le droit (il mène à un refus du moteur), CACHER un bouton accordé (l'agent ressaisit
   * ailleurs). Elle ouvre chaque écran hôte du bouton (`[data-importer]`) et chaque page de jeu (`input[data-import-fichier]`, qui n'existe que pour qui importe),
   * sous chaque profil qui peut ouvrir l'écran, y compris l'administrateur système (que la liste des profils de l'audit ne contient pas).
   * ======================================================================== */
  const promessesImport = [], cacheesImport = [];
  let sondesImport = 0;
  const jeuxImport = await page.evaluate(() => window.SIGH.nav.IMPORTS.map((j) => ({ jeu: j.id, hotes: j.hotes, ecran: j.ecran })));
  for (const [role, fonction] of PROFILS.concat([['admin', 'direction']])) {
    if (SEULS.length && SEULS.indexOf(role) < 0) continue;
    await page.evaluate((r, f) => localStorage.setItem('sigh-cnt:session', JSON.stringify({
      role: r, nom: 'Audit ' + r, nomComplet: 'Audit ' + r, identifiant: 'audit', fonction: f,
    })), role, fonction);
    await page.goto('http://127.0.0.1:' + PORT + '/pages/error-403.php', { waitUntil: 'domcontentloaded' });
    await page.waitForFunction(() => !!(window.SIGH && window.SIGH.store && window.SIGH.nav && window.SIGH.store.faitAutorite()), { timeout: 120000 }).catch(() => null);
    for (const j of jeuxImport) {
      const cibles = j.hotes.map((h) => ({ id: h, genre: 'hote' })).concat([{ id: j.ecran, genre: 'page' }]);
      for (const c of cibles) {
        if (PAGES.length && PAGES.indexOf(c.id) < 0) continue;
        const ouvre = await page.evaluate((r, id) => { const N = window.SIGH.nav, e = N.get(id); return !!e && N.can(r, { id: id, roles: e.roles, module: e.module }); }, role, c.id).catch(() => false);
        if (!ouvre) continue;
        await page.goto('http://127.0.0.1:' + PORT + '/pages/' + c.id + '.php', { waitUntil: 'domcontentloaded' });
        await page.waitForFunction(() => {
          const x = document.getElementById('page-content');
          return !!(window.SIGH && window.SIGH.store && window.SIGH.store.faitAutorite && window.SIGH.store.faitAutorite() && x && x.children.length > 0);
        }, { timeout: 180000 }).catch(() => null);
        await new Promise((r) => setTimeout(r, 150));
        sondesImport++;
        const v = await page.evaluate((jeu, genre, r) => {
          const droit = window.SIGH.nav.droitImport(r, jeu).importer;
          const present = genre === 'hote'
            ? [...document.querySelectorAll('[data-importer]')].filter((x) => x.offsetParent !== null).some((x) => x.getAttribute('data-importer').split(',').indexOf(jeu) >= 0)
            : !!document.querySelector('input[data-import-fichier="' + jeu + '"]');
          return { droit: droit, present: present };
        }, j.jeu, c.genre, role);
        if (v.present && !v.droit) promessesImport.push({ role, ecran: c.id, jeu: j.jeu });
        if (!v.present && v.droit) cacheesImport.push({ role, ecran: c.id, jeu: j.jeu });
      }
    }
    process.stdout.write('  import ' + role + ' : sondé\n');
  }

  console.log('\n' + '─'.repeat(72));
  console.log('AUDIT DES ACTIONS PAR PROFIL');
  console.log('─'.repeat(72));
  console.log('Sondages : ' + sondes + ' (écran × profil)');
  console.log('\nPROMESSES — un bouton actif sans le droit correspondant : ' + promesses.length);
  promesses.slice(0, 40).forEach((p) => {
    console.log('  ✗ ' + p.role.padEnd(20) + p.ecran.padEnd(28) + p.type + ' : ' + p.boutons.join(', '));
  });
  if (promesses.length > 40) console.log('  … ' + (promesses.length - 40) + ' autre(s)');

  console.log('\nÉCRANS EN LECTURE QUI NE LE DISENT PAS : ' + cachees.length);
  /* ON NOMME LE PROFIL. Un signalement qui dit « 1 profil » oblige à le
     chercher, et ce qu'on ne peut pas reproduire d'un coup, on ne le corrige
     pas. */
  const parEcran = {};
  cachees.forEach((c) => { (parEcran[c.ecran] = parEcran[c.ecran] || []).push(c.role); });
  Object.keys(parEcran).sort((a, b) => parEcran[b].length - parEcran[a].length).slice(0, 25)
    .forEach((k) => console.log('  · ' + k.padEnd(30) + parEcran[k].join(', ')));

  console.log('\nSONDE DU DROIT D\'IMPORT (7.6) : ' + sondesImport + ' sondage(s) (écran hôte ou page de jeu × profil)');
  console.log('  PROMETTRE : « Importer les données » présent sans le droit d\'importer : ' + promessesImport.length);
  promessesImport.slice(0, 20).forEach((p) => console.log('    ✗ ' + p.role.padEnd(20) + p.ecran.padEnd(26) + p.jeu));
  console.log('  CACHER : droit d\'importer accordé, aucun bouton : ' + cacheesImport.length);
  cacheesImport.slice(0, 20).forEach((p) => console.log('    ✗ ' + p.role.padEnd(20) + p.ecran.padEnd(26) + p.jeu));
  console.log('\nErreurs JS : ' + erreurs.length);
  erreurs.slice(0, 5).forEach((e) => console.log('   ' + e));
  console.log('─'.repeat(72));

  await browser.close();
  server.close();
  try { php.php.kill(); } catch (e) { /* déjà mort */ }
})();
