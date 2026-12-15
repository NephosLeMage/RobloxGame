--!strict
-- Petits réglages, chez ce joueur seulement, sur les objets de la ville :
--   - les plaques de l'allée des Game Pass affichent « ✓ OWNED » pour les pass qu'il a déjà ;
--   - le rond de la grande roue Robux est éteint si les achats au hasard sont interdits dans
--     son pays (la roue reste un décor).
-- Avec le StreamingEnabled, ces objets arrivent et repartent : on suit leurs étiquettes.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer

local TownController = {}

local OWNED_COLOR = Color3.fromRGB(120, 255, 140)
local PRICE_COLOR = Color3.fromRGB(255, 240, 140)

local function refreshPad(pad: Instance)
	local key = pad:GetAttribute("PassKey")
	local priceText = pad:GetAttribute("PriceText")
	local price = pad:FindFirstChild("Prix", true)
	if typeof(key) ~= "string" or not price or not price:IsA("TextLabel") then
		return
	end
	local owned = player:GetAttribute(`Pass_{key}`) == true
	price.Text = if owned
		then "✓ OWNED"
		elseif typeof(priceText) == "string" then priceText
		else ""
	price.TextColor3 = if owned then OWNED_COLOR else PRICE_COLOR
end

local function refreshPads()
	for _, pad in CollectionService:GetTagged("PassPad") do
		refreshPad(pad)
	end
end

local function refreshWheelPrompt()
	local allowed = player:GetAttribute("RandomItemsRestricted") == false
	for _, prompt in CollectionService:GetTagged("LuckyWheelPrompt") do
		if prompt:IsA("ProximityPrompt") then
			prompt.Enabled = allowed
		end
	end
end

function TownController.start()
	CollectionService:GetInstanceAddedSignal("PassPad"):Connect(function(pad)
		-- Le texte du prix peut arriver juste après la plaque.
		task.defer(refreshPad, pad)
		task.delay(1, refreshPad, pad)
	end)
	refreshPads()
	player.AttributeChanged:Connect(function(name)
		if string.sub(name, 1, 5) == "Pass_" then
			refreshPads()
		elseif name == "RandomItemsRestricted" then
			refreshWheelPrompt()
		end
	end)
	CollectionService:GetInstanceAddedSignal("LuckyWheelPrompt"):Connect(function()
		task.defer(refreshWheelPrompt)
	end)
	refreshWheelPrompt()
end

return TownController
