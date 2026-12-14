--!strict
-- Exemple de contrôleur client : affiche un message dans la console du joueur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local HelloController = {}

function HelloController.init()
	-- Préparation (rien pour l'instant).
end

function HelloController.start()
	local player = Players.LocalPlayer
	print(`[Client] Salut {player.Name} ! {Config.WELCOME_MESSAGE}`)
end

return HelloController
