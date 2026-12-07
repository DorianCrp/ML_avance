#let titre = "Une meilleure précision implique-t-elle une meilleure robustesse adversariale ?"
#let auteurs = ("CRÉPIN Dorian", "QUENTEL Hugo", "BRAULT Kylian")

#set document(title: titre, author: auteurs)
#set page(paper: "a4", margin: (x: 2cm, y: 2cm), numbering: "1")
#set text(font: "New Computer Modern", size: 11pt, lang: "fr")
#set par(justify: true, leading: 0.65em, spacing: 0.95em)
#set heading(numbering: (..n) => if n.pos().len() == 1 [#n.pos().first().] else [#n.pos().map(str).join(".")])
#show heading: set block(above: 1.2em, below: 0.65em)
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

Une bonne précision sur des images propres ne garantit pas la stabilité des prédictions face à des perturbations choisies par un adversaire [1, 2]. Le sujet demande si les deux vont ensemble. Posée telle quelle, la question se heurte à trois difficultés que notre protocole prend en compte.

+ *Effet mécanique.* Une image mal classée avant l'attaque le reste après, donc la précision sous attaque ne peut pas dépasser la précision propre. Les deux mesures sont liées par construction, c'est pourquoi nous rapportons aussi le taux de succès de l'attaque (ASR), calculé uniquement sur les images bien classées au départ.
+ *Effet plancher.* À grand budget, une attaque forte ramène tous les modèles standard près de 0 %, ce qui masque toute différence. Nous utilisons donc aussi de petits budgets.
+ *Facteur.* La précision augmente toujours parce qu'on change quelque chose (plus de données, un réseau plus large, une autre architecture). La réponse peut dépendre de ce changement, ce qu'une simple comparaison de deux modèles ne permet pas de voir [3].

Nous avons choisi EuroSAT [4], un jeu d'images satellite, plutôt que CIFAR-10 utilisé dans les TP. Cela permet d'examiner la question sur un autre domaine que des photos d'objets du quotidien. Ces vues aériennes n'ont pas non plus d'orientation privilégiée, ce qui justifie des retournements horizontaux et verticaux comme augmentation de données.

= Question de recherche et hypothèses

*Question de recherche.* Sur EuroSAT, pour des CNN entraînés de façon standard, une hausse de la précision obtenue par différents facteurs (capacité, quantité de données, régularisation, architecture) s'accompagne-t-elle d'une hausse de la robustesse sous FGSM et PGD ? La réponse dépend-elle du facteur et du budget $epsilon$ ?

Les hypothèses ont été fixées avant les expériences, chacune avec le résultat qui la réfuterait.

