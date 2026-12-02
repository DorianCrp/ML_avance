// ============================================================================
//  RAPPORT — INF5062 Projet Deep Learning 2026-2027
//  Précision et robustesse adversariale : une étude sur EuroSAT
//  Template : charte du rapport fourni (couleurs, titres, encadrés), adaptée au
//  format « article de 5 pages maximum + annexes ».
// ============================================================================

// --- Interrupteur : false = squelette (placeholders), true = lit results/ et figures/
#let has-results = false
#let results-path = "results/summary.json"
#let fig-dir = "figures/"

// --- Métadonnées (à compléter)
#let titre = "Une meilleure précision implique-t-elle une meilleure robustesse adversariale ?"
#let sous-titre = "Étude sur EuroSAT : le levier d'amélioration de la précision compte"
#let auteurs = ("[Prénom NOM]", "[Prénom NOM]", "[Prénom NOM]")
#let date-rapport = datetime.today().display("[day]/[month]/[year]")

// --- Palette
#let accent = rgb("#1f3a5f")
#let accent-clair = rgb("#e8eef6")
#let good = rgb("#2e7d32")
#let bad = rgb("#b3261e")
#let warnc = rgb("#b26a00")

// --- Document
#set document(title: titre, author: auteurs)
#set page(
  paper: "a4",
  margin: (x: 2.0cm, top: 2.2cm, bottom: 2.0cm),
  numbering: "1 / 1",
  header: context {
    if here().page() > 1 {
      set text(8.5pt, fill: luma(90))
      grid(columns: (1fr, auto), [INF5062 — Projet Deep Learning · EuroSAT], [Précision et robustesse adversariale])
      v(-4pt)
      line(length: 100%, stroke: 0.5pt + accent)
    }
  },
)
#set text(font: "New Computer Modern", size: 10.3pt, lang: "fr")
#set par(justify: true, leading: 0.6em, spacing: 0.85em)
#set list(indent: 0.4em, body-indent: 0.5em, spacing: 0.5em)
#set enum(indent: 0.4em, body-indent: 0.5em)
#set math.equation(numbering: none)
#show link: set text(fill: accent)

#set heading(numbering: "1.1")
#show heading.where(level: 1): it => {
  v(0.7em, weak: true)
  block(width: 100%, below: 0.6em)[
    #set text(14pt, weight: "bold", fill: accent)
    #if it.numbering != none [#counter(heading).display(it.numbering)#h(0.5em)]#it.body
    #v(-0.5em)
    #line(length: 100%, stroke: 0.8pt + accent)
  ]
}
#show heading.where(level: 2): it => {
  v(0.45em, weak: true)
  block(below: 0.4em)[
    #set text(11pt, weight: "bold", fill: accent)
    #if it.numbering != none [#counter(heading).display(it.numbering)#h(0.4em)]#it.body
  ]
}
#show figure.caption: set text(8.8pt)
#show table: set text(8.6pt)
#set table(inset: (x: 4pt, y: 3.2pt), stroke: 0.4pt + luma(170))

// --- Encadrés (repris du template)
#let note(titre: none, body) = block(
  width: 100%, inset: 7pt, radius: 3pt, fill: accent-clair, stroke: (left: 2.5pt + accent),
)[#if titre != none [#text(weight: "bold", fill: accent)[#titre.] ]#body]

#let warning(body) = block(
  width: 100%, inset: 7pt, radius: 3pt, fill: rgb("#fff4e0"), stroke: (left: 2.5pt + warnc),
)[#text(weight: "bold", fill: warnc)[Attention.] #body]

#let todo(body) = block(
  width: 100%, inset: 6pt, radius: 3pt, fill: rgb("#fdecea"), stroke: (left: 2.5pt + bad),
)[#text(weight: "bold", fill: bad)[À compléter après les expériences.] #text(size: 9.3pt)[#body]]

// --- Formatage des résultats
#let R = if has-results { json(results-path) } else { none }
#let pc(v) = if v == none [—] else [#calc.round(v * 100, digits: 1)]
#let num(v, d: 2) = if v == none [—] else [#calc.round(v, digits: d)]
#let eidx(e) = R.meta.eps255.position(x => x == e)

#let fig(file, cap, width: 100%, h: 5cm) = figure(
  if has-results { image(fig-dir + file, width: width) } else {
    rect(width: width, height: h, fill: luma(246), stroke: 0.6pt + luma(170))[
      #align(center + horizon, text(fill: luma(100), style: "italic", size: 9pt)[Figure produite par le notebook : #raw(file)])
    ]
  },
  caption: cap,
)

