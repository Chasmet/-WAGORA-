# WAGORA — GLB P0
26 décembre 2026. Production locale Blender 4.3.2, import et lecture des clips sous Godot 4.8 stable. Aucun Modéliseur du téléphone utilisé.

| Modèle | Octets | Squelette | Animations | Triangles | SHA-256 |
|---|---:|---:|---:|---:|---|
| Kovi | 5585704 | 24 os | 16 | 119708 | d08499ed4323ffef5b05caa76897175204d8235cb28bc5234c7a5d46cd7ce848 |
| Nim | 2331908 | 12 os | 16 | 47132 | f66dfbbc9755a1246679354979852918374b5df26de0e060edb760bd3e21bc33 |

Kovi (env. 55 cm) : Idle_Breathe, Idle_Look_Around, Walk, Run, Jump, Land, Sit_Wagon, Drive_Wagon, Enter_Wagon, Exit_Wagon, Interact, Roll_Defense, Tool_Strike, Hit_Reaction, Celebrate, Climb_Ladder.

Nim : Idle_Hover, Curious, Fly_Forward, Fly_Fast, Fly_Left, Fly_Right, Fly_Backward, Enter_Wagon, Exit_Wagon, Inspect, Warn, Light_Pulse, Defensive_Attack, Recoil, Rest, Happy.

Le test de recette headless instancie les scènes importées, vérifie un Skeleton3D, un AnimationPlayer, 16 animations par modèle et lit chaque clip à 37% de sa durée, contrôle des poses finies. Il ne valide pas les performances sur un téléphone, ni toutes les poses visuelles, ni l'IA et la physique. Les animations sont originales, esquissées par keyframes sur armature ; intégration dans une AnimationTree, boucles, root motion/placement du wagon, dégâts et effets visuels en code restent à réaliser. Les clips d'entrée/sortie sont des animations libres à synchroniser avec les sockets physiques du futur wagon. Ces modèles sont une interprétation 3D stylisée des concepts, non une reconstruction exacte. Ajouter LOD et adapter les budgets aux mesures Android. Les textures PBR et la lumière de Nim sont incorporées (bloom du moteur à régler).

Source `tools/build_characters.py`, reproductible avec Blender 4.3.2 et NumPy intégré. Exécuter `WAGORA_OUTPUT_DIR=./exports blender -b --python tools/build_characters.py -- Kovi Nim`. Pour la recette, copier les deux GLB dans `qa/glb/` (avec project.godot et test.gd), puis `godot --headless --path qa/glb --editor --import --quit` et `godot --headless --path qa/glb --script res://test.gd`.
