#!/usr/bin/env python3
"""Contrôle du dossier `presentation/poste/` :
(1) aucune trace de l'autre clinique (CBG : Baguidi, Parakou, « L'AS DU CŒUR », son IFU, son RCCM, ses téléphones) dans le TEXTE des PDF ni dans les fichiers texte ;
(2) l'identité de CNT est PRÉSENTE : chaque PDF porte « NASSIERA » ou « CNT » dans son texte (sauf les pièces de la liste SANS_NOM, dites et justifiées) ;
(3) chaque PDF s'ouvre, compte au moins une page et porte le tampon SPÉCIMEN ; (4) pas de tiret cadratin dans les fichiers texte engendrés ; (5) taille totale.
Sort avec un code non nul au moindre manquement.

Usage : python3 tool/specimens/controler.py ../../presentation/poste   (dépendance : PyMuPDF)
"""
import os
import re
import sys

try:
    import pymupdf as fitz
except ImportError:
    import fitz

# Motifs de l'autre clinique (sigle CBG). Ils ne peuvent pas être lus d'un autre dépôt : ce fichier est le seul à les porter.
AUTRE_CLINIQUE = [
    "Baguidi", "Parakou", "Zongo", "L'AS DU C", "L’AS DU C", "cliniquebaguidi",
    "3201001996110", "RB/PKO", "0416/ONMB", "95 74 69 56", "95 95 99 14", "97 09 34 99",
    "bien-être est notre raison",
]
INTERDIT = re.compile("|".join(re.escape(m) for m in AUTRE_CLINIQUE) + r"|\bCBG\b|CBG-", re.IGNORECASE)
PRESENT = re.compile(r"NASSIERA|\bCNT\b|CNT-|CNT/", re.IGNORECASE)
TIRET = re.compile("[—–]")
# Règle de la Direction : aucun « SAGE » visible (la reprise s'appelle « Inventaire initial (reprise) »). Le mot suivi d'un trait d'union est un morceau de « sage-femme » coupé en fin de ligne.
SAGE = re.compile(r"(?<![A-Za-z])SAGE(?![A-Za-z-])")
# Pièces qui ne portent pas la dénomination dans leur texte (le fichier relatif, et la raison).
SANS_NOM = {}


def main() -> int:
    racine = sys.argv[1] if len(sys.argv) > 1 else "../../presentation/poste"
    erreurs, n, octets, pages = [], 0, 0, 0
    for d, _, fichiers in os.walk(racine):
        for f in sorted(fichiers):
            chemin = os.path.join(d, f)
            rel = os.path.relpath(chemin, racine).replace("\\", "/")
            octets += os.path.getsize(chemin)
            if f.lower().endswith(".pdf"):
                n += 1
                doc = fitz.open(chemin)
                pages += doc.page_count
                if doc.page_count < 1:
                    erreurs.append(f"{chemin} : aucune page")
                if "specimen-tamponne" not in (doc.metadata.get("keywords") or ""):
                    erreurs.append(f"{chemin} : tampon SPÉCIMEN absent")
                texte = ""
                for page in doc:
                    t = page.get_text()
                    texte += t
                    m = INTERDIT.search(t)
                    if m:
                        erreurs.append(f"{chemin} p.{page.number + 1} : trace de l'autre clinique « {m.group(0)} »")
                        break
                if SAGE.search(texte):
                    erreurs.append(f"{chemin} : « SAGE » visible (règle de la Direction)")
                if not PRESENT.search(texte) and rel not in SANS_NOM:
                    erreurs.append(f"{chemin} : ni « NASSIERA » ni « CNT » dans le texte")
                doc.close()
            elif f.lower().endswith((".md", ".json", ".txt")):
                t = open(chemin, encoding="utf-8").read()
                m = INTERDIT.search(t)
                if m:
                    erreurs.append(f"{chemin} : trace de l'autre clinique « {m.group(0)} »")
                if f.lower().endswith(".md") and TIRET.search(t):
                    erreurs.append(f"{chemin} : tiret cadratin ou demi-cadratin")
    print(f"{n} PDF, {pages} pages, {octets / 1e6:.1f} Mo ; {len(erreurs)} anomalie(s)")
    for e in erreurs:
        print("  -", e)
    return 1 if erreurs else 0


if __name__ == "__main__":
    sys.exit(main())
