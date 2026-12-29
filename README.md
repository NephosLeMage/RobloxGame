# RobloxGame : Créatures & Coffres

Un simulateur : explore de grands mondes colorés, ouvre des œufs, trouve des coffres, ramène-les à ta base pour craquer
leur code, gagne des pièces ou des pets rares, et améliore-toi.

Le code du jeu est écrit dans des fichiers (dossier `src/`),
et l'outil **Rojo** les envoie en direct dans **Roblox Studio**. Claude écrit le code sur GitHub,
tu récupères les changements, et tu testes dans Studio.

---

## 1. Installation (à faire une seule fois)

### a) Roblox Studio

Télécharge et installe Roblox Studio depuis [create.roblox.com](https://create.roblox.com/),
puis connecte-toi avec ton compte Roblox.

### b) Git (pour récupérer le code)

- **Windows** : installe [Git for Windows](https://git-scm.com/download/win) (options par défaut).
- **Mac** : ouvre le Terminal et tape `git --version`. Si Git n'est pas installé, le Mac propose de l'installer.

Si tu préfères éviter la ligne de commande pour Git, [GitHub Desktop](https://desktop.github.com/)
fait la même chose avec des boutons.

### c) Récupérer le projet sur ton ordinateur

Dans un terminal (PowerShell sur Windows, Terminal sur Mac) :

```sh
git clone https://github.com/NephosLeMage/RobloxGame.git
cd RobloxGame
```

(Avec GitHub Desktop : *File > Clone repository* puis choisis `RobloxGame`.)

### d) Rokit, l'installateur des outils

Rokit installe automatiquement les bons outils (Rojo, etc.) dans les bonnes versions.

- **Windows** (dans PowerShell) :
  ```powershell
  Invoke-RestMethod https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.ps1 | Invoke-Expression
  ```
- **Mac** (dans le Terminal) :
  ```sh
  curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash
  ```

**Ferme puis rouvre ton terminal**, retourne dans le dossier `RobloxGame`, puis lance :

```sh
rokit install
```

Cette commande lit le fichier `rokit.toml` et installe Rojo, Selene et StyLua.
Si Rokit demande une confirmation pour faire confiance aux outils, réponds oui.

### e) Le plugin Rojo dans Roblox Studio

Toujours dans le dossier `RobloxGame` :

```sh
rojo plugin install
```

Redémarre Roblox Studio. Un onglet ou bouton **Rojo** apparaît dans la barre **Plugins**.

---

## 2. Travailler au quotidien

1. **Récupérer les derniers changements** (après avoir validé une proposition de Claude) :
   ```sh
   git pull
   ```
2. **Lancer la synchronisation** :
   ```sh
   rojo serve
   ```
   Laisse cette fenêtre ouverte tant que tu travailles.
3. **Dans Roblox Studio** : ouvre une place (par exemple *Baseplate*), clique sur **Rojo** dans
   l'onglet Plugins, puis sur **Connect**. Le code apparaît dans l'Explorer.
4. **Tester** : clique sur **Play**. Dans la fenêtre **Output** (menu *View > Output*), tu dois voir
   `[WorldSystem] 22 mondes construits`, `[Serveur] démarré` puis `[Client] démarré`.
   Le premier lancement peut prendre quelques secondes (le monde est construit par le code).

> **Important** : les scripts sous `ServerScriptService/Server`, `StarterPlayerScripts/Client` et
> `ReplicatedStorage/Shared` sont gérés par Rojo. Ne les modifie pas directement dans Studio, tes
> changements seraient écrasés. Tout le reste (décor, terrain, pièces 3D) se construit
> normalement dans Studio. Pense à sauvegarder ta place (*File > Save to Roblox*).

---

## 3. Organisation du code

| Dossier dans `src/` | Où il arrive dans Studio | À quoi il sert |
| --- | --- | --- |
| `shared/` | `ReplicatedStorage > Shared` | Réglages et types partagés (visibles par les joueurs) |
| `server/` | `ServerScriptService > Server` | Logique du jeu côté serveur (fait autorité : argent, dégâts, sauvegardes) |
| `client/` | `StarterPlayer > StarterPlayerScripts > Client` | Ce que voit et fait le joueur : interface, touches, effets |

- Chaque **système serveur** est un fichier dans `src/server/Systems/`.
- Chaque **contrôleur client** est un fichier dans `src/client/Controllers/`.
- Ils sont chargés automatiquement au démarrage : on appelle d'abord `init()` sur tous, puis `start()`.
- Tous les chiffres du jeu (mondes, prix, revenus, chances, temps de craquage) sont dans
  `src/shared/GameData.luau`. Les achats Robux sont dans `src/shared/Monetization.luau`. C'est le fichier à modifier pour équilibrer le jeu.

| Fichier | Rôle |
| --- | --- |
| `server/Systems/WorldSystem` | Construit la ville, les 20 mondes de la route et la zone VIP en blocs : sol, route, décors, falaises |
| `server/Systems/GateSystem` | Les barrières entre les mondes, le déblocage et le pass VIP |
| `server/Systems/EggSystem` | Les œufs sur les places et le tirage des pets |
| `server/Systems/BaseSystem` | Les 10 bases au milieu de la ville, l'établi qui craque le code des coffres, les skins, les récompenses |
| `server/Systems/ChestSystem` | Les coffres dans le monde : apparition, ramassage, transport sur la tête |
| `server/Systems/DataSystem` | Chargement et sauvegarde des joueurs (DataStore) |
| `server/Systems/EconomySystem` | Les pièces par seconde des coffres qui craquent sur les établis |
| `server/Systems/PetSystem` | Équiper, retirer, vendre des pets |
| `server/Systems/RebirthSystem`, `shared/Rebirths` | Le Rebirth : ce qu'il demande, ce qu'il donne, ce qu'il remet à zéro |
| `server/Systems/MimicSystem`, `shared/Mimic`, `shared/MimicModel` | Le Giant Mimic : horaires, sauts, coups, récompenses, et son dessin |
| `server/Systems/SoundSystem`, `shared/Sounds` | La liste de tous les sons et musiques |
| `server/Systems/UpgradeSystem` | Les améliorations |
| `server/Systems/PassSystem` | Qui possède quel Game Pass |
| `server/Systems/ShopSystem` | Achats Robux, starter pack, gains hors ligne |
| `server/Systems/SpinSystem` | La roue Robux (Lucky Wheel) et la grande roue de la ville |
| `server/Systems/LeaderboardSystem` | Les classements des donateurs et du temps de jeu (2 grands panneaux) |
| `server/Systems/PassPadSystem` | L'allée des Game Pass : une plaque par pass sur la route du Jardin VIP |
| `server/Systems/DecoSystem` | Poser et retirer les décorations de sa base |
| `server/Systems/RewardSystem` | Cadeau quotidien (Daily), cadeaux de temps de jeu (Rewards), codes et réglages |
| `server/Systems/TempleSystem` | Temple de Midas (dans la falaise du Red Canyon, monde 5) : autel des coffres, porte, sacrifice de pets Soulbound |
| `server/Systems/EnemySystem` | L'ennemi de chaque joueur dans les mondes : il le poursuit et lui fait tomber son coffre (dessins dans `server/Modules/EnemyModels`) |
| `server/Systems/FreeChestSystem` | Coffres gratuits toutes les 12 h (Group Chest, VIP Chest) et bonus de pièces du Jardin VIP |
| `server/Systems/QuestSystem` | Les quêtes (3 à la fois, une nouvelle après chaque récompense) |
| `server/Systems/LevelSystem` | Le niveau du joueur, l'XP et le battle pass |
| `server/Systems/IndexSystem` | L'Index : les pets déjà trouvés et ses récompenses |
| `server/Systems/TitleSystem` | Les titres au-dessus de la tête |
| `server/Systems/TrailSystem` | Les traînées (stand TRAILS) |
| `server/Systems/TextureSystem` | Met les textures du « Stud pack » partout (réglages dans `shared/TexturePack`) |
| `server/Systems/AdminSystem` | Les commandes admin (chat et fenêtre Admin) |
| `shared/Sculpt` | Les pièces pour dessiner tout le jeu sauf les pets : boules, cristaux, étoiles, flammes, yeux, rayures... |
| `server/Modules/Landmarks` | Où sont posés les monuments des mondes et les bâtiments de la ville |
| `server/Modules/Monuments` | Le dessin des monuments : moulin, pyramide du désert, château de glace, volcan, maison en bonbons, arc-en-ciel... |
| `server/Modules/Wonders`, `server/Modules/Temples` | La grande construction de chaque monde : ferme, cabane, phare, chalet, fusée, temples... (la pyramide est seulement dans le désert) |
| `server/Modules/Curios` | Une petite curiosité par monde au bord de la route, et les jouets géants autour de la ville |
| `server/Modules/Shade` | Éteint les ombres qui ne changent rien à l'image, pour alléger le jeu |
| `server/Modules/Cliffs` | Les falaises du bord des mondes, une forme par monde (gâteau, immeubles, orgues de basalte...) |
| `server/Modules/Roads`, `server/Modules/Lamps` | La route et les lampadaires, un dessin par monde |
| `server/Modules/ArchModels`, `server/Modules/GateModels` | L'arche d'entrée de chaque monde, et le cadenas endormi des mondes fermés |
| `server/Modules/GroundDetails` | Les petits objets posés au sol (coquillages, feuilles, traces dans la neige...) |
| `server/Modules/Nature` | Le dessin des arbres, rochers, fleurs, cristaux, nuages et autres petits décors des mondes |
| `server/Modules/TownModels` | Le dessin de la ville : fontaine, place, boutiques, machine de fusion, stand TRAILS, porte des mondes |
| `server/Modules/ChestModels` | Le dessin de chaque coffre |
| `server/Modules/BaseModels` | Le terrain des bases : jardin, établis, kiosques, socles |
| `shared/HouseModels`, `shared/DevilCasino` | La maison de chaque skin, et le bâtiment de Devil Jackpot (le seul skin casino) |
| `server/Modules/DecoModels` | Les 22 décorations en blocs (sapin, caisses, cactus, planète...), aussi copiées dans la fenêtre Base |
| `server/Modules/ToolModels` | Le marteau du joueur |
| `server/Modules/ClockTower`, `server/Modules/CasinoTower` | La tour derrière la base (Base Upgrade) : une tour de l'horloge, ou l'hôtel pour Devil Jackpot |
| `server/Modules/Codes` | La liste des codes (côté serveur : les joueurs ne peuvent pas la lire) |
| `server/Modules/Build` | Outils pour construire en Parts et ajouter des particules |
| `client/Controllers/HudController` | Le HUD : tout ce qui reste affiché (pièces, boutons, barre des mondes, objectif, niveau) |
| `client/Controllers/UIController` | Les fenêtres (Pets, Shop, Quests, More...) et les gains au milieu de l'écran |
| `client/Controllers/InventoryController` | La barre d'objets en bas (touches 1 à 9) |
| `client/Modules/HudKit` | Le style du HUD : couleurs, tailles, boutons. C'est ici qu'on change son apparence |
| `client/Modules/MenuKit` | Le style des fenêtres (Shop, Pets, Quests...) : cadre, cartes, boutons, une couleur par menu |
| `client/Modules/IconModels`, `client/Modules/IconFlat` | Les icônes de l'interface : en 3D, et à plat pour les petites tailles |
| `client/Modules/Toast` | Les petits messages (« You need 5K more coins ») |
| `client/Modules/SkinPreview` | La base en petit et en 3D dans la fenêtre Skins |
| `client/Controllers/HatchController` | L'animation d'un œuf qui s'ouvre : fissures, coquille, rayons, nom et rareté |
| `client/Controllers/EggBoardController` | Le panneau des chances, qui se place à côté de l'œuf quand on s'en approche |
| `client/Controllers/AnimationController` | L'animation de course « Best Run » |
| `client/Controllers/AmbientController` | Effets : décors animés, météo (neige, braises, spores), confettis |
| `client/Controllers/PetFollowController` | Les pets qui suivent les joueurs |
| `client/Modules/PetsWorlds1To7`, `PetsWorlds8To14`, `PetsWorlds15To20` | Le dessin de chaque pet des 20 mondes (une petite fonction par pet) |
| `client/Modules/PetsSpecial` | Le dessin des pets du VIP, de la roue, des pass, des Celestial, des Dominus et de Levy |
| `client/Modules/PetModels` | Construit un pet : son dessin, sa couleur de fusion (Golden, Shiny...) et ses effets de rareté |
| `client/Modules/PetKit`, `client/Modules/PetSpecies` | Les pièces pour dessiner un pet : yeux, oreilles, ailes, queues, et les familles (chien, chat, dragon...) |
| `client/Controllers/BaseMarkerController` | Le marqueur « TA BASE » visible de loin |
| `client/Controllers/GuideController` | La flèche au sol des nouveaux joueurs |
| `client/Controllers/SoundController`, `client/Modules/Sfx` | Joue les musiques et les bruits |
| `client/Controllers/PartyController`, `client/Modules/Fireworks` | Les feux d'artifice (Rebirth, Nouvel An) |
| `client/Controllers/MimicController` | Dessine et anime le Giant Mimic chez chaque joueur, avec sa barre de vie |
| `client/Modules/RebirthWindow` | La fenêtre Rebirth |
| `client/Controllers/TownController` | « OWNED » sur les plaques des pass qu'on a déjà, rond de la roue éteint là où c'est interdit |

Règle d'or : **le serveur ne fait jamais confiance au client**. Tout ce qui compte (pièces,
points de vie, objets achetés) est décidé et vérifié par le serveur.

---

## 4. Comment jouer

Le jeu est en **anglais** (menus, panneaux, noms). Le code et ce README restent en français.

1. Tu apparais sur **ta base**, dans la **Ville des bases** (Base Town) au milieu de la carte. Toutes les bases des joueurs sont là.
   Un marqueur vert « TA BASE » la montre de loin.
2. Une grande **route** part de la ville et traverse **20 mondes** à la suite. Chaque monde a son œuf,
   posé à son entrée. Avec tes 150 pièces de départ, ouvre l'œuf du premier monde (touche **E**) : un pet sort au hasard
   (les chances sont écrites au-dessus de l'œuf). Les pets équipés ne rapportent pas de pièces : ils donnent de la
   **chance** (luck). Plus tu as de chance, plus les coffres te donnent des **pets exclusifs**.
3. Entre deux mondes, il y a une **barrière**. Elle se débloque une fois pour toutes avec des pièces (touche **E** devant).
   Une fois ouverte, tu passes à travers.
4. Approche-toi d'un coffre et maintiens **E** pour le ramasser. Il se met sur ta tête.
   **Pas de téléportation : il faut le ramener à pied !** Plus le monde est loin, meilleur est le coffre,
   mais plus le retour est long. Achète les **Bottes de course** (Améliorations) pour courir plus vite.
   Un **ennemi** te poursuit pendant que tu portes un coffre : s'il t'attrape, il te le prend.
5. Ramène-le sur l'**établi** de ta base et appuie sur **E** : le code se craque. Ça prend 3 minutes au monde 1,
   et de plus en plus quand tu avances : plus de 7 heures au monde 20. **Pendant tout ce temps, le coffre te
   rapporte des pièces chaque seconde**, même quand tu es déconnecté. Hors ligne, il rapporte pendant 6 h au plus,
   24 h avec le pass Offline Earnings, ou 72 h avec le pass Super Offline.
6. Quand c'est prêt, appuie encore sur **E** : tu gagnes un **bonus de pièces**. Avec un peu de chance, tu gagnes
   aussi un **pet exclusif**, qu'on ne trouve dans aucun œuf.
7. **La ville est une zone sûre** : personne ne peut voler les coffres posés sur ton établi. Un coffre craqué
   que tu n'ouvres pas tout de suite rapporte 2 fois son revenu de base.
8. Dépense tes pièces en œufs et en **améliorations** (Upgrades : vitesse, craquage plus rapide, places de pets, plus de pièces).
9. **Fusion** : va à la **machine de fusion** (Fusion Machine) sur la place de la ville et appuie sur **E** sur le rond rose.
   10 pets identiques donnent 1 pet qui donne plus de chance : Golden (x1,5), puis Shiny (x2,25), puis God-like (x3,5),
   puis Best Friend (x5), puis Soulbound (x7,5). Midas Cursed (x12) s'obtient seulement au Temple de Midas.
10. **Rebirth** : une fois le monde 5 ouvert, va au **Nid du phénix** en ville (ou **More > Rebirth**). Tu repars du
   monde 1, mais avec un bonus **pour toujours** : +50 % de pièces, +10 % de chance et un peu de vitesse à chaque fois.
11. **Giant Mimic** : à :15 et à :45 de chaque heure, un coffre géant tombe sur la place de la ville. Tape-le avec ton
    marteau, avec les autres joueurs, avant la fin des 3 minutes. Quand il saute, sors du rond rouge ou saute aussi.

| Monde | Ouvrir la barrière | Prix de l'œuf | Pets principaux |
| --- | --- | --- | --- |
| 1. Meadow | gratuit | 150 | Gloopy, Twiggy, Pompom |
| 2. Forest | 8.8K | 1.1K | Leafy, Hazel, Hootsy |
| 3. Beach | 59K | 7.4K | Crabby, Shelly, Dolphy |
| 4. Desert | 410K | 51K | Scarab, Cactoo, Mirage |
| 5. Red Canyon | 2.9M | 360K | Rocky, Lizardo, Pharaoh |
| 6. Snowy Peaks | 20M | 2.5M | Flake, Penguo, Yetoo |
| 7. Glacier | 140M | 18M | Icy, Walrusy, Aurora |
| 8. Swamp | 960M | 120M | Froggo, Flitter, Crocco |
| 9. Mushroom Valley | 6.9B | 860M | Spora, Morel, Glowcap |
| 10. Amethyst Cave | 49B | 6.1B | Gemmy, Prisma, Cristallo |
| 11. Sugar Fields | 340B | 42B | Sugarpop, Mallowby, Chocowolf |
| 12. Lost Ruins | 2.4T | 300B | Totemi, Golemy, Sphinxy |
| 13. Ash Plains | 17T | 2.1T | Embery, Puffsmoke, Magmo |
| 14. Volcano Core | 120T | 15T | Draco, Pyros, Volcanix |
| 15. Star Kingdom | 800T | 100T | Comety, Nebula, Solaria |
| 16. Wild Jungle | 5.7Qa | 710T | Bananu, Toucana, Jagzy |
| 17. Coral Reef | 40Qa | 5Qa | Bubbles, Octo, Neptuno |
| 18. Rainbow Land | 280Qa | 35Qa | Puffle, Prismo, Unicorny |
| 19. Neon City | 1.9Qi | 240Qa | Glitchy, Bytebot, Laserfox |
| 20. Black Hole | 14Qi | 1.7Qi | Orbit, Quasar, Singularis |
| VIP Sky Garden (de l'autre côté de la ville) | Game Pass « VIP World » | 2 x ton meilleur œuf | Pets de ton meilleur œuf (plus de rares) + Cloudy, Angelo, Astralis |

### Les achats Robux (Game Pass et Developer Products)

Tout est dans `src/shared/Monetization.luau` (liste, descriptions, prix conseillés) et codé dans
`ShopSystem` et `PassSystem`. On les achète dans la fenêtre **Shop**.

| Game Pass | Prix | Effet |
| --- | --- | --- |
| Starter pack | 299 | Pet Starry + 5 000 pièces + boost x2 30 min |
| Coins x2 | 799 | Toutes les pièces doublées |
| Pet Slots +3 | 599 | 3 pets équipés en plus |
| Fast Crack | 479 | Craquage 2 fois plus rapide |
| VIP Carrier | 419 | Pas ralenti en portant un coffre |
| Offline Earnings | 539 | Les coffres rapportent hors ligne pendant 24 h (6 h sans pass) |
| Super Offline | 899 | Les coffres rapportent hors ligne pendant 72 h |
| VIP World | 599 | Accès au Jardin céleste |
| Triple Hatch | 350 | Ouvrir 3 œufs d'un coup |
| Ten Hatch | 999 | Ouvrir 10 œufs d'un coup |
| Auto Hatch | 359 | Les œufs s'ouvrent tout seuls quand on est à côté |
| Premium Pass | 499 | Récompenses Premium du battle pass (Royal Lion au palier 30) |

| Developer Product | Prix | Effet |
| --- | --- | --- |
| Small / Big Robux Egg | 119 / 359 | Un pet Dominus, les plus forts du jeu |
| Packs Adventurer / Treasure / Mega | 149 / 399 / 999 | Revenu de coffres + coffres Légendaires + Boost x2 |
| Traînées | 49 à 249 | Rainbow, Blazing Flame, Galaxy Dust, Neon Pulse, Candy Swirl |
| Paquets de pièces | 59 / 239 / 599 | 15 min / 1 h / 4 h du revenu des coffres |
| Legendary Chest | 239 | Livré sur l'établi de ta base |
| Boost x2 | 119 | Pièces doublées 30 min |
| Skins de base | 179 / 299 / 500 | Golden Palace, Neon Vegas, Devil Jackpot |
| Lucky Spin / x5 | 99 / 399 | 1 ou 5 tours de la roue Robux |
| Dons | 10 / 50 / 100 / 500 / 1000 | Rien dans le jeu, juste un grand merci (classement des donateurs) |

**IDs** : tous les articles sont créés et leurs IDs sont dans `src/shared/Monetization.luau`.
Dans Studio, acheter un article ouvre une fenêtre d'**achat de test** (aucun Robux dépensé).
Les vrais achats ne marchent que dans le jeu publié. Pour changer un prix, va sur
[create.roblox.com](https://create.roblox.com/) > ton jeu > *Monetization* (pas besoin de toucher au code).

Les œufs Robux et la roue affichent leurs chances et sont cachés dans les pays qui interdisent les
achats au hasard (règle de Roblox). Payer fait gagner du temps, mais rien n'est impossible à obtenir
gratuitement.

### La roue Robux, les classements et l'allée des Game Pass

- **Roue Robux (Lucky Wheel)** : bouton **More** puis **Spin**, ou la grande roue de la ville (à gauche
  de la route du Jardin VIP). Les tours s'achètent en Robux et restent dans la sauvegarde. 8 cases, avec
  leurs chances écrites sous la roue : pièces, boost, coffre légendaire, pet d'œuf Robux, le pet
  exclusif **Lucky Cat** (5,5 %), un **Game Pass au hasard** (2 %) et le pet secret **Jackpot Dragon**
  (0,5 %). Les chances se règlent dans `src/shared/LuckyWheel.luau`.
- **Classements** : quatre grands panneaux à l'entrée de la route des mondes. *Top Donators* compte tous les
  Robux dépensés dans le jeu (dons compris), *Top Playtime* le temps de jeu, *Top Rebirths* les Rebirths et
  *Top Mimic Slayers* les Giant Mimics battus. Le rond rose devant le
  panneau des donateurs ouvre la fenêtre des dons. Dans Studio, les achats de test ne comptent pas.
- **Allée des Game Pass** : sous l'arche « GAME PASSES », sur la route du Jardin VIP, une plaque par
  pass. Marcher dessus propose le pass. Les pass qu'on a déjà affichent « OWNED ».
- **HUD** : une carte dorée montre à tour de rôle les pass qu'on n'a pas encore, avec leur prix.

### Les décorations et le Base Upgrade

- **Décorations** : chaque monde a sa décoration (Grass Block, Pine Tree, Cactus Pot, Snowman, Mini
  Planet...), et le Sky Chest du Jardin VIP donne la Sky Fountain. Elle sort parfois quand un coffre de
  ce monde finit de craquer. La chance des pets (luck) aide aussi pour les décos.
- Bouton **Base** à gauche de l'écran : on pose ses décos sur les socles devant sa maison. Chaque
  déco posée donne **+2 % à +11 % de pièces** (selon le monde). On peut la retirer pour en mettre une autre.
- **Base Upgrade** (3 niveaux, dans la fenêtre Base ou Upgrades) : une tour de l'horloge pousse derrière
  la maison (3, 5 puis 7 étages) et donne **2 places de déco** en plus par niveau (4 au départ, 10 au
  maximum).
- Les chiffres sont dans `GameData.luau` (`DECO_THEMES`, `getDecoChance`, `getDecoSpots`).

### Le HUD

Refait de zéro le 21/12, avec une seule règle : tout est aligné sur la même grille, avec les mêmes boutons
et peu de couleurs.

- **Bloc de gauche** : les pièces, le revenu et la chance, puis 6 boutons : Shop, Pets, Upgrades, Base,
  Index et **More**. « More » ouvre les menus moins utilisés : Spin, Skins, Trails, Titles, Codes, Settings
  (et Admin, visible seulement par les admins).
- **Bloc de droite** : ce qui se réclame (Quests, Pass, Daily, Rewards) et l'offre du moment.
- **En haut** : la barre des mondes (un petit dessin par monde), le prochain monde et son prix, l'événement et
  le Boost.
- **En bas** : l'objectif du moment, le niveau et la barre d'objets.

Sur PC, les deux blocs sont en bas de l'écran. Sur téléphone, ils sont en haut, loin du joystick et du bouton
de saut. Une pastille rouge montre combien de choses attendent le joueur. Pour changer une couleur ou une
taille partout d'un coup : `src/client/Modules/HudKit.luau`.

### Les fenêtres

Refaites le 21/12. Toutes les fenêtres ont le même style, écrit à un seul endroit : `src/client/Modules/MenuKit.luau`.

- Un fond violet calme, un bandeau de couleur avec la grosse icône du menu. Chaque menu a sa
  couleur : pour la changer, c'est le tableau `MenuKit.Accents`.
- Les objets sont des **cartes** (pets, skins, traînées, cadeaux, pass...) et les listes sont des
  **lignes** (améliorations, quêtes, réglages).
- Vert = prendre ou acheter, bleu = porter, turquoise = déjà porté ou déjà à toi, rouge = vendre ou
  enlever, violet gris = pas possible pour l'instant. Un bord doré = quelque chose à prendre.
- Les pets et les décorations sont montrés en 3D (les vrais modèles du jeu, aucune image).
- La boutique a des onglets (Packs, Passes, Items, Wheel, Donate) qui font défiler la liste.

Ce qu'on trouve dans certaines fenêtres :

- **Daily** : un cadeau par jour, 7 jours de suite (jour 7 : un tour de roue). Si on rate un jour, on
  recommence au jour 1. Les cadeaux sont dans `src/shared/Rewards.luau`.
- **Rewards** : des cadeaux après 5, 10, 15, 25, 40, 60 et 90 minutes de jeu, à chaque partie.
- **Codes** : la liste est dans `src/server/Modules/Codes.luau` (une ligne par code, en MAJUSCULES).
  Codes de départ : `RELEASE`, `CASINO`, `LUCKY`, `JOURFERIE`. Chaque joueur peut utiliser un code une fois.
- **Settings** : pets des autres joueurs, météo, annonces du serveur, animation Best Run.
- **Barre d'objets** (en bas au centre) : le marteau (touche 1).
- **Animation de course Best Run** : il faut mettre son numéro dans `src/shared/Animations.luau`. Roblox
  ne joue que les animations du propriétaire du jeu : il faut donc la publier avec le groupe (les étapes
  sont écrites en haut du fichier). Tant que le numéro vaut 0, l'animation normale reste.

### Ce qui a été ajouté le 19/12

- **Temple de Midas** (dans une falaise du Red Canyon, monde 5). On porte
  un coffre Galaxy du monde 20 (normal ou Mythique) jusqu'à l'autel devant l'entrée et on le sacrifie
  (touche E maintenue) : ça ouvre le temple pour toujours. Dedans : un pet Midas Cursed
  exposé, et l'autel du rituel. On choisit 1 à 20 pets Soulbound à sacrifier : 1 = 1 chance
  sur 1000, 20 = 100 % (x1,44 à chaque pet en plus). Réussi : le meilleur des pets choisis
  revient en Midas Cursed. Raté : ils sont perdus. Admin : `!temple me` ou « Open temple ».
- **Coffres craqués** : tant qu'on ne les ouvre pas, ils rapportent 2 fois leur revenu de base
  (pendant le craquage : le revenu de base). Aussi hors ligne.
- **Déco admin « Brilliant Move »** : le « coup brillant » des échecs (rond turquoise « !! »),
  rareté Levy, seulement via la fenêtre Admin.

- **Œufs Robux dans la ville** : sous l'arche « ROBUX EGGS », sur la place (entre la machine de
  fusion et la route du VIP). Touche E = acheter. Le pet sort avec l'animation d'éclosion. Le
  panneau montre les chances du joueur (elles suivent son meilleur monde). Cachés dans les pays
  où les achats au hasard sont interdits.
- **Jardin VIP** : l'œuf VIP et les coffres du Jardin suivent maintenant ta progression (avant,
  ils ne servaient plus à rien après le monde 5). VIP Chest gratuit à l'entrée (toutes les 12 h :
  un coffre Légendaire sur l'établi + 30 min de pièces). Chaque minute passée dans le Jardin
  donne 20 s de revenu en plus.
- **Group Chest** sur la place : pour les membres du groupe, toutes les 12 h.
- **Événements** toutes les 30 min (5 min) : Lucky Hour à l'heure pile, Coin Rush (pièces x2) ou
  Egg Sale (œufs -30 %) à la demie. Réglages dans `src/shared/LuckyHour.luau`.
- **Rewards** jusqu'à 4 h de jeu (coffres Légendaires à 2 h et 4 h). **Daily** : +25 % de pièces
  par semaine de série, jusqu'à x2.

### Ce qui a été ajouté le 20/12

- **Mondes plus petits** : 250 studs de large et 300 de long (avant 350 x 350). Les grands
  décors (pyramides, temples...) sont gardés et rapprochés. Moins de coffres : 10 par monde
  (avant 16), 12 au Jardin VIP.
- **Transitions entre les mondes**, comme les biomes de Minecraft : la frontière ondule, le sol
  se mélange en petits blocs (couleurs et matières des deux mondes), les falaises, le chemin et
  les décors de chaque monde débordent un peu chez le voisin, et le ciel change peu à peu.
- **Ennemis** : quand tu portes un coffre dans un monde, TON ennemi arrive (abeille dans la
  prairie, momie dans le désert, golem de glace, œil du vide au monde 20...). Seul toi le vois.
  S'il t'attrape, il te prend le coffre en un coup. Plus rapide à chaque monde : au monde 20,
  il court comme un joueur avec Running Boots niveau 27 (sur 30). Un coup de marteau l'assomme
  3 s. Sans coffre, il disparaît. Réglages : `GameData.Enemies` et `GameData.getEnemyStats`.
- **Coffres Mythiques** (ceux qui apparaissent au hasard) : les meilleurs coffres du jeu. Revenu
  x25, plus de pièces à l'ouverture et 6 fois plus de chances d'avoir un pet.
- **Blunder Chest « ?? »** (la gaffe aux échecs) : un coffre rouge à damier, seulement pour les
  admins (`!blunder me`, ou « Blunder chest ?? » dans la fenêtre Admin). Personne d'autre ne peut
  le ramasser.
- **Retirés** : l'œuf Mystery (Levy) et le pet Levy dans l'Index. Le pet Levy se donne encore
  avec la fenêtre Admin.
- **Ennemi du monde du coffre** : un seul ennemi à la fois, celui du monde d'où vient ton
  coffre. Il te poursuit loin (sur toute la route, même dans les mondes d'avant). Les coffres
  sont plus lourds plus on avance (`GameData` : poids 0,12 + 0,02 x monde). Vitesse de
  l'ennemi : 14 au monde 1, 40 au monde 10, 58 au monde 20 : dur mais faisable en courant
  droit et avec un coup de marteau. Un contour sombre le rend visible sur tous les sols.
- **Boutique de traînées** (fenêtre « Skins & Trails ») : 5 traînées en pièces, 5 en Robux,
  et « Checkmate » (damier) pour les admins. Liste : `src/shared/Trails.luau`.
- **Pour vendre plus** : quand un ennemi prend ton coffre, la pub du pass Carrier s'affiche ; le
  Starter Pack montre le pet Starry en 3D.

Les Developer Products des traînées sont créés (IDs dans `src/shared/Monetization.luau`).

### Ce qui a été ajouté le 21/12

- **Pets Dominus** dans les œufs Robux, les plus forts du jeu (plus forts que les Celestial).
  Small Robux Egg : Stone, Frost, Emerald, Shadow et **Golden Dominus** (2 %). Big Robux Egg :
  Crimson, Crystal, Void, Rainbow et **Robux Dominus** (2 %, le meilleur pet du jeu). Le Big
  Robux Egg brille et son panneau dit « THE BEST PETS IN THE GAME! ». Réglages :
  `GameData.DOMINUS`.
- **Effets selon la rareté** : traînée derrière les pets Légendaires et mieux, anneau qui
  tourne sous les Secrets et mieux, éclats qui montent autour des Celestial et Dominus.
- **Packs** dans le Shop (grandes cartes « SAVE x% ») et le Shop plus beau. Les packs sont
  aussi proposés en popup après 8, 20 et 45 minutes de jeu.
- **Boutique des traînées** près du point d'apparition (stand violet « TRAILS »).
- Corrections : plaques de pass qui faisaient une tache blanche, étiquettes « Levy / Levy »,
  plus que 8 étiquettes de pets à la fois, coffre Blunder invisible pour les non-admins.

Les Developer Products des packs sont créés (IDs dans `src/shared/Monetization.luau`).

**Vérification complète du 21/12 au soir** (code et textures) :

- **Sauvegarde** : un seul serveur à la fois peut écrire la sauvegarde d'un joueur. Avant, changer
  vite de serveur pouvait faire perdre les derniers gains.
- **Achats Robux** : Roblox reçoit « livré » seulement une fois l'achat sauvegardé. Si la sauvegarde
  est en panne, l'achat est redonné plus tard (jamais deux fois).
- **Établis du jardin** : ils reçoivent aussi les coffres Légendaires achetés.
- **Textures** : plus de surfaces qui clignotent (deux faces exactement au même endroit). Règle pour
  les prochains décors : décaler de 0,03 stud ou plus deux faces qui se touchent.
- **Picots** : gros sur les grandes pièces, petits sur les petites et les rondes, rien sur les pièces
  de moins d'un demi-stud (`src/shared/TexturePack.luau`).
- **Métal** : il a maintenant sa propre texture (Weld). Avant, il avait la même que le bois.
- **Offres de pièces** : la carte se ferme toute seule dès que le joueur a assez de pièces.

### Les pets refaits le 23/12

- Les 138 pets ont un nouveau dessin : chacun est un vrai animal ou une vraie créature, avec sa
  silhouette, son visage et ses accessoires (avant, presque tous étaient une tête ronde ou carrée
  avec un décor). Leurs noms, raretés, chances et prix n'ont pas changé.
- Ils bougent plus : ailes qui battent, queues qui remuent, tentacules, mains, flammes.
- Pets fusionnés : la couleur du niveau (Golden, Shiny...) garde les ombres du dessin, donc on
  reconnaît toujours le pet.
- Pour changer un pet : chercher son nom dans `client/Modules/PetsWorlds...` ou `PetsSpecial`.
  Pour en ajouter un : le déclarer dans `shared/GameData`, puis écrire sa fonction `Pets.<id>`.

### Tout le reste redessiné le 23/12

- Après les pets, tout ce qu'on voit dans le monde a un nouveau dessin : les coffres, les œufs, les
  ennemis, les décors et monuments des 20 mondes, la ville, le temple, les 22 décorations, les
  bases et leur tour.
- Chaque coffre et chaque œuf a maintenant sa propre forme (souche, igloo, chaudron, coquillage,
  masque de la jungle...). Avant, c'était la même boîte avec une autre couleur.
- Ce qui n'a pas changé : les prix, les chances, les revenus, les places, les textes, les
  sauvegardes, le HUD et les menus.
- Tout est fait avec des Parts et la boîte à outils `shared/Sculpt` : aucune image, aucun modèle
  importé. Le jeu a plus de pièces qu'avant (environ 60 000 au lieu de 43 000 dans le monde entier).
  Roblox n'envoie au joueur que ce qui est près de lui (StreamingEnabled).

### Le HUD vérifié et la fin du nouveau style (23/12)

- **HUD** : près d'un œuf, le panneau des chances se met à côté de l'œuf et le haut de l'écran se cache. Pendant
  l'ouverture d'un œuf, il ne reste que l'animation (et le bouton Auto Hatch). La barre des mondes est dans une
  carte sombre, lisible sur tous les fonds. Sur téléphone, les boutons sont plus grands.
- **Mondes** : falaises, route, lampadaires, petits objets au sol, collines et arche sont différents dans chaque
  monde. Pour changer un monde, chercher son nom interne (`prairie`, `foret`, `plage`...) dans le fichier voulu.
- **Mondes fermés** : un cadenas endormi est accroché sous l'arche. Il disparaît quand on ouvre le monde.
- **Fluidité** : le sol d'un monde est une seule grande dalle avec le motif posé dessus (4 fois moins de pièces),
  et seuls les gros objets font une ombre (`place` dans `shared/Sculpt`).

### La liste du 24/12

- **Roue** : le disque tourne avec ses images.
- **HUD** : les icônes sont dessinées en 3D avec les pièces du jeu, et restent affichées. La barre des mondes
  montre un petit dessin par monde. Quand il y a la place, elle se range dans la barre noire de Roblox.
- **Bases** : une maison d'artisan à coffres, sans rien de casino. Seul le skin **Devil Jackpot** est un casino, avec
  son propre bâtiment (dessin à nous ; une plaque dit qu'il est inspiré d'ANTONBLAST, de Summitsphere).
- **Mondes** : une seule pyramide, dans le désert. Les autres mondes ont chacun leur construction.
- **Arbres et textures** : arbres redessinés, et motifs deux fois plus grands sur les sols et les falaises (variantes
  `StudsBig` et `UniversalBig`, que le jeu crée au démarrage si elles manquent).
- **Pets** : nouveaux yeux et sourires, golems et dauphins redessinés, et 10 Dominus à capuche et à col doré.
- **Bugs corrigés** : le gain d'une fusion montre le vrai pet et son niveau ; pendant Egg Sale, les œufs montrent le
  prix réduit ; les pets d'un joueur parti ne restent plus plantés ; le haut du HUD revient toujours après un œuf ;
  la roue ne s'ouvre plus toute seule pour un tour offert.
- **Fluidité** : une fenêtre ouverte n'est refaite que si son contenu change, les pets d'une longue liste sont dessinés
  petit à petit, les pets lointains ont moins de pièces, et 2 000 pièces du décor ne font plus d'ombre inutile.

### Ce qui a été ajouté le 29/12

- **Rebirth** : recommencer du monde 1, plus fort pour toujours. Le premier demande le monde 5, le deuxième le monde 6,
  etc. Après le monde 20, il faut aussi payer. On garde les pets, l'Index, le niveau, la base et les achats Robux. On
  perd les pièces, les mondes, les améliorations rapides et les coffres posés (sauf Légendaire et VIP). Après un
  Rebirth, un pet ne se revend pas plus cher qu'un pet du meilleur monde ouvert. Chiffres : `src/shared/Rebirths.luau`.
- **Nid du phénix** en ville, entre UPGRADES et MY PETS, et 3 titres : Reborn, Phoenix et Eternal.
- **Pets** : **Equip Best**, **Quick Sell** (vend d'un coup les Common, Rare ou Epic rangés, jamais un pet équipé ou
  fusionné), et l'amélioration **Bigger Bag** (de 60 à 150 pets). Les Dominus sont un peu plus petits : ils cachaient
  l'écran.
- **Flèche au sol** : elle guide les nouveaux joueurs jusqu'à leur premier coffre ouvert.
- **Sons** : une musique par genre de monde, une musique inquiétante quand un ennemi te poursuit, et une vingtaine de
  bruits. Tout se coupe dans **More > Settings**. La liste est dans `src/shared/Sounds.luau` : pour changer un son,
  change son numéro. Seulement des sons gratuits des comptes officiels Roblox, ProSoundEffects et APM.
- **Nouvel An** : feux d'artifice sur la ville du 31 décembre au 2 janvier, et le code `NEWYEAR2027` (Boost x2
  pendant 1 heure, jusqu'au 15 janvier).
- **Giant Mimic** : un coffre géant vivant attaque la ville toutes les 30 minutes (à :15 et :45), pendant 3 minutes.
  Tout le serveur le tape ensemble. Il a plus de vie quand plus de joueurs se battent, donc on peut aussi le battre
  seul. Avec au moins 5 coups : 8 minutes de pièces, et une chance d'avoir son bébé, **Chompy** (12 %) ou **Royal
  Chompy** (2 %), deux pets qu'on ne trouve nulle part ailleurs. Le meilleur gagne un Boost x2 de 15 minutes. S'il
  s'enfuit : 2 minutes de pièces. Titres : Mimic Slayer (10 battus) et Mimic King (50). Chiffres :
  `src/shared/Mimic.luau`. L'horloge en haut de l'écran annonce le prochain.
- **Deux classements de plus** en ville : Top Rebirths et Top Mimic Slayers. On n'y monte qu'en jouant.
- **Début de partie** : le deuxième établi coûte 4K au lieu de 25K, donc on attend moins devant son seul coffre. Le
  dernier établi coûte toujours 22,5M.
- **Quête du marteau** : taper un ennemi ou le Giant Mimic compte aussi. Avant, elle était impossible en jouant seul.

### Les quêtes

Bouton **Quests** à droite de l'écran : 3 quêtes à la fois (faire éclore des œufs, ouvrir des
coffres, fusionner, taper avec le marteau, acheter des améliorations, vendre des pets, poser une
déco, ouvrir un monde, jouer X minutes). Quand une quête est finie, **Claim** donne la récompense
et une nouvelle quête arrive. Les objectifs grandissent toutes les 5 quêtes finies. La liste est
dans `src/shared/Quests.luau`.

### Les commandes admin

Pour les admins (rang Admin ou plus dans HD Admin, le propriétaire du groupe, et tout le monde dans
Studio). Elles marchent dans le chat, et avec la fenêtre **Admin** (bouton **More** à gauche de l'écran,
visible seulement par les admins). `<joueur>` = `me`, `all` ou le début du pseudo.

| Commande | Exemple | Effet |
| --- | --- | --- |
| `!coins <joueur> <montant>` | `!coins me 1000000` | Donne des pièces |
| `!pet <joueur> <pet> [nombre] [niveau]` | `!pet me clover pup 10 golden` | Donne des pets (niveau : 0 à 4, golden, shiny, godlike, bestfriend) |
| `!spins <joueur> <nombre>` | `!spins me 5` | Donne des tours de roue |
| `!deco <joueur> <deco ou all> [nombre]` | `!deco me pine tree 2` | Donne des décorations |
| `!pass <joueur> <pass ou all>` | `!pass me coins2x` | Donne un Game Pass (gardé pour toujours) |
| `!passes` | | Liste des noms de pass |
| `!skins <joueur>` | `!skins me` | Donne tous les skins de base Robux |
| `!tp <monde> [joueur]` | `!tp 5`, `!tp town`, `!tp vip` | Téléporte (et débloque le monde) |
| `!rebirth <joueur> <nombre>` | `!rebirth me 3` | Change le nombre de Rebirths, sans rien effacer |
| `!newyear` | | Allume ou éteint les feux d'artifice du Nouvel An, pour les voir quand on veut |
| `!mimic` | | Fait venir le Giant Mimic tout de suite |
| `!blunder <joueur> [taille]` | `!blunder me huge` | Donne un Blunder Chest (admins seulement) |

### Les icônes de l'interface

Depuis le 24/12, elles sont dessinées avec des Parts, comme le reste du jeu : `src/client/Modules/IconModels.luau` (en 3D)
et `src/client/Modules/IconFlat.luau` (à plat, pour les toutes petites). Une icône = une petite fonction à son nom.

Les plaques de la route VIP et le visage du pet Levy utilisent encore quelques images du pack gratuit « Simulator Icon Pack »
de DevJoob (Creator Store) : leurs numéros sont dans `src/shared/Icons.luau`.

### Tester la sauvegarde dans Studio

Par défaut, Studio n'a pas le droit d'utiliser les sauvegardes : le jeu marche mais tout repart de zéro.
Pour tester la sauvegarde :
1. Publie la place (*File > Publish to Roblox*).
2. *Home > Game Settings > Security* : active **Enable Studio Access to API Services**.

### Tester à plusieurs

Onglet *Test* > *Clients and Servers* > choisis 2 joueurs > *Start*. Chacun a sa base.

---

## 5. Outils de qualité (facultatif)

- `stylua src` : met le code en forme automatiquement.
- `selene src` : repère les erreurs courantes.

Pour éditer le code toi-même, [Visual Studio Code](https://code.visualstudio.com/) avec les
extensions recommandées du projet (`.vscode/extensions.json`) est le plus confortable.

---

## Problèmes fréquents

- **`rokit` ou `rojo` : commande introuvable** : ferme et rouvre le terminal après l'installation de Rokit.
- **Le bouton Connect ne marche pas** : vérifie que `rojo serve` tourne toujours dans le terminal.
- **Rien dans Output** : ouvre la fenêtre via *View > Output* puis relance *Play*.
