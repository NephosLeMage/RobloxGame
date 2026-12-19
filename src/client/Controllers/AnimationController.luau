--!strict
-- Remplace l'animation de course du personnage par « Best Run » (liste de Nephos du 15/12),
-- si son numéro est rempli dans shared/Animations.luau et si le réglage est allumé.
-- On change seulement les numéros dans le script « Animate » de Roblox : il recharge tout seul
-- ses animations quand un numéro change.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animations = require(Shared:WaitForChild("Animations"))
local Settings = require(Shared:WaitForChild("Settings"))

local player = Players.LocalPlayer

local AnimationController = {}

-- Nom de la valeur dans « Animate », nom de l'animation dedans, clé dans Animations.
local SLOTS = {
	{ folder = "run", animation = "RunAnim", key = "RUN" },
	{ folder = "walk", animation = "WalkAnim", key = "WALK" },
}

-- Numéros d'origine de Roblox, pour pouvoir revenir en arrière.
local originals: { [Animation]: string } = {}

local function apply(character: Model)
	local animate = character:WaitForChild("Animate", 10)
	if not animate then
		return
	end
	local enabled = Settings.get(player, "bestRun")
	for _, slot in SLOTS do
		local folder = animate:WaitForChild(slot.folder, 5)
		local animation = folder and folder:FindFirstChild(slot.animation)
		local id = Animations[slot.key] or 0
		if animation and animation:IsA("Animation") then
			if not originals[animation] then
				originals[animation] = animation.AnimationId
			end
			local wanted = if enabled and id ~= 0 then `rbxassetid://{id}` else originals[animation]
			if animation.AnimationId ~= wanted then
				animation.AnimationId = wanted
			end
		end
	end
end

function AnimationController.start()
	if (Animations.RUN or 0) == 0 and (Animations.WALK or 0) == 0 then
		return -- pas encore de numéro : rien à faire
	end
	player.CharacterAdded:Connect(function(character)
		table.clear(originals)
		apply(character)
	end)
	if player.Character then
		task.spawn(apply, player.Character)
	end
	player:GetAttributeChangedSignal("Setting_bestRun"):Connect(function()
		local character = player.Character
		if character then
			apply(character)
		end
	end)
end

return AnimationController
