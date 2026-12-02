// Rapport du projet INF5062 2026-2027
// Les valeurs XX sont à remplacer par les sorties du notebook (sections 6 à 8).

#let titre = "Une meilleure précision implique-t-elle une meilleure robustesse adversariale ?"
#let auteurs = ("Prénom NOM", "Prénom NOM", "Prénom NOM")

#set document(title: titre, author: auteurs)
#set page(paper: "a4", margin: (x: 2cm, y: 2cm), numbering: "1")
#set text(font: "New Computer Modern", size: 10.5pt, lang: "fr")
#set par(justify: true, leading: 0.6em, spacing: 0.9em)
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
  #text(9pt)[INF5062 Machine Learning Avancé, Deep Learning, 2026-2027]
]

#v(6pt)
*Résumé.* Nous étudions sur EuroSAT (images satellite de 64 x 64 pixels, 10 classes) si un CNN plus précis est aussi plus robuste aux attaques adversariales $L_infinity$. La précision varie selon quatre leviers (capacité, quantité de données, régularisation, architecture), avec en contraste un entraînement adversarial. Les 12 configurations sont entraînées avec 3 graines puis attaquées par FGSM, PGD-20 et un bruit aléatoire de même norme, pour quatre budgets de 1/255 à 8/255. XX Résultat principal en deux phrases après exécution du notebook.

= Introduction et question de recherche

Une bonne précision sur des images propres ne garantit pas la stabilité des prédictions face à des perturbations choisies par un adversaire [1, 2]. La question du sujet demande si les deux vont ensemble. Posée telle quelle, elle se heurte à trois difficultés que notre protocole prend en compte.

+ *Effet mécanique.* Une image mal classée avant l'attaque reste mal classée, donc $A_"adv" <= A_"clean"$. Les deux mesures sont liées par construction. Nous rapportons aussi le taux de succès conditionnel (ASR), calculé uniquement sur les images bien classées au départ.
+ *Effet plancher.* À grand budget, une attaque forte ramène tous les modèles standard près de 0 %. Nous utilisons donc aussi de petits budgets.
+ *Levier.* La précision augmente parce qu'on change quelque chose (plus de données, un réseau plus large, une autre architecture). La réponse peut dépendre de ce changement, ce qu'une comparaison de deux modèles ne montre pas. Ce point rejoint la tension entre précision et robustesse décrite par [3].

*Question de recherche.* Sur EuroSAT, pour des CNN entraînés de façon standard, une hausse de la précision obtenue par différents leviers s'accompagne-t-elle d'une hausse de la robustesse sous FGSM et PGD ? La réponse dépend-elle du levier et du budget $epsilon$ ?

*Choix d'EuroSAT.* Ce jeu de télédétection [4] change de domaine par rapport à CIFAR-10, utilisé dans les TP. Nos résultats ne sont donc pas une reproduction des TP. Ses images n'ont pas d'orientation privilégiée, ce qui justifie des retournements horizontaux et verticaux comme augmentation.

= Hypothèses

Les hypothèses ont été fixées avant les expériences, chacune avec le résultat qui la réfuterait.

