// PAGE DE GARDE DES MANUELS : bloc « ÉDITEUR », éditeur additionnel, bloc « MAÎTRISE D'OEUVRE » et ligne de version, insérés dans la section `.couverture` de chaque
// manuel par docs/manuels/generer.mjs (une seule implémentation pour tous les manuels). Le bloc est celui dicté par la Direction le 30/11/2026, le même partout.
import { readFileSync } from 'node:fs';
import { resolve, join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const ici = dirname(fileURLToPath(import.meta.url));
export const racineDepot = resolve(ici, '..', '..');
export const dossierLivraison = join(racineDepot, 'livraison', 'manuels');
const esc = (s) => String(s ?? '').replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);

/** Le bloc de la page de garde, IDENTIQUE dans tous les manuels (décision de la Direction du 30/11/2026 : il remplace l'ancien texte neutre « voir l'écran »).
 *  Aucun fichier de couverture n'est plus lu : les coordonnées sont celles que la Direction a dictées. */
export const BLOC_GARDE = {
  editeur: { titre: 'ÉDITEUR', nom: 'Dr MASSENON Rhodes', fonction: 'Docteur en Génie Logiciel', telephones: ['+229 01 51 33 50 40'], courriels: ['rarhodes06@gmail.com'] },
  editeurAdditionnel: { titre: 'ÉDITEUR (avec)', nom: 'Ingr KOWI Alfred' },
  maitriseOeuvre: { titre: "MAÎTRISE D'OEUVRE", nom: 'FAGUEZ SARL', description: "Cabinet d'accompagnement des PME dans le cadre du PAEB", projet: "Projet d'Appui à l'Entrepreneuriat au Bénin (PAEB)" },
};

/** Rend { reelle: true, donnees, version } : toujours le bloc de la Direction (l'option --neutre n'existe plus pour la couverture). */
export function lireCouverture(neutre = false, sortie = null) {
  const version = JSON.parse(readFileSync(join(ici, 'couverture.exemple.json'), 'utf8')).version;
  return { reelle: true, donnees: BLOC_GARDE, version };
}

/** Le texte de gauche du pied de page : celui du manuel, suivi de l'éditeur et de la maîtrise d'œuvre quand la couverture est réelle (échappé). */
export function textePied(pied, couverture) {
  // Le pied dit exactement « SIGH-CNT — Manuel d’utilisation » (Direction, 25/11/2026) : l'éditeur et la maîtrise d'œuvre sont sur la page de garde, plus au pied.
  return pied;
  // eslint-disable-next-line no-unreachable
  if (!couverture.reelle) return pied;
  const d = couverture.donnees;
  const parts = [d.editeur?.nom && `Éditeur : ${esc(d.editeur.nom)}`, d.maitriseOeuvre?.nom && `Maîtrise d’œuvre : ${esc(d.maitriseOeuvre.nom)}`].filter(Boolean);
  return parts.length ? `${pied} · ${parts.join(' · ')}` : pied;
}

/** Le HTML de la garde (inséré avant `<div class="meta">`). */
export function htmlGarde(couverture) {
  const version = `<div class="garde-version">${esc(couverture.version)}</div>`;
  const d = couverture.donnees;
  const e = d.editeur, a = d.editeurAdditionnel, m = d.maitriseOeuvre;
  const editeur = `<div class="bloc editeur"><div class="etiquette">${esc(e.titre || 'ÉDITEUR')}</div><div class="nom">${esc(e.nom)}</div>`
    + `<div class="fonction">${esc(e.fonction)}</div>`
    + (e.telephones?.length ? `<div class="coord">${e.telephones.map(esc).join(' · ')}</div>` : '')
    + (e.courriels?.length ? `<div class="coord">${e.courriels.map(esc).join('<br>')}</div>` : '')
    + (a?.nom ? `<div class="additionnel"><span class="etiquette">${esc(a.titre || 'ÉDITEUR')}</span> <span class="nom">${esc(a.nom)}</span></div>` : '')
    + '</div>';
  const moe = `<div class="bloc moe"><div class="etiquette">${esc(m.titre || 'MAÎTRISE D’ŒUVRE')}</div><div class="nom">${esc(m.nom)}</div>`
    + `<div class="fonction">${esc(m.description)}</div>${m.projet ? `<div class="coord">${esc(m.projet)}</div>` : ''}</div>`;
  return `<div class="garde">${version}<div class="garde-blocs">${editeur}${moe}</div></div>`;
}
