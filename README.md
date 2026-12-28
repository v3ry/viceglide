# MonoRoue Leonida · MR01

Mod solo en Luau pour **VISE 1.2.0** et le mode histoire de GTA VI `1.0.2.1`. La MR01 est un objet piloté par script, pas un véhicule qui remplace un modèle existant. Départ par impulsion, pied gauche sur la pédale, pied droit au sol à l’arrêt. Vitesse limitée à 25 km/h.

<img src="model/MR01.png" width="310" alt="Modèle original de la MR01, rendu Blender" />

*Rendu Blender. Les matériaux changent dans le jeu.*

## Version 0.9.0

- **Recharge** : à zéro, la MR01 demande au jeu de recharger l’arme équipée, même après avoir relâché la visée. Si le jeu n’engage pas la recharge, une seule relance cible le même identifiant d’arme. Pas d’écriture de munitions. En l’absence de réserve, pas de requêtes en boucle. Utiliser R ou Cercle / B pour réessayer après réapprovisionnement.
- **Visée** : le point suit la souris ou le stick droit dans un secteur de ±45°. La caméra suit avec une amplitude réduite et un mouvement amorti, sans se recaler sur les secousses de l’image précédente. La vue arrière temporise le retour à distance normale aux angles des murs.
- **Contrôle en jeu** : sur la roue, avec des balles en réserve, vider le chargeur puis relâcher la détente. Chercher `recharge confirmee` avec un compte passé de 0 à une valeur positive. Reprendre le tir d’un nouveau clic, maintenir la visée en butée à gauche et à droite puis inverser. Une requête acceptée ou un test simulé n’est pas une preuve de recharge réelle.

La référence [v0.8.9](https://github.com/v3ry/monoroue-leonida/tree/v0.8.9) garde le tir au pistolet validé en jeu, la posture 079 et le bras droit. Les deux versions utilisent les mêmes ressources. Pour revenir à cette version, seul le script change.

## Commandes

| Action | Clavier et souris | DualSense / Xbox |
|---|---|---|
| Monter ou descendre | 5 du pavé numérique | L3 / LS + croix directionnelle gauche |
| Avancer, freiner, tourner | ZQSD ou WASD, ou pavé 8 / 2 / 4 / 6 | Stick gauche |
| Changer de caméra | 0 du pavé numérique | — |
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
