# MonoRoue Leonida · Garage 0.9.5

Mod solo en Luau pour **VISE 1.2.0** et le mode histoire de GTA VI `1.0.2.1`. Neuf roues pilotables sans remplacer les véhicules du jeu. Poses 079 : pied gauche sur la pédale, pied droit à terre au repos, impulsion pour démarrer.

**Premier essai :** active Verr Num, monte avec le **5 du pavé** sur un sol plat, attends l’appui du pied droit, puis appuie sur **3**. Tu passes de la MR01 à la V8S. Sans nouvelle pression pendant 1,15 s, le modèle est chargé. Avec **1** depuis la MR01, tu peux aussi passer directement à la P6 piste. Accélère avec **8** et freine avec **2**.

![Huit modèles originaux et aperçu du compteur : sélection, route, obstacle](model/garage-095.jpg)

*Rendus Blender et reproduction hors jeu des primitives de dessin du script. Le rendu des matériaux, le texte et les proportions dans le jeu peuvent différer. Les huit créations sont des interprétations stylisées, pas des modèles CAO officiels.*

## Compteur et changement de roue

- **KM/H** mesure le déplacement horizontal de la roue relu dans le jeu sur environ 120 ms, pas la consigne d’accélération. Il est arrondi et plafonné au profil. **MAX** indique le plafond, **PIC** le maximum atteint depuis la montée et **TRAJET** la distance du trajet en mètres ou kilomètres. Frein et obstacle ont priorité sur le pic.
- Au repos, le compteur sert de sélecteur. Les pressions successives parcourent le garage sans invoquer toutes les roues. Repartir annule la sélection. Si le nouveau modèle ne se charge pas dans le délai de six secondes, l’ancienne roue est conservée. Le choix confirmé est mémorisé par VISE (`garage_id`).
- Le **mode ville** limite la roue à 25 km/h pour la montée en cours. La MR01 reste à 25 dans tous les cas. La Vmax, l’accélération et le freinage changent selon le profil ; les deux derniers sont des réglages de jeu.
- Les commandes de garage ne s’appliquent qu’à l’arrêt, hors visée et recharge. **L1 / LB + droite** reste réservé au taxi. La sélection des armes et le téléphone masquent l’affichage. Si le texte dimensionné n’est pas disponible, le compteur utilise des segments dessinés par le HUD.
- À grande vitesse, la vitesse de rotation diminue, les sondes regardent plus loin et le sol est vérifié sur le trajet. Le mod s’arrête si les données manquent ; il ne supprime pas un piéton ou une voiture pour libérer le passage. Tester en terrain dégagé avant de rouler en circulation. Les sondes ne garantissent pas une collision physique parfaite.

## D’où viennent les vitesses ?

