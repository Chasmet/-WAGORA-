# WAGORA — Au-delà de l'horizon

Jeu d’aventure 3D original de Sync 30 Numérique pour Android (portrait 9:16). Le wagon explorable et personnalisable est le cœur du jeu. L’écran de jeu est séparé du panneau des commandes, selon le principe validé pour VELUMI.

## État
Préproduction narrative et technique — 29 décembre 2026. 90 GLB actifs originaux (424 clips), 5 anciennes versions V1 et 2 variantes commandants. Le kit de dix mondes est importé et testé en recette isolée. Aucun jeu complet jouable, APK ou AAB n’est encore produit. La clé de signature dédiée existe dans le stockage privé CHK ; aucun secret dans GitHub. Canal de mise à jour inactif.

## Navigation
- `docs/BIBLE_NARRATIVE.md` : univers, personnages, campagne et fins (spoilers).
- `docs/CINEMATIQUES.md` : 22 scènes 3D natives, dialogues et finale orbitale (spoilers).
- `docs/CHAPITRES.md` : déroulé détaillé et objectifs de chaque chapitre.
- `docs/GAME_DESIGN.md` : gameplay, commandes, progression et performances Android.
- `docs/REGISTRE_GLB.md` : catalogue des besoins 3D et conventions.
- `docs/SUIVI.md` : état et prochaines étapes.
- `docs/GLB_P0.md` : rapport des premiers GLB animés.
- `docs/BOSS_GLB.md` : catalogue et recette des dix boss animés.
- `docs/CONSEIL_GLB.md` : modèles et animations des cinq dirigeants orbitaux.
- `docs/COMPAGNON_FAUNE.md` : comportement autonome de Nim et faune.
- `assets/effects/nim/` : aura lumineuse animée, scène Nim et shaders ; `qa/nim_aura/` : démonstration et recette.
- `assets/glb/` : modèles originaux (Kovi, Nim, Sillage, dix boss et cinq dirigeants + futurs assets) ; `assets/audio/`, `assets/textures/`, `assets/ui/`.
- `game/` : futur projet Godot ; `qa/` : tests et critères de recette.
- `release/signature/` : documentation publique de signature uniquement. Jamais de clés ou mots de passe dans le dépôt.

Licence des contenus et modèle économique à définir par le propriétaire. Les documents de conception ne constituent pas une promesse de fonctionnalités livrées.

## Élytron — préproduction du 28 décembre 2026
Les cinq doyens V2 et les deux GLB de l'Élytron sont dans assets/glb/council/ et assets/glb/orbital/. Consulter [la fiche technique](docs/ELYTRON_GLB.md) et [l'aperçu Godot](qa/glb_elytron/README.md). Le conseil final est préparé sous forme d'assets et d'une scène de recette ; le jeu jouable reste à construire.

## Lot 01 — 29 décembre 2026
10 objets récupérables (31 clips) et 10 ennemis ordinaires (80 clips), soit 20 nouveaux GLB et 111 clips. 61 100 triangles, 146 os et 4 658 324 octets au total. Recette d'import et de lecture des clips Godot réussie. Les collisions, récompenses, IA et intégration dans le jeu restent à réaliser. Voir `assets/glb/collectibles/manifest.json`, `assets/glb/enemies/manifest.json` et `qa/lot01/`.

- `release/` : certificat public, procédure et canal de mise à jour inactif.
- `tools/prepare_update_manifest.py` : validation du futur APK signé et génération de son manifeste.

## Synchronisation exhaustive CHK — 29 décembre 2026
47 fichiers GLB distincts vérifiés par empreinte Git : 40 actifs (404 clips), 5 anciennes versions V1 et 2 variantes de commandants non validées. 146 736 484 octets au total. Le fichier du Sillage présent deux fois dans CHK n'a qu'une entrée dans Git. Les deux variantes sont importées directement de CHK dans `assets/glb/council/alternatives/`, avec les noms d'origine et tailles contrôlées ; aucun test Godot de ces deux variantes ni remplacement des V2. Ne pas les inclure dans les modèles actifs avant validation.


## Lot 02 — 29 décembre 2026
50 GLB supplémentaires : 30 rails (10 × droit, courbe, rampe), dix gares et dix panoramas animés. 20 animations, 332 084 triangles et 29 071 176 octets. Total : 90 ressources actives, 424 clips actifs ; 97 GLB distincts avec cinq V1 et deux variantes commandants. Les rails ont un écartement proposé de 1,10 m et des jonctions documentées. Recette Godot 4.8 : 50/50 imports, 20/20 clips, 10 démonstrations et déclenchements d'effets sans erreur. Les décors sont des bases stylisées ; textures, collisions des courbes/rampes, destruction persistante, IA, audio, LOD et rendu Android final restent à réaliser. Voir `docs/WORLDS_LOT02.md`, `assets/glb/worlds/`, `qa/worlds/`.