// ============================================================================
//  EN-TÊTE DU RAPPORT
// ============================================================================
#block(width: 100%, inset: (x: 0pt, y: 0pt))[
  #set par(justify: false)
  #grid(columns: (4pt, 1fr), column-gutter: 10pt,
    rect(width: 4pt, height: 3.1cm, fill: accent),
    [
      #text(9pt, fill: luma(90), tracking: 0.04em)[INF5062 · MACHINE LEARNING AVANCÉ · DEEP LEARNING · 2026-2027]
      #v(2pt)
      #text(18pt, weight: "bold", fill: accent)[#titre]
      #v(1pt)
      #text(11.5pt, style: "italic")[#sous-titre]
      #v(5pt)
      #text(10pt)[#auteurs.join("  ·  ")] #h(1fr) #text(9pt, fill: luma(90))[#date-rapport]
    ],
  )
]
#v(4pt)

#note(titre: "Résumé")[
  Sur EuroSAT (10 classes d'occupation du sol, images Sentinel-2 de 64 × 64 pixels), nous testons si l'amélioration de la précision propre d'un CNN améliore sa robustesse adversariale L∞. Plutôt que de comparer quelques modèles, nous construisons une famille de 13 configurations (3 graines chacune) où la précision varie par quatre leviers distincts (capacité, quantité de données, augmentation et régularisation, architecture), plus un contraste par adversarial training. La robustesse est mesurée sous FGSM et PGD-20 pour sept budgets ε entre 0,5/255 et 8/255, par la précision adversariale, le taux de succès conditionnel, un rayon de robustesse et une aire sous la courbe, avec un contrôle par bruit aléatoire de même norme. Les relations sont quantifiées par corrélations de rang avec intervalles de confiance bootstrap.
  #if has-results [
    #text(fill: bad)[*Résultat principal : à rédiger d'après la section 4.*]
  ] else [
    #text(fill: bad)[*Résultat principal : à rédiger une fois les expériences terminées (4 phrases maximum : réponse à la question, dépendance au levier, dépendance à ε, limite majeure).*]
  ]
]

// ============================================================================
= Introduction et question de recherche

Une forte précision sur des images propres ne garantit pas la stabilité des prédictions face à des perturbations choisies par un adversaire @szegedy2014 @goodfellow2015. Le sujet « une meilleure précision implique-t-elle une meilleure robustesse ? » est pourtant mal posé tel quel, pour trois raisons que notre protocole traite explicitement :

+ *Effet mécanique.* La précision adversariale est bornée par la précision propre ($A_"adv" <= A_"clean"$) : les deux grandeurs sont donc corrélées par construction. Nous utilisons des métriques conditionnelles (robustesse relative, taux de succès sur les images initialement correctes, rayon de robustesse) pour isoler la part de robustesse qui n'est pas ce simple effet.
+ *Effet plancher.* Pour des modèles entraînés de façon standard, une attaque forte à ε grand ramène toute précision près de zéro, ce qui masque toute relation. Nous balayons donc de petits budgets et utilisons un rayon de robustesse qui ne dépend pas d'un ε choisi arbitrairement.
+ *Facteur de confusion.* La précision change parce qu'on modifie quelque chose (capacité, données, régularisation, architecture). La réponse peut dépendre de ce levier, ce que des études sur une seule famille de modèles ne peuvent pas détecter. Ce point rejoint la tension entre précision et robustesse discutée dans @tsipras2019.

