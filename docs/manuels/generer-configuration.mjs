#!/usr/bin/env node
// MANUEL DE CONFIGURATION DU POSTE MÈRE ET DES POSTES FILEULS de SIGH-CNT : même structure que celui de la clinique sœur (principe et installateur, réseau local,
// poste mère, contrôles PowerShell, poste fileul de A à Z, dépannage, liste de contrôle, puis le relais web), écrit d'après le code RÉEL du poste et du relais de CNT
// (docs/architecture/CONFORMITE-manuel-configuration-mere-fileuls.md). Ce que le poste ne fait pas ou ce qui n'a pas été essayé est DIT (chapitre 9).
//   node docs/manuels/generer-configuration.mjs [--sans-pdf] [--livraison]
// Les chapitres 2, 3 et 8 sont ceux du manuel administrateur (src/admin/ch-reseau-local.html, ch-poste-mere.html, ch-relais-web.html), inclus tels quels : une seule
// rédaction pour les deux manuels. Les données du serveur de la clinique (machine, adresse locale, adresse du relais) sont lues dans le fichier PRIVÉ
// ~/.sigh-cnt/couverture.json (clés `serveur` et `relais`) : sans fichier, elles se disent « à renseigner ». Elles n'entrent jamais dans git.
// L'assemblage se fait dans src/.configuration-prive/ (ignoré par git), qui reçoit aussi les captures citées par les chapitres inclus.
import { readFileSync, writeFileSync, mkdirSync, existsSync, rmSync, cpSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { homedir } from 'node:os';
import { spawnSync } from 'node:child_process';
import { ici, racine, ouverture, fermeture, tableauGestes, manifeste, ecranParId, titreEcran, esc } from './commun.mjs';

const args = process.argv.slice(2);
const livraison = args.includes('--livraison');
const fichierPrive = process.env.SIGH_COUVERTURE || join(homedir(), '.sigh-cnt', 'couverture.json');
const prive = existsSync(fichierPrive) ? JSON.parse(readFileSync(fichierPrive, 'utf8')) : {};
const s = prive.serveur || {};
const adresse = s.adresseLocale || '&lt;adresse du serveur&gt;';
const port = s.port || 9000;
const relais = prive.relais || '';

const DOMAINES = ['Poste mère', 'Relais en ligne'];
const cat = readFileSync(join(ici, 'src/utilisateur/catalogue.html'), 'utf8');
const jetons = [...cat.matchAll(/<h2 id="[^"]*">[\s\S]*?<\/h2>|<h3 id="[^"]*">[\s\S]*?<\/h3>|<section class="cat-fiche" id="ecran-([^"]+)">[\s\S]*?<\/section>/g)];
const fichesMere = [], fichesRelais = [];
let h2 = null, h3 = null;
for (const m of jetons) {
  const t = m[0];
  if (t.startsWith('<h2')) { h2 = t; h3 = null; } else if (t.startsWith('<h3')) { h3 = t; } else {
    const e = ecranParId[m[1]];
    if (!e || !DOMAINES.includes(e.domaine)) continue;
    const cible = e.domaine === 'Poste mère' ? fichesMere : fichesRelais;
    if (h2) { cible.push(h2); h2 = null; }
    if (h3) { cible.push(h3); h3 = null; }
    cible.push(t);
  }
}
const tab = (tete, lignes, largeur = '34%') => `<table class="tableau"><thead><tr>${tete.map((t, i) => `<th${i === 0 ? ` style="width:${largeur}"` : ''}>${t}</th>`).join('')}</tr></thead><tbody>${lignes.map((l) => `<tr>${l.map((c) => `<td>${c}</td>`).join('')}</tr>`).join('')}</tbody></table>`;

const donnees = tab(['Réglage', 'Valeur'], [
  ['Machine du poste mère', esc(s.machine || 'à renseigner')],
  ['Adresse du serveur sur le réseau local', `<code>${adresse}</code> (à réserver dans la box)`],
  ['Réseau des postes', esc(s.reseau || 'à renseigner')],
  ['Port de la mère', `<code>${esc(port)}</code> (9000 par défaut, de 1024 à 65535)`],
  ['Adresse à saisir sur les fileuls', `<code>http://${adresse}:${esc(port)}</code>`],
  ['Adresse du relais web de la clinique', relais ? `<code>${esc(relais)}</code>` : 'à renseigner : l’adresse est une donnée de configuration, jamais écrite dans le code du poste (l’adresse de production prévue est <code>https://sigh.nassieratoo.com</code>, à confirmer)'],
  ['Rôle du serveur', 'Poste mère : allumé en permanence, sur onduleur, branché par câble, session Windows ouverte'],
  ['Codes d’appairage', 'À usage unique et annulables ; <b>sans expiration par défaut</b> (réglage <code>mere.validiteCodeAppairageMinutes</code> à 0 ; une durée de 1 à 10 080 minutes les fait expirer). Valeur proposée, à valider par la Direction.'],
]);
const installateur = `<h2 id="installateur">1.2 L’installateur, page par page</h2>
<p>Un seul installateur, <b>SIGH_Poste_Setup_&lt;version&gt;.exe</b>, sert le serveur et tous les postes. Il demande un compte administrateur Windows. Les pages ci-dessous sont celles que l’installateur affiche après le choix du dossier d’installation ; elles sont décrites d’après le script de l’installateur (<code>apps/poste/installer/sigh_poste.iss</code>), <b>qui n’a pas été exécuté sous Windows pour ce manuel</b> : les fenêtres montrées sont une reconstitution, pas une capture.</p>
<figure class="assistant"><div class="fenetre">
<div class="tete"><b>Adresse du relais web de la clinique</b><span>Où ce poste joindra-t-il la clinique ?</span></div>
<div class="corps"><p>Saisissez l’adresse du relais web de la clinique, donnée par l’administrateur. Un poste neuf y dépose sa demande d’accès sans autre saisie. Laissez vide si vous ne la connaissez pas : le poste pourra rejoindre la clinique avec un code d’appairage.</p><span class="champ">Adresse du relais web de la clinique :</span><div class="saisie">${esc(relais)}</div></div>
<div class="pied"><span>&lt; Précédent</span><span>Suivant &gt;</span><span>Annuler</span></div></div>
<figcaption>Page 1 : l’adresse du relais web (la même sur le serveur et sur les fileuls). L’installateur refuse une adresse mal formée.</figcaption></figure>
<figure class="assistant"><div class="fenetre">
<div class="tete"><b>Rôle de ce poste</b><span>Ce poste est-il le serveur de la clinique ?</span></div>
<div class="corps"><p>Le poste mère s’installe sur UNE seule machine par clinique : le serveur, allumé en permanence, à adresse fixe. Tous les autres postes sont des postes fileuls : ils n’ont rien à régler ici.</p><div class="choix">◉ Poste mère (le serveur de la clinique)</div><div class="choix">○ Poste fileul (tout autre poste)</div></div>
<div class="pied"><span>&lt; Précédent</span><span>Suivant &gt;</span><span>Annuler</span></div></div>
<figcaption>Page 2 : le rôle. Sur le serveur, « Poste mère » ; sur tous les autres postes, « Poste fileul ».</figcaption></figure>
<figure class="assistant"><div class="fenetre">
<div class="tete"><b>Port du service de la mère</b><span>Sur quel port les autres postes joindront-ils la mère ?</span></div>
<div class="corps"><p>Le port par défaut est 9000 (à valider avec l’administrateur du réseau). Ne le changez que si un autre programme du serveur l’utilise déjà. Les postes fileuls saisiront l’adresse de la mère avec ce port : http://adresse-du-serveur:port.</p><span class="champ">Port (de 1024 à 65535) :</span><div class="saisie">${esc(port)}</div></div>
<div class="pied"><span>&lt; Précédent</span><span>Suivant &gt;</span><span>Annuler</span></div></div>
<figcaption>Page 3 (poste mère seulement) : le port. On garde la valeur proposée ; une valeur hors bornes est refusée.</figcaption></figure>
<figure class="assistant"><div class="fenetre">
<div class="tete"><b>Réseau du poste mère</b><span>Que doit préparer l’installation sur ce serveur ?</span></div>
<div class="corps"><p>Ces deux options sont recommandées sur le serveur de la clinique. Décochées, elles se posent plus tard à la main.</p><div class="choix">☑ Autoriser les autres postes de la clinique à joindre cette mère (règle du pare-feu Windows, réseau Privé seulement)</div><div class="choix">☑ Démarrer la mère automatiquement à l’ouverture de session de cette machine (fenêtre réduite)</div></div>
<div class="pied"><span>&lt; Précédent</span><span>Installer</span><span>Annuler</span></div></div>
<figcaption>Page 4 (poste mère seulement) : le pare-feu et le démarrage automatique. On laisse les deux cases cochées.</figcaption></figure>
<p>Options de l’installation silencieuse : <code>/MERE=1</code>, <code>/PORT=9000</code>, <code>/PAREFEU=0</code>, <code>/DEMARRAGE=0</code>, <code>/RELAIS=https://…</code>. À la fin de l’installation, l’installateur lance le logiciel. Le premier écran est décrit au chapitre 3.</p>`;

// Le corps du manuel : le gabarit src/configuration/corps.html, les données du serveur et l'installateur y sont posés.
let corps = readFileSync(join(ici, 'src/configuration/corps.html'), 'utf8')
  .replace('<!--DONNEES-SERVEUR-->', donnees)
  .replace('<!--INSTALLATEUR-->', installateur)
  .replaceAll('<!--ADRESSE-LOCALE-->', esc(s.adresseLocale || '<adresse du serveur>'))
  .replaceAll('<!--PORT-->', esc(port));

const gesteLib = (id) => esc((gestesParId[id] || {}).libelle || id);
const gestesParId = Object.fromEntries(JSON.parse(readFileSync(join(ici, 'src/admin/references.json'), 'utf8')).gestes.map((g) => [g.id, g]));

const chapitre9 = `
<h1 class="chap" id="difference"><span class="no">9.</span> Ce que CNT fait autrement, ce qui est proposé, ce qui n’est pas vérifié</h1>
<p class="chapo">Ce manuel décrit ce que font le poste et le relais de CNT, tels que le code les fait. Ce chapitre dit, sans rien cacher, ce qui diffère du manuel de la clinique sœur ou n’existe pas encore, et ce que personne n’a pu essayer.</p>
<h2 id="difference-ecarts">9.1 Ce que CNT fait autrement ou n’a pas encore</h2>
${tab(['Sujet', 'Ce qu’il en est à CNT'], [
  ['Durée de validité d’un code d’appairage', 'La mère accepte une durée choisie à l’émission, mais la fenêtre « Appairer » ne la propose pas : le code est sans expiration par défaut, la durée se règle dans les paramètres de la clinique. Faut-il rétablir le champ ? À trancher par la Direction.'],
  ['Réattribuer un poste fileul à un autre utilisateur', '<b>Pas encore porté</b> : la mère n’émet pas de code de première connexion, le poste ne l’applique pas. Pour changer d’agent sur un poste, créer le compte de l’agent sur ce poste ou reprendre le poste (écran « Reprise d’un poste »).'],
  ['Mettre à jour le logiciel', 'CNT a son propre service de mise à jour sans perte de données (écran « Mettre à jour le logiciel », geste réservé de lancement). L’installateur n’exige pas de fichier d’autorisation avant d’installer par-dessus : l’adopter ou non est une décision de la Direction (une garde de l’installateur ne se vérifie pas sans Windows).'],
  ['Plages de numéros par année', 'La table des plages de la mère ne garde pas l’année : « Codes reçus » et « Restants » se disent « non disponible » (aucun compte inventé).'],
  ['Assistant « Configurations à faire avant l’utilisation »', 'Il détecte l’état à l’ouverture et toutes les deux secondes fenêtre ouverte ; il n’écoute pas encore le magasin à chaque écriture.'],
  ['Livraison « sans jeu de démonstration »', 'Aucune variante de l’installateur ne retire le jeu : on l’archive par l’écran « Réinitialisation de production » ; la carte d’archivage est toujours visible.'],
  ['Relais : SMS', 'Pas de mode d’essai qui ferait croire à un envoi : un fournisseur réel (Twilio ou Vonage) ou « non configurée ».'],
  ['Relais : double authentification', 'Le relais de CNT ne la prend pas en charge (la page des comptes le dit). Le mot de passe d’un superadmin compte 8 caractères au moins.'],
  ['Relais : adresse', 'L’adresse de production prévue est <code>https://sigh.nassieratoo.com</code>, valeur de configuration. Quelques textes et réglages (par exemple l’adresse publique de la satisfaction) citent encore un autre exemple : à unifier.'],
  ['Demande d’accès', 'Une demande d’accès n’expire jamais (« Sans limite ») : décision du 29/11/2026.'],
], '28%')}
<h2 id="difference-valider">9.2 Propositions à valider par la Direction</h2>
<ul>
<li>Les gestes réservés <b>${gesteLib('gerer_appairage')}</b>, <b>${gesteLib('systeme_administrer')}</b> et <b>${gesteLib('lancer_mise_a_jour')}</b> : la répartition d’origine est une proposition, réglable à la fiche des droits d’un rôle.</li>
<li>Les réglages de demande d’accès, les seuils de synchronisation, les réglages du chemin des fileuls, les limites de la passerelle SMS du relais.</li>
<li>La durée de validité d’un code à l’émission, la garde de l’installateur, la réattribution d’un poste, les plages par année (9.1).</li>
</ul>
<h2 id="difference-verifie">9.3 Ce qui n’est pas vérifié</h2>
<p>Vérifié par des essais automatiques sur un ordinateur de développement : le moteur de la mère, le pont vers le relais (contre un vrai relais Laravel local), les écrans du poste, le panneau du relais. <b>Non vérifié</b> : Windows réel (installateur, règle du pare-feu, tâche planifiée, connexion automatique de la session), le chiffrement de la base locale (SQLCipher), deux machines physiques, le débit du réseau de la clinique, un fournisseur de SMS réel, un serveur de courriel réel, l’imprimante de caisse et le boîtier MECeF. Les images de l’installateur sont des reconstitutions, les résultats PowerShell des exemples de forme.</p>
<h2 id="difference-gestes">9.4 Les gestes réservés du poste</h2>
${tableauGestes()}
`;

const annexes = `
<h1 class="chap annexe" id="annexe-a"><span class="no">A.</span> Les écrans du poste mère, un par un</h1>
<p>${fichesMere.filter((f) => f.startsWith('<section')).length} fiches : le groupe « Poste mère » du ruban.</p>
${fichesMere.join('\n')}
<h1 class="chap annexe" id="annexe-b"><span class="no">B.</span> Les écrans « Relais en ligne » du poste</h1>
${fichesRelais.join('\n')}
`;

const html = ouverture({
  titre: 'Configuration du poste mère et des postes fileuls',
  titreLong: 'Configuration du poste mère<br>et des postes fileuls',
  sousTitre: 'Installer, ouvrir et configurer la mère, puis chaque poste fileul, pas à pas ; le relais web.',
  pied: 'SIGH-CNT, Configuration mère et fileuls',
  css: ['manuel.css'],
}) + '\n' + corps + chapitre9 + annexes + fermeture;

// Assemblage privé : le dossier frère de admin/ et captures/, pour que les inclusions et les images se résolvent comme dans le manuel administrateur.
const tmp = join(ici, 'src', '.configuration-prive');
rmSync(tmp, { recursive: true, force: true });
mkdirSync(join(tmp, 'captures'), { recursive: true });
cpSync(join(ici, 'src/configuration/manuel.css'), join(tmp, 'manuel.css'));
writeFileSync(join(tmp, 'manuel.html'), html);
const sources = [html, ...['ch-reseau-local', 'ch-poste-mere', 'ch-relais-web'].map((c) => readFileSync(join(ici, `src/admin/${c}.html`), 'utf8'))].join('\n');
const noms = new Set([...sources.matchAll(/data-capture="captures\/([^"]+)"/g), ...sources.matchAll(/src="captures\/([^"]+)\.png"/g)].map((m) => m[1]));
let n = 0;
for (const nom of noms) {
  for (const ext of ['png', 'json']) {
    const f = join(ici, 'src/admin/captures', `${nom}.${ext}`);
    if (existsSync(f)) { cpSync(f, join(tmp, 'captures', `${nom}.${ext}`)); n++; }
  }
}
console.log(`configuration : ${fichesMere.filter((f) => f.startsWith('<section')).length} fiches mère, ${fichesRelais.filter((f) => f.startsWith('<section')).length} fiches relais ; ${n} fichiers de captures repris`);
// Les chapitres inclus sont relus depuis src/admin/ : un lien ../admin/… depuis le dossier d'assemblage.
if (!args.includes('--sans-pdf')) {
  const sortie = join(racine, 'livraison/manuels', 'Manuel-Configuration-Mere-et-Fileuls-SIGH-CNT.pdf');
  mkdirSync(dirname(sortie), { recursive: true });
  const r = spawnSync(process.execPath, [join(ici, 'generer.mjs'), '--livraison', tmp, sortie], { stdio: 'inherit', cwd: racine });
  rmSync(tmp, { recursive: true, force: true });
  process.exit(r.status ?? 1);
}
