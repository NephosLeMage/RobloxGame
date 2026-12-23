--!strict
-- La base en petit et en 3D pour la fenêtre Skins (23/12 ; avant, une maison à plat de quatre
-- rectangles). Même forme et mêmes couleurs que la vraie base (server/Modules/BaseModels) :
-- l'image ne doit rien promettre que le skin n'a pas. Environ 45 pièces.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Sculpt = require(Shared:WaitForChild("Sculpt"))

local SkinPreview = {}

type Look = Sculpt.Look

local at, dark = Sculpt.at, Sculpt.dark
local rgb = Color3.fromRGB
local WHITE, INK, GOLD, BULB = Sculpt.WHITE, Sculpt.INK, Sculpt.GOLD, Sculpt.BULB
local NEON, METAL = Sculpt.NEON, Sculpt.METAL
local CREAM = rgb(255, 247, 226)
local WALL, ROOF = rgb(255, 236, 205), rgb(226, 84, 74)

-- Décor en plus de Devil Jackpot : yeux, cornes, flammes, crocs et langue.
local function devil(k: Sculpt.Kit)
	local tooth = rgb(255, 250, 240)
	for _, side in { -1, 1 } do
		k:tube(
			{ rgb(205, 24, 46), rgb(160, 14, 40) },
			{ 1.6, 1.4, 1.1, 0.7 },
			6.4,
			-62,
			at(side * 9, 19.4, -1, 0, side * 90, 0) * at(0, 0, 0, 42, 0, 0)
		)
		k:flame(5.4, at(side * 11.4, 14.4, 6))
		k:group(at(side * 10.6, 6.7, -2), function()
			k:disc(tooth, 5.6, 0.4, at(0, 0, 0))
			k:disc(rgb(110, 255, 120), 4, 0.5, at(-side * 0.3, -0.1, -0.1), NEON)
			k:oval(INK, 1.1, 3.2, 0.5, at(-side * 0.4, -0.1, -0.4))
			k:box(rgb(60, 10, 20), 6, 1.4, 0.9, at(0, 2.4, -0.4, 0, 0, side * 18))
		end)
	end
	for i = -2, 2 do
		k:tri(tooth, 1.9, if i % 2 == 0 then 2.6 else 1.8, 0.6, at(i * 2.6, 9.8, -5, 0, 0, 180))
	end
	k:box(rgb(255, 95, 130), 5, 0.3, 8, at(0, 1.3, -5.4))
	k:cyl(rgb(255, 95, 130), 5, 0.26, at(0, 1.3, -9.4))
end

-- Décor en plus de Levy's Base : damier, roi noir et tour blanche.
local function chess(k: Sculpt.Kit)
	local black = rgb(35, 35, 40)
	for _, side in { -1, 1 } do
		for col = 0, 2 do
			for row = 0, 1 do
				if (col + row) % 2 == 0 then
					k:box(black, 2.4, 2, 0.3, at(side * (8.6 + col * 2.5), 13.2 + row * 2.1, -1.8))
				end
			end
		end
	end
	k:cyl(black, 4, 1.4, at(9.8, 16.6, 13))
	k:cyl(black, 2.4, 5, at(9.8, 19.6, 13))
	k:ball(black, 3, at(9.8, 22.6, 13))
	k:box(GOLD, 0.7, 2.6, 0.7, at(9.8, 25, 13), METAL)
	k:box(GOLD, 1.9, 0.7, 0.75, at(9.8, 25.3, 13), METAL)
	k:cyl(WHITE, 4, 5.4, at(-9.8, 18.4, 13))
	k:cyl(WHITE, 5, 1.6, at(-9.8, 21.8, 13))
end