#note(titre: "Question de recherche")[
  Sur EuroSAT, pour des CNN entraînés de façon standard, une hausse de la précision propre obtenue par différents leviers (capacité, données, régularisation, architecture) s'accompagne-t-elle d'une hausse de la robustesse L∞ sous FGSM et PGD ? La relation dépend-elle du levier et du budget ε ? Comment se compare-t-elle à la robustesse à un bruit aléatoire de même norme, et à celle d'un modèle entraîné de façon adversariale ?
]

*Pourquoi EuroSAT.* Jeu de données de télédétection @helber2019, de domaine différent des jeux d'images d'objets des TP. Il permet de vérifier que la conclusion ne tient pas seulement à CIFAR-10, et ses images n'ont pas d'orientation canonique, ce qui justifie une augmentation par retournements et rotations (groupe diédral D4) inadaptée à d'autres domaines.

// ============================================================================
= Hypothèses

Les hypothèses ci-dessous ont été fixées *avant* les expériences, chacune avec le résultat qui l'infirmerait. Le verdict est donné en section 4.

#figure(
  table(
    columns: (auto, 1fr, 1fr),
    align: (center, left, left),
    fill: (_, y) => if y == 0 { accent-clair },
    table.header([*Réf.*], [*Hypothèse*], [*Infirmée si*]),
    [H1], [À petit budget ($epsilon <= 2\/255$), $A_"PGD"$ est positivement corrélée à $A_"clean"$ au sein d'un même levier.], [$rho <= 0$ pour au moins la moitié des leviers L1 à L4 à $epsilon <= 2\/255$.],
    [H2], [À $epsilon = 8\/255$, $A_"PGD"$ est proche de 0 pour tous les modèles standard : la précision n'informe plus (effet plancher).], [Un modèle standard garde $A_"PGD"(8\/255) > 10 %$.],
    [H3], [L'augmentation et la régularisation augmentent la précision sans augmenter proportionnellement la robustesse : le $rho$ poolé entre leviers est plus faible que les $rho$ intra-levier.], [$rho$ poolé $>=$ moyenne des $rho$ intra-levier à $epsilon = 4\/255$.],
    [H4], [Le rayon de robustesse $epsilon_"min"$ croît moins vite que l'erreur propre ne décroît.], [Entre les configurations standard extrêmes, le rapport des $epsilon_"min"$ médians est $>=$ au rapport des erreurs propres.],
    [H5], [L'adversarial training réduit la précision propre mais augmente fortement $A_"PGD"(4\/255)$ : contre-exemple direct à l'implication.], [$A_"PGD"(4\/255)$ du modèle AT $<=$ celui de la référence, ou pas de perte de précision propre.],
    [H6], [La précision est mieux corrélée à la robustesse au bruit aléatoire qu'à la robustesse PGD.], [$|rho("noise")| <= |rho("PGD")|$ à $epsilon = 8\/255$.],
  ),
  caption: [Hypothèses pré-enregistrées et critères d'infirmation.],
)

// ============================================================================
= Protocole expérimental

== Données
EuroSAT @helber2019 compte 27 000 patchs RGB de 64 × 64 pixels répartis en 10 classes (effectifs entre 2 000 et 3 000). Il n'existe pas de partition officielle : nous utilisons une partition *stratifiée et déterministe* (graine 2026) en 70 % entraînement, 10 % validation et 20 % test. Les fractions du levier « données » sont des sous-ensembles emboîtés de l'entraînement. Les images gardent leur résolution native ; la normalisation (moyenne et écart-type de l'entraînement) est encapsulée dans le modèle, de sorte que les attaques opèrent dans l'espace pixel $[0, 1]$. Toutes les décisions (époques, grille de ε, vérifications) sont prises sur la validation ; le test n'est évalué *qu'une seule fois*, à la fin.

*Ensemble d'attaque :* 1 000 images (100 par classe) tirées dans le split évalué, identiques pour tous les modèles.

== Famille de modèles : la précision comme variable contrôlée
La configuration de référence « base » est un TinyCNN (l'architecture des TP : 2 convolutions, 2 max-poolings, 2 couches denses, 136 874 paramètres) entraîné sur 50 % des données sans augmentation. Chaque levier modifie *un seul facteur* par rapport à « base » :

#figure(
  table(
    columns: (auto, auto, 1fr),
    align: (left, left, left),
    fill: (_, y) => if y == 0 { accent-clair },
    table.header([*Levier*], [*Configurations*], [*Modification*]),
    [L1 Capacité], [w0.5, w2, w4], [Largeur des canaux et de la couche cachée × 0,5 / 2 / 4.],
    [L2 Données], [f0.1, f0.25, f1.0], [10 % / 25 % / 100 % de l'entraînement (au lieu de 50 %).],
    [L3 Régularisation], [aug, aug_wd], [Augmentation D4 (retournements horizontal et vertical, transposition) ; avec AdamW weight decay 0,1.],
    [L4 Architecture], [resnet, resnet_aug], [MiniResNet à BatchNorm (3 blocs résiduels), sans puis avec augmentation D4.],
    [L5 Contraste], [at2, at4], [Adversarial training PGD à 3 pas, $epsilon = 2\/255$ et $4\/255$ (TinyCNN de référence).],
  ),
  caption: [Les 13 configurations (base incluse), chacune entraînée avec 3 graines : 39 modèles.],
)

*Entraînement commun :* AdamW, $"lr" = 10^(-3)$, 15 époques, lots de 128, point de contrôle de plus faible perte de validation propre. Le nombre d'époques est constant : les configurations à moins de données font donc moins de mises à jour, limite discutée en section 5. Les hyperparamètres sont fixés a priori et non optimisés par configuration.

== Modèle de menace et attaques
White-box, non ciblé, norme $L_infinity$, images dans $[0,1]$, modèle en mode évaluation. Le domaine admissible est $Delta_epsilon (x) = {z in [0,1]^d : norm(z - x)_infinity <= epsilon}$.
- *FGSM* @goodfellow2015 : $x^"adv" = Pi(x + epsilon dot "sign"(nabla_x ell))$.
- *PGD-20* @madry2018 : départ aléatoire, pas $alpha = epsilon \/ 4$, projection sur $Delta_epsilon (x)$ à chaque itération, un redémarrage.
- *Bruit aléatoire* (contrôle) : $x + epsilon s$, $s in {-1, +1}^d$ tiré uniformément, même norme $L_infinity$, sans optimisation.
- Budgets : $epsilon in {0,5 ; 1 ; 2 ; 3 ; 4 ; 6 ; 8} \/ 255$.
- À chaque lot, une vérification automatique contrôle $norm(x^"adv" - x)_infinity <= epsilon$ et les pixels dans $[0,1]$.

== Métriques
Avec $C = {i : f(x_i) = y_i}$ les images initialement correctes : $A_"clean"$, $A_"FGSM"(epsilon)$, $A_"PGD"(epsilon)$, $A_"bruit"(epsilon)$ ; le taux de succès $"ASR"(epsilon) = 1/(|C|) sum_(i in C) bb(1)[f(x_i^"adv") != y_i]$ ; la *robustesse relative* $A_"PGD"(epsilon) \/ A_"clean"$ ; le *rayon de robustesse* $epsilon_"min"$, plus petit budget de la grille pour lequel PGD retourne la prédiction d'une image de $C$ (médiane, avec part d'images censurées « $> 8\/255$ ») ; l'*AUC* de $epsilon mapsto A_"PGD"(epsilon)$ sur $[0, 8\/255]$.

== Analyse statistique et contrôles de validité
*Corrélations.* Spearman $rho$ entre $A_"clean"$ (moyenne sur les graines) et chaque métrique de robustesse, intra-levier ($n = 3$ ou 4, descriptif uniquement) et poolé sur les 11 configurations standard (hors adversarial training). IC à 95 % par bootstrap apparié sur les images (500 rééchantillonnages, mêmes images pour tous les modèles) ; pour le $rho$ poolé, second bootstrap sur les configurations. Nous rapportons aussi l'écart-type entre graines face à l'écart entre configurations (rapport signal sur bruit).

*Contrôles.* (i) $A_"PGD" <= A_"FGSM"$ et décroissance en ε, à une tolérance de 1,5 point ; (ii) PGD-50 avec 5 redémarrages comparé à PGD-20 sur trois modèles représentatifs ; (iii) AutoAttack @croce2020 sur un sous-ensemble, en étape finale, si le temps le permet. Une attaque qui échoue n'est pas une preuve de robustesse @athalye2018.

// ============================================================================
= Résultats

#if has-results [
  Les résultats ci-dessous proviennent du jeu de #R.meta.split (#R.meta.n_attack images d'attaque, #R.meta.seeds.len() graines par configuration).
] else [
  #warning[Cette section est un squelette : aucune expérience réelle n'est encore intégrée. Exécuter le notebook, copier `summary.json` dans `results/` et les PNG dans `figures/`, puis passer `has-results` à `true` en tête du fichier.]
]

== Contrôles de validité
#if has-results [
  Contrainte maximale observée : #num(R.sanity.dmax_255, d: 3)/255 pour un budget maximal de 8/255. Violations de cohérence ($A_"PGD" > A_"FGSM"$, non-décroissance, FGSM au-dessus du propre) : #R.sanity.violations. Écart-type moyen entre graines de $A_"PGD"(4\/255)$ : #pc(R.sanity.sd_seed_pgd4) points ; amplitude entre configurations : #pc(R.sanity.range_cfg_pgd4) points.
  #if R.strength.len() > 0 [
    Force de l'attaque (PGD-20 contre PGD-50 × 5, #R.strength.len() cas) : gain maximal de #pc(calc.max(..R.strength.map(s => s.gain))) point(s) de précision.
  ]
] else [
  #todo[Reporter : contrainte maximale observée, nombre de violations de cohérence, écart-type entre graines contre amplitude entre configurations, gain maximal de PGD-50 × 5 sur PGD-20. Si ce gain dépasse quelques points ou si les violations sont nombreuses, le dire ici : les comparaisons sont alors fragiles.]
]

== Précision et robustesse par configuration
#if has-results [
  #let i2 = eidx(2)
  #let i4 = eidx(4)
  #let i8 = eidx(8)
  #figure(
    table(
      columns: (auto, auto, auto, auto, auto, auto, auto, auto, auto),
      align: (left, center, right, right, right, right, right, right, right),
      fill: (_, y) => if y == 0 { accent-clair },
      table.header([*Config.*], [*Lev.*], [*Param.*], [*$A_"clean"$*], [*PGD 2*], [*PGD 4*], [*PGD 8*], [*$epsilon_"min"$*], [*AUC*]),
      ..R.configs.map(c => (
        raw(c.name), c.lever, str(c.params),
        pc(c.a_clean), pc(c.a_pgd.at(i2)), pc(c.a_pgd.at(i4)), pc(c.a_pgd.at(i8)),
        if c.eps_med_255 == none { [> 8] } else { num(c.eps_med_255, d: 1) },
        num(c.auc, d: 2),
      )).flatten(),
    ),
    caption: [Précision propre et adversariale (%, moyennes sur graines). PGD $k$ : $A_"PGD-20"(k\/255)$ ; $epsilon_"min"$ : rayon de robustesse médian (en /255, « > 8 » si plus de la moitié des images ne sont jamais retournées) ; AUC sur $[0, 8\/255]$.],
  )
] else [
  #todo[Tableau généré automatiquement : une ligne par configuration, avec $A_"clean"$, $A_"PGD"$ à 2/255, 4/255 et 8/255, $epsilon_"min"$ médian, AUC.]
]
La figure 1 (annexe A) trace $A_"PGD"$ en fonction de $A_"clean"$ pour trois budgets, la figure 2 les courbes $A_"PGD"(epsilon)$ et la figure 3 le rayon de robustesse en fonction de l'erreur propre.

== Corrélations entre précision et robustesse
#if has-results [
  #let targets = ("A_PGD(2/255)", "A_PGD(4/255)", "A_PGD(8/255)", "A_PGD/A_clean(4/255)", "eps_min médian", "AUC", "A_bruit(8/255)")
  #let tlabels = ([$A_"PGD"$ 2/255], [$A_"PGD"$ 4/255], [$A_"PGD"$ 8/255], [rel. 4/255], [$epsilon_"min"$], [AUC], [bruit 8/255])
  #let groups = R.corr.map(c => c.group).dedup()
  #let get(g, t) = R.corr.find(c => c.group == g and c.target == t)
  #figure(
    table(
      columns: (auto, ..targets.map(_ => 1fr)),
      align: (left, ..targets.map(_ => center)),
      fill: (_, y) => if y == 0 { accent-clair },
      table.header([*Groupe*], ..tlabels.map(t => [*#t*])),
      ..groups.map(g => (
        [#g (n = #get(g, targets.first()).n)],
        ..targets.map(t => num(get(g, t).rho, d: 2)),
      )).flatten(),
      [*IC 95 % poolé (images)*], ..targets.map(t => {
        let c = get("Poolé (standard)", t)
        box[\[#num(c.lo, d: 2) ; #num(c.hi, d: 2)\]]
      }),
      [*IC 95 % poolé (configs)*], ..targets.map(t => {
        let c = get("Poolé (standard)", t)
        box[\[#num(c.lo_cfg, d: 2) ; #num(c.hi_cfg, d: 2)\]]
      }),
    ),
    caption: [Corrélation de rang de Spearman entre $A_"clean"$ et chaque métrique (une valeur par groupe de configurations). Les groupes intra-levier ont 3 ou 4 points : valeurs descriptives, sans test.],
  )
] else [
  #todo[Tableau généré automatiquement : $rho$ de Spearman intra-levier et poolé, avec IC 95 % du $rho$ poolé (bootstrap sur les images et sur les configurations).]
]

== Verdict sur les hypothèses
#todo[Pour chaque hypothèse H1 à H6 (tableau de la section 2), appliquer le critère d'infirmation sur les résultats ci-dessus et conclure *confirmée*, *infirmée* ou *non tranchée* (par exemple lorsque l'IC contient 0 ou lorsque l'écart entre configurations est du même ordre que l'écart entre graines). Une phrase par hypothèse, avec les chiffres. Ne pas conclure au-delà de ce que le rapport signal sur bruit permet.]

// ============================================================================
= Discussion et limites

#todo[Discussion (10 lignes environ) : (i) la réponse à la question dépend-elle du levier ? lequel augmente la précision sans la robustesse, ou l'inverse ? (ii) rôle du budget ε et de l'effet plancher ; (iii) comparaison bruit aléatoire contre PGD (H6) ; (iv) contraste avec l'adversarial training (H5) ; (v) cohérence avec la littérature @tsipras2019. Attribuer chaque affirmation à un tableau ou une figure.]

*Limites.*
- *Petits modèles, un seul jeu.* TinyCNN et MiniResNet ne représentent pas les architectures modernes ; les conclusions sont propres à EuroSAT et à ces familles.
- *Un seul modèle de menace.* White-box, non ciblé, $L_infinity$ : rien n'est dit de $L_2$, du black-box ou de perturbations physiques.
- *Évaluation empirique, non certifiée.* Une précision adversariale élevée peut venir d'une attaque trop faible ; nous contrôlons ce risque (PGD-50 × 5, AutoAttack) sans l'éliminer.
- *Peu de configurations par levier.* Les corrélations intra-levier reposent sur 3 ou 4 points et sont descriptives ; le $rho$ poolé mélange des leviers de natures différentes.
- *Levier et précision confondus.* Changer la capacité modifie aussi la géométrie de la fonction apprise : l'effet observé ne peut pas être attribué à la seule précision.
- *Époques constantes.* Le nombre de mises à jour varie avec la quantité de données (levier L2) ; les écarts correspondants mélangent données et durée d'optimisation.
- *Partition d'EuroSAT.* Sans partition officielle, des patchs voisins issus d'une même scène peuvent se retrouver dans des partitions différentes et gonfler la précision propre.
- *Non-déterminisme.* Les opérations GPU ne sont pas bit-à-bit reproductibles ; la variabilité entre graines en rend compte partiellement.

// ============================================================================
= Conclusion

#todo[Trois à cinq phrases : réponse à la question de recherche, condition de validité (levier, ε, modèle de menace), et une piste d'extension concrète (autre norme, autre jeu de données, AutoAttack complet).]

#bibliography("refs.yml", title: "Références", style: "ieee")

// ============================================================================
//  ANNEXES (hors décompte des 5 pages)
// ============================================================================
#pagebreak()
#heading(level: 1, numbering: none)[Annexes]

#heading(level: 2, numbering: none)[Annexe A. Figures]
#fig("fig1_scatter_pgd.png", [Précision propre et précision sous PGD-20 pour $epsilon = 2\/255$, $4\/255$ et $8\/255$. Un point par configuration (moyenne sur graines, barres : écart-type entre graines), couleur par levier.], h: 5.2cm)
#grid(columns: (1fr, 1fr), column-gutter: 8pt,
  fig("fig2_curves.png", [Courbes $A_"PGD-20"(epsilon)$ ; le point à $epsilon = 0$ est $A_"clean"$.], h: 5cm),
  fig("fig3_epsmin.png", [Rayon de robustesse médian (en /255) contre erreur propre, échelle log ; triangle : plus de la moitié des images jamais retournées.], h: 5cm),
)
#fig("fig4_noise_vs_pgd.png", [Contrôle H6 : précision sous bruit aléatoire $plus.minus 8\/255$ (gauche) et sous PGD-20 à $8\/255$ (droite), en fonction de $A_"clean"$.], h: 5cm)

#heading(level: 2, numbering: none)[Annexe B. Reproductibilité]
- Notebook `Projet_Robustesse_EuroSAT.ipynb` : toutes les graines, hyperparamètres et chemins sont dans la première cellule ; les entraînements reprennent automatiquement depuis les points de contrôle.
- Partition : graine 2026 ; empreinte de la partition enregistrée dans les métadonnées des points de contrôle#if has-results [ (#raw(R.meta.split_hash))].
- Ensemble d'attaque : graine 4242, 100 images par classe. Entraînement : graines 0, 1, 2.
- Données : jeu EuroSAT RGB (Kaggle, ou `torchvision.datasets.EuroSAT`). Évaluation finale : `ATTACK_SPLIT=test`, exécutée une seule fois.
#if has-results [
  - Environnement : PyTorch #R.meta.torch, dispositif #raw(R.meta.device).
]

#heading(level: 2, numbering: none)[Annexe C. Contributions individuelles]
#todo[Une ligne par membre : parties du code, des expériences et du rapport dont il est responsable et qu'il peut expliquer à l'écrit individuel.]
