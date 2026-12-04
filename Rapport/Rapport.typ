#let titre = "Une meilleure précision implique-t-elle une meilleure robustesse adversariale ?"
#let auteurs = ("Dorian CRÉPIN", "Hugo QUENTEL", "Kylian BRAULT")

#set document(title: titre, author: auteurs)
#set page(paper: "a4", margin: (x: 2cm, y: 2cm), numbering: "1")
#set text(font: "New Computer Modern", size: 12pt, lang: "fr")
#set par(justify: true, leading: 0.9em, spacing: 1.1em)
#set heading(numbering: "1.1")
#show heading: set block(above: 1.1em, below: 0.6em)
#show figure.caption: set text(9pt)
#set figure.caption(separator: [. ])
#show table: set text(9pt)
#set table(inset: (x: 5pt, y: 3pt), stroke: 0.4pt + luma(150))

#align(center)[
  #text(15pt, weight: "bold")[#titre]
  #v(2pt)
  #text(11pt)[Étude sur le jeu de données EuroSAT]
  #v(4pt)
  #auteurs.join(", ")
  #v(2pt)
  #text(9pt)[Machine Learning Avancé, Deep Learning, 2026-2027]
]

#v(6pt)
*Résumé.* Nous étudions sur EuroSAT (images satellite de 64 x 64 pixels, 10 classes) si un CNN plus précis est aussi plus robuste aux attaques adversariales. La précision varie selon quatre facteurs (capacité, quantité de données, régularisation, architecture), avec en contraste un entraînement adversarial. Les 12 configurations sont entraînées avec 3 graines puis attaquées par FGSM, PGD-20 et un bruit aléatoire de même norme, pour quatre budgets de 1/255 à 8/255. Nos résultats montrent qu'une meilleure précision propre n'implique pas systématiquement une meilleure robustesse : à petit budget ($epsilon <= 2\/255$), augmenter la capacité ou adopter une architecture résiduelle améliore les deux critères, tandis qu'accroître les données ou appliquer une augmentation géométrique dégrade la résistance sous PGD. À $epsilon = 8\/255$, tous les modèles standard s'effondrent sous 1 % de précision, seul l'entraînement adversarial préservant une robustesse significative au prix d'une baisse de précision propre.

= Introduction et question de recherche

Une bonne précision sur des images propres ne garantit pas la stabilité des prédictions face à des perturbations choisies par un adversaire. La question du sujet demande si les deux vont ensemble. Posée telle quelle, elle se heurte à trois difficultés que notre protocole prend en compte.

+ *Effet mécanique.* Une image mal classée avant l'attaque reste mal classée, donc $A_"adv" <= A_"clean"$. Les deux mesures sont liées par construction. Nous rapportons aussi le taux de succès conditionnel (ASR), calculé uniquement sur les images bien classées au départ.
+ *Effet plancher.* À grand budget, une attaque forte ramène tous les modèles standard près de 0 %. Nous utilisons donc aussi de petits budgets.
+ *Facteur.* La précision augmente parce qu'on change quelque chose (plus de données, un réseau plus large, une autre architecture). La réponse peut dépendre de ce changement, ce qu'une comparaison de deux modèles ne montre pas. Ce point rejoint la tension classique entre précision et robustesse.

*Question de recherche.* Sur EuroSAT, pour des CNN entraînés de façon standard, une hausse de la précision obtenue par différents facteurs s'accompagne-t-elle d'une hausse de la robustesse sous FGSM et PGD ? La réponse dépend-elle du facteur et du budget $epsilon$ ?

*Choix d'EuroSAT.* Ce jeu d'images satellite permet d'évaluer la robustesse sur des données réelles de télédétection, au-delà des bases classiques de vision par ordinateur centrées sur des objets du quotidien (comme CIFAR-10 ou MNIST). De plus, ces vues aériennes n'ont pas d'orientation privilégiée, ce qui justifie l'utilisation de retournements horizontaux et verticaux comme augmentation de données.

= Hypothèses

Les hypothèses ont été fixées avant les expériences, chacune avec le résultat qui la réfuterait.

