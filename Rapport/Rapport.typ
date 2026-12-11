#let titre = "Une meilleure précision implique-t-elle une meilleure robustesse adversariale ?"
#let auteurs = ("CRÉPIN Dorian", "QUENTEL Hugo", "BRAULT Kylian")

#set document(title: titre, author: auteurs)
#set page(paper: "a4", margin: (x: 2cm, y: 2cm), numbering: "1")
#set text(font: "New Computer Modern", size: 11pt, lang: "fr")
#set smartquote(enabled: false)
#set par(justify: true, leading: 0.8em, spacing: 1.3em)
#set list(spacing: 0.9em)
#set enum(spacing: 0.9em)
#set heading(numbering: (..n) => if n.pos().len() == 1 [#n.pos().first().] else [#n.pos().map(str).join(".")])
#show heading.where(level: 1): set block(above: 2em, below: 1em)
#show heading.where(level: 2): set block(above: 1.6em, below: 0.9em)
#show figure: set block(above: 1.5em, below: 1.5em)
#show figure.caption: set text(9pt)
#set figure.caption(separator: [. ])
#show table: set text(9pt)
#set table(inset: (x: 5pt, y: 3pt), stroke: 0.4pt + luma(150))

#align(center)[
  #text(16pt, weight: "bold")[#titre]
  #v(2pt)
  #text(12pt)[Étude sur le jeu de données EuroSAT]
  #v(4pt)
  #auteurs.join(", ")
]

#v(4pt)
#text(10pt)[Une IA a été utilisée en support pour la génération de code sous notre supervision et pour la relecture et la correction du rapport. La réflexion, les analyses et les interprétations présentées sont entièrement de notre fait.]

= Introduction et objectifs

Une bonne précision sur des images propres ne garantit pas la stabilité des prédictions face à des perturbations choisies par un adversaire. Le sujet demande si les deux vont ensemble. Posée telle quelle, la question se heurte à trois difficultés que notre protocole prend en compte.

+ *Effet mécanique.* Une image mal classée avant l'attaque le reste après, donc la précision sous attaque ne peut pas dépasser la précision propre. Comme les deux mesures sont liées d'avance, nous rapportons aussi le taux de succès de l'attaque (ASR) calculé uniquement sur les images bien classées au départ.
+ *Effet plancher.* À grand budget, une attaque forte ramène tous les modèles standard près de 0 % et masque toute différence. Nous utilisons donc aussi de petits budgets.
+ *Facteur.* La précision augmente toujours parce qu'on change quelque chose (plus de données, un réseau plus large, une autre architecture). La réponse peut dépendre de ce changement, ce qu'une simple comparaison de deux modèles ne permet pas de voir.

Nous avons choisi EuroSAT, un jeu d'images satellite, plutôt qu'un jeu de photos d'objets du quotidien comme CIFAR-10. Ces vues aériennes n'ont pas d'orientation privilégiée, ce qui justifie des retournements horizontaux et verticaux comme augmentation de données.

= Question de recherche et hypothèses

*Question de recherche.* Sur EuroSAT et pour des CNN entraînés de façon standard, une hausse de la précision obtenue par différents facteurs (capacité, quantité de données, régularisation, architecture) s'accompagne-t-elle d'une hausse de la robustesse sous FGSM et PGD ? La réponse dépend-elle du facteur et du budget $epsilon$ ?

Les hypothèses ont été fixées avant les expériences avec, pour chacune, le résultat qui la réfuterait.