#figure(
  table(
    columns: (auto, 1fr, 1fr),
    align: left,
    table.header([*Réf.*], [*Hypothèse*], [*Réfutée si*]),
    [H1], [À petit budget ($epsilon <= 2\/255$), au sein d'un même facteur, le modèle le plus précis est aussi le plus robuste sous PGD.], [L'ordre des précisions sous PGD est inversé pour au moins deux facteurs sur quatre.],
    [H2], [À $epsilon = 8\/255$, la précision sous PGD est proche de 0 pour tous les modèles standard.], [Un modèle standard garde plus de 5 % sous PGD à 8/255.],
    [H3], [La relation dépend du facteur. Un gain de précision par l'architecture ou par les données ne se traduit pas en robustesse.], [Les quatre facteurs montrent la même tendance.],
    [H4], [L'entraînement adversarial baisse la précision propre mais augmente fortement la précision sous PGD.], [Pas de baisse de précision propre, ou pas de gain sous PGD à 4/255 par rapport à la référence.],
    [H5], [La précision sous bruit aléatoire de même norme suit la précision propre, contrairement à la précision sous PGD.], [Le classement sous bruit s'écarte autant du classement propre que celui sous PGD.],
  ),
  caption: [Hypothèses et critères de réfutation.],
)

= Protocole expérimental et précautions méthodologiques

== Données, modèles et configurations
EuroSAT compte 27 000 images RGB de 64 x 64 pixels réparties en 10 classes d'occupation du sol, avec 2 000 à 3 000 images par classe. La référence `base` est le TinyCNN des TP (2 convolutions, 2 max-pooling, 2 couches denses), dont seule la première couche dense est adaptée aux images de 64 x 64, soit 530 090 paramètres. Elle est entraînée sur 50 % de l'entraînement, sans augmentation. Chaque configuration ne change qu'un facteur par rapport à `base`, sauf `resnet_aug` qui combine deux facteurs déjà isolés.

#figure(
  table(
    columns: (auto, auto, 1fr),
    align: left,
    table.header([*Facteur*], [*Configurations*], [*Modification par rapport à* `base`]),
    [Capacité], [`w2`, `w4`], [Canaux et neurones cachés multipliés par 2 et par 4 (2,1 M et 8,5 M paramètres).],
    [Données], [`f10`, `f25`, `f100`], [10 %, 25 % et 100 % de l'entraînement au lieu de 50 %.],
    [Régularisation], [`aug`, `aug_wd`], [Retournements horizontal et vertical, puis ajout d'un weight decay de 0,1.],
    [Architecture], [`resnet`, `resnet_aug`], [MiniResNet du TP2 (BatchNorm, connexions résiduelles, 26 378 paramètres), sans puis avec augmentation.],
    [Contraste], [`adv2`, `adv4`], [Entraînement adversarial avec PGD à 3 pas, $epsilon = 2\/255$ et $4\/255$ [5].],
  ),
  caption: [Les 12 configurations, chacune entraînée avec les graines 0, 1 et 2, soit 36 modèles.],
)

L'entraînement est le même pour tous, AdamW avec un taux d'apprentissage de $10^(-3)$ (identique à Adam quand le weight decay est nul), 15 époques et des lots de 128.

== Modèle de menace et attaques
L'adversaire est white-box, non ciblé et limité en norme $L_infinity$, avec $epsilon in {1, 2, 4, 8}\/255$, comme dans le CM4 et le TP4. FGSM [2] fait un seul pas dans la direction du signe du gradient. PGD-20 [5] part d'un point aléatoire de la boule et fait 20 pas de taille $epsilon\/4$, chacun suivi d'une projection sur la boule et sur $[0, 1]$. Le bruit aléatoire ajoute ou retire $epsilon$ à chaque pixel au hasard, soit la même norme que l'attaque mais sans aucune optimisation.

== Précautions méthodologiques
- Il n'existe pas de partition officielle d'EuroSAT. Une permutation fixe (graine 2026) sépare 70 % d'entraînement, 10 % de validation et 20 % de test, sans recouvrement.
- Tous les choix (hyperparamètres, budgets, attaques) sont repris des TP et fixés à l'avance. La validation sert seulement à choisir le point de contrôle de chaque entraînement et à vérifier la force de l'attaque. Le test n'est utilisé qu'à l'évaluation finale, sur les mêmes 1 000 images pour tous les modèles.
- La normalisation, calculée sur l'entraînement uniquement, est intégrée au modèle. Les attaques opèrent donc en pixels $[0, 1]$, et une vérification automatique contrôle à chaque lot que chaque perturbation respecte le budget.
- Chaque résultat est la moyenne sur 3 graines. Un écart entre deux configurations plus petit que l'écart-type entre graines n'est pas interprété.
- Une attaque qui échoue ne prouve pas la robustesse [6]. Nous vérifions que PGD fait au moins aussi bien que FGSM, que la précision baisse quand $epsilon$ augmente, et que PGD-50 avec 5 redémarrages ne fait pas nettement mieux que PGD-20.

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

Nous pouvons constater que les modèles standard ont une précision propre comprise entre 69,6 % (`f10`) et 84,5 % (`f100`). Dès $epsilon = 1\/255$, leur précision sous PGD tombe entre 34,2 % et 51,2 %, et à $8\/255$ elle ne dépasse jamais 1,0 %. FGSM reste moins efficace que PGD sur tous nos modèles, ce qui est cohérent avec le CM4. L'écart-type entre graines est d'environ 1 point à $4\/255$ mais monte jusqu'à 5 points à $2\/255$, ce qui limite la finesse des comparaisons à ce budget. Les figures 1 à 3 en annexe reprennent ces résultats.

== Lecture par facteur
Pour la *capacité* et l'*architecture*, la robustesse à petit budget augmente nettement. `w4` atteint 23,2 % sous PGD à $2\/255$ et `resnet` 25,2 %, contre 12,5 % pour `base`, soit des écarts nettement supérieurs à la variabilité entre graines. Le gain de précision propre reste en revanche faible, 1,5 point pour `w4` et 2,2 points pour `resnet`, du même ordre que l'écart-type entre graines, et `w2` est même un peu moins précis que `base` tout en étant plus robuste. Ces deux facteurs vont donc dans le sens de H1, mais c'est surtout la robustesse qui varie. Pour les *données*, c'est l'inverse. `f10` est le moins précis (69,6 %) mais le plus robuste (19,0 %), alors que `f100` est le plus précis (84,5 %) mais le moins robuste (9,4 %), et l'ordre est respecté sur les quatre configurations. L'ASR suit le même ordre (72,8 % pour `f10` contre 88,9 % pour `f100`), cette inversion ne semble donc pas due au seul effet mécanique. Pour la *régularisation*, l'augmentation gagne 2,3 points de précision propre et perd 2,6 points sous PGD, mais cet écart reste du même ordre que l'écart-type entre graines. L'*entraînement adversarial* suit une logique différente. `adv4` perd 16,1 points de précision propre par rapport à `base` mais garde 38,3 % sous PGD à $4\/255$ contre 1,5 %, et son ASR à $2\/255$ tombe à 18,5 % contre 84,7 % pour `base`.

== Vérification des hypothèses
- *H1 n'est pas vérifiée en général.* Elle est nettement contredite pour les données. Pour la régularisation, l'inversion va dans le même sens mais reste dans la variabilité entre graines. Notre critère de réfutation n'est donc atteint qu'en comptant ce facteur, et nous ne pouvons pas affirmer que H1 est réfutée au sens strict.
- *H2 est confirmée.* À $8\/255$, aucun modèle standard ne dépasse 1,0 % sous PGD.
- *H3 est confirmée en partie.* La relation dépend bien du facteur, mais nous avions prévu que l'architecture n'apporterait pas de robustesse, alors que `resnet` est le modèle standard le plus robuste.
- *H4 est confirmée.* `adv2` et `adv4` perdent 4,7 et 16,1 points de précision propre mais gagnent 25,8 et 36,8 points sous PGD à $4\/255$.
- *H5 n'est pas tranchée.* Sous bruit à $8\/255$, les TinyCNN restent groupés entre 41,9 % et 45,6 % quelle que soit leur précision propre, et les MiniResNet descendent vers 36 %. Avec des écarts-types allant jusqu'à 14,1 points, aucun classement fiable ne se dégage.

= Discussion

Dans nos conditions, la réponse à la question du sujet semble dépendre de la façon dont la précision est obtenue. Ajouter des données a amélioré la précision propre mais rendu nos modèles plus fragiles à petit budget. Une piste d'interprétation serait que le modèle exploite davantage de détails fins, discriminants mais sensibles aux petites perturbations, mais nos expériences ne permettent pas de le vérifier. Cet effet peut aussi venir du nombre de mises à jour, dix fois plus grand pour `f100` que pour `f10` à nombre d'époques égal, que notre protocole ne sépare pas de la quantité de données. Pour le MiniResNet, le gain de robustesse ne peut pas être attribué aux seules connexions résiduelles, car il a aussi 20 fois moins de paramètres, de la BatchNorm et un pooling global.

L'effet plancher à $8\/255$ suggère aussi que la réponse dépend du budget. Les différences entre facteurs, visibles à petit budget, disparaissent à $8\/255$ face à PGD. Au même budget, le bruit aléatoire laisse environ 45 % de précision aux TinyCNN quand PGD les ramène à 0 %, ce qui suggère que la direction de la perturbation, choisie à partir du gradient, compte davantage que son amplitude. Enfin, parmi les méthodes testées, seul l'entraînement adversarial apporte une robustesse importante, au prix d'une précision propre plus faible, ce qui rejoint le compromis entre précision et robustesse décrit dans la littérature [3].

= Conclusion générale

Ce projet mobilise les quatre épisodes du cours. Le protocole (partition fixe, point de contrôle choisi sur la validation, test réservé à l'évaluation finale, plusieurs graines) reprend les bonnes pratiques du CM1. Les facteurs capacité, régularisation et architecture reprennent le CM2 et le TP2, et le modèle de menace, les attaques et l'entraînement adversarial reprennent le CM4 et le TP4.

Dans nos conditions, les expériences suggèrent qu'une meilleure précision de classification n'implique pas, en général, une meilleure robustesse adversariale. À petit budget, la capacité et l'architecture ont surtout amélioré la robustesse, avec un faible gain de précision, alors que davantage de données a augmenté la précision mais réduit la robustesse. À $8\/255$, tous nos modèles standard tombent à 1 % ou moins sous PGD, et parmi les méthodes testées, seul l'entraînement adversarial maintient une précision notable.

Ce travail a plusieurs limites. Les modèles sont petits, un seul jeu de données et un seul modèle de menace sont étudiés, et chaque facteur ne compte que 2 ou 3 configurations. Le nombre d'époques constant fait aussi varier le nombre de mises à jour avec la quantité de données, et la partition aléatoire d'EuroSAT peut placer des images voisines d'une même scène à la fois dans l'entraînement et dans le test. Les résultats reposent aussi sur 3 graines et 1 000 images de test. Sur 1 000 images, l'incertitude d'échantillonnage atteint environ 1,6 point, et l'écart-type entre graines monte jusqu'à 5 points sous PGD à $2\/255$, si bien que les écarts de quelques points restent fragiles. Les hyperparamètres sont ceux des TP, sans réglage par configuration. Les modèles avec augmentation ou entraînement adversarial atteignent leur meilleur point de contrôle aux dernières époques et sont donc peut-être sous-entraînés, ce qui pourrait les désavantager. Une suite directe serait d'évaluer ces modèles avec AutoAttack [7] et sous une contrainte $L_2$.

#heading(numbering: none)[Références]

#set par(justify: false)
#set enum(numbering: "[1]")
+ C. Szegedy, W. Zaremba, I. Sutskever, J. Bruna, D. Erhan, I. Goodfellow et R. Fergus. Intriguing Properties of Neural Networks. ICLR, 2014.
+ I. J. Goodfellow, J. Shlens et C. Szegedy. Explaining and Harnessing Adversarial Examples. ICLR, 2015.
+ D. Tsipras, S. Santurkar, L. Engstrom, A. Turner et A. Madry. Robustness May Be at Odds with Accuracy. ICLR, 2019.
+ P. Helber, B. Bischke, A. Dengel et D. Borth. EuroSAT, a Novel Dataset and Deep Learning Benchmark for Land Use and Land Cover Classification. IEEE JSTARS, 2019.
+ A. Madry, A. Makelov, L. Schmidt, D. Tsipras et A. Vladu. Towards Deep Learning Models Resistant to Adversarial Attacks. ICLR, 2018.
+ A. Athalye, N. Carlini et D. Wagner. Obfuscated Gradients Give a False Sense of Security. ICML, 2018.
+ F. Croce et M. Hein. Reliable Evaluation of Adversarial Robustness with an Ensemble of Diverse Parameter-free Attacks. ICML, 2020.

#pagebreak()
#set par(justify: true)
#heading(numbering: none)[Annexes]

#heading(level: 2, numbering: none)[Annexe A. Figures]

#figure(
  image("figures/fig1_clean_vs_pgd.png", width: 100%),
  caption: [Précision propre et précision sous PGD-20 pour les quatre budgets. Un point par configuration (moyenne sur 3 graines), barres d'erreur égales à l'écart-type entre graines, couleur selon le facteur.],
)

#figure(
  image("figures/fig2_pgd_curves.png", width: 70%),
  caption: [Précision sous PGD-20 en fonction du budget. Le point en $epsilon = 0$ est la précision propre.],
)

#figure(
  image("figures/fig3_noise_vs_pgd.png", width: 85%),
  caption: [Précision sous bruit aléatoire (gauche) et sous PGD-20 (droite) à $epsilon = 8\/255$, en fonction de la précision propre.],
)

#heading(level: 2, numbering: none)[Annexe B. Reproductibilité]
Le notebook `Code/Projet_Robustesse_EuroSAT.ipynb` regroupe toutes les expériences. Les graines, les hyperparamètres et les chemins sont dans la configuration générale en début de notebook. La partition utilise la graine 2026, les entraînements les graines 0, 1 et 2, et les attaques la graine 4242. EuroSAT est téléchargé par `torchvision.datasets.EuroSAT`, et les modèles déjà entraînés ou évalués sont rechargés depuis `Code/outputs/`.
