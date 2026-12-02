#!/usr/bin/env node
// GUIDE GÉNÉRAL SIMPLIFIÉ de SIGH-CNT (100 pages au plus) : pour l'agent qui découvre le logiciel. Faits lus du poste (manifeste, rbac, shell) ; captures du poste.
//   node docs/manuels/generer-guide.mjs [--sans-pdf] [--neutre] [--livraison]
import { writeFileSync, mkdirSync } from 'node:fs';
import { join } from 'node:path';
import { spawnSync } from 'node:child_process';
import { ici, racine, ouverture, fermeture, tableauRoles, tableauDomaines, manifeste, esc } from './commun.mjs';

const args = process.argv.slice(2);
const livraison = args.includes('--livraison');
const cap = (nom, legende) => `<figure class="cat-capture"><img src="../captures/${nom}.png" alt="${esc(legende)}"><figcaption>${esc(legende)}</figcaption></figure>`;
const html = ouverture({ titre: 'Guide général simplifié SIGH-CNT', titreLong: 'Guide général simplifié<br>SIGH-CNT', sousTitre: 'Découvrir le logiciel de la clinique, sans connaissance en informatique' }) + `
<h1 class="chap" id="bienvenue">1. Bienvenue</h1>
<p>SIGH-CNT est le logiciel de gestion de la CLINIQUE NASSIERA TOO SARL. Il remplace les cahiers, les classeurs et les fichiers séparés par un seul outil : dossiers des patients, consultations, laboratoire, pharmacie et stocks, caisse, comptabilité, personnel et paie. Ce guide est court : il vous apprend à ouvrir une session, à vous repérer et à demander de l’aide. Le détail de chaque écran est dans le <i>Manuel utilisateur</i>, et le manuel de votre profil ne présente que vos écrans.</p>
<div class="encadre info" data-titre="Votre devise"><p>Votre santé, notre raison de vivre.</p></div>
<h2 id="regles">1.1 Quatre règles à retenir</h2>
<ol>
<li><b>Un compte, une personne.</b> Chaque agent a son identifiant et son mot de passe. On ne prête jamais sa session : chaque action est enregistrée au nom de son auteur, avec la date et l’heure.</li>
<li><b>Une commande absente veut dire « pas le droit ».</b> Le logiciel ne grise pas une commande interdite, il la retire de l’écran. Si un collègue voit un bouton que vous ne voyez pas, vos rôles diffèrent.</li>
<li><b>Rien ne se supprime.</b> On archive, et l’archivage peut être annulé par qui en a le droit.</li>
<li><b>Un refus s’explique.</b> Quand le logiciel refuse un geste, le message dit pourquoi et ce qu’il faut faire pour le corriger.</li>
</ol>

<h1 class="chap" id="session">2. Ouvrir et fermer sa session</h1>
<h2 id="connexion">2.1 Se connecter</h2>
<ol class="etapes">
<li>Ouvrez le logiciel SIGH-CNT sur votre poste : l’écran de connexion s’affiche.</li>
<li>Saisissez votre <b>identifiant</b> et votre <b>mot de passe</b>.</li>
<li>Validez : vous arrivez sur l’écran d’accueil de votre rôle.</li>
</ol>
${cap('ins-06-connexion', 'L’écran de connexion du poste.')}
<h2 id="verrou">2.2 Quitter votre poste</h2>
<p>Le menu du profil, en haut à droite (votre nom et votre rôle), propose deux commandes : <b>Verrouiller l’écran</b> (la session est suspendue, votre mot de passe la rouvre sur le même écran) et <b>Se déconnecter</b> (la session est fermée). Après 15 minutes sans activité, le poste se verrouille de lui-même.</p>
<div class="encadre attention" data-titre="Attention"><p>Si vous quittez votre poste, verrouillez-le. Ne laissez jamais une session ouverte sans surveillance.</p></div>

<h1 class="chap" id="reperes">3. Se repérer dans l’écran</h1>
<h2 id="ruban">3.1 Le ruban</h2>
<p>Le menu est un ruban horizontal en haut de l’écran. Chaque onglet est un domaine ; sous l’onglet choisi, des rangées regroupent les écrans d’un même module. Vous ne voyez que les domaines et les écrans de votre rôle.</p>
${tableauDomaines()}
<h2 id="barre">3.2 La barre du haut</h2>
<ul>
<li><b>Recherche</b> (Ctrl K) : tapez un nom de patient, de produit, d’employé ou d’écran ; un clic sur un résultat ouvre l’écran visé.</li>
<li><b>Actions</b> : les actions rapides de votre rôle.</li>
<li><b>Plein écran</b> (F11, Échap pour quitter).</li>
<li><b>Pastille de synchronisation</b> : Synchronisé, Synchronisation…, En retard, Hors ligne, Poste suspendu, ou En attente du premier échange. Hors ligne, le poste continue de travailler et renvoie vos saisies quand la liaison revient.</li>
<li><b>Cloche</b> : vos alertes non acquittées.</li>
<li><b>Votre profil</b> : Mon compte, Notifications, Aide &amp; À propos, Contactez l’éditeur, Verrouiller l’écran, Se déconnecter.</li>
</ul>
<h2 id="roles">3.3 Les rôles de la clinique</h2>
${tableauRoles()}

<h1 class="chap" id="aide">4. Demander de l’aide</h1>
<ul>
<li>Le menu du profil ouvre <b>Aide &amp; À propos</b> et <b>Contactez l’éditeur</b>.</li>
<li>Pour un droit qui vous manque, adressez-vous à l’administrateur : lui seul règle la fiche des droits d’un rôle.</li>
<li>Pour un mot de passe perdu, adressez-vous à l’administrateur.</li>
<li>Ne communiquez jamais votre mot de passe, même à un collègue ou à l’administrateur.</li>
</ul>
<div class="encadre info" data-titre="Aller plus loin"><p>Le <i>Manuel utilisateur</i> décrit les ${manifeste.ecrans.length} écrans du poste ; le manuel de votre profil ne retient que les écrans de votre rôle ; le <i>Manuel administrateur</i> et le manuel <i>Configuration du poste mère et des postes fileuls</i> s’adressent à ceux qui installent et administrent le logiciel.</p></div>
` + fermeture;
const dossier = join(ici, 'src/general');
mkdirSync(dossier, { recursive: true });
writeFileSync(join(dossier, 'manuel.html'), html);
if (!args.includes('--sans-pdf')) {
  const sortie = join(racine, livraison ? 'livraison/manuels' : 'docs/manuels', 'Guide-general-simplifie-SIGH-CNT.pdf');
  const r = spawnSync(process.execPath, [join(ici, 'generer.mjs'), ...(args.includes('--neutre') ? ['--neutre'] : []), ...(livraison ? ['--livraison'] : []), dossier, sortie], { stdio: 'inherit', cwd: racine });
  process.exit(r.status ?? 1);
}
