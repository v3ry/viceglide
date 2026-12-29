# MonoRoue Leonida · MR01

Mod solo en Luau pour **VISE 1.2.0** et le mode histoire de GTA VI `1.0.2.1`. La MR01 est un objet piloté par script, pas un véhicule qui remplace un modèle existant. Départ par impulsion, pied gauche sur la pédale, pied droit au sol à l’arrêt. Vitesse limitée à 25 km/h.

<img src="model/MR01.png" width="310" alt="Modèle original de la MR01, rendu Blender" />

*Rendu Blender. Les matériaux changent dans le jeu.*

## Version 0.9.3

- **Caméra** : sur la 0.9.2, les angles commandés et affichés coïncidaient, mais aucun mouvement ne remontait pendant l’essai. Le module indépendant `mr01-look.asi` lit les déplacements relatifs DirectInput de la souris en mode non exclusif et le stick droit XInput quand la MR01 lui demande des axes et que le jeu est au premier plan. Pas de modification du noyau, de déplacement du curseur ou d’enregistrement des clics. Les entrées VISE et les axes du jeu restent disponibles en secours.
- **Cadrage** : ±45° par rapport à la roue et ±15° par rapport à l’horizon, avec ou sans visée. Le pavé 7/9 et +/− permet aussi de vérifier la rotation si un périphérique ne répond pas. Le téléphone et la sélection d’armes gardent leurs commandes.
- **Tir maintenu** : viser puis maintenir le tir. Sur les modèles automatiques reconnus, chaque nouvelle demande attend une baisse du chargeur, la fin du tir natif et la cadence de l’arme si elle est disponible. Les armes non reconnues, semi-automatiques et à rafale limitée conservent une demande par pression. Le jeu reste seul responsable des projectiles et des munitions. La pose 079 et le bras droit ne changent pas.
- **Recharge** : en fin de chargeur, la rafale peut reprendre sur la même arme si les deux commandes sont restées enfoncées et si le remplissage est confirmé. Relâcher, changer d’arme ou ouvrir le téléphone interrompt le maintien. Pas de tir différé après relâchement.
- **Contrôle en jeu** : rechercher `MR01 look 0.9.3`, `camera mouvement`, `secteur : rendu` et `commande` dans `vise.log`. Comparer `arme : … mode=auto`, `maintien : demandes=… baisses=…` et les bilans du chargeur. Les tests hors jeu ne confirment ni les entrées physiques en jeu ni la cadence réelle.

La référence [v0.8.9](https://github.com/v3ry/monoroue-leonida/tree/v0.8.9) garde le tir au pistolet validé en jeu, la posture 079 et le bras droit. Ces versions utilisent les mêmes ressources. Pour revenir à cette version, seul le script change.

## Commandes

| Action | Clavier et souris | DualSense / Xbox |
|---|---|---|
| Monter ou descendre | 5 du pavé numérique | L3 / LS + croix directionnelle gauche |
| Avancer, freiner, tourner | ZQSD ou WASD, ou pavé 8 / 2 / 4 / 6 | Stick gauche |
| Orienter la caméra | Souris ou pavé 7/9 (gauche/droite) et +/− (haut/bas) | Stick droit |
| Vue large / proche | 0 du pavé numérique | — |
| Roue des armes | Tab | L1 / LB |
| Viser | Clic droit + souris | L2 / LT + stick droit |
| Tirer (maintenir sur une automatique) | Clic gauche | R2 / RT |
| Recharger | R | Cercle / B |

Activer Verr Num pour le pavé. Pour tester le tir continu, prendre par exemple un VF5 ou un Duke 556. Les armes longues gardent la posture à une main de la MR01. En cas de problème de posture, maintenir le frein au montage pour choisir la pose 071 de secours.

## Installation

**Mise à jour et module caméra** : fermer le jeu. Sauvegarder l’ancien script hors de `scripts/`, puis y copier `scripts/monoroue.luau`. Pour utiliser le module, depuis une invite de développement MSVC x64 (Windows SDK installé), exécuter dans `input/` :

```bat
build.cmd "C:\chemin\vers\VISE-1.2.0\sdk\include"
```

La compilation lance un test isolé de chargement, de l’API VISE et du périphérique DirectInput. Copier uniquement `mr01-look.asi` dans `plugins/`, puis lancer le jeu. Le pavé et les axes de secours restent utilisables sans le module. Pour le retirer, supprimer uniquement `plugins/mr01-look.asi` jeu fermé. Ne pas remplacer `vise_core.dll`, les autres plugins, les scripts voisins ou les sauvegardes. Vérifier la version `MR01:` dans `vise.log`.

**Installation initiale** : jeu fermé, VISE 1.2.0 avec VFS, Luau et `scripts/lib/body_prop.luau` du SDK. Ce dépôt fournit le modèle source et les poses originales ; il ne contient ni le jeu, ni les fichiers donneurs, ni les binaires de VISE.

1. À partir de ta propre installation compatible, préparer `Prop_Am_Camera_Action_01a.#dr` et `am_electronics.#typ` avec OpenRAGE dans un dossier local hors dépôt. Voir `docs/custom-props.md` dans [VISE](https://github.com/letilav0/VISE). Pour **la génération hors ligne seulement**, les outils `scripts/stream-prop` et `scripts/stream-anim` correspondent au tag VISE `v0.8.0`. Le moteur de jeu reste en 1.2.0.
2. À la racine du dépôt, exécuter `python tools/build_prop.py <sources-VISE-0.8.0> <dossier-donneurs> <nouveau-dossier-sortie>`. Le script vérifie les empreintes des entrées, remet les volumes aux dimensions MR01 et valide les deux sorties. Il ne fait aucune installation. Ne pas contourner les contrôles si une empreinte diffère.
3. Copier les sorties `addon/v3_mr01.zdr` et `am_electronics.ztyp` sous `mods/stream/`, en gardant les sous-dossiers. **Si un autre mod utilise déjà ce catalogue, ne pas l’écraser.** Ne pas ajouter un second `v3_mr01.ztyp` et ne pas modifier les archives du jeu.
4. Copier les deux `.zcd` fournis dans `mods/stream/addon/` puis `scripts/monoroue.luau` dans `scripts/`. Conserver les noms. Ne jamais placer de double du script dans un répertoire surveillé.
5. Pour désinstaller, fermer le jeu, retirer uniquement les fichiers ajoutés par MR01 et restaurer le catalogue précédent s’il avait été sauvegardé.

## Développement

- `python test.py <chemin-vers-luau>` : simulations du script avec les natives remplacées par des doublures. Un test de demande ne prouve pas l’effet dans le moteur.
- `python rider079/verify.py <sources-VISE-0.8.0>` : vérifie les pistes et les binaires des 12 clips. Utiliser NumPy et SciPy 1.14.1. Dans `arm/`, `python arm.py` vérifie les angles et affiche les constantes du bras droit.
- `model/` : OBJ, matériaux et générateur Blender 4.3. N’exécuter `build.py` que dans une instance Blender vierge, dans une copie de travail : il réinitialise la scène et écrit ses exports à côté du script.

Garder hors Git les donneurs, les fichiers de jeu générés, les journaux, les configurations et les sauvegardes du joueur.