--!strict
-- Applique le pack de textures lisses (shared/TexturePack) à tout ce que le jeu construit :
-- mondes, bases, coffres, œufs... Les avatars des joueurs ne sont jamais touchés.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local TexturePack = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TexturePack"))

local TextureSystem = {}

-- Vrai si la pièce fait partie d'un personnage (avatar d'un joueur, accessoires, outils).
local function inCharacter(part: BasePart): boolean
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		if Players:GetPlayerFromCharacter(model) or model:FindFirstChildOfClass("Humanoid") then
			return true
		end
		local parent = model.Parent
		model = if parent then parent:FindFirstAncestorOfClass("Model") else nil
	end
	return false
end

local function onAdded(descendant: Instance)
	if descendant:IsA("BasePart") and not inCharacter(descendant) then
		TexturePack.applyPart(descendant)
	end
end

function TextureSystem.init()
	if not TexturePack.ENABLED then
		return
	end
	-- Les autres systèmes construisent pendant leur init() : on attrape tout ce qui arrive
	-- dans le Workspace, et on repasse sur ce qui y est déjà.
	Workspace.DescendantAdded:Connect(onAdded)
	for _, descendant in Workspace:GetDescendants() do
		onAdded(descendant)
	end
end

return TextureSystem