#figure(
  table(
    columns: (auto, 9cm, 1fr),
    align: left,
    table.header([*Réf.*], [*Hypothèse*], [*Réfutée si*]),
    [H1], [À petit budget ($epsilon <= 2\/255$), au sein d'un même facteur, le modèle le plus précis est aussi le plus robuste sous PGD.], [L'ordre des précisions sous PGD est inversé pour au moins deux facteurs sur quatre.],
    [H2], [À $epsilon = 8\/255$, la précision sous PGD est proche de 0 pour tous les modèles standard.], [Un modèle standard garde plus de 5 % sous PGD à 8/255.],
    [H3], [La relation dépend du facteur. Un gain de précision par l'architecture ou par les données ne se traduit pas en robustesse.], [Les quatre facteurs montrent la même tendance.],
    [H4], [L'entraînement adversarial baisse la précision propre mais augmente fortement la précision sous PGD.], [Pas de baisse de précision propre, ou pas de gain sous PGD à 4/255 par rapport à la référence.],
    [H5], [La précision sous bruit aléatoire de même norme suit la précision propre, contrairement à la précision sous PGD.], [Le classement des modèles sous bruit diffère autant du classement propre que celui sous PGD.],
  ),
  caption: [Hypothèses et critères de réfutation.],
)

= Protocole expérimental

== Données
EuroSAT compte 27 000 images RGB de 64 x 64 pixels réparties en 10 classes d'occupation du sol. Il n'existe pas de partition officielle. Une permutation fixe (graine 2026) découpe les données en 70 % d'entraînement (18 900 images), 10 % de validation (2 700) et 20 % de test (5 400). Le facteur données utilise des sous-ensembles emboîtés de l'entraînement. La normalisation, calculée sur l'entraînement, est intégrée directement dans le modèle. Les attaques opèrent donc dans l'espace des pixels $[0, 1]$.

Tous les choix (hyperparamètres, budgets, attaques) sont fixés à l'avance. La validation sert seulement à choisir le point de contrôle de chaque entraînement et à vérifier la force de l'attaque. Le test sert uniquement à l'évaluation finale, sur les mêmes 1 000 images pour tous les modèles.

== Modèles et facteurs
La référence `base` est un CNN léger (`TinyCNN` : 2 convolutions, 2 max-pooling, 2 couches denses), entraîné sur 50 % de l'entraînement sans augmentation. Seule la taille d'entrée de la première couche dense est adaptée aux images de 64 x 64, ce qui donne 530 090 paramètres. Chaque configuration ne modifie qu'un facteur par rapport à `base`, sauf `resnet_aug` qui en combine deux déjà isolés.

#figure(
  table(
    columns: (auto, auto, 1fr),
    align: left,
    table.header([*Facteur*], [*Configurations*], [*Modification*]),
    [Capacité], [`w2`, `w4`], [Canaux et neurones cachés multipliés par 2 et par 4 (2,1 M et 8,5 M paramètres).],
    [Données], [`f10`, `f25`, `f100`], [10 %, 25 % et 100 % de l'entraînement au lieu de 50 %.],
    [Régularisation], [`aug`, `aug_wd`], [Retournements horizontal et vertical, puis ajout d'un weight decay de 0,1.],
    [Architecture], [`resnet`, `resnet_aug`], [MiniResNet (BatchNorm, connexions résiduelles, 26 378 paramètres), sans puis avec augmentation.],
    [Contraste], [`adv2`, `adv4`], [Entraînement adversarial avec PGD à 3 pas, $epsilon = 2\/255$ et $4\/255$.],
  ),
  caption: [Les 12 configurations, chacune entraînée avec les graines 0, 1 et 2 (36 modèles).],
)

L'entraînement est le même pour tous. AdamW avec un taux d'apprentissage de $10^(-3)$ (identique à Adam quand le weight decay est nul), 15 époques, lots de 128, point de contrôle de plus faible perte de validation. L'entraînement adversarial suit l'objectif minimax du CM4. À chaque lot, les images sont remplacées par des exemples PGD calculés avec le modèle courant.

== Modèle de menace et attaques
L'adversaire est white-box, non ciblé, limité en norme $L_infinity$, et le modèle est en mode évaluation. L'ensemble admissible est $Delta_epsilon (x) = {z in [0,1]^d, norm(z - x)_infinity <= epsilon}$, avec $epsilon in {1, 2, 4, 8}\/255$.
- *FGSM* fait un seul pas, $x^"adv" = Pi(x + epsilon "sign"(nabla_x ell))$.
- *PGD-20* part d'un point aléatoire de la boule et fait 20 pas de taille $alpha = epsilon\/4$, chacun suivi d'une projection sur $Delta_epsilon (x)$.
- *Bruit aléatoire*. On ajoute $epsilon s$ avec $s in {-1, +1}^d$ tiré au hasard, soit la même norme que l'attaque mais sans optimisation.

Une vérification automatique contrôle à chaque lot que $norm(x^"adv" - x)_infinity <= epsilon$ et que les pixels restent dans $[0, 1]$.

== Métriques et contrôles
Nous mesurons la précision propre $A_"clean"$, les précisions sous attaque $A_"FGSM"$, $A_"PGD"$ et $A_"bruit"$ sur les 1 000 images, et l'ASR de PGD sur l'ensemble $C$ des images bien classées avant l'attaque. Chaque valeur est la moyenne sur 3 graines, avec l'écart-type entre graines. Un écart entre configurations plus petit que cette variabilité n'est pas interprété.

Une attaque qui échoue ne prouve pas la robustesse. Nous vérifions donc deux choses. D'abord la cohérence, PGD devant faire au moins aussi bien que FGSM et la précision devant baisser quand $epsilon$ augmente. Ensuite la force de l'attaque, en comparant PGD-20 à PGD-50 avec 5 redémarrages sur 500 images de validation pour trois modèles.

= Résultats

== Contrôles de validité
Toutes les perturbations respectent le budget. Le notebook relève 0 violation de cohérence. PGD-50 avec 5 redémarrages baisse la précision d'au plus 0,8 point par rapport à PGD-20 (sur `adv4` à $4\/255$ et $8\/255$), donc PGD-20 est suffisamment fort pour comparer les modèles. L'écart-type entre graines de $A_"PGD"(4\/255)$ vaut en moyenne 1,1 point (1,0 point sur les modèles standard), contre 37,5 points d'écart entre configurations sur l'ensemble du banc (et 4,3 points parmi les seuls modèles standard).

== Précision et robustesse par configuration

#figure(
  table(
    columns: 8,
    align: (left, left, right, right, right, right, right, right),
    table.header([*Config.*], [*Facteur*], [*$A_"clean"$*], [*PGD 1*], [*PGD 2*], [*PGD 4*], [*PGD 8*], [*Bruit 8*]),
    [`base`], [Référence], [81,9 ± 1,2], [39,7 ± 3,4], [12,5 ± 2,1], [1,5 ± 0,6], [0,0 ± 0,0], [45,3 ± 13,4],
    [`w2`], [Capacité], [81,7 ± 1,6], [45,6 ± 4,4], [18,5 ± 4,0], [3,1 ± 1,8], [0,0 ± 0,0], [43,8 ± 12,2],
    [`w4`], [Capacité], [83,4 ± 1,7], [51,2 ± 3,8], [23,2 ± 4,9], [4,0 ± 1,3], [0,1 ± 0,1], [44,2 ± 3,5],
    [`f10`], [Données], [69,6 ± 0,2], [40,8 ± 3,4], [19,0 ± 3,7], [2,9 ± 1,3], [0,2 ± 0,1], [44,8 ± 8,8],
    [`f25`], [Données], [77,2 ± 0,7], [40,8 ± 3,7], [15,4 ± 3,8], [1,6 ± 0,7], [0,0 ± 0,1], [45,4 ± 10,0],
    [`f100`], [Données], [84,5 ± 1,4], [34,2 ± 4,7], [9,4 ± 4,2], [0,8 ± 1,3], [0,0 ± 0,0], [45,6 ± 7,0],
    [`aug`], [Régularisation], [84,2 ± 1,0], [39,2 ± 5,9], [9,9 ± 2,8], [0,9 ± 0,4], [0,0 ± 0,0], [41,9 ± 14,1],
    [`aug_wd`], [Régularisation], [84,1 ± 0,8], [42,7 ± 4,0], [12,2 ± 3,7], [1,1 ± 0,8], [0,0 ± 0,0], [44,1 ± 10,0],
    [`resnet`], [Architecture], [84,1 ± 1,4], [50,4 ± 1,7], [25,2 ± 3,3], [5,1 ± 0,7], [1,0 ± 0,4], [35,6 ± 8,3],
    [`resnet_aug`], [Architecture], [84,1 ± 2,1], [51,2 ± 4,6], [23,6 ± 3,7], [4,6 ± 0,8], [0,8 ± 0,3], [37,3 ± 8,9],
    [`adv2`], [Adversarial], [77,2 ± 0,6], [67,2 ± 0,5], [54,2 ± 0,4], [27,3 ± 1,6], [5,1 ± 0,5], [71,2 ± 2,0],
    [`adv4`], [Adversarial], [65,8 ± 4,1], [60,2 ± 3,6], [53,6 ± 2,5], [38,3 ± 1,9], [16,2 ± 2,7], [64,2 ± 5,6],
  ),
  caption: [Précision en % sur les 1 000 images de test, moyenne ± écart-type sur 3 graines. PGD $k$ désigne PGD-20 à $epsilon = k\/255$, Bruit 8 le bruit aléatoire à $8\/255$.],
)

Les figures 1 à 3 (annexe A) montrent $A_"PGD"$ en fonction de $A_"clean"$, les courbes $A_"PGD"(epsilon)$ et la comparaison entre bruit et PGD.

== Vérification des hypothèses
- *H1 est réfutée* selon le critère du tableau 1 : si la robustesse PGD à $2\/255$ progresse avec $A_"clean"$ pour les facteurs capacité (`base` 12,5 % $->$ `w4` 23,2 %) et architecture (`base` 12,5 % $->$ `resnet` 25,2 %), l'ordre est inversé pour deux facteurs sur quatre, à savoir les données (`f10` 19,0 % > `f25` 15,4 % > `base` 12,5 % > `f100` 9,4 %) et la régularisation (`base` 12,5 % > `aug_wd` 12,2 % > `aug` 9,9 %).
- *H2 est confirmée* : à $epsilon = 8\/255$, tous les modèles standard tombent entre 0,0 % et 1,0 % $plus.minus$ 0,4 % (`resnet`) sous PGD-20, nettement en deçà du seuil de réfutation de 5 %.
- *H3 est confirmée* sur la dépendance au facteur : augmenter les données (`f10` $->$ `f100`) fait gagner 14,9 points en $A_"clean"$ (69,6 % $->$ 84,5 %) mais perdre 9,6 points sous PGD-2 (19,0 % $->$ 9,4 %), alors que l'architecture `resnet` améliore simultanément $A_"clean"$ (84,1 %) et PGD-2 (25,2 %).
- *H4 est confirmée* : par rapport à `base` ($A_"clean"$ = 81,9 %, PGD-4 = 1,5 %), `adv2` et `adv4` réduisent $A_"clean"$ à 77,2 % ($-4,7$ points) et 65,8 % ($-16,1$ points) tout en portant PGD-4 à 27,3 % et 38,3 %.
- *H5 est non tranchée* : à $epsilon = 8\/255$, le bruit aléatoire dégrade bien moins les modèles standard (35,6 % à 45,6 %) que PGD ($<=$ 1,0 %), mais les scores sous bruit des configurations `TinyCNN` restent groupés entre 41,9 % et 45,6 % avec des écarts-types inter-graines atteignant 14,1 points tandis que `resnet` chute à 35,6 %, empêchant d'établir un classement aligné sur $A_"clean"$.

= Discussion et limites

La relation entre précision et robustesse dépend directement du facteur mobilisé (tableau 3 et figure 1). L'accroissement des données (`f10` $->$ `f100`) et l'augmentation géométrique (`aug`) maximisent la généralisation propre (84,5 % et 84,2 %) tout en dégradant la résistance aux attaques PGD à petit budget (9,4 % et 9,9 % à $2\/255$), car le réseau exploite des motifs fins très discriminants mais sensibles aux perturbations $L_infinity$. À l'inverse, l'élargissement (`w4`) et surtout les connexions résiduelles avec normalisation par lots (`resnet`) améliorent conjointement précision propre et robustesse locale. Cet avantage disparaît toutefois dès que le budget augmente : l'effet plancher ramène tous les modèles standard sous 1 % à $epsilon = 8\/255$ (figure 2). À ce budget, la comparaison entre bruit aléatoire (35,6 % à 45,6 %) et PGD ($<=$ 1,0 %) confirme que la vulnérabilité provient de l'alignement avec le gradient et non de l'amplitude seule de la perturbation (figure 3). Seul l'entraînement adversarial (`adv2`, `adv4`) déplace significativement la frontière de décision, illustrant le compromis entre précision propre et robustesse (tableau 3).

*Limites.*
- Les modèles sont petits et un seul jeu de données est étudié. Les conclusions ne valent que dans ce cadre.
- Un seul modèle de menace est testé (white-box, non ciblé, $L_infinity$). Rien n'est dit sur la norme $L_2$ ou le black-box.
- L'évaluation est empirique et non certifiée. Le contrôle par PGD-50 réduit le risque d'attaque trop faible sans l'éliminer.
- Chaque facteur compte peu de configurations. Les tendances sont descriptives et non des lois.
- Changer de facteur change aussi d'autres choses. Le MiniResNet a 20 fois moins de paramètres que le TinyCNN, et le nombre d'époques constant fait varier le nombre de mises à jour avec la quantité de données.
- La partition d'EuroSAT est aléatoire. Des images voisines d'une même scène peuvent se retrouver à la fois dans l'entraînement et dans le test.
- Les calculs sur GPU ne sont pas reproductibles au bit près. La variabilité entre graines en rend compte en partie.

= Conclusion

Sur EuroSAT, une meilleure précision de classification n'implique pas une meilleure robustesse adversariale. Cette relation dépend du facteur utilisé (l'architecture résiduelle et la capacité améliorent la robustesse à $epsilon <= 2\/255$, contrairement à l'ajout de données ou à l'augmentation géométrique) et s'efface à $epsilon = 8\/255$ face à un adversaire white-box $L_infinity$. Seul l'entraînement adversarial procure une protection substantielle, au prix d'une baisse de précision propre. Une extension directe consisterait à évaluer ces modèles sous contrainte $L_2$ et à l'aide d'AutoAttack afin de vérifier la stabilité de ces écarts face à un ensemble d'attaques sans réglage manuel.

#pagebreak()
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