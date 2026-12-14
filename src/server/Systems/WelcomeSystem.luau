--!strict
-- Exemple de système serveur : affiche un message quand un joueur arrive.
-- Sert de modèle pour écrire les prochains systèmes du jeu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local WelcomeSystem = {}

local function onPlayerAdded(player: Player)
	print(`[Serveur] {player.Name} a rejoint {Config.GAME_NAME}. {Config.WELCOME_MESSAGE}`)
end

function WelcomeSystem.init()
	-- Préparation (rien pour l'instant).
end

function WelcomeSystem.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	-- Les joueurs déjà présents avant le branchement (utile en test dans Studio).
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return WelcomeSystem
