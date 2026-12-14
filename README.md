# RobloxGame

La base de notre jeu Roblox. Le code du jeu est écrit dans des fichiers (dossier `src/`),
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
4. **Tester** : clique sur **Play**. Dans la fenêtre **Output** (menu *View > Output*), tu dois voir :
   ```
   [Serveur] démarré
   [Serveur] TonPseudo a rejoint Mon jeu Roblox. Bienvenue !
   [Client] Salut TonPseudo ! Bienvenue !
   [Client] démarré
   ```

Si tu vois ces lignes, tout fonctionne.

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
- `WelcomeSystem` et `HelloController` sont de petits exemples qui servent de modèles.

Règle d'or : **le serveur ne fait jamais confiance au client**. Tout ce qui compte (pièces,
points de vie, objets achetés) est décidé et vérifié par le serveur.

---

## 4. Outils de qualité (facultatif)

- `stylua src` : met le code en forme automatiquement.
- `selene src` : repère les erreurs courantes.

Pour éditer le code toi-même, [Visual Studio Code](https://code.visualstudio.com/) avec les
extensions recommandées du projet (`.vscode/extensions.json`) est le plus confortable.

---

## Problèmes fréquents

- **`rokit` ou `rojo` : commande introuvable** : ferme et rouvre le terminal après l'installation de Rokit.
- **Le bouton Connect ne marche pas** : vérifie que `rojo serve` tourne toujours dans le terminal.
- **Rien dans Output** : ouvre la fenêtre via *View > Output* puis relance *Play*.