#figure(
  table(
    columns: (auto, 1fr, 1fr),
    align: left,
    table.header([*Réf.*], [*Hypothèse*], [*Réfutée si*]),
    [H1], [À petit budget ($epsilon$ de 1 ou 2/255), au sein d'un même facteur, le modèle le plus précis est aussi le plus robuste sous PGD.], [L'ordre des précisions sous PGD est inversé pour au moins deux facteurs sur quatre.],
    [H2], [À $epsilon = 8\/255$, la précision sous PGD est proche de 0 pour tous les modèles standard.], [Un modèle standard garde plus de 5 % sous PGD à 8/255.],
    [H3], [La relation dépend du facteur. Un gain de précision par l'architecture ou par les données ne se traduit pas en robustesse.], [Les quatre facteurs montrent la même tendance.],
    [H4], [L'entraînement adversarial baisse la précision propre mais augmente fortement la précision sous PGD.], [Pas de baisse de précision propre, ou pas de gain sous PGD à 4/255 par rapport à la référence.],
    [H5], [La précision sous bruit aléatoire de même norme suit la précision propre, contrairement à la précision sous PGD.], [Le classement sous bruit s'écarte autant du classement propre que celui sous PGD.],
  ),
  caption: [Hypothèses et critères de réfutation.],
  placement: auto,
)

= Protocole expérimental et précautions méthodologiques

== Données, modèles et configurations
EuroSAT compte 27 000 images RGB de 64 x 64 pixels réparties en 10 classes d'occupation du sol, avec 2 000 à 3 000 images par classe. La référence `base` est un petit CNN appelé TinyCNN (2 convolutions, 2 max-pooling et 2 couches denses). Seule sa première couche dense est adaptée aux images de 64 x 64, ce qui donne 530 090 paramètres. Elle est entraînée sur 50 % de l'entraînement et sans augmentation. Chaque configuration ne change qu'un facteur par rapport à `base`, sauf `resnet_aug` qui combine deux facteurs déjà isolés.

#figure(
  table(
    columns: (auto, auto, 1fr),
    align: left,
    table.header([*Facteur*], [*Configurations*], [*Modification par rapport à* `base`]),
    [Capacité], [`w2`, `w4`], [Canaux et neurones cachés multipliés par 2 et par 4 (2,1 M et 8,5 M paramètres).],
    [Données], [`f10`, `f25`, `f100`], [10 %, 25 % et 100 % de l'entraînement au lieu de 50 %.],
    [Régularisation], [`aug`, `aug_wd`], [Retournements horizontal et vertical, puis ajout d'un weight decay de 0,1.],
    [Architecture], [`resnet`, `resnet_aug`], [MiniResNet (BatchNorm, connexions résiduelles, 26 378 paramètres), sans puis avec augmentation.],
    [Contraste], [`adv2`, `adv4`], [Entraînement adversarial avec PGD à 3 pas, $epsilon = 2\/255$ et $4\/255$.],
  ),
  caption: [Les 12 configurations, chacune entraînée avec les graines 0, 1 et 2, soit 36 modèles.],
)

L'entraînement est le même pour tous avec AdamW, un taux d'apprentissage de 0,001, 15 époques et des lots de 128.

== Modèle de menace et attaques
L'adversaire connaît entièrement le modèle (white-box) et cherche seulement à provoquer une erreur sans viser de classe précise (non ciblé). Il ne peut modifier chaque pixel que de $epsilon$ au plus, avec des budgets $epsilon$ de 1, 2, 4 et 8/255. FGSM fait un seul pas dans la direction du signe du gradient. PGD-20 part d'un point tiré au hasard à moins de $epsilon$ de l'image et fait 20 pas de taille $epsilon\/4$. Après chaque pas, chaque pixel est ramené à moins de $epsilon$ de sa valeur d'origine et dans $[0, 1]$. Le bruit aléatoire ajoute ou retire $epsilon$ à chaque pixel au hasard. Il a donc la même norme que l'attaque mais sans aucune optimisation.

== Précautions méthodologiques
- Il n'existe pas de partition officielle d'EuroSAT. Une permutation fixe (graine 2026) sépare 70 % d'entraînement, 10 % de validation et 20 % de test sans recouvrement.
- Tous les choix (hyperparamètres, budgets, attaques) sont des valeurs usuelles fixées à l'avance. La validation sert seulement à choisir le point de contrôle de chaque entraînement et à vérifier la force de l'attaque. Le test n'est utilisé qu'à l'évaluation finale, sur les mêmes 1 000 images pour tous les modèles.
- La normalisation est calculée sur l'entraînement uniquement et intégrée au modèle. Les attaques travaillent donc directement sur les pixels $[0, 1]$, et une vérification automatique contrôle à chaque lot que chaque perturbation respecte le budget.
- Chaque résultat est la moyenne sur 3 graines. Un écart entre deux configurations plus petit que l'écart-type entre graines n'est pas interprété.
- Une attaque qui échoue ne prouve pas la robustesse. Nous vérifions que PGD fait au moins aussi bien que FGSM et que la précision baisse quand $epsilon$ augmente. Nous vérifions aussi que PGD-50 avec 5 redémarrages ne fait pas nettement mieux que PGD-20.

= Résultats

== Contrôles de validité
Toutes les perturbations respectent le budget et aucune incohérence n'est relevée sur les 36 modèles. PGD-50 avec 5 redémarrages ne fait perdre que 0,8 point au plus par rapport à PGD-20, sur `adv4`. PGD-20 semble donc assez fort pour comparer nos modèles, sans garantie qu'aucune attaque plus forte n'existe.

== Précision et robustesse par configuration

#figure(
  table(
    columns: 9,
    align: (left, left, right, right, right, right, right, right, right),
    table.header([*Config.*], [*Facteur*], [*Propre*], [*PGD 1*], [*PGD 2*], [*PGD 4*], [*PGD 8*], [*FGSM 4*], [*Bruit 8*]),
    [`base`], [Référence], [81,9 (1,2)], [39,7], [12,5 (2,1)], [1,5], [0,0], [10,7], [45,3],
    [`w2`], [Capacité], [81,7 (1,6)], [45,6], [18,5 (4,0)], [3,1], [0,0], [15,5], [43,8],
    [`w4`], [Capacité], [83,4 (1,7)], [51,2], [23,2 (4,9)], [4,0], [0,1], [16,1], [44,2],
    [`f10`], [Données], [69,6 (0,2)], [40,8], [19,0 (3,7)], [2,9], [0,2], [14,3], [44,8],
    [`f25`], [Données], [77,2 (0,7)], [40,8], [15,4 (3,8)], [1,6], [0,0], [12,6], [45,4],
    [`f100`], [Données], [84,5 (1,4)], [34,2], [9,4 (4,2)], [0,8], [0,0], [11,7], [45,6],
    [`aug`], [Régularisation], [84,2 (1,0)], [39,2], [9,9 (2,8)], [0,9], [0,0], [12,4], [41,9],
    [`aug_wd`], [Régularisation], [84,1 (0,8)], [42,7], [12,2 (3,7)], [1,1], [0,0], [12,8], [44,1],
    [`resnet`], [Architecture], [84,1 (1,4)], [50,4], [25,2 (3,3)], [5,1], [1,0], [22,6], [35,6],
    [`resnet_aug`], [Architecture], [84,1 (2,1)], [51,2], [23,6 (3,7)], [4,6], [0,8], [19,9], [37,3],
    [`adv2`], [Adversarial], [77,2 (0,6)], [67,2], [54,2 (0,4)], [27,3], [5,1], [40,2], [71,2],
    [`adv4`], [Adversarial], [65,8 (4,1)], [60,2], [53,6 (2,5)], [38,3], [16,2], [44,7], [64,2],
  ),
  caption: [Précision en % sur les 1 000 images de test, moyenne sur 3 graines, écart-type entre parenthèses. PGD $k$ et FGSM $k$ désignent l'attaque à $epsilon = k\/255$, Bruit 8 le bruit aléatoire à $8\/255$.],
)

Nous pouvons constater que les modèles standard ont une précision propre comprise entre 69,6 % (`f10`) et 84,5 % (`f100`). Dès $epsilon = 1\/255$ leur précision sous PGD tombe entre 34,2 % et 51,2 %. FGSM reste moins efficace que PGD sur tous nos modèles, ce qui est attendu pour une attaque en un seul pas. L'écart-type entre graines est d'environ 1 point à $4\/255$ mais monte jusqu'à 5 points à $2\/255$, ce qui rend les comparaisons moins fiables à ce budget.

== Lecture par facteur
La figure 1 en annexe présente cette lecture pour chaque facteur. Pour la capacité et l'architecture, la robustesse à petit budget augmente nettement. `w4` atteint 23,2 % sous PGD à $2\/255$ et `resnet` 25,2 % contre 12,5 % pour `base`, soit des écarts nettement supérieurs à la variabilité entre graines. Le gain de précision propre reste en revanche faible (1,5 point pour `w4` et 2,2 points pour `resnet`) et du même ordre que l'écart-type entre graines. `w2` est même un peu moins précis que `base` tout en étant plus robuste. Ces deux facteurs vont donc dans le sens de H1, mais c'est surtout la robustesse qui varie. Pour les données, c'est l'inverse. `f10` est le moins précis (69,6 %) mais le plus robuste (19,0 %), alors que `f100` est le plus précis (84,5 %) mais le moins robuste (9,4 %). L'ordre est respecté sur les quatre configurations. L'ASR suit le même ordre (72,8 % pour `f10` contre 88,9 % pour `f100`), donc cette inversion ne semble pas due au seul effet mécanique. Pour la régularisation, l'augmentation gagne 2,3 points de précision propre et perd 2,6 points sous PGD, mais cet écart reste du même ordre que l'écart-type entre graines. L'entraînement adversarial suit une autre logique. L'ASR de `adv4` à $2\/255$ tombe à 18,5 % contre 84,7 % pour `base`.

== Vérification des hypothèses
- *H1 n'est pas vérifiée en général.* Elle est nettement contredite pour les données. Pour la régularisation, l'inversion va dans le même sens mais reste dans la variabilité entre graines. Notre critère de réfutation n'est donc atteint qu'en comptant ce facteur et nous ne pouvons pas affirmer que H1 est réfutée.
- *H2 est confirmée.* À $8\/255$, aucun modèle standard ne dépasse 1,0 % sous PGD.
- *H3 est confirmée en partie.* La relation dépend bien du facteur. Nous avions cependant prévu que l'architecture n'apporterait pas de robustesse, alors que `resnet` est le modèle standard le plus robuste.
- *H4 est confirmée.* `adv2` et `adv4` perdent 4,7 et 16,1 points de précision propre mais gagnent 25,8 et 36,8 points sous PGD à $4\/255$.
- *H5 n'est pas tranchée.* Sous bruit à $8\/255$, les TinyCNN restent groupés entre 41,9 % et 45,6 % quelle que soit leur précision propre et les MiniResNet descendent vers 36 %. Avec des écarts-types allant jusqu'à 14,1 points, aucun classement fiable ne se dégage (figure 3).

= Discussion

Dans nos conditions, la réponse à la question du sujet semble dépendre de la façon dont la précision est obtenue. Ajouter des données a amélioré la précision propre mais rendu nos modèles plus fragiles à petit budget. Une explication possible serait que le modèle s'appuie davantage sur de petits détails de l'image, utiles pour classer mais faciles à perturber. Nos expériences ne permettent cependant pas de le vérifier. Cet effet peut aussi venir du nombre de mises à jour, dix fois plus grand pour `f100` que pour `f10` à nombre d'époques égal, que notre protocole ne sépare pas de la quantité de données. Enfin, le gain de robustesse du MiniResNet ne peut pas être attribué aux seules connexions résiduelles, car ce modèle a aussi 20 fois moins de paramètres, de la BatchNorm et un pooling global.

L'effet plancher à $8\/255$ suggère aussi que la réponse dépend du budget (figure 2). Les différences entre facteurs visibles à petit budget disparaissent à $8\/255$ face à PGD. Au même budget, le bruit aléatoire laisse environ 45 % de précision aux TinyCNN quand PGD les ramène à 0 %. La direction de la perturbation, choisie à partir du gradient, semble donc compter davantage que son amplitude. Enfin, parmi les méthodes testées, seul l'entraînement adversarial apporte une robustesse importante. Il le fait au prix d'une précision propre plus faible, ce qui illustre un compromis entre précision propre et précision robuste.

#pagebreak()
= Conclusion générale

Dans nos conditions, les expériences suggèrent qu'une meilleure précision de classification n'implique pas en général une meilleure robustesse adversariale. À petit budget, la capacité et l'architecture ont surtout amélioré la robustesse avec un faible gain de précision. Davantage de données a au contraire augmenté la précision mais réduit la robustesse. À $8\/255$, tous nos modèles standard tombent à 1 % ou moins sous PGD. Parmi les méthodes testées, seul l'entraînement adversarial maintient une précision notable.

Ce travail a plusieurs limites. Les modèles sont petits, nous n'étudions qu'un jeu de données et un modèle de menace, et chaque facteur ne compte que 2 ou 3 configurations. La partition aléatoire d'EuroSAT peut placer des images voisines d'une même scène à la fois dans l'entraînement et dans le test. Les résultats reposent aussi sur 3 graines et 1 000 images de test, donc les écarts de quelques points restent fragiles. Les calculs sur GPU ne sont pas non plus exactement reproductibles. Une seconde exécution complète donne des moyennes proches et les mêmes conclusions, mais l'écart entre PGD-20 et PGD-50 y atteint 3,2 points pour `adv4` à $8\/255$. Les hyperparamètres sont communs à toutes les configurations sans réglage propre à chacune. Les modèles avec augmentation ou entraînement adversarial atteignent leur meilleur point de contrôle aux dernières époques et sont donc peut-être sous-entraînés. Une suite directe serait d'évaluer ces modèles avec AutoAttack et sous une contrainte en norme 2.

#pagebreak()
#heading(numbering: none)[Annexes]

#figure(
  image("figures/fig1_clean_vs_pgd.png", width: 100%),
  caption: [Précision propre et précision sous PGD-20 à $epsilon = 2\/255$ pour chaque facteur, configurations reliées par précision propre croissante. Moyenne sur 3 graines, barres d'erreur égales à l'écart-type entre graines sous PGD.],
)

#figure(
  image("figures/fig2_pgd_curves.png", width: 100%),
  caption: [Précision sous PGD-20 en fonction du budget pour chaque facteur. Le point en $epsilon = 0$ est la précision propre, `base` est en noir.],
)

#figure(
  image("figures/fig3_noise_vs_pgd.png", width: 85%),
  caption: [Précision propre, sous bruit aléatoire et sous PGD-20 à $epsilon = 8\/255$, configurations triées par précision propre croissante. Barres d'erreur égales à l'écart-type entre graines.],
)