#figure(
  table(
    columns: (auto, 1fr, 1fr),
    align: left,
    table.header([*Réf.*], [*Hypothèse*], [*Réfutée si*]),
    [H1], [À petit budget ($epsilon <= 2\/255$), au sein d'un même levier, le modèle le plus précis est aussi le plus robuste sous PGD.], [L'ordre des précisions sous PGD est inversé pour au moins deux leviers sur quatre.],
    [H2], [À $epsilon = 8\/255$, la précision sous PGD est proche de 0 pour tous les modèles standard.], [Un modèle standard garde plus de 5 % sous PGD à 8/255.],
    [H3], [La relation dépend du levier. Un gain de précision par l'architecture ou par les données ne se traduit pas en robustesse.], [Les quatre leviers montrent la même tendance.],
    [H4], [L'entraînement adversarial baisse la précision propre mais augmente fortement la précision sous PGD.], [Pas de baisse de précision propre, ou pas de gain sous PGD à 4/255 par rapport à la référence.],
    [H5], [La précision sous bruit aléatoire de même norme suit la précision propre, contrairement à la précision sous PGD.], [Le classement des modèles sous bruit diffère autant du classement propre que celui sous PGD.],
  ),
  caption: [Hypothèses et critères de réfutation.],
)

= Protocole expérimental

== Données
EuroSAT compte 27 000 images RGB de 64 x 64 pixels réparties en 10 classes d'occupation du sol [4]. Il n'existe pas de partition officielle. Une permutation fixe (graine 2026) découpe les données en 70 % d'entraînement (18 900 images), 10 % de validation (2 700) et 20 % de test (5 400). Le levier données utilise des sous-ensembles emboîtés de l'entraînement. La normalisation, calculée sur l'entraînement, est intégrée au modèle comme dans le TP4. Les attaques opèrent donc dans l'espace des pixels $[0, 1]$.

Tous les choix (hyperparamètres, budgets, attaques) sont repris des TP et fixés à l'avance. La validation sert seulement à choisir le point de contrôle de chaque entraînement et à vérifier la force de l'attaque. Le test sert uniquement à l'évaluation finale, sur les mêmes 1 000 images pour tous les modèles.

== Modèles et leviers
La référence `base` est le TinyCNN des TP (2 convolutions, 2 max-pooling, 2 couches denses), entraîné sur 50 % de l'entraînement sans augmentation. Seule la taille d'entrée de la première couche dense est adaptée aux images de 64 x 64, ce qui donne 530 090 paramètres. Chaque configuration ne change qu'un facteur par rapport à `base`, sauf `resnet_aug` qui combine deux leviers déjà isolés.

#figure(
  table(
    columns: (auto, auto, 1fr),
    align: left,
    table.header([*Levier*], [*Configurations*], [*Modification*]),
    [Capacité], [`w2`, `w4`], [Canaux et neurones cachés multipliés par 2 et par 4 (2,1 M et 8,5 M paramètres).],
    [Données], [`f10`, `f25`, `f100`], [10 %, 25 % et 100 % de l'entraînement au lieu de 50 %.],
    [Régularisation], [`aug`, `aug_wd`], [Retournements horizontal et vertical, puis ajout d'un weight decay de 0,1.],
    [Architecture], [`resnet`, `resnet_aug`], [MiniResNet du TP2 (BatchNorm, connexions résiduelles, 26 378 paramètres), sans puis avec augmentation.],
    [Contraste], [`adv2`, `adv4`], [Entraînement adversarial avec PGD à 3 pas, $epsilon = 2\/255$ et $4\/255$.],
  ),
  caption: [Les 12 configurations, chacune entraînée avec les graines 0, 1 et 2 (36 modèles).],
)

L'entraînement est le même pour tous. AdamW avec un taux d'apprentissage de $10^(-3)$ (identique à Adam quand le weight decay est nul), 15 époques, lots de 128, point de contrôle de plus faible perte de validation. L'entraînement adversarial suit l'objectif minimax du CM4 [5]. À chaque lot, les images sont remplacées par des exemples PGD calculés avec le modèle courant.

== Modèle de menace et attaques
L'adversaire est white-box, non ciblé, limité en norme $L_infinity$, et le modèle est en mode évaluation. L'ensemble admissible est $Delta_epsilon (x) = {z in [0,1]^d, norm(z - x)_infinity <= epsilon}$, avec $epsilon in {1, 2, 4, 8}\/255$.
- *FGSM* [2] fait un seul pas, $x^"adv" = Pi(x + epsilon "sign"(nabla_x ell))$.
- *PGD-20* [5] part d'un point aléatoire de la boule et fait 20 pas de taille $alpha = epsilon\/4$, chacun suivi d'une projection sur $Delta_epsilon (x)$.
- *Bruit aléatoire*. On ajoute $epsilon s$ avec $s in {-1, +1}^d$ tiré au hasard, soit la même norme que l'attaque mais sans optimisation.

Une vérification automatique contrôle à chaque lot que $norm(x^"adv" - x)_infinity <= epsilon$ et que les pixels restent dans $[0, 1]$.

== Métriques et contrôles
Nous mesurons la précision propre $A_"clean"$, les précisions sous attaque $A_"FGSM"$, $A_"PGD"$ et $A_"bruit"$ sur les 1 000 images, et l'ASR de PGD sur l'ensemble $C$ des images bien classées avant l'attaque (CM4). Chaque valeur est la moyenne sur 3 graines, avec l'écart-type entre graines. Un écart entre configurations plus petit que cette variabilité n'est pas interprété.

Une attaque qui échoue ne prouve pas la robustesse [6]. Nous vérifions donc deux choses. D'abord la cohérence, PGD devant faire au moins aussi bien que FGSM et la précision devant baisser quand $epsilon$ augmente. Ensuite la force de l'attaque, en comparant PGD-20 à PGD-50 avec 5 redémarrages sur 500 images de validation pour trois modèles.

= Résultats

== Contrôles de validité
Toutes les perturbations respectent le budget. Le notebook relève XX violations de cohérence. PGD-50 avec 5 redémarrages baisse la précision d'au plus XX point par rapport à PGD-20, donc PGD-20 est XX assez fort pour comparer les modèles. L'écart-type entre graines de $A_"PGD"(4\/255)$ vaut en moyenne XX point, contre XX points d'écart entre configurations.

== Précision et robustesse par configuration

#figure(
  table(
    columns: 8,
    align: (left, left, right, right, right, right, right, right),
    table.header([*Config.*], [*Levier*], [*$A_"clean"$*], [*PGD 1*], [*PGD 2*], [*PGD 4*], [*PGD 8*], [*Bruit 8*]),
    [`base`], [Référence], [XX], [XX], [XX], [XX], [XX], [XX],
    [`w2`], [Capacité], [XX], [XX], [XX], [XX], [XX], [XX],
    [`w4`], [Capacité], [XX], [XX], [XX], [XX], [XX], [XX],
    [`f10`], [Données], [XX], [XX], [XX], [XX], [XX], [XX],
    [`f25`], [Données], [XX], [XX], [XX], [XX], [XX], [XX],
    [`f100`], [Données], [XX], [XX], [XX], [XX], [XX], [XX],
    [`aug`], [Régularisation], [XX], [XX], [XX], [XX], [XX], [XX],
    [`aug_wd`], [Régularisation], [XX], [XX], [XX], [XX], [XX], [XX],
    [`resnet`], [Architecture], [XX], [XX], [XX], [XX], [XX], [XX],
    [`resnet_aug`], [Architecture], [XX], [XX], [XX], [XX], [XX], [XX],
    [`adv2`], [Adversarial], [XX], [XX], [XX], [XX], [XX], [XX],
    [`adv4`], [Adversarial], [XX], [XX], [XX], [XX], [XX], [XX],
  ),
  caption: [Précision en % sur les 1 000 images de test, moyenne sur 3 graines. PGD $k$ désigne PGD-20 à $epsilon = k\/255$, Bruit 8 le bruit aléatoire à $8\/255$.],
)

Les figures 1 à 3 (annexe A) montrent $A_"PGD"$ en fonction de $A_"clean"$, les courbes $A_"PGD"(epsilon)$ et la comparaison entre bruit et PGD.

== Vérification des hypothèses
XX Une phrase par hypothèse avec les chiffres du tableau 3, en appliquant le critère de réfutation du tableau 1. Conclure confirmée, réfutée ou non tranchée quand l'écart est du même ordre que la variabilité entre graines.

= Discussion et limites

XX Environ dix lignes. La réponse dépend-elle du levier, et lequel augmente la précision sans la robustesse ? Quel est le rôle du budget et de l'effet plancher ? Que montre la comparaison entre bruit et PGD ? Que montre l'entraînement adversarial ? Chaque affirmation renvoie à un tableau ou une figure.

*Limites.*
- Les modèles sont petits et un seul jeu de données est étudié. Les conclusions ne valent que dans ce cadre.
- Un seul modèle de menace est testé (white-box, non ciblé, $L_infinity$). Rien n'est dit sur la norme $L_2$ ou le black-box.
- L'évaluation est empirique et non certifiée. Le contrôle par PGD-50 réduit le risque d'attaque trop faible sans l'éliminer.
- Chaque levier compte peu de configurations. Les tendances sont descriptives et non des lois.
- Changer de levier change aussi d'autres choses. Le MiniResNet a 20 fois moins de paramètres que le TinyCNN, et le nombre d'époques constant fait varier le nombre de mises à jour avec la quantité de données.
- La partition d'EuroSAT est aléatoire. Des images voisines d'une même scène peuvent se trouver à la fois dans l'entraînement et dans le test.
- Les calculs sur GPU ne sont pas reproductibles au bit près. La variabilité entre graines en rend compte en partie.

= Conclusion

XX Trois à cinq phrases. Réponse à la question, conditions de validité (levier, budget, modèle de menace) et une piste concrète, par exemple la norme $L_2$ ou une évaluation par AutoAttack [7].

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
#heading(numbering: none)[Annexes]

#heading(level: 2, numbering: none)[Annexe A. Figures]

#figure(
  image("figures/fig1_clean_vs_pgd.png", width: 100%),
  caption: [Précision propre et précision sous PGD-20 pour les quatre budgets. Un point par configuration (moyenne sur 3 graines), barres d'erreur égales à l'écart-type entre graines, couleur selon le levier.],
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
- Notebook `Code/Projet_Robustesse_EuroSAT.ipynb`. Graines, hyperparamètres et chemins sont dans la première cellule de code.
- Partition par la graine 2026, entraînements par les graines 0, 1 et 2, attaques par la graine 4242.
- EuroSAT est téléchargé par `torchvision.datasets.EuroSAT`. Les entraînements et évaluations déjà faits sont rechargés depuis `outputs/`.

#heading(level: 2, numbering: none)[Annexe C. Contributions]
XX Une ligne par membre du groupe.
