--!strict
-- La base en petit et en 3D pour la fenêtre Skins. C'est le même dessin que la vraie base
-- (shared/HouseModels et shared/DevilCasino), sans le jardin ni l'intérieur : l'image ne promet
-- rien que le skin n'a pas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DevilCasino = require(Shared:WaitForChild("DevilCasino"))
local GameData = require(Shared:WaitForChild("GameData"))
local HouseModels = require(Shared:WaitForChild("HouseModels"))
local Sculpt = require(Shared:WaitForChild("Sculpt"))

local SkinPreview = {}

local at = Sculpt.at
local ACCENT = Color3.fromRGB(255, 100, 110) -- la couleur d'une base au hasard
local BOARD = Color3.fromRGB(64, 48, 96)

-- -Z est la façade.
function SkinPreview.build(skin: GameData.HouseSkin): Model
	local model = Instance.new("Model")
	model.Name = skin.id
	local k = Sculpt.new(model, CFrame.identity, 1, { shadows = false, smooth = true })
	local edge, top
	if skin.id == "inferno" then
		edge, top = DevilCasino.Colors.edge, DevilCasino.Colors.top
		DevilCasino.build(k, false)
	else
		local palette = HouseModels.palette(skin, ACCENT)
		edge, top = palette.edge, palette.top
		HouseModels.build(k, palette, skin.signBoard or BOARD, 1, false)
		if skin.id == "levy" then
			HouseModels.chess(k)
		end
	end
	k:box(edge, 40, 1.4, 34, at(0, 0.3, 4))
	k:box(top, 37, 1.4, 31, at(0, 0.45, 4))
	return model
end

return SkinPreview
