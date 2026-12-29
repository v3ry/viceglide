# MonoRoue Leonida · MR01

Mod solo en Luau pour **VISE 1.2.0** et le mode histoire de GTA VI `1.0.2.1`. La MR01 est un objet piloté par script, pas un véhicule qui remplace un modèle existant. Départ par impulsion, pied gauche sur la pédale, pied droit au sol à l’arrêt. Vitesse limitée à 25 km/h.

<img src="model/MR01.png" width="310" alt="Modèle original de la MR01, rendu Blender" />

*Rendu Blender. Les matériaux changent dans le jeu.*

## Version 0.9.2

- **Caméra** : la souris et le stick droit orientent la vue même sans arme et sans maintenir la visée. Débattement horizontal de 90° (45° de chaque côté du cap de la roue), vertical de 30° (15° au-dessus et en dessous de l’horizon). Relâcher le stick ou la visée conserve l’angle choisi. Le pavé 0 alterne entre cadrage large et proche. La roue des armes et le téléphone gardent leurs commandes.
- **Visée** : la caméra parcourt tout le secteur horizontal, au lieu de s’arrêter avant le viseur. La main et le viseur conservent leur propre course verticale. Le tir et la recharge de la [v0.9.1](https://github.com/v3ry/monoroue-leonida/tree/v0.9.1), confirmés en jeu, sont conservés.
- **Recharge** : en 0.9.0 les chargeurs de 8 et 30 cartouches se remplissaient, mais le jeu signalait toujours que l’arme n’était pas prête. La MR01 ne lance plus de tâche de recharge à pied. Elle laisse le jeu recharger, puis demande si nécessaire une seule recharge par identifiant de l’arme équipée. Si le chargeur se remplit mais reste bloqué, le script demande de reprendre cette même arme en main et peut transmettre une nouvelle pression après vérification du chargeur. Aucune écriture de munitions, aucun projectile ajouté, aucun tir différé à la fin de la recharge. En cas de manque de réserve, utiliser R ou Cercle / B après réapprovisionnement.
- **Contrôle en jeu** : sans viser, regarder à gauche, à droite, en haut et en bas. Refaire en visée puis la relâcher. Dans `vise.log`, `secteur : rendu` et `vertical` indiquent les angles mesurés en degrés ; `commande` donne les angles envoyés. Comparer les modes `libre` et `visee`. Après une recharge, vérifier `recharge confirmee : 0=>N` puis `detente bilan : tir=true` avec `baisse=true` sur la même arme.

La référence [v0.8.9](https://github.com/v3ry/monoroue-leonida/tree/v0.8.9) garde le tir au pistolet validé en jeu, la posture 079 et le bras droit. Ces versions utilisent les mêmes ressources. Pour revenir à cette version, seul le script change.

## Commandes

| Action | Clavier et souris | DualSense / Xbox |
|---|---|---|
| Monter ou descendre | 5 du pavé numérique | L3 / LS + croix directionnelle gauche |
| Avancer, freiner, tourner | ZQSD ou WASD, ou pavé 8 / 2 / 4 / 6 | Stick gauche |
| Orienter la caméra | Souris | Stick droit |
| Vue large / proche | 0 du pavé numérique | — |
| Roue des armes | Tab | L1 / LB |
| Viser | Clic droit + souris | L2 / LT + stick droit |
| Tirer | Clic gauche | R2 / RT |
| Recharger | R | Cercle / B |

Activer Verr Num pour le pavé. La visée MR01 est prévue pour le pistolet. Utiliser une nouvelle pression pour chaque tir. En cas de problème de posture, maintenir le frein au montage pour choisir la pose 071 de secours.

## Installation

**Sur une MR01 déjà équipée du modèle et des deux poses**, sauvegarder l’ancien script hors de `scripts/`, puis copier `scripts/monoroue.luau` dans le dossier du même nom, à pied ou jeu fermé. Ne pas remplacer le noyau VISE, les autres scripts ou les sauvegardes. Vérifier la version `MR01:` dans `vise.log`.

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