'use strict';
/* Captures du panneau du relais pour les manuels : relais LOCAL de test, base SQLite jetable, trois appareils fictifs. Usage (depuis apps/web) : NODE_PATH=<dossier de playwright> node tests/navigateur/capture-manuel.cjs <dossier de sortie>. Jamais le relais réel. */
const { spawn, execFileSync } = require('node:child_process');
const fs = require('node:fs'); const os = require('node:os'); const path = require('node:path');
const { chromium } = require('playwright');
const SORTIE = process.argv[2];
fs.mkdirSync(SORTIE, { recursive: true });
const PORT = 20000 + Math.floor(Math.random() * 900); const BASE = `http://127.0.0.1:${PORT}`;
const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'relais-man-')); const dbf = path.join(dir, 'relais.sqlite'); fs.writeFileSync(dbf, '');
const racine = path.join(__dirname, '..', '..');
const env = Object.assign({}, process.env, { DB_CONNECTION: 'sqlite', DB_DATABASE: dbf, RELAIS_SECRET_MERE: 'secret-demo', APP_ENV: 'local', SESSION_DRIVER: 'file', CACHE_STORE: 'file', APP_KEY: process.env.APP_KEY || 'base64:' + Buffer.alloc(32, 7).toString('base64') });
const art = (...a) => execFileSync('php', ['artisan', ...a], { env, cwd: racine, encoding: 'utf8' });
const PAGES = ['', 'clinique', 'appareils', 'boites', 'codes', 'indicateurs', 'synchronisation', 'alertes', 'journal', 'superadmin', 'parametres', 'smtp', 'hebergement', 'sauvegarde', 'sms', 'opacite', 'consultation'];
(async () => {
  art('migrate', '--force'); art('relais:superadmin', 'demo@exemple.bj', '--mot-de-passe=motdepasse-demo');
  const srv = spawn('php', ['artisan', 'serve', '--host=127.0.0.1', `--port=${PORT}`], { env: Object.assign({}, env, { PHP_CLI_SERVER_WORKERS: '1' }), cwd: racine, stdio: 'ignore', detached: true });
  let nav;
  try {
    for (let i = 0; i < 80; i++) { try { await fetch(BASE + '/panneau/connexion'); break; } catch (e) { await new Promise((r) => setTimeout(r, 250)); } }
    const post = (u, c, h) => fetch(BASE + u, { method: 'POST', headers: Object.assign({ 'content-type': 'application/json', accept: 'application/json' }, h || {}), body: JSON.stringify(c) });
    for (const n of ['poste-demo-aaaa1111', 'poste-demo-bbbb2222', 'mobile-demo-cccc3333']) {
      const code = 'CODE-' + n; await post('/mere/code', { hash: require('node:crypto').createHash('sha256').update(code).digest('hex') }, { 'x-mere': 'secret-demo' }); await post('/appairage', { code, uuid: n });
    }
    await post('/mere/code', { hash: require('node:crypto').createHash('sha256').update('CODE-LIBRE').digest('hex') }, { 'x-mere': 'secret-demo' });
    nav = await chromium.launch({ args: ['--no-sandbox'] });
    for (const [nom, w, h, pages] of [['bureau', 1440, 900, PAGES], ['mobile', 390, 844, ['', 'appareils']]]) {
      const ctx = await nav.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: 1, hasTouch: w < 1024 });
      const page = await ctx.newPage();
      await page.goto(BASE + '/panneau/connexion');
      if (nom === 'bureau') await page.screenshot({ path: path.join(SORTIE, `rls-connexion.png`) });
      await page.fill('#courriel', 'demo@exemple.bj'); await page.fill('#mot_de_passe', 'motdepasse-demo');
      await Promise.all([page.waitForURL(/\/panneau\/?$/), page.click('button[type=submit]')]);
      for (const p of pages) {
        const rep = await page.goto(BASE + '/panneau' + (p ? '/' + p : ''), { waitUntil: 'networkidle' });
        console.log(nom, p || 'tableau', rep && rep.status());
        await page.screenshot({ path: path.join(SORTIE, `rls-${nom}-${p || 'tableau'}.png`), fullPage: nom === 'bureau' ? false : false });
      }
      await ctx.close();
    }
  } finally { if (nav) await nav.close(); try { process.kill(-srv.pid); } catch (e) { try { srv.kill(); } catch (e2) {} } }
  console.log('FINI');
})().catch((e) => { console.error(e); process.exit(1); });
