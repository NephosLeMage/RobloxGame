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
   `[WorldSystem] 4 mondes construits`, `[Serveur] démarré` puis `[Client] démarré`.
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
| `server/Systems/WorldSystem` | Construit les 4 mondes en Parts, style cartoon : sol, zones, arbres, champignons, cristaux, lave, nuages, falaises |
| `server/Systems/PortalSystem` | Les portails entre les mondes, le déblocage et le pass VIP |
| `server/Systems/EggSystem` | Les œufs sur les places et le tirage des pets |
| `server/Systems/BaseSystem` | Les 8 bases, l'établi qui craque le code des coffres, les récompenses |
| `server/Systems/ChestSystem` | Les coffres dans le monde : apparition, ramassage, transport sur la tête |
| `server/Systems/DataSystem` | Chargement et sauvegarde des joueurs (DataStore) |
| `server/Systems/EconomySystem` | Les pièces par seconde des pets équipés |
| `server/Systems/PetSystem` | Équiper, retirer, vendre des pets |
| `server/Systems/UpgradeSystem` | Les améliorations |
| `client/Controllers/UIController` | Toute l'interface |
| `client/Controllers/PetFollowController` | Les pets qui suivent les joueurs |
| `client/Controllers/BaseMarkerController` | Le marqueur « TA BASE » visible de loin |

Règle d'or : **le serveur ne fait jamais confiance au client**. Tout ce qui compte (pièces,
points de vie, objets achetés) est décidé et vérifié par le serveur.

---

## 4. Comment jouer

1. Tu apparais sur **ta base** (ton nom est sur le panneau). Un marqueur vert « TA BASE » la montre de loin.
2. Sur la **place centrale**, il y a des **œufs**. Avec tes 100 pièces de départ, ouvre l'Œuf de prairie (touche **E**) :
   un pet sort au hasard (les chances sont écrites au-dessus de l'œuf). Les pets équipés rapportent des pièces chaque seconde.
3. Pars explorer. Le monde principal a 4 zones, du centre vers l'extérieur :
   **Prairie** (coffres en bois), **Forêt** (fer), **Désert** (or), **Montagnes enneigées** (cristal).
   Plus c'est loin, meilleur est le coffre.
4. Approche-toi d'un coffre et maintiens **E** pour le ramasser. Il se met sur ta tête.
   Si tu meurs en route, tu le perds !
5. Ramène-le sur l'**établi** de ta base et appuie sur **E** : le code se craque (de 10 s à 4 min).
6. Quand c'est prêt, appuie encore sur **E** : tu gagnes **beaucoup de pièces** ou, parfois, **un pet rare**.
7. Dépense tes pièces en œufs et en **⬆️ Améliorations** (vitesse, craquage plus rapide, places de pets, plus de pièces).
8. Sur la place centrale, des **portails** mènent à d'autres mondes. On les débloque une fois avec des pièces (touche **E**
   devant le portail), puis on marche dedans. Tu peux rapporter les coffres des autres mondes à ta base en repassant par le portail.

| Monde | Débloquer | Coffres | Œufs |
| --- | --- | --- | --- |
| Monde des coffres | gratuit | bois, fer, or, cristal | prairie, forêt, sables, givre |
| Vallée des champignons | 2M pièces | champignon, améthyste | spores, améthyste |
| Terres de lave | 150M pièces | magma, dragon | braise, dragon |
| Jardin céleste VIP | Game Pass « Monde VIP » | céleste (vaut au moins 10 min de revenu) | céleste |

### Le Game Pass du monde VIP

Tant que le Game Pass n'existe pas, le monde VIP est **ouvert à tout le monde dans Studio** (pour tester)
et **fermé dans le vrai jeu**. Pour le mettre en vente :
1. Publie le jeu, puis va sur [create.roblox.com](https://create.roblox.com/) > ton jeu > *Monetization > Passes*.
2. Crée un pass « Monde VIP » (prix conseillé : 299 Robux) et copie son numéro (ID).
3. Remplace le `0` dans `src/shared/Monetization.luau` par ce numéro.

Les pets du monde VIP se trouvent aussi (plus rarement) dans les coffres de magma : payer fait gagner du temps,
mais rien n'est impossible à obtenir gratuitement.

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
