# ViceGlide — Electric Unicycle Mod

![ViceGlide](media/banner.jpg)

*One Wheel. No Rules.* · [v1.0.1](https://github.com/v3ry/viceglide/releases/tag/v1.0.1) · [v3ry3D](https://www.v3ry3d.com/)

**[Download ViceGlide 1.0.1 Full for Windows](https://github.com/v3ry/viceglide/releases/download/v1.0.1/ViceGlide-1.0.1-Full.zip)** · [Installation](#installation) · One ZIP for new installs and updates.

Mod solo en Luau pour **VISE 1.2.1** et le mode histoire de GTA VI `1.0.2.1`. Douze roues pilotables sans remplacer les véhicules du jeu. Poses 079 : pied gauche sur la pédale, pied droit à terre au repos, impulsion pour démarrer.

**Moteur électrique.** Jeu fermé, sauvegarder le script précédent hors de `scripts/`, installer `scripts/viceglide_audio/` à côté de `scripts/viceglide.luau`, puis remplacer ce dernier. Les 74 sons PCM mono sont synthétisés par `tools/motor.py`. La hauteur suit la vitesse mesurée par le compteur, pas la touche des gaz. Le son est plus discret en roue libre et en l’air. Silence à l’arrêt et à la descente. Sans sortie audio, la conduite reste disponible. Pour le couper, régler `motor.volume` à zéro dans le script (défaut 0,28).

**Premier essai :** active Verr Num, monte avec le **5 du pavé** sur un sol plat, attends l’appui du pied droit, puis appuie sur **3**. Tu passes de la MR01 à la V8S. Sans nouvelle pression pendant 1,15 s, le modèle est chargé. Avec **1** depuis la MR01, tu peux aussi passer directement à la P6 piste. Accélère avec **8** et freine avec **2**.

**0.9.11 — réception et approche.** Si une sonde partie en descente revient après l’atterrissage avec un écho de dessous de sol, la roue vérifie le relief local et refait la mesure depuis le sol. Elle garde sa vitesse pendant cette vérification sans avancer à l’aveugle. Une face persistante, un plafond ou un mur restent bloquants.

**Piétons.** La roue demande au moteur une chute de type `relax` au lieu du mode `script`. Une demande acceptée ne suffit plus : la poussée et toute correction de vitesse sont réservées à un piéton effectivement en ragdoll. Si le jeu le maintient debout, la roue ralentit et garde ses distances. Elle ne force pas de pose et ne supprime pas ses tâches. Le joueur, les passagers, les animaux et les entités protégées restent exclus.

**Trafic.** Une capsule supplémentaire explore la trajectoire à hauteur de pare-chocs, en complément des sondes mixtes. Les bords de carrosserie à moins de 89 cm de l’axe peuvent compter si la sonde a effectivement touché le véhicule. La roue réserve une marge pour le déplacement d’une voiture arrivant en face. Si une voiture devient invisible ou perd son identifiant en approche, la roue ne parcourt que l’espace libre avant la dernière surface mesurée, avec une réserve pour le trafic en face. Elle s’arrête si la perte persiste. Une perte au contact bloque l’avance immédiatement. Les bilans de deux chocs rapprochés sont suivis séparément.

**Freinage.** Sur terrain peu incliné, la sonde longue prépare le freinage devant un mur, un objet vertical, une voiture plus lente ou une cible de mission. À courte distance, un piéton ou une voiture de mission correctement localisés imposent une limite d’avance, sans poussée. La roue peut repartir sans relâcher les gaz si la voie se dégage. Elle n’autorise jamais le passage : les sondes proches restent prioritaires, y compris si l’anticipation est indisponible. Un obstacle soudain ou trop proche peut toujours déclencher un arrêt immédiat. Chercher `freinage anticipe` dans le journal. Relâcher l’accélérateur et tourner après un arrêt de sécurité.

**Buttes et sauts.** Essaie la même butte avec le limiteur ville à 25 km/h, puis avec la XR30 débridée. À basse vitesse, la roue suit le relief. À partir d’environ 30 km/h, une montée soutenue suivie d’une rupture de pente peut te faire décoller. La vitesse et la pente déterminent l’élan vertical. Aucune touche de saut. En l’air, la direction est réduite et la descente demandée avec `5` attend la réception. Quand la pente indiquée par le jeu paraît excessive, quatre mesures autour de la roue vérifient si le terrain est continu. Une surface ambiguë orientée vers le haut est sondée une seconde fois sans avancer : un mur, une marche trop haute ou un deuxième obstacle ne deviennent pas des tremplins.

**Roue des armes.** En roulant, maintenir **Tab** ou **LB/L1**, choisir avec la souris ou le stick droit, puis relâcher. Si le jeu ne reçoit pas le maintien, essayer **`*` du pavé numérique**. Pendant la sélection, la caméra du jeu reprend la main ; la caméra de ViceGlide revient ensuite. Relâcher la détente avant de tirer à nouveau. Le script ne change pas l’inventaire et respecte les interdictions de sélection du jeu. Dans `vise.log`, `roue :` indique la commande, le relais éventuel et l’arme lue avant/après. Une commande reçue ne prouve pas l’affichage du menu.

**Portes battantes et objets.** Approcher de face à allure lente, puis garder légèrement les gaz. Au contact, ViceGlide demande au jeu de faire pivoter le battant dans le sens opposé au pilote, ou donne une impulsion horizontale limitée à un objet dynamique libre. Aucune touche supplémentaire. La roue attend que les sondes laissent passer. Si le passage reste bloqué, relâcher les gaz et changer d’angle. Les portes verrouillées, barrées ou coincées, le décor fixe, les objets gelés, liés ou de mission et les contacts ambigus restent bloquants. Pas de déverrouillage, de suppression ou de téléportation. Le test exige que le jeu renvoie une entité identifiable : certains éléments du décor ne renvoient qu’une surface.

**Cônes et gros baliseurs.** Sept cônes routiers, quatre fûts de signalisation et un cône d’entraînement identifiés dans le catalogue VISE peuvent être signalés au repos, mais doivent toujours avoir une physique dynamique, non gelée et libre. Une seule impulsion de renfort est possible si le même objet bloque encore la roue, presque immobile, gaz maintenus. Aucune relance sur perte de contact ou changement de cible. Deux balayages dégagés sont nécessaires pour repartir. Un élément ancré, une coque de décor ou un objet de mission reste bloquant.

Dans `vise.log`, `contact porte : demande` / `contact mobile : d=` indiquent la tentative. Vérifier `balise`, `renfort` et `modele`, puis `ouverture … => …` ou `avance=…` pour savoir si l’objet a réellement bougé. `passage libre` indique deux contrôles dégagés, pas à lui seul un déplacement. `frein objet` précise le motif du refus lorsque l’objet a pu être identifié. Comparer un cône mobile, un gros fût, un battant ouvrable, une porte fermée à clé et un mur.

**Contacts avec les voitures.** Une voiture ordinaire qui se rapproche reçoit une poussée horizontale dès le contact, même si la roue avance au pas. Devant une voiture arrêtée ou presque, garde les gaz : si la voiture résiste et que la sonde confirme le contact, la roue donne jusqu’à trois impulsions de renfort. La marge de sécurité reste de 84 cm. La roue n’avance que dans l’espace réellement libéré. Si la voiture est coincée, relâche les gaz puis réessaie ou contourne-la. Le script ne la réveille pas de force et ne lui impose pas de vitesse. Aucun déplacement n’est garanti.

**Véhicules en mouvement.** Une seule impulsion horizontale réduite par contact continu avec une voiture en mouvement, même si elle ralentit ensuite. Aucune écriture de vitesse ni activation forcée de la physique sur les véhicules. Les piétons déjà en ragdoll conservent leur traitement distinct. Les entités protégées, les contacts ambigus et les murs restent prioritaires. Le mod ne supprime ni ne téléporte les cibles.

**Vérification en jeu.** Dans `vise.log`, `relief sol` et `relief face` distinguent une pente reconnue d’un obstacle. Chercher `saut` et `reception` pour le vol. `projection` concerne les piétons. `contact roulant` signale une demande de poussée, pas une vitesse. `impact` indique la vitesse relue, le déplacement réel dans l’axe et le nombre de corrections. Pour une voiture, suivre le même `#` et `modele` avant le contact, puis vers 0,82 et 2,10 secondes si elle est encore identifiable. Distinguer `handle absent`, `modele change`, `visible=false`, `alpha=0` et `ecran=false` : être hors champ ne veut pas dire avoir disparu. Les lectures différées cessent à la descente. `trafic sonde` signale la première voiture détectée par la sonde supplémentaire. `trafic retenue` précise la cause, la phase (approche ou contact), la distance et le nombre d’écritures de vitesse. Une perte d’identifiant ne prouve pas une suppression par le jeu. `appui stationne` indique l’impulsion initiale devant une voiture presque immobile, `appui suivi` les renforts. Dans `impact vehicule`, comparer `impulsions` à `deplacement` après environ 0,82 s : quatre impulsions pour zéro mètre signifient que la voiture n’a pas cédé. `approche … mission` indique une cible protégée. `reception resonde sol` signale la seconde mesure à l’atterrissage. `relief continu` identifie une mesure de sol récupérée. `frein … motif=` explique les refus ; `chute pieton` indique le résultat de la demande, `chute bilan` si la chute a été observée. `attente pieton` ne signifie pas que le piéton a été poussé. `impact pieton` mesure le déplacement, qui peut aussi venir de la marche du piéton. Les tests simulent notamment une cible immobile malgré l’impulsion, une perte de détection et une réaction retardée. Ils ne garantissent pas la réponse de la physique du jeu.

**Garage 0.9.6 :** BeGlide Falko, T4X et XR30 aux positions 09–11. Depuis la MR01, appuyer deux fois sur `1` avant la fin de la sélection pour atteindre la XR30. Les anciens choix restent valables : la sauvegarde utilise un identifiant stable, pas le numéro affiché.

![BeGlide Falko, T4X et XR30 avec les compteurs à l’arrêt, en visée et en route](model/garage-096.jpg)

*Rendus Blender et reproduction hors jeu des primitives de dessin du script. Le rendu des matériaux, le texte et les proportions dans le jeu peuvent différer. Les onze créations sont des interprétations stylisées, pas des modèles CAO officiels.*

## Compteur et changement de roue

- **KM/H** mesure le déplacement horizontal de la roue relu dans le jeu sur environ 120 ms, pas la consigne d’accélération. Il est arrondi et plafonné au profil. **MAX** indique le plafond, **PIC** le maximum atteint depuis la montée et **TRAJET** la distance du trajet en mètres ou kilomètres. Frein et obstacle ont priorité sur le pic.
- Au repos, le compteur sert de sélecteur. Les pressions successives parcourent le garage sans invoquer toutes les roues. Repartir annule la sélection. Si le nouveau modèle ne se charge pas dans le délai de six secondes, l’ancienne roue est conservée. Le choix confirmé est mémorisé par VISE (`garage_id`).
- Le **mode ville** limite la roue à 25 km/h pour la montée en cours. La MR01 reste à 25 dans tous les cas. La Vmax, l’accélération et le freinage changent selon le profil ; les deux derniers sont des réglages de jeu.
- Les commandes de garage ne s’appliquent qu’à l’arrêt, hors visée et recharge. **L1 / LB + droite** reste réservé au taxi. La sélection des armes et le téléphone masquent l’affichage. Si le texte dimensionné n’est pas disponible, le compteur utilise des segments dessinés par le HUD.
- À grande vitesse, la vitesse de rotation diminue, les sondes regardent plus loin et le sol est vérifié sur le trajet. Le mod s’arrête si les données manquent ; il ne supprime pas un piéton ou une voiture pour libérer le passage. Tester en terrain dégagé avant de rouler en circulation. Les sondes ne garantissent pas une collision physique parfaite.

## Départ et reprise

Le garage indique le **0–20 km/h** estimé à pleine puissance sur sol plat. Chaque modèle a son propre départ, sa reprise et sa perte de couple à haute vitesse. Ce sont des réglages du mod, pas des mesures constructeur. Le chronomètre théorique exclut la pose de montée, la latence des sondes et les obstacles. Les plafonds et le freinage ne changent pas.

## D’où viennent les vitesses ?

Sélection de roues de ville, polyvalentes et sportives présentes dans les [guides 2026](https://oneride.eu/guides/electric-unicycle-buyers-guide) et catalogues des fabricants. Ce n’est pas un classement des ventes. Les marques affichées sont fictives : InMotive, NoxFet, KingTone, BeGlide et Leonida. Les liens documentent les modèles réels ayant inspiré chaque plafond. Les performances n’impliquent aucune affiliation.

| Modèle en jeu | km/h | 0–20 estimé | Référence utilisée dans le jeu |
|---|---:|---:|---|
| Leonida MR01 | 25 | 2,23 s | Modèle fictif d’origine, inchangé. |
| [InMotive V8S](https://inmotionworld.com/products/inmotion-v8s) | 35 | 3,28 s | 22 mph annoncés, arrondis à 35 ; certains marchés limitent la roue à 25 par défaut. |
| [InMotive V9](https://eu.inmotionworld.com/fr/blogs/news/inmotion-v9-how-air-suspension-is-changing-the-electric-unicycle-game) | 45 | 2,47 s | 45 km/h annoncés pour la version non bridée. |
| [NoxFet AERO](https://www.nosfet.com/aero) | 55 | 1,84 s | 55 km/h atteints sur circuit fermé avec batterie pleine. Pas les 78 à vide. |
| [KingTone S16 Pro](https://www.kingsong.com/products/kingsong-s16-pro) | 60 | 1,67 s | 60 km/h maximum annoncés ; la S16 standard est une autre variante. |
| [KingTone S22 Pro+](https://www.kingsong.com/pages/s22-pro-spec) | 70 | 1,31 s | 70 km/h annoncés pour la Pro+, pas une mesure de la S22 classique. |
| [InMotive V13](https://inmotionworld.com/blogs/blog/euc-top-speed-freespin-vs-safe-limit) | 90 | 1,41 s | 56 mph en charge, arrondis à 90. Les 140 km/h à vide ne sont pas utilisés. |
| [KingTone F18](https://www.kingsong.com/products/kingsong-f18) | 107 | 1,07 s | Le constructeur indique 67 mph / 107 km/h. La valeur métrique est reprise telle quelle. |
| [BeGlide Falko](https://eucreview.com/articles/begode-falcon-review) | 50 | 2,01 s | Inspiration : Begode Falcon. Maximum distributeur de 31 mph, distinct de la vitesse de croisière. |
| [BeGlide T4X](https://ewheels.com/products/begode-t4-t4-pro-1440-1800wh-battery-2500w-motor) | 58 | 1,56 s | Inspiration : Begode T4. Estimation eWheels en charge (~36 mph), pas les 78 km/h à vide. |
| [BeGlide XR30](https://ewheels.com/products/begode-ex30) | 89 | 1,18 s | Inspiration : Begode EX30. 55 mph annoncés par eWheels, arrondis à 89 km/h. |
| [InMotive P6 piste](https://inmotionworld.com/blogs/blog/inmotion-p6-track-testing-racing-guide) | 108 | 0,93 s | 108 km/h atteints sur circuit à Shenzhen (essai Wrong Way! rapporté par INMOTION), pas les 150 annoncés. Ce plafond correspond à cet essai, pas à un record absolu. |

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
| Roue des armes | Tab ou `*` du pavé | L1 / LB |
| Viser | Clic droit + souris | L2 / LT + stick droit |
| Tirer (maintenir sur une automatique) | Clic gauche | R2 / RT |
| Recharger | R | Cercle / B |

Activer Verr Num pour le pavé. Pour tester le tir continu, prendre par exemple un VF5 ou un Duke 556. Les armes longues gardent la posture à une main de ViceGlide. En cas de problème de posture, maintenir le frein au montage pour choisir la pose 071 de secours.

## Remonter après un arrêt

À l’arrêt, si les pieds se décalent après une pose 079 déjà validée, la roue reste immobile. Pour des pieds encore proches du sol et non inversés, le mod retire l’inclinaison et refait un contrôle après 240 ms, une seule fois par trajet. Il faut deux lectures correctes des pieds et des poignets avant de repartir. Si la pose ne revient pas ou si les pieds sont en l’air, le pilote descend. Appuyer à nouveau sur `5` à l’arrêt pour refaire la vérification 079 : aucun remontage automatique.

Un échec dès la première validation peut toujours déclencher le secours 071. S’il échoue lui aussi sur les appuis au repos, la montée manuelle suivante réessaie 079. Le choix explicite `2` maintenu avant `5` reste disponible. En mouvement, pas de délai supplémentaire en cas de perte d’appuis.

**Essai en jeu :** sur la P6, rouler, freiner à fond, viser et relâcher, puis descendre et remonter deux fois. Vérifier `choix=v3_mr01_rider079` et `079 appuis et poignets confirmes` sur chaque montée, ainsi que l’inclinaison en repartant.

Si un seul poignet remonte brièvement après le retour à l’arrêt alors que les appuis sont encore bons, la roue attend au neutre. Il faut deux lectures valides avant de repartir. Si le geste persiste, la descente de sécurité conserve la pose 079 pour la prochaine tentative. Pas de tolérance supplémentaire en mouvement. Repères : `079 geste au repos` et `079 geste termine`.

## Équilibre du pilote

Le buste suit la prise de vitesse (jusqu’à 13° vers l’avant), puis se redresse à vitesse stabilisée, même si `Z` reste enfoncé. Le freinage commande jusqu’à 11,5° vers l’arrière. En virage, l’inclinaison vers l’intérieur dépend de la vitesse et de la direction, jusqu’à 7,5°. Les mouvements sont amortis. Ce sont les angles demandés au squelette, pas des mesures en jeu.

À l’arrêt, le pilote ouvre légèrement un coude, fléchit l’avant-bras et relâche le poignet. Les deux mains bougent à des rythmes différents. Le geste reste présent à vitesse constante, puis s’efface à l’accélération, au freinage et en virage. Les coudes s’ouvrent en roulant, le bras extérieur compense le virage et les mains avancent au freinage. La visée et le tir reprennent la main sans additionner les deux poses. La couche d’équilibre ne déplace ni le bassin, ni les pieds, ni la roue.

**Essai en jeu :** `5`, attendre l’appui, accélérer (`Z`), maintenir à vitesse stable, enchaîner `Q` puis `D`, freiner (`S`), viser et relâcher. Vérifier de profil, puis de dos. Dans `vise.log`, `equilibre : repere 079 calibre` confirme la mesure des axes, `demande AV/G` permet de comparer la consigne aux épaules. `bras seuls` signale une colonne non calibrée. `retour 079` désactive la couche pour cette montée. Une commande acceptée ne prouve pas l’effet visible.

## Caméra et armes

**Placement.** Hors visée, le coude droit reste fléchi et le poignet se stabilise devant la hanche lorsque le jeu expose l’arme équipée. La main libre continue de bouger. Des sondes supplémentaires empêchent l’arme de masquer un obstacle. En visée, le bras se relève vers l’axe de tir et le poignet compense le changement d’angle. Le repère `ref=canon` utilise deux points de l’arme ; à défaut, le script ne retient un axe local `Y` ou `X` que s’il est déjà proche de la ligne de visée. `ref=inconnu` garde la pose sans déduire une rotation de 90° d’un axe incertain. Vérifier de profil, à l’arrêt, en accélération et après relâchement. Le mod ne déplace pas l’objet arme indépendamment de la main.

**Migration depuis la 0.9.3 : fermer le jeu et déplacer `plugins/mr01-look.asi` hors du dossier du jeu.** Remplacer le script seul ne décharge pas un module déjà chargé. Avec la 0.9.3, DirectInput pouvait prendre les mouvements de la souris à la place du jeu, même après la descente.

- **Caméra** : aucun module souris ni interception des commandes de regard. ViceGlide utilise le pavé, les axes VISE et ceux du jeu. Si ces derniers restent nuls, le script lit les variations de la caméra de jeu seulement quand la vue ViceGlide est active. La souris sur la roue dépend donc des données fournies par le jeu. Le pavé reste indépendant de cette lecture.
- **Visée sans zoom** : en champ libre, le recul de la caméra en visée passe de 2,43 à 3,65 m. Le décalage d’épaule reste actif. La vue rapprochée du pavé `0` s’élargit au moment de viser, puis revient après relâchement. Le champ vertical s’adapte à la hauteur du pilote et au pneu. Un mur ou un obstacle très proche garde la priorité : la caméra ne traverse pas volontairement le décor. Contrôler la ligne `vue … recul=… FOV=…` du journal si le cadrage semble incorrect.
- **Cadrage** : ±45° par rapport à la roue et ±15° par rapport à l’horizon, avec ou sans visée. Le pavé 7/9 et +/− permet aussi de vérifier la rotation si un périphérique ne répond pas. Le téléphone et la sélection d’armes gardent leurs commandes.
- **Arme secondaire** : si la première arme est vide, choisir la seconde avec `Tab` ou `LB`, relâcher le tir, viser puis cliquer ou presser `RT`. Même après une remontée, si le jeu signale encore « pas prête », le mod compare le modèle, l’identifiant d’inventaire et le chargeur de l’arme en main pendant la visée puis au clic. Une arme vide ou non identifiée ne permet pas cette reprise. Aucun échange forcé, aucune munition ajoutée. `reprise : selection` indique une demande ; vérifier ensuite `detente bilan` avec `tir=true` et `baisse=true` dans `vise.log`.
- **Tir maintenu** : viser puis maintenir le tir. Sur les modèles automatiques reconnus, chaque nouvelle demande attend une baisse du chargeur, la fin du tir natif et la cadence de l’arme si elle est disponible. Les armes non reconnues, semi-automatiques et à rafale limitée conservent une demande par pression. Le jeu reste seul responsable des projectiles et des munitions. Le maintien ne relance pas la pose 079.
- **Recharge** : en fin de chargeur, la rafale peut reprendre sur la même arme si les deux commandes sont restées enfoncées et si le remplissage est confirmé. Relâcher, changer d’arme ou ouvrir le téléphone interrompt le maintien. Pas de tir différé après relâchement.
- **Contrôle en jeu** : vérifier la souris à pied, monter avec `5`, regarder dans les deux directions, redescendre et vérifier la souris à pied une seconde fois. Dans `vise.log`, rechercher `ViceGlide: 1.0.1`, `camera mouvement`, `secteur : rendu` et `commande`. Pour les armes, comparer `arme : … mode=auto`, `maintien : demandes=… baisses=…` et les bilans du chargeur. Les tests hors jeu ne confirment ni les entrées physiques ni la cadence réelle.

## Installation

**Windows x64 · GTA VI Story Mode 1.0.2.1 · VISE 1.2.1 with Luau, VFS and BodyProp**

1. Close GTA VI and its runner. Extract the **Full** ZIP to a separate folder, not into the game. Do not use GitHub’s source archives.
2. Double-click `Install.cmd`. Select the GTA VI folder containing `levels.rpf`, then the VISE runner folder containing `vise_core.dll`. Confirm the destination.
3. Wait for **90 files verified**. Start Story Mode, enable Num Lock and press **Numpad 5** to ride. Switch wheels at rest with **Numpad 1 / 3**.

**Français :** ferme le jeu, décompresse le ZIP **Full** à part, lance `Install.cmd`, choisis le dossier du jeu (`levels.rpf`) puis celui du moteur VISE (`vise_core.dll`). Confirme et attends la vérification des 90 fichiers. En mode histoire, active Verr Num et appuie sur **5** au pavé numérique.

No Python installation, Blender or manual compilation. Python 3.13.12 x64 and the MIT-licensed VISE stream-prop tools (0.8.0 and 1.2.0) are included with their licenses. The installer downloads [openRAGE 0.9.0](https://github.com/Two-Play/openRAGE/releases/tag/v0.9.0) from GitHub (~48 MB) and verifies SHA-256. For offline use place its official Windows x64 `openrage.exe` beside `Install.cmd`. Your local game archives must be readable by openRAGE. No game files or VISE runtime are distributed.

The installer builds all twelve models locally. Existing files it replaces are backed up under `ViceGlide-backups` in the runner. A different `am_electronics.ztyp` stops installation; do not delete another mod’s catalogue. Game archives and VISE binaries are never replaced.

### Manual build (developers only)

**Migration vers ViceGlide (0.9.6 à 0.9.11).** Descendre de la roue, puis fermer le jeu pour effectuer la migration manuelle. Les modèles et le catalogue ne changent pas.

1. Sauvegarder l’ancien script et son fichier de préférences hors de `scripts/`. Déplacer `scripts/monoroue.luau` hors du dossier surveillé : les deux scripts ne doivent jamais être chargés ensemble.
2. Si `scripts/.data/monoroue.json` existe, le renommer en `scripts/.data/viceglide.json` **sans écraser un fichier existant**. VISE utilise le nom du script pour retrouver les préférences, dont la dernière roue sélectionnée.
3. Installer `scripts/viceglide_audio/` et `scripts/viceglide.luau` et relancer le jeu. Chercher `ViceGlide: 1.0.1` dans `vise.log`. MR01 reste le nom du premier modèle du garage, pas celui du mod.

**Installation neuve ou mise à niveau du catalogue :**

**Jeu fermé pour les ressources.** Conserver une copie du script et du catalogue précédents hors du jeu. Pour passer de 0.9.5 à 0.9.6, conserver les huit ressources du garage précédent et ajouter les trois nouvelles avec le catalogue étendu : le script seul ne suffit pas. Ne remplacer ni le noyau, ni les plugins, ni les archives du jeu. En cas de migration depuis 0.9.3 retirer la passerelle souris mentionnée plus haut.

**Installation initiale** : jeu fermé, VISE 1.2.1 avec VFS, Luau et `scripts/lib/body_prop.luau` du SDK. Ce dépôt fournit le modèle source et les poses originales ; il ne contient ni le jeu, ni les fichiers donneurs, ni les binaires de VISE.

1. À partir de ta propre installation compatible, préparer `Prop_Am_Camera_Action_01a.#dr` et `am_electronics.#typ` avec OpenRAGE dans un dossier local hors dépôt. Voir `docs/custom-props.md` dans [VISE](https://github.com/letilav0/VISE). Pour **la construction de la MR01 d’origine et des poses seulement**, les outils `scripts/stream-prop` et `scripts/stream-anim` correspondent au tag VISE `v0.8.0`. Le moteur de jeu reste en 1.2.1.
2. À la racine du dépôt, exécuter `python tools/build_prop.py <sources-VISE-0.8.0> <dossier-donneurs> <nouveau-dossier-sortie>`. Le script vérifie les empreintes des entrées, remet les volumes aux dimensions MR01 et valide les deux sorties. Il ne fait aucune installation. Ne pas contourner les contrôles si une empreinte diffère.
3. Pour une installation neuve, réserver `addon/v3_mr01.zdr` et le `am_electronics.ztyp` obtenu à l’étape 2. Depuis une version 0.9.4 ou 0.9.5, garder les modèles déjà en place et utiliser une **copie** du catalogue actif correspondant. Le constructeur refuse toute autre empreinte ; si un autre mod a étendu ce catalogue, ne pas l’écraser.
4. Construire le garage dans un nouveau dossier, avec les sources VISE **1.2.0** cette fois :

   ```sh
   python tools/build_garage.py <sources-VISE-1.2.0> <dossier-donneurs> <copie-am_electronics.ztyp-094-ou-095> model/garage <sortie-garage>
   ```

   Le constructeur contrôle le catalogue initial (296 ou 304 entrées), ses pointeurs et les enregistrements existants. Il génère 11 modèles depuis 0.9.4 ou seulement 3 depuis 0.9.5 ; les deux chemins donnent le même catalogue de 307 entrées. Il vérifie les quatre niveaux de détail des modèles générés. Il n’écrit pas dans le jeu.
5. Sous `mods/stream/addon/`, conserver la MR01 et les deux `.zcd` fournis, puis ajouter les nouveaux `v3_mr_*.zdr` depuis la sortie du garage. Placer le **nouveau** `am_electronics.ztyp` dans `mods/stream/`, puis le seul `scripts/viceglide.luau` dans `scripts/`. Ne pas placer les tests ni une copie de sauvegarde dans ce dossier.
6. Lancer le jeu normalement. Vérifier la bannière `ViceGlide: 1.0.1` dans `vise.log`. Vérifier en priorité `5 → 3 → 8 → 2`, l’alignement des pédales, la lecture du compteur et la mémoire du choix après une descente. En cas de chargement manquant, vérifier le catalogue et les noms des onze modèles ajoutés, pas `vise_core.dll`.

## Développement

- `python test.py <chemin-vers-luau>` : simulations du script avec les natives remplacées par des doublures. Un test de demande ne prouve pas l’effet dans le moteur.
- Dans `arm/`, `python balance.py <chemin-vers-luau>` : applique les rotations du vrai script aux deux segments des bras 079 avec NumPy et SciPy. Vérifie le sens des inclinaisons et les limites des poignets sur 4 320 postures simulées, avec et sans arme.
- `python rider079/verify.py <sources-VISE-0.8.0>` : vérifie les pistes et les binaires des 12 clips. Utiliser NumPy et SciPy 1.14.1. Dans `arm/`, `python arm.py` vérifie les angles et affiche les constantes du bras droit.
- `model/` : OBJ, matériaux et générateur Blender 4.3. N’exécuter `build.py` que dans une instance Blender vierge, dans une copie de travail : il réinitialise la scène et écrit ses exports à côté du script.

- `python model/garage.py <nouveau-dossier> --render` : génère les onze OBJ, MTL et rendus à partir de zéro, dans un environnement isolé avec `bpy==4.3.0`. Sans `--render`, ne produit que les sources 3D.
- `python tools/check_garage.py` : contrôle les références du script, les matériaux, les triangles, les dimensions et les noms du catalogue, sans fichiers de jeu.
- `python tools/test_garage.py <luau> <sources-VISE-1.2.1>/scripts/lib/body_prop.luau` : charge le véritable module BodyProp dont l’empreinte est vérifiée et simule le monde. Inclut une livraison asynchrone dans le mauvais ordre.
- `python tools/road_test.py <luau> --mode mixed --seconds 800` : durée **simulée par roue** sur les douze profils. Modes `mixed`, `keyboard`, `city`, `sonde` et `legacy`, sélection `--first 1 --last 12`, graine `--seed 96`. Les tests ne lancent pas le jeu.

Garder hors Git les donneurs, les fichiers de jeu générés, les journaux, les configurations et les sauvegardes du joueur.

## Gameplay

| [![Falko on the sand](media/gallery-01-falko.jpg)](media/gallery-01-falko.jpg) | [![Coast at 50 km/h](media/gallery-02-coast.jpg)](media/gallery-02-coast.jpg) |
|:---:|:---:|
| [![Gellhorn](media/gallery-03-gellhorn.jpg)](media/gallery-03-gellhorn.jpg) | [![F18 downtown](media/gallery-04-downtown.jpg)](media/gallery-04-downtown.jpg) |

[Lineup 1/3](media/gallery-05-garage.jpg) · [Lineup 2/3](media/gallery-06-garage.jpg) · [Lineup 3/3](media/gallery-07-garage.jpg) · [Controls](media/gallery-08-controls.jpg)

## License

Original code and installer: MIT. Original 3D models, animations and sounds: CC BY-NC-SA 4.0. ViceGlide logo and branding: all rights reserved. Monetized gameplay videos and streams are welcome. Third-party rights remain separate. [Full terms and attribution](https://github.com/v3ry/viceglide/blob/main/LICENSE).

portwatch-verify-qfqzg5b4azvp