-- -Z est la façade. Les nombres sont ceux de la vraie base (demi-largeur 15, murs de 11).
function SkinPreview.build(skin: GameData.HouseSkin): Model
	local model = Instance.new("Model")
	model.Name = skin.id
	local k = Sculpt.new(model, CFrame.identity, 1, { shadows = false, smooth = true })
	local wall, roof = skin.wall or WALL, skin.roof or ROOF
	local trim = skin.trim or CREAM
	local roofLook: Look? = if skin.roofMaterial == Enum.Material.Neon then NEON else nil

	-- Terrain et tapis.
	k:box(dark(roof, 0.25), 38, 1.4, 36, at(0, 0.3, 6))
	k:box(wall:Lerp(WHITE, 0.3), 35, 1.4, 33, at(0, 0.45, 6))
	k:box(rgb(210, 40, 60), 6.4, 0.3, 9, at(0, 1.2, -6.4))

	-- Murs, coins et toit.
	k:box(wall, 30, 11, 20, at(0, 6.5, 9))
	k:box(trim, 31, 1.4, 21, at(0, 1.7, 9))
	for _, side in { -1, 1 } do
		k:box(trim, 2.6, 10.9, 2.6, at(side * 15, 6.5, -1))
		k:box(GOLD, 3, 0.7, 3, at(side * 15, 10.9, -1), METAL)
		-- Fenêtre ronde.
		k:disc(GOLD, 4.8, 1.5, at(side * 10.6, 6.7, -1), METAL)
		k:disc(rgb(150, 216, 255), 3.8, 1.8, at(side * 10.6, 6.7, -1))
		k:box(trim, 0.4, 3.8, 1.9, at(side * 10.6, 6.7, -1))
		k:box(trim, 3.8, 0.4, 1.95, at(side * 10.6, 6.7, -1))
		-- Colonnes de l'entrée.
		k:cyl(GOLD, 1.2, 8.6, at(side * 7.4, 5.4, -4.2), METAL)
		-- Tourelle.
		k:cyl(wall, 4.5, 4.6, at(side * 13.6, 15.3, 16))
		k:oval(roof, 4.9, 4.6, 4.9, at(side * 13.6, 17.8, 16), roofLook)
	end
	k:box(roof, 33, 1.2, 22, at(0, 12.5, 9.2), roofLook)
	k:box(roof, 26.5, 2.6, 17.6, at(0, 14.2, 8.3), roofLook)

	-- Porte et auvent.
	k:box(trim, 12.6, 9, 1.8, at(0, 5.2, -1))
	k:box(rgb(58, 34, 62), 10, 7.8, 1.9, at(0, 4.7, -1.05))
	k:box(roof, 16.4, 1.5, 3.8, at(0, 10.6, -3.3), roofLook)
	for i = 0, 4 do
		k:ball(BULB, 1.1, at(-6.8 + i * 3.4, 10.6, -5.3), NEON)
	end

	-- Fronton, enseigne et étoile.
	k:box(wall, 21, 8.1, 1.3, at(0, 15.95, -1))
	k:box(GOLD, 22, 1, 2.3, at(0, 20.3, -1), METAL)
	for _, side in { -1, 1 } do
		k:box(wall, 5.8, 4.4, 1.2, at(side * 13.4, 14.2, -1))
		k:disc(wall, 5.6, 1.1, at(side * 10.5, 16.4, -1))
		k:box(GOLD, 3.4, 0.9, 1.9, at(side * 14.95, 16.7, -1), METAL)
	end
	k:box(GOLD, 15, 3.4, 0.5, at(0, 18.2, -1.7), METAL)
	k:box(skin.signBoard or rgb(150, 20, 40), 14, 2.5, 0.6, at(0, 18.2, -1.85))
	k:box(GOLD, 13, 4.8, 0.5, at(0, 14.2, -1.8), METAL)
	k:box(rgb(255, 170, 70), 12, 3.7, 0.6, at(0, 14.2, -2))
	k:star(rgb(255, 214, 80), 4.6, 0.9, at(0, 22.9, -1))

	if skin.id == "inferno" then
		devil(k)
	elseif skin.id == "levy" then
		chess(k)
	end
	return model
end

return SkinPreview
