# Catalogue GLB prévisionnel — WAGORA
Tous les assets restent à créer. Chaque modèle est original ; les chiffres sont des objectifs de production, non des fichiers existants. Un lot peut contenir des variantes partageant matériaux/squelette. Modèles par priorité : P0 jouabilité verticale, P1 campagne, P2 variations et enrichissement.

| Catégorie | Quantité cible | Exemples |
|---|---:|---|
| Personnages | 12 | Tavi, Mara, Maïa, Soran, Luma, Iven, Ravel, 5 archétypes PNJ |
| Wagon et systèmes | 18 | Sillage de base, modules fret/amphibie, bogies, roues, ressorts, attelage, frein, lampes, résonance, blindage, accessoires et variantes |
| Rails et structures | 24 | 4 droits, 4 courbes, 2 pentes, 3 aiguillages, rampes, voie brisée, rails suspendus, ponts droit/courbe, traverses, barrières, butoir, ascenseur, station et pont tournant |
| Créatures et automates | 20 | Nim, Cerf de Brume, poissons/raie, bouquetin, insectes, oiseaux, Veilleurs, Broyeur d'Écho, Four ambulant, Aiguilleur, Régulateur, Sentinelle, Orchestrateur et variantes |
| Environnement végétal | 20 | arbres, racines, herbes, buissons, lianes, fleurs, racines géantes, algues |
| Environnement minéral | 18 | rochers, cristaux, falaises modulaires, blocs neige, cendre, stalagmites, récifs |
| Bâtiments et décors | 24 | atelier, habitations, abri, mines, quais, serres, centrale, archives, tours, balises et mobilier |
| Accessoires interactifs | 16 | leviers, commandes, caisses, bornes, treuil, citernes, panneaux, outils, colis, portes |
| **Total cible** | **152** | estimatif, à ajuster aux tests de production |

## Structure et règles
assets/glb/characters, wagons, rails, creatures, vegetation, environment, buildings, props ; originaux de production et ressources optimisées séparés. ID stable `WGR_<catégorie>_<nom>_v001.glb`, échelle 1 unité = 1 mètre, orientation et pivots documentés, textures et droits identifiés. Rails : pivots et jonctions normalisés, extrémités compatibles, marquer sens de connexion, courbure et pente. Wagon : pivot châssis, essieux/roues séparés, socket d'attelage et d'assise, modules interchangeables ; ne pas fusionner toutes les pièces mobiles. Personnages : squelette retargetable, meshes propres, compression testée avec Godot et Android ; animations glTF validées après import.
Collisions simplifiées séparées (pas de collision triangulaire complexe partout), volumes rigides solides ; surface de patte/pied définie. Animations Tavi : respiration, gestes idle variés, marche, course, saut, atterrissage, montée/descente du wagon, outil, interaction, échelle, assise et réactions. Nim : veille, marche, course, inspecter, lanterne, attache au wagon. Personnages et créatures ont des clips adaptés, sans duplication mécanique uniforme.
Métadonnées à renseigner : ID, nom, chapitre, statut (prévu/maquette/validé/intégré), auteur/provenance, licence, taille, nombre triangles, matériaux, animations, LOD, collision, chemin, compatibilité Android, date test. Ne pas marquer validé sans ouvrir le fichier et tester dans Godot. Ne pas utiliser d'assets ou de niveaux d'un jeu existant.
P0 : Tavi, Nim, Sillage, rails droits/courbes/pentes/jonctions, gare, pièces de pont et végétation de vallée, outils, 2 PNJ, module de frein. Livrer d'abord un trajet pilote de 8–12 min avant de multiplier les chapitres.