Sélection de roues de ville, polyvalentes et sportives présentes dans les [guides 2026](https://oneride.eu/guides/electric-unicycle-buyers-guide) et catalogues des fabricants. Ce n’est pas un classement des ventes. Les liens indiquent la référence choisie pour chaque plafond.

| Modèle | km/h | Référence utilisée dans le jeu |
|---|---:|---|
| Leonida MR01 | 25 | Modèle fictif d’origine, inchangé. |
| [INMOTION V8S](https://inmotionworld.com/products/inmotion-v8s) | 35 | 22 mph annoncés, arrondis à 35 ; certains marchés limitent la roue à 25 par défaut. |
| [INMOTION V9](https://eu.inmotionworld.com/fr/blogs/news/inmotion-v9-how-air-suspension-is-changing-the-electric-unicycle-game) | 45 | 45 km/h annoncés pour la version non bridée. |
| [NOSFET AERO](https://www.nosfet.com/aero) | 55 | 55 km/h atteints sur circuit fermé avec batterie pleine. Pas les 78 à vide. |
| [KingSong S16 Pro](https://www.kingsong.com/products/kingsong-s16-pro) | 60 | 60 km/h maximum annoncés ; la S16 standard est une autre variante. |
| [KingSong S22 Pro+](https://www.kingsong.com/pages/s22-pro-spec) | 70 | 70 km/h annoncés pour la Pro+, pas une mesure de la S22 classique. |
| [INMOTION V13](https://inmotionworld.com/blogs/blog/euc-top-speed-freespin-vs-safe-limit) | 90 | 56 mph en charge, arrondis à 90. Les 140 km/h à vide ne sont pas utilisés. |
| [KingSong F18](https://www.kingsong.com/products/kingsong-f18) | 107 | Le constructeur indique 67 mph / 107 km/h. La valeur métrique est reprise telle quelle. |
| [INMOTION P6 piste](https://inmotionworld.com/blogs/blog/inmotion-p6-track-testing-racing-guide) | 108 | 108 km/h atteints sur circuit à Shenzhen (essai Wrong Way! rapporté par INMOTION), pas les 150 annoncés. Ce plafond correspond à cet essai, pas à un record absolu. |

Valeurs consultées le 29 décembre 2026. **Une vitesse annoncée n’est pas un relevé GPS indépendant**, ni une vitesse conseillée. Terrain, charge, batterie, température, version et bridage modifient les performances réelles. Voir aussi les différences de mesure détaillées pour [l’AERO](https://eucreview.com/articles/nosfet-aero-review).

## Commandes

| Action | Clavier et souris | DualSense / Xbox |
|---|---|---|
| Monter ou descendre | 5 du pavé numérique | L3 / LS + croix directionnelle gauche |
| Changer de roue à l’arrêt | Pavé 1 / 3 | L3 / LS + droite |
| Limiter à 25 km/h ou libérer, à l’arrêt | Séparateur décimal du pavé | L3 / LS + bas |
| Avancer, freiner, tourner | ZQSD ou WASD, ou pavé 8 / 2 / 4 / 6 | Stick gauche |
| Orienter la caméra | Souris selon le jeu, ou pavé 7/9 (gauche/droite) et +/− (haut/bas) | Stick droit |
| Vue large / proche | 0 du pavé numérique | — |
| Roue des armes | Tab | L1 / LB |
| Viser | Clic droit + souris | L2 / LT + stick droit |
| Tirer (maintenir sur une automatique) | Clic gauche | R2 / RT |
| Recharger | R | Cercle / B |

Activer Verr Num pour le pavé. Pour tester le tir continu, prendre par exemple un VF5 ou un Duke 556. Les armes longues gardent la posture à une main de la MR01. En cas de problème de posture, maintenir le frein au montage pour choisir la pose 071 de secours.

## Caméra et armes

**Migration depuis la 0.9.3 : fermer le jeu et déplacer `plugins/mr01-look.asi` hors du dossier du jeu.** Remplacer le script seul ne décharge pas un module déjà chargé. Avec la 0.9.3, DirectInput pouvait prendre les mouvements de la souris à la place du jeu, même après la descente.

- **Caméra** : aucun module souris ni interception des commandes de regard. La MR01 utilise le pavé, les axes VISE et ceux du jeu. Si ces derniers restent nuls, elle lit les variations de la caméra de jeu seulement quand la vue MR01 est active. La souris sur la roue dépend donc des données fournies par le jeu. Le pavé reste indépendant de cette lecture.
- **Cadrage** : ±45° par rapport à la roue et ±15° par rapport à l’horizon, avec ou sans visée. Le pavé 7/9 et +/− permet aussi de vérifier la rotation si un périphérique ne répond pas. Le téléphone et la sélection d’armes gardent leurs commandes.
- **Tir maintenu** : viser puis maintenir le tir. Sur les modèles automatiques reconnus, chaque nouvelle demande attend une baisse du chargeur, la fin du tir natif et la cadence de l’arme si elle est disponible. Les armes non reconnues, semi-automatiques et à rafale limitée conservent une demande par pression. Le jeu reste seul responsable des projectiles et des munitions. La pose 079 et le bras droit ne changent pas.
- **Recharge** : en fin de chargeur, la rafale peut reprendre sur la même arme si les deux commandes sont restées enfoncées et si le remplissage est confirmé. Relâcher, changer d’arme ou ouvrir le téléphone interrompt le maintien. Pas de tir différé après relâchement.
- **Contrôle en jeu** : vérifier la souris à pied, monter avec `5`, regarder dans les deux directions, redescendre et vérifier la souris à pied une seconde fois. Dans `vise.log`, rechercher `MR01: 0.9.5`, `camera mouvement`, `secteur : rendu` et `commande`. Pour les armes, comparer `arme : … mode=auto`, `maintien : demandes=… baisses=…` et les bilans du chargeur. Les tests hors jeu ne confirment ni les entrées physiques ni la cadence réelle.

## Installation

**Jeu fermé.** Conserver une copie du script et du catalogue précédents hors du jeu. Pour passer de 0.9.4 à 0.9.5, il faut aussi les huit ressources et le catalogue étendu : le script seul ne suffit pas. Ne remplacer ni le noyau, ni les plugins, ni les archives du jeu. En cas de migration depuis 0.9.3 retirer la passerelle souris mentionnée plus haut.

**Installation initiale** : jeu fermé, VISE 1.2.0 avec VFS, Luau et `scripts/lib/body_prop.luau` du SDK. Ce dépôt fournit le modèle source et les poses originales ; il ne contient ni le jeu, ni les fichiers donneurs, ni les binaires de VISE.

1. À partir de ta propre installation compatible, préparer `Prop_Am_Camera_Action_01a.#dr` et `am_electronics.#typ` avec OpenRAGE dans un dossier local hors dépôt. Voir `docs/custom-props.md` dans [VISE](https://github.com/letilav0/VISE). Pour **la construction de la MR01 d’origine et des poses seulement**, les outils `scripts/stream-prop` et `scripts/stream-anim` correspondent au tag VISE `v0.8.0`. Le moteur de jeu reste en 1.2.0.
2. À la racine du dépôt, exécuter `python tools/build_prop.py <sources-VISE-0.8.0> <dossier-donneurs> <nouveau-dossier-sortie>`. Le script vérifie les empreintes des entrées, remet les volumes aux dimensions MR01 et valide les deux sorties. Il ne fait aucune installation. Ne pas contourner les contrôles si une empreinte diffère.
3. Pour une installation neuve, réserver `addon/v3_mr01.zdr` et le `am_electronics.ztyp` obtenu à l’étape 2. Pour une mise à jour 0.9.4, garder la MR01 et utiliser une **copie** du catalogue 0.9.4 déjà en place. Le constructeur refuse toute autre empreinte ; si un autre mod a étendu ce catalogue, ne pas l’écraser.
4. Construire le garage dans un nouveau dossier, avec les sources VISE **1.2.0** cette fois :

   ```sh
   python tools/build_garage.py <sources-VISE-1.2.0> <dossier-donneurs> <copie-am_electronics.ztyp-094> model/garage <sortie-garage>
   ```

   Le constructeur vérifie la conservation des 296 entrées et ajoute 8 archétypes. Il vérifie les quatre niveaux de détail des huit modèles. Il n’écrit pas dans le jeu.
5. Sous `mods/stream/addon/`, conserver la MR01 et les deux `.zcd` fournis, puis ajouter les huit `v3_mr_*.zdr` depuis la sortie du garage. Placer le **nouveau** `am_electronics.ztyp` dans `mods/stream/`, puis le seul `scripts/monoroue.luau` dans `scripts/`. Ne pas placer les tests ni une copie de sauvegarde dans ce dossier.
6. Lancer le jeu normalement. Vérifier la bannière `MR01: 0.9.5` dans `vise.log`. Vérifier en priorité `5 → 3 → 8 → 2`, l’alignement des pédales, la lecture du compteur et la mémoire du choix après une descente. En cas de chargement manquant, vérifier le catalogue et les noms des huit modèles, pas `vise_core.dll`.

## Développement

- `python test.py <chemin-vers-luau>` : simulations du script avec les natives remplacées par des doublures. Un test de demande ne prouve pas l’effet dans le moteur.
- `python rider079/verify.py <sources-VISE-0.8.0>` : vérifie les pistes et les binaires des 12 clips. Utiliser NumPy et SciPy 1.14.1. Dans `arm/`, `python arm.py` vérifie les angles et affiche les constantes du bras droit.
- `model/` : OBJ, matériaux et générateur Blender 4.3. N’exécuter `build.py` que dans une instance Blender vierge, dans une copie de travail : il réinitialise la scène et écrit ses exports à côté du script.

- `python model/garage.py <nouveau-dossier> --render` : génère les huit OBJ, MTL et rendus à partir de zéro, dans un environnement isolé avec `bpy==4.3.0`. Sans `--render`, ne produit que les sources 3D.
- `python tools/check_garage.py` : contrôle les références du script, les matériaux, les triangles, les dimensions et les noms du catalogue, sans fichiers de jeu.
- `python tools/test_garage.py <luau> <sources-VISE-1.2.0>/scripts/lib/body_prop.luau` : charge le véritable module BodyProp dont l’empreinte est vérifiée et simule le monde. Inclut une livraison asynchrone dans le mauvais ordre.
- `python tools/road_test.py <luau> --mode mixed --seconds 800` : durée **simulée par roue** sur les neuf profils. Modes `mixed`, `keyboard`, `city`, `sonde` et `legacy`, sélection `--first 1 --last 9`, graine `--seed 95`. Les tests ne lancent pas le jeu.

Garder hors Git les donneurs, les fichiers de jeu générés, les journaux, les configurations et les sauvegardes du joueur.