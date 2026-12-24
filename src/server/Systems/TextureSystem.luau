--!strict
-- Applique le pack de textures lisses (shared/TexturePack) à tout ce que le serveur construit :
-- mondes, falaises, bases, coffres, œufs... Les avatars des joueurs ne sont jamais touchés.
-- Côté joueur, TextureController fait la même chose pour ce que le client fabrique.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local TexturePack = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TexturePack"))

local TextureSystem = {}

function TextureSystem.init()
	-- Les autres systèmes construisent pendant leur init() : on attrape tout ce qui arrive
	-- dans le Workspace, et on repasse sur ce qui y est déjà.
	TexturePack.prepare()
	TexturePack.watch(Workspace)
end

return TextureSystem
