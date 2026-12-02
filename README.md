# Projet INF5062 2026-2027

Une meilleure précision implique-t-elle une meilleure robustesse adversariale ? Étude sur EuroSAT.

## Contenu

- `Sujet/` contient le sujet du projet.
- `Code/Projet_Robustesse_EuroSAT.ipynb` est le notebook des expériences.
- `Rapport/Rapport.typ` est le rapport, compilé avec Typst.

## Exécuter le notebook

```
pip install -r requirements.txt
cd Code
jupyter notebook Projet_Robustesse_EuroSAT.ipynb
```

Un GPU est conseillé. EuroSAT est téléchargé dans `Code/data/` au premier lancement. Les points de contrôle et les résultats sont enregistrés dans `Code/outputs/` et ne sont pas recalculés s'ils existent déjà. Les figures sont écrites dans `Rapport/figures/`.

## Compiler le rapport

```
cd Rapport
typst compile Rapport.typ
```

Les valeurs notées XX dans le rapport sont à remplir à partir des sorties du notebook.
