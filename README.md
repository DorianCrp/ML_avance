# Projet INF5062 2026-2027

Une meilleure précision implique-t-elle une meilleure robustesse adversariale ? Étude sur EuroSAT.

## Contenu

- `Sujet/` contient le sujet du projet.
- `Code/CREPIN_QUENTEL_BRAULT.ipynb` est le notebook des expériences.
- `Rapport/CREPIN_QUENTEL_BRAULT.typ` est le rapport, compilé avec Typst.

## Exécuter le notebook

```
pip install -r requirements.txt
cd Code
jupyter notebook CREPIN_QUENTEL_BRAULT.ipynb
```

EuroSAT est téléchargé dans `Code/data/` au premier lancement. Le dossier `Code/outputs/` fournit les résultats des 36 modèles et les 3 modèles utilisés pour le contrôle de force. Le notebook s'exécute donc sans réentraîner les modèles. Pour tout recalculer, il suffit de supprimer `Code/outputs/`. Les figures sont écrites dans `Rapport/figures/`.

## Compiler le rapport

```
cd Rapport
typst compile CREPIN_QUENTEL_BRAULT.typ
```
