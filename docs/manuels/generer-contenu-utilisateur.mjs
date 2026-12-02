#!/usr/bin/env node
// Écrit docs/manuels/src/utilisateur/manuel.html (Manuel utilisateur complet de SIGH-CNT). Les faits viennent du poste (manifeste, rbac, shell) ; le catalogue des écrans
// est inclus (generer-catalogue.mjs).
import { writeFileSync, mkdirSync } from 'node:fs';
import { join } from 'node:path';
import { ici, ouverture, fermeture, tableauRoles, tableauDomaines, tableauGestes, manifeste } from './commun.mjs';

const nbEcrans = manifeste.ecrans.length;
const html = ouverture({ titre: 'Manuel utilisateur SIGH-CNT', titreLong: 'Manuel utilisateur<br>SIGH-CNT', sousTitre: 'Le poste de travail, écran par écran, pour tous les agents' }) + `
<h1 class="chap" id="lire">1. Lire ce manuel</h1>
<h2 id="public">1.1 À qui il s’adresse</h2>
<p>Ce manuel s’adresse à tous les agents de la CLINIQUE NASSIERA TOO SARL qui utilisent le poste de travail SIGH-CNT : accueil, soins, laboratoire, pharmacie, caisse, comptabilité, ressources humaines, administration et Direction. Il décrit le <b>poste</b> (le logiciel installé sur les ordinateurs de la clinique). L’installation, les comptes, la synchronisation et le relais web sont traités dans le <i>Manuel administrateur</i> et dans le manuel <i>Configuration du poste mère et des postes fileuls</i>.</p>
<h2 id="conventions">1.2 Conventions</h2>
<ul>
<li>Les noms exacts des écrans, des boutons et des champs sont écrits en <b>gras</b>, comme à l’écran.</li>
<li>Un chemin se lit avec la flèche : <span class="ch">Finances ➔ Facturation &amp; Caisse ➔ Caisse</span> veut dire : ouvrir l’onglet Finances du ruban, puis la rangée Facturation &amp; Caisse, puis l’écran Caisse.</li>
<li>Une <b>commande absente</b> veut dire « pas le droit » : le poste ne grise jamais une commande interdite, il la retire. Si un collègue voit un bouton que vous ne voyez pas, vos rôles diffèrent.</li>
<li>Rien ne se supprime : on archive, et l’archivage peut être annulé par qui en a le droit.</li>
<li>Chaque action est enregistrée au nom de son auteur, avec la date et l’heure. Il n’y a aucune action anonyme et aucun compte partagé.</li>
</ul>
<h2 id="captures">1.3 D’où viennent les captures</h2>
<p>Les captures sont celles du poste lui-même, ouvert sur le <b>jeu de démonstration</b> livré avec le logiciel, à la taille de 1440 sur 900 points, sous le rôle Administrateur système (qui voit tous les écrans). Les noms du personnel et des patients y sont remplacés par des noms de démonstration. Votre écran peut montrer moins de commandes : chaque rôle ne voit que ce que ses droits permettent.</p>
<div class="encadre info" data-titre="Ce que ce manuel ne dit pas"><p>Les captures ont été produites par des tests automatiques du poste, sur un ordinateur de développement. Ce manuel n’affirme rien sur le comportement de l’imprimante de caisse, du boîtier MECeF, du chiffrement de la base sous Windows ou de la charge à 30 agents : ces points n’ont pas été vérifiés en conditions réelles. Quand un écran figure au manifeste sans avoir été capturé, sa fiche le dit.</p></div>

<h1 class="chap" id="roles">2. Les rôles et ce qu’ils voient</h1>
<p>Chaque agent a un compte personnel rattaché à un <b>rôle</b>. Le rôle décide des écrans que l’agent ouvre ; la <b>fonction</b> décide de certaines capacités (par exemple signer comme prescripteur) ; le <b>secteur</b> limite le périmètre (Laboratoire, Pharmacie, Consultation, Imagerie médicale, Maternité, Hospitalisation et soins, Direction). Sur chaque écran, le droit a trois niveaux : <b>voir</b>, <b>éditer</b> (créer, modifier) et <b>annuler</b> (archiver, annuler une pièce).</p>
<h2 id="roles-liste">2.1 Les rôles de la clinique</h2>
<p>Les rôles en service au poste, avec l’écran sur lequel chacun arrive et le nombre d’écrans que ses droits d’origine lui ouvrent (l’administrateur peut ajuster ces droits pour un rôle).</p>
${tableauRoles()}
<div class="encadre attention" data-titre="Attention"><p>Un rôle fermé (archivé) n’ouvre plus de session. Une surcharge de la fiche d’un rôle peut accorder des droits autant qu’en retirer : le tableau ci-dessus montre les droits d’origine, votre clinique a pu les modifier.</p></div>
<h2 id="ruban">2.2 Le ruban et ses domaines</h2>
<p>Le menu est un ruban horizontal : des onglets (les domaines), puis, sous l’onglet choisi, des rangées regroupant les écrans d’un module. Le poste compte ${nbEcrans} écrans au manifeste ; un agent n’y voit que ceux de son rôle.</p>
${tableauDomaines()}
<h2 id="gestes">2.3 Les gestes réservés</h2>
<p>Certains gestes sensibles sont réservés à des rôles précis, quel que soit l’écran : sans le geste, la commande est absente. L’administrateur peut attribuer ou retirer un geste à un rôle depuis la fiche des droits.</p>
${tableauGestes()}

<h1 class="chap" id="prise-en-main">3. Prendre en main le poste</h1>
<h2 id="connexion">3.1 Se connecter, verrouiller, se déconnecter</h2>
<p>À l’ouverture du logiciel, un poste déjà installé affiche l’écran de connexion : saisissez votre <b>identifiant</b> et votre <b>mot de passe</b>, personnels. Un poste qui n’a encore aucun compte affiche d’abord l’écran <b>Installation du poste</b> (voir le manuel de configuration).</p>
<figure class="cat-capture"><img src="../captures/ins-06-connexion.png" alt="Écran de connexion"><figcaption>L’écran de connexion.</figcaption></figure>
<ul>
<li><b>Verrouillage</b> : après 15 minutes sans activité, la session est suspendue sans être fermée ; le mot de passe la rouvre sur l’écran quitté. Le menu du profil propose aussi <b>Verrouiller l’écran</b>.</li>
<li><b>Fin de session</b> : le menu du profil (en haut à droite, votre nom et votre rôle) propose <b>Se déconnecter</b>. La déconnexion est journalisée.</li>
</ul>
<h2 id="barre">3.2 La barre supérieure</h2>
<table class="tableau"><thead><tr><th style="width:30%">Élément</th><th>Ce qu’il fait</th></tr></thead><tbody>
<tr><td><b>Recherche globale</b> (Ctrl K)</td><td>Un champ « Rechercher un patient, un produit, un employé, un écran… » : un résultat ouvre l’écran visé.</td></tr>
<tr><td><b>Actions</b></td><td>Les actions rapides du rôle.</td></tr>
<tr><td><b>Plein écran</b> (F11)</td><td>Bascule le plein écran ; Échap le quitte.</td></tr>
<tr><td><b>Pastille de synchronisation</b></td><td>Dit l’état du poste : Synchronisé, Synchronisation…, En retard, Hors ligne, Poste suspendu ou En attente du premier échange. Un poste hors ligne continue de travailler et renvoie ses saisies au retour de la liaison.</td></tr>
<tr><td><b>Décisions en attente de la mère</b></td><td>Sur un fileul, une pastille compte les décisions signées sur ce poste que la mère n’a pas encore appliquées. Elle est absente quand rien n’attend ; ce n’est jamais un blocage.</td></tr>
<tr><td><b>Cloche</b></td><td>Les alertes non acquittées routées pour votre rôle ; le badge est le compte réel.</td></tr>
<tr><td><b>Profil</b></td><td>Menu : Paramètres système, Mon compte, Notifications, Aide &amp; À propos, Contactez l’éditeur, Journal d’audit (selon vos droits), puis Verrouiller l’écran et Se déconnecter.</td></tr>
</tbody></table>
<h2 id="tableaux">3.3 Les tableaux</h2>
<p>La plupart des écrans présentent un tableau avec recherche, tri et filtres. Le geste réservé <b>Exporter ou imprimer les lignes d’un tableau</b> (voir 2.3) ouvre les commandes d’export (classeur .xlsx, fichier .csv, impression des lignes cochées) ; sans lui, ces commandes sont absentes. Un refus est toujours nommé : le message dit la cause et le geste qui la corrige.</p>

<h1 class="chap" id="telephone">4. Le téléphone (application mobile)</h1>
<p>L’application mobile de SIGH-CNT est réservée au personnel de la clinique (soignant, sage-femme, réception, Direction). Elle ne parle <b>jamais</b> au réseau local : elle passe uniquement par le <b>relais web</b>, qui ne transporte que des enveloppes chiffrées. Elle travaille sur un <b>lot</b> de dossiers préparé pour sa tournée : sans connexion, elle continue sur ce lot et renvoie ses saisies au retour du réseau.</p>
<div class="encadre info" data-titre="D’où viennent ces captures"><p>Les captures du téléphone viennent de tests automatiques de l’application sur un ordinateur de développement, avec un faux moteur de synchronisation et des lots de démonstration aux noms fictifs. Rien n’affirme ici le comportement sur un téléphone réel (Android, iOS), ni la liaison avec le relais réel de la clinique.</p></div>
<h2 id="tel-appairage">4.1 Appairer le téléphone et choisir son code PIN</h2>
<p>Un téléphone s’appaire avec un <b>code d’appairage</b> et une <b>clé</b> remis par l’administrateur depuis la mère (écran Appareils et appairage ; la clé s’affiche aussi en code QR). Un téléphone dont l’appairage est à refaire le dit et demande un nouveau code qui nomme son service. Ensuite, l’agent choisit un <b>code PIN</b> qu’il saisit à chaque ouverture.</p>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m01-appairage.png" alt="L’appairage du téléphone."><figcaption>L’appairage du téléphone.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m02-pin-choix.png" alt="Le choix du code PIN."><figcaption>Le choix du code PIN.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m03-pin.png" alt="La saisie du code PIN à l’ouverture."><figcaption>La saisie du code PIN à l’ouverture.</figcaption></figure>
<h2 id="tel-tournee">4.2 Ma tournée et le dossier du patient</h2>
<p>L’accueil du soignant est <b>Ma tournée</b> : l’agenda du jour, avec les visites planifiées d’un jour passé à confirmer, puis l’onglet <b>Dossiers du lot</b>. Un dossier montre l’identité, la couverture (carte valide ou non), les allergies, le motif de la visite, les dernières constantes (avec la mention « Hors bornes » pour la valeur concernée), les notes et les prescriptions.</p>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m04-accueil-agenda.png" alt="Ma tournée."><figcaption>Ma tournée.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m05-dossiers-lot.png" alt="Les dossiers du lot."><figcaption>Les dossiers du lot.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m06-dossier.png" alt="Le dossier du patient."><figcaption>Le dossier du patient.</figcaption></figure>
<h2 id="tel-soins">4.3 Saisir : constantes, consultation à domicile, prescription, demande d’analyse</h2>
<ul>
<li><b>Saisir les constantes</b> : la valeur hors bornes est dite à l’écran.</li>
<li><b>Consultation à domicile</b> : une note de consultation, enregistrée sur le téléphone puis remontée à la mère.</li>
<li><b>Prescription</b> et <b>demande d’analyse</b> (champ « Examens demandés ») : saisies sur le téléphone, remontées à la mère.</li>
</ul>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m07-constantes.png" alt="La saisie des constantes."><figcaption>La saisie des constantes.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m08-consultation.png" alt="La consultation à domicile."><figcaption>La consultation à domicile.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m09-prescription.png" alt="La prescription."><figcaption>La prescription.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m10-demande-analyse.png" alt="La demande d’analyse."><figcaption>La demande d’analyse.</figcaption></figure>
<h2 id="tel-sagefemme">4.4 La maternité : consultations prénatale et postnatale, surveillance</h2>
<p>Pour la sage-femme, l’accueil et le dossier ouvrent les fiches de maternité : consultation prénatale (CPN), consultation postnatale (CPoN) et surveillance.</p>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m11-accueil-sagefemme.png" alt="L’accueil de la sage-femme."><figcaption>L’accueil de la sage-femme.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m12-dossier-sagefemme.png" alt="Le dossier de maternité."><figcaption>Le dossier de maternité.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m13-cpn.png" alt="La consultation prénatale."><figcaption>La consultation prénatale.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m14-cpon.png" alt="La consultation postnatale."><figcaption>La consultation postnatale.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m15-surveillance.png" alt="La surveillance."><figcaption>La surveillance.</figcaption></figure>
<h2 id="tel-reception">4.5 La réception : ouvrir un dossier et orienter</h2>
<p>Le profil réception crée un dossier depuis le téléphone (<b>Ouvrir le dossier</b>), liste les <b>dossiers ouverts depuis ce téléphone</b> et oriente le patient vers un service.</p>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m16-reception.png" alt="La réception."><figcaption>La réception.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m16b-reception-cree.png" alt="Un dossier créé depuis le téléphone."><figcaption>Un dossier créé depuis le téléphone.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m17-orientation.png" alt="L’orientation du patient."><figcaption>L’orientation du patient.</figcaption></figure>
<h2 id="tel-lot">4.6 Le lot, les réglages, « À traiter » et Mon service</h2>
<p>Le <b>lot</b> dit ce que le téléphone détient. Les <b>réglages</b> donnent le profil et le rôle. « À traiter » regroupe ce qui demande une action. <b>Mon service</b> montre l’activité du service de l’agent, à condition que son appairage nomme un service.</p>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m18-lot.png" alt="Le lot."><figcaption>Le lot.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m19-reglages.png" alt="Les réglages."><figcaption>Les réglages.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m20-a-traiter.png" alt="« À traiter »."><figcaption>« À traiter ».</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m21-mon-service.png" alt="Mon service."><figcaption>Mon service.</figcaption></figure>
<h2 id="tel-synchro">4.7 Synchronisation et réappairage</h2>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m22-synchronisation.png" alt="L’état de la synchronisation du téléphone."><figcaption>L’état de la synchronisation du téléphone.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m23-reappairage-requis.png" alt="Un réappairage est requis."><figcaption>Un réappairage est requis.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m24-reappairage-saisie.png" alt="La saisie du nouveau code d’appairage."><figcaption>La saisie du nouveau code d’appairage.</figcaption></figure>
<h2 id="tel-direction">4.8 Le téléphone de la Direction</h2>
<p>Le profil Direction ouvre un tableau de bord et les validations en attente.</p>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m25-direction-tableau.png" alt="Le tableau de la Direction."><figcaption>Le tableau de la Direction.</figcaption></figure>
<figure class="cat-capture"><img style="width:34%" src="../captures-mobile/m26-direction-validations.png" alt="Les validations de la Direction."><figcaption>Les validations de la Direction.</figcaption></figure>

<h1 class="chap" id="ecrans">5. Les écrans du poste, un par un</h1>
<p>L’annexe suivante est le <b>catalogue de tous les écrans</b> du poste : pour chacun, son titre exact, son chemin dans le ruban, son rôle, les rôles qui y ont accès et une capture. C’est la partie de référence de ce manuel.</p>
<!-- INCLURE catalogue.html -->
` + fermeture;
mkdirSync(join(ici, 'src/utilisateur'), { recursive: true });
writeFileSync(join(ici, 'src/utilisateur/manuel.html'), html);
console.log('manuel.html (utilisateur) écrit.');
