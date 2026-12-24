--!strict
-- Pack de textures lisses côté joueur : ce que le client fabrique lui-même (œufs qui
-- éclosent, pets qui suivent, effets, aperçus) passe aussi au pack (shared/TexturePack).
-- Ce qui vient du serveur est déjà lissé par TextureSystem.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local TexturePack = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TexturePack"))

local TextureController = {}

function TextureController.init()
	task.spawn(TexturePack.prepare, 10) -- le serveur envoie les grands motifs ; sinon on les crée
	TexturePack.watch(Workspace)
end

return TextureController
