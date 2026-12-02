#!/usr/bin/env python3
"""Dernière étape du dossier `presentation/poste/` : (1) apposer la mention SPÉCIMEN (tamponner.py) ; (2) réécrire INDEX.md et README.md (à partir de README.modele.md) avec pages, taille et particularité de chaque
spécimen, la liste des documents NON produits (non_produits.json) et les gabarits recensés sans spécimen propre.

Usage : python3 tool/specimens/finaliser.py ../../presentation/poste   (dépendance : PyMuPDF)
"""
import json
import os
import sys

try:
    import pymupdf as fitz
except ImportError:
    import fitz

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tamponner import tamponner  # noqa: E402

# Les intitulés et l'ordre des modules sont écrits par `noms.dart` dans couverture.json (clé `modules`) : une seule source.
MODULES = {}
ORDRE = []

# Ce que tel spécimen montre de particulier, au-delà de l'en-tête et du pied communs (clé : nom de fichier sans extension).
PARTICULARITES = {
    "ticket-de-caisse-80-mm": "Rouleau 80 mm (gabarit distinct du A4) : bloc MECeF (NIM, code DGI, compteurs).",
    "badge-du-personnel-carte-cr80": "Carte CR80 (85,6 × 54 mm), recto puis verso ; ni IFU ni RCCM.",
    "planche-de-badges-a4": "Planche de cartes CR80 (recto puis verso).",
    "selection-lignes-cochees-d-un-tableau": "Gabarit commun de l'impression des lignes cochées d'un tableau sans titre propre ; les écrans concernés sont listés plus bas.",
    "selection-liste-filtree-d-un-registre": "Gabarit commun des « Imprimer la sélection » de plusieurs registres.",
}


def aff(t):
    """Titre tel qu'il s'affiche dans INDEX.md et README.md : pas de tiret cadratin (règle de rédaction), le fichier garde le titre slugifié."""
    return t.replace(" " + chr(0x2014) + " ", " : ").replace(chr(0x2014), ":").replace(chr(0x2013), "-")


def pages_et_taille(chemin):
    d = fitz.open(chemin)
    n = d.page_count
    d.close()
    return n, os.path.getsize(chemin)


def main():
    racine = sys.argv[1] if len(sys.argv) > 1 else "../../presentation/poste"
    ici = os.path.dirname(os.path.abspath(__file__))
    nb = 0
    for d, _, fs in os.walk(racine):
        for f in fs:
            if f.lower().endswith(".pdf") and tamponner(os.path.join(d, f)):
                nb += 1
    print(f"{nb} PDF tamponné(s)")

    couv = json.load(open(os.path.join(racine, "couverture.json"), encoding="utf-8"))
    lignes = couv["specimens"]
    MODULES.update({k: v[1] for k, v in couv["modules"].items()})
    ORDRE[:] = list(MODULES)
    for l in lignes:
        l["pages"], l["octets"] = pages_et_taille(os.path.join(racine, l["fichier"]))
    # classement : par module dans l'ordre du logiciel, puis par document
    lignes.sort(key=lambda l: (ORDRE.index(l["module"]) if l["module"] in ORDRE else 99, l["document"].lower()))
    total = sum(l["octets"] for l in lignes)
    out = []
    out.append("# Index et couverture des spécimens\n")
    out.append("Fichier **engendré** par `apps/poste/tool/specimens/finaliser.py` à partir de `couverture.json` (écrit par `generer_specimens_test.dart`) : ne pas l’éditer à la main.\n")
    out.append(f"**{len(lignes)} spécimens**, {sum(l['pages'] for l in lignes)} pages, {total / 1e6:.1f} Mo de PDF.\n")
    out.append("## Couverture par module\n")
    out.append("| Module | Spécimens |\n|---|---|")
    regroupe = {}
    for l in lignes:
        regroupe.setdefault(MODULES.get(l["module"], l["module"]), []).append(l)
    for nom in dict.fromkeys(MODULES.get(l["module"], l["module"]) for l in lignes):
        out.append(f"| {nom} | {len(regroupe[nom])} |")
    out.append("")
    for nom, ls in regroupe.items():
        out.append(f"## {nom}\n")
        out.append("| Document | Fichier | Pages | Écran source | Rôle | Particularité |")
        out.append("|---|---|---|---|---|---|")
        for l in ls:
            stem = os.path.splitext(os.path.basename(l["fichier"]))[0]
            out.append(f"| {aff(l['document'])} | [`{l['fichier']}`]({l['fichier']}) | {l['pages']} | `{l['ecran']}` | {l['role']} | {PARTICULARITES.get(stem, '')} |")
        out.append("")
    np = json.load(open(os.path.join(ici, "non_produits.json"), encoding="utf-8"))
    out.append("## Documents NON produits, et pourquoi\n")
    out.append("| Module | Document | Écran | Raison |\n|---|---|---|---|")
    for x in np:
        out.append(f"| {x['module']} | {aff(x['document'])} | `{x['ecran']}` | {x['raison']} |")
    out.append("")
    mg = couv.get("memeGabarit", [])
    if mg:
        out.append("## Éditions qui partagent un gabarit commun (`transverse/`)\n")
        out.append("Un seul spécimen par gabarit les représente ; les éditions suivantes ne diffèrent que par les colonnes et le titre du registre :\n")
        for g in mg:
            out.append(f"- {aff(g)}")
        out.append("")
    open(os.path.join(racine, "INDEX.md"), "w", encoding="utf-8").write("\n".join(out))
    # README.md : texte du modèle + chiffres + index par module (nom lisible du document, lien, ce qu'il montre de particulier)
    modele = open(os.path.join(ici, "README.modele.md"), encoding="utf-8").read()
    chiffres = f"**{len(lignes)} spécimens** en {len(regroupe)} rubriques, {sum(l['pages'] for l in lignes)} pages, {total / 1e6:.1f} Mo (le plus lourd : {max(lignes, key=lambda l: l['octets'])['fichier']}, {max(l['octets'] for l in lignes) / 1e3:.0f} Ko)."
    idx = []
    for nom, ls in regroupe.items():
        idx.append(f"### {nom}\n")
        for l in ls:
            stem = os.path.splitext(os.path.basename(l["fichier"]))[0]
            note = PARTICULARITES.get(stem, "")
            plus = f", {note}" if note else ""
            idx.append(f"- [{aff(l['document'])}]({l['fichier']}) ({l['pages']} p.){plus}")
        idx.append("")
    open(os.path.join(racine, "README.md"), "w", encoding="utf-8").write(modele.replace("{{CHIFFRES}}", chiffres).replace("{{INDEX_PAR_MODULE}}", "\n".join(idx)).replace("{{NB_NON_PRODUITS}}", str(len(np))))
    json.dump(couv, open(os.path.join(racine, "couverture.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(f"INDEX.md : {len(lignes)} spécimens, {total / 1e6:.1f} Mo")


if __name__ == "__main__":
    main()
