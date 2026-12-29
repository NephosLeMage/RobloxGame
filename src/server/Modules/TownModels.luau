--!strict
-- Le dessin de la ville (refait le 23/12, demande de Nephos : « refais ça avec toutes les
-- textures du jeu ») : fontaine, trois boutiques, machine de fusion, stand des traînées et
-- porte des mondes. Tout est en Parts (shared/Sculpt). Landmarks choisit leurs places.
--
-- L'avant (-Z) d'un bâtiment regarde le centre de la ville.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Sculpt = require(Shared:WaitForChild("Sculpt"))
local Build = require(script.Parent:WaitForChild("Build"))

local TownModels = {}

type Kit = Sculpt.Kit
type Look = Sculpt.Look

local at, light, dark, around = Sculpt.at, Sculpt.light, Sculpt.dark, Sculpt.around
local rgb = Color3.fromRGB
local WHITE, GOLD, BULB = Sculpt.WHITE, Sculpt.GOLD, Sculpt.BULB
local NEON, METAL, WOOD = Sculpt.NEON, Sculpt.METAL, Sculpt.WOOD
local HARD: Look = { solid = true }
local SOFT: Look = { solid = false }
local GOLD_HARD: Look = { shine = 0.28, solid = true }
local STONE: Look = { mat = Enum.Material.Slate, solid = true }
local WOOD_HARD: Look = { mat = Enum.Material.Wood, solid = true }
local PLANKS: Look = { mat = Enum.Material.WoodPlanks, solid = true }
local WATER: Look = { glass = true, alpha = 0.2, shine = 0.15 }

local function start(name: string, parent: Instance, frame: CFrame): Kit
	return Sculpt.new(Sculpt.model(name, parent), frame, 1, { shine = 0.05 })
end

local function facing(position: Vector3, lookAt: Vector3): CFrame
	return CFrame.lookAt(position, Vector3.new(lookAt.X, position.Y, lookAt.Z))
end

-- Pièce invisible : elle porte un texte, une lumière, ou sert de centre à ce qui tourne.
local function ghost(k: Kit, cf: CFrame): Part
	return k:box(WHITE, 0.5, 0.5, 0.5, cf, { alpha = 1, shadow = false, name = "Centre" })
end

------------------------------------------------------------------------
-- Rond lumineux « appuie sur E »
------------------------------------------------------------------------

-- Rond de couleur au sol : bord blanc, milieu plus clair et quatre petites flèches de lumière.
-- cf = milieu du rond, d = diamètre. Renvoie la pièce qui porte l'invite.
function TownModels.pad(k: Kit, cf: CFrame, d: number, tint: Color3): Part
	k:cyl(WHITE, d * 1.14, 0.3, cf * at(0, -0.02, 0), SOFT)
	local pad = k:cyl(tint, d, 0.4, cf, { neon = true, alpha = 0.15 })
	k:cyl(light(tint, 0.55), d * 0.54, 0.44, cf, { neon = true, alpha = 0.1 })
	around(4, d * 0.39, 0.02, function(piece)
		k:tri(light(tint, 0.7), d * 0.17, d * 0.12, 0.44, cf * piece * at(0, 0, 0, 90, 0, 0), NEON)
	end, 45)
	return pad
end

-- Petite astuce sous le nom de chaque bâtiment.
local HINTS: { [string]: string } = {
	shop = "Passes, boosts and Robux eggs!",
	upgrades = "Run faster, crack faster!",
	pets = "Equip and sell your pets!",
	fuse = "Fuse 10 pets into a better one!",
	trails = "Cool trails behind you!",
	rebirth = "Start again, stronger forever!",
}

-- Réglages facultatifs du rond lumineux :
--   lighten : mélange de la couleur avec du blanc (0,35 par défaut, 0 = couleur pure) ;
--   labelOn / labelOffset : pièce qui porte le nom flottant, et sa hauteur (par défaut : le
--   rond, 7 studs au-dessus). Utile quand le nom cacherait le bâtiment vu depuis le rond.
type PadOptions = { lighten: number?, labelOn: BasePart?, labelOffset: Vector3? }

-- Rond lumineux posé au sol (avec son nom au-dessus) : on s'y place et on appuie sur E pour
-- ouvrir la fenêtre `panel` (le client lit l'attribut "OpenPanel" du ProximityPrompt).
local function panelPad(
	k: Kit,
	cf: CFrame,
	color: Color3,
	title: string,
	panel: string,
	actionText: string,
	options: PadOptions?
)
	local lighten = if options and options.lighten then options.lighten else 0.35
	local tint = color:Lerp(WHITE, lighten)
	local pad = TownModels.pad(k, cf, 10, tint)
	Build.particles(pad, color:Lerp(WHITE, 0.5), {
		Rate = 6,
		EmissionDirection = Enum.NormalId.Right,
		Speed = NumberRange.new(1, 2),
		Lifetime = NumberRange.new(1, 1.5),
	})
	-- Nom en 2 lignes au-dessus du rond : le titre en couleur, puis une petite astuce.
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(240, 62)
	billboard.StudsOffset = if options and options.labelOffset
		then options.labelOffset
		else Vector3.new(0, 7, 0)
	billboard.MaxDistance = 80
	billboard.LightInfluence = 0
	billboard.Parent = if options and options.labelOn then options.labelOn else pad
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.fromScale(1, 0.6)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.FredokaOne
	titleLabel.TextScaled = true
	titleLabel.TextColor3 = color:Lerp(WHITE, 0.25)
	titleLabel.Text = string.upper(string.sub(title, 1, 1)) .. string.lower(string.sub(title, 2))
	titleLabel.Parent = billboard
	local titleStroke = Instance.new("UIStroke")
	titleStroke.Color = rgb(45, 30, 70)
	titleStroke.Thickness = 3
	titleStroke.Parent = titleLabel
	local hint = Instance.new("TextLabel")
	hint.Position = UDim2.fromScale(0, 0.6)
	hint.Size = UDim2.fromScale(1, 0.4)
	hint.BackgroundTransparency = 1
	hint.Font = Enum.Font.FredokaOne
	hint.TextScaled = true
	hint.TextColor3 = WHITE
	hint.Text = HINTS[panel] or ""
	hint.Parent = billboard
	local hintStroke = Instance.new("UIStroke")
	hintStroke.Color = rgb(45, 30, 70)
	hintStroke.Thickness = 2
	hintStroke.Parent = hint
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = title
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("OpenPanel", panel)
	prompt.Parent = pad
end

------------------------------------------------------------------------
-- Pièces communes aux boutiques
------------------------------------------------------------------------

-- Auvent rayé avec un bord en festons, tourné vers -Z. n = nombre de bandes.
local function awning(k: Kit, w: number, d: number, n: number, color: Color3, cf: CFrame)
	local stripe = w / n
	for i = 0, n - 1 do
		local c = if i % 2 == 0 then color else WHITE
		local x = (i - (n - 1) / 2) * stripe
		k:group(cf * at(x, 0, 0), function()
			k:box(c, stripe, 0.5, d, at(0, 0, -d / 2 + 0.2, -18, 0, 0), HARD)
			k:oval(
				c,
				stripe * 0.96,
				stripe * 0.9,
				0.7,
				at(0, -d * 0.155 - 0.35 - stripe * 0.15, -d * 0.96, -6, 0, 0)
			)
		end)
	end
end

-- Fenêtre carrée avec volets, croisillons et bac à fleurs, tournée vers -Z.
local function window(k: Kit, w: number, h: number, frame: Color3, cf: CFrame)
	k:group(cf, function()
		k:box(frame, w + 1, h + 1, 0.5, at(0, 0, 0), WOOD)
		k:box(rgb(255, 232, 160), w, h, 0.7, at(0, 0, 0), NEON)
		k:box(frame, 0.4, h, 0.9, at(0, 0, 0), WOOD)
		k:box(frame, w, 0.4, 0.86, at(0, 0, 0), WOOD)
		k:box(frame, w + 1.4, 1, 1.5, at(0, -h / 2 - 0.9, -0.5), WOOD)
		for i = -1, 1 do
			local c = ({ rgb(255, 120, 160), rgb(255, 220, 90), rgb(180, 140, 255) })[i + 2]
			k:ball(c, 1.15, at(i * w * 0.32, -h / 2 - 0.1, -0.6))
		end
	end)
end

-- Enseigne ronde bordée d'ampoules avec le nom de la boutique (posée sur le toit).
local function shopSign(k: Kit, title: string, color: Color3, cf: CFrame)
	k:group(cf, function()
		k:disc(GOLD, 12, 1, at(0, 0, 0), METAL)
		k:disc(color, 10.4, 1.3, at(0, 0, 0))
		k:disc(light(color, 0.35), 8.4, 1.42, at(0, 0, 0))
		for i = 0, 9 do
			local a = math.rad(i * 36 + 18)
			k:ball(BULB, 0.8, at(math.cos(a) * 5.6, math.sin(a) * 5.6, -0.5), NEON)
		end
		k:box(GOLD, 13.4, 3.7, 0.7, at(0, 0, -0.75), METAL)
		local sign = k:box(dark(color, 0.45), 12.6, 2.9, 0.4, at(0, 0, -1.05), SOFT)
		Build.label(sign, title, { Enum.NormalId.Front }, rgb(255, 246, 205), rgb(60, 25, 50))
	end)
end

-- Porte à deux battants avec un cadre, des vitres et deux lanternes, tournée vers -Z.
local function door(k: Kit, color: Color3, frame: Color3, cf: CFrame)
	k:group(cf, function()
		k:box(frame, 7, 8.4, 0.8, at(0, 4.2, 0), WOOD_HARD)
		for _, side in { -1, 1 } do
			k:box(color, 2.8, 7.4, 1.1, at(side * 1.45, 3.8, 0), HARD)
			k:box(rgb(255, 232, 160), 1.8, 2.8, 1.3, at(side * 1.45, 5.4, 0), NEON)
			k:ball(GOLD, 0.6, at(side * 0.5, 3.4, -0.75), METAL)
			k:cyl(frame, 0.4, 1.8, at(side * 4.4, 7.4, -0.5, 60, 0, 0), WOOD)
			k:gem(rgb(255, 224, 120), 1.2, at(side * 4.4, 6.8, -1.2))
		end
		k:box(rgb(214, 196, 170), 8.6, 0.5, 3, at(0, 0.1, -1.6), STONE)
	end)
end

------------------------------------------------------------------------
-- Boutiques : SHOP, UPGRADES et MY PETS
------------------------------------------------------------------------

-- SHOP : toit rayé, cadeaux, sac de courses et panier de fruits.
local function dressShop(k: Kit, roof: Color3)
	for i = -4, 4 do
		k:tri(if i % 2 == 0 then roof else WHITE, 24.6, 8.6, 2.12, at(0, 13, i * 2.12), HARD)
	end
	k:box(GOLD, 1.4, 1, 20, at(0, 21.8, 0), GOLD_HARD)
	local function gift(cf: CFrame, s: number, c: Color3, ribbon: Color3)
		k:group(cf, function()
			k:box(c, s, s * 0.86, s, at(0, s * 0.43, 0), HARD)
			k:box(light(c, 0.2), s * 1.12, s * 0.24, s * 1.12, at(0, s * 0.92, 0), HARD)
			k:box(ribbon, s * 0.24, s * 1.06, s * 1.16, at(0, s * 0.54, 0))
			k:box(ribbon, s * 1.16, s * 1.08, s * 0.24, at(0, s * 0.54, 0))
			for _, side in { -1, 1 } do
				k:oval(
					ribbon,
					s * 0.5,
					s * 0.3,
					s * 0.22,
					at(side * s * 0.24, s * 1.2, 0, 0, 0, side * 26)
				)
			end
		end)
	end
	gift(at(8.6, 1, -10.6, 0, 16, 0), 3, rgb(255, 96, 130), rgb(255, 230, 110))
	gift(at(10, 1, -7.8, 0, -20, 0), 2.2, rgb(90, 170, 255), WHITE)
	gift(at(8.8, 3.9, -10.5, 0, 40, 0), 1.7, rgb(170, 110, 255), rgb(255, 230, 110))
	-- Grand sac de courses avec une étoile.
	k:group(at(-8.8, 1, -10.6, 0, -14, 0), function()
		k:box(WHITE, 3.8, 4.4, 2.2, at(0, 2.2, 0), HARD)
		k:box(roof, 3.86, 1.2, 2.26, at(0, 1, 0), SOFT)
		k:star(rgb(255, 206, 70), 2.2, 0.3, at(0, 2.8, -1.16))
		for _, z in { -0.7, 0.7 } do
			k:tube(
				{ dark(roof, 0.2) },
				{ 0.14, 0.14, 0.14, 0.14 },
				3.4,
				180,
				at(-0.8, 4, z, 0, 90, 0)
			)
		end
	end)
end

-- UPGRADES : atelier au toit en pente, engrenages, grande flèche vers le haut et cheminée.
local function dressUpgrades(k: Kit, roof: Color3)
	k:wedge(roof, 23, 6.6, 19, at(0, 16.3, 0), HARD)
	k:box(light(roof, 0.25), 23.6, 0.8, 2, at(0, 19.6, 8.8), HARD)
	for i = -1, 1 do
		k:box(light(roof, 0.35), 1.4, 0.5, 19.6, at(i * 8, 16.6, -0.1, -19.2, 0, 0), SOFT)
	end
	local iron = rgb(120, 126, 150)
	local function gear(cf: CFrame, d: number, c: Color3)
		k:group(cf, function()
			k:disc(c, d, 0.9, at(0, 0, 0), METAL)
			for i = 0, 3 do
				k:box(c, d * 1.26, d * 0.2, 0.8, at(0, 0, 0, 0, 0, i * 45), METAL)
			end
			k:disc(dark(c, 0.35), d * 0.5, 1.02, at(0, 0, 0), METAL)
			k:disc(light(c, 0.4), d * 0.2, 1.2, at(0, 0, 0), METAL)
		end)
	end
	gear(at(7.8, 10.6, -8.6), 3.6, GOLD)
	gear(at(-8, 10.8, -8.6, 0, 0, 12), 3, iron)
	-- Cheminée en briques et sa fumée.
	k:box(rgb(190, 96, 78), 3, 8, 3, at(-7, 20, 4), HARD)
	k:box(rgb(230, 214, 196), 3.7, 1, 3.7, at(-7, 24, 4), HARD)
	for i = 0, 2 do
		k:ball(rgb(240, 242, 250), 2 + i * 0.7, at(-7 - i * 0.9, 26 + i * 2, 4 + i * 0.6), {
			smooth = true,
		})
	end
	-- Flèche « plus fort » qui monte, sur un poteau.
	k:group(at(9.2, 1, -11), function()
		k:cyl(iron, 3, 0.8, at(0, 0.4, 0), HARD)
		k:cyl(iron, 0.7, 3.4, at(0, 2, 0), HARD)
		k:box(rgb(96, 226, 110), 1.5, 2.6, 0.8, at(0, 4.6, 0), NEON)
		k:tri(rgb(96, 226, 110), 3.8, 2.4, 0.84, at(0, 5.8, 0), NEON)
	end)
	-- Enclume, marteau et caisse à outils.
	k:group(at(-9, 1, -11, 0, 20, 0), function()
		k:cyl(rgb(150, 100, 64), 2.6, 1.8, at(0, 0.9, 0), WOOD_HARD)
		k:box(iron, 1.7, 0.9, 1.3, at(0, 2.2, 0), GOLD_HARD)
		k:box(light(iron, 0.15), 3.4, 0.9, 1.7, at(0, 3, 0), GOLD_HARD)
		k:oval(light(iron, 0.15), 2, 0.8, 1, at(-1.9, 3.05, 0), METAL)
		k:cyl(rgb(170, 112, 70), 0.36, 3, at(0.4, 3.75, 0, 0, 24, 84), WOOD)
		k:box(dark(iron, 0.2), 0.9, 0.9, 1.9, at(-1, 3.95, 0.6, 0, 24, 0), METAL)
	end)
end

-- MY PETS : maison ronde avec des oreilles, une patte, un os et une gamelle.
local function dressPets(k: Kit, roof: Color3)
	k:oval(roof, 25, 15, 21, at(0, 12.4, 0), HARD)
	k:oval(light(roof, 0.16), 19, 6, 15.4, at(0, 18, 0.4), SOFT)
	for _, side in { -1, 1 } do
		k:group(at(side * 7.4, 16.6, -1.4, 0, 0, side * 22), function()
			k:tri(roof, 8.4, 8.6, 3.4, at(0, 0, 0), HARD)
			k:tri(rgb(255, 214, 232), 5, 5.4, 3.8, at(0, 1.2, 0), SOFT)
		end)
	end
	-- Patte sur le côté de la porte et cœurs.
	for _, side in { -1, 1 } do
		k:group(at(side * 9.6, 10.4, -8.4), function()
			k:oval(WHITE, 1.7, 1.4, 0.5, at(0, -0.4, 0))
			for i = -1, 1 do
				k:oval(
					WHITE,
					0.62,
					0.8,
					0.44,
					at(i * 0.72, 0.62 - math.abs(i) * 0.2, 0, 0, 0, -i * 16)
				)
			end
		end)
	end
	-- Niche, gamelle, os et balle.
	k:group(at(-9.2, 1, -11, 0, -16, 0), function()
		k:box(rgb(255, 238, 214), 3.8, 2.8, 3.4, at(0, 1.4, 0), HARD)
		k:tri(roof, 5, 2.2, 4, at(0, 2.8, 0), HARD)
		k:disc(rgb(90, 56, 70), 2.2, 0.3, at(0, 1.5, -1.7))
		k:box(rgb(90, 56, 70), 2.2, 1.5, 0.34, at(0, 0.75, -1.7))
	end)
	k:group(at(8.8, 1, -11), function()
		k:cyl(rgb(90, 180, 255), 2.8, 1, at(0, 0.5, 0), HARD)
		k:oval(rgb(176, 112, 66), 2.3, 1, 2.3, at(0, 1, 0))
		k:cyl(WHITE, 0.5, 2, at(0.2, 1.9, 0, 0, 0, 62))
		for _, side in { -1, 1 } do
			for _, up in { -0.3, 0.3 } do
				k:ball(WHITE, 0.74, at(0.2, 1.9, 0, 0, 0, 62) * at(up, side, 0))
			end
		end
		k:ball(rgb(255, 214, 70), 1.7, at(2.8, 0.85, 0.6))
		k:cyl(WHITE, 1.74, 0.3, at(2.8, 0.85, 0.6, 30, 0, 20))
	end)
end

local DRESS: { [string]: (Kit, Color3) -> () } = {
	shop = dressShop,
	upgrades = dressUpgrades,
	pets = dressPets,
}

-- Bâtiment de la place. Toucher E devant la porte ouvre la fenêtre `panel`.
function TownModels.shop(
	position: Vector3,
	lookAt: Vector3,
	title: string,
	panel: string,
	wall: Color3,
	roof: Color3,
	parent: Instance
)
	local k = start(`Batiment_{panel}`, parent, facing(position, lookAt))
	local beam = rgb(146, 98, 62)
	local rock = rgb(206, 190, 168)
	k:box(rock, 24, 1, 24, at(0, 0.5, -2), STONE)
	k:box(wall, 20, 12, 16, at(0, 7, 0), HARD)
	-- Bas des murs en pierre, haut en bois, poteaux d'angle.
	k:box(dark(wall, 0.18), 20.6, 2.6, 16.6, at(0, 2.2, 0), HARD)
	k:box(beam, 20.8, 0.9, 16.8, at(0, 12.7, 0), WOOD)
	for _, x in { -10, 10 } do
		for _, z in { -8, 8 } do
			k:cyl(beam, 1.7, 12.4, at(x, 7, z), WOOD_HARD)
		end
	end
	local draw = DRESS[panel]
	if draw then
		draw(k, roof)
	end
	door(k, roof, beam, at(0, 1, -8.2))
	for _, x in { -6.9, 6.9 } do
		window(k, 3.4, 3.2, beam, at(x, 7, -8.3))
	end
	for _, side in { -1, 1 } do
		window(k, 4.4, 3.4, beam, at(side * 10.2, 7.4, 1, 0, side * -90, 0))
	end
	awning(k, 19, 4.2, 7, roof, at(0, 12, -8))
	shopSign(k, title, roof, at(0, 18.6, -10.4))
	for _, x in { -3.6, 3.6 } do
		k:cyl(GOLD, 0.8, 6, at(x, 13.6, -9.8, 20, 0, 0), METAL)
	end
	-- Tapis d'entrée et rond lumineux : on s'y place et on appuie sur E.
	k:box(roof, 5.4, 0.16, 4.4, at(0, 1.04, -11.7), SOFT)
	panelPad(k, at(0, 0.95, -20), roof, title, panel, "Enter")
end

------------------------------------------------------------------------
-- Machine de fusion (place de la ville) : 10 pets identiques = 1 pet du niveau au-dessus.
-- Un chaudron à hublots coiffé d'un dôme de verre (potion lumineuse et tourbillon), deux
-- tubes sur les côtés, les 4 niveaux en boules lumineuses devant et une enseigne.
------------------------------------------------------------------------

function TownModels.fusionMachine(position: Vector3, lookAt: Vector3, parent: Instance)
	local k = start("MachineFusion", parent, facing(position, lookAt))
	local purple = rgb(134, 84, 226)
	local night = rgb(66, 42, 126)
	local pink = rgb(255, 110, 210)
	local cyan = rgb(90, 220, 255)
	-- Socle à marches, bordé d'or et de boulons.
	k:cyl(night, 25, 1.2, at(0, 0.9, 0), HARD)
	k:cyl(GOLD, 22.6, 0.6, at(0, 1.7, 0), GOLD_HARD)
	k:cyl(light(night, 0.1), 21, 0.7, at(0, 1.9, 0), HARD)
	around(12, 11.7, 1.6, function(cf, i)
		k:ball(if i % 2 == 0 then pink else cyan, 0.9, cf, NEON)
	end)
	-- Chaudron : ventre rond, bandes dorées, pieds et hublots.
	k:oval(purple, 14.4, 11, 14.4, at(0, 6.4, 0), HARD)
	k:cyl(dark(purple, 0.14), 11.6, 7.6, at(0, 6, 0), HARD)
	k:cyl(GOLD, 14.7, 0.9, at(0, 6.4, 0), METAL)
	k:cyl(GOLD, 12.6, 1.2, at(0, 10.4, 0), GOLD_HARD)
	k:cyl(night, 11.4, 1, at(0, 10.9, 0), HARD)
	around(4, 5.6, 2.8, function(cf)
		k:oval(GOLD, 3, 3.4, 3, cf, GOLD_HARD)
	end, 45)
	for _, side in { -1, 1 } do
		k:group(at(0, 6.9, 0, 0, side * 52, 0) * at(0, 0, -7), function()
			k:disc(GOLD, 3.6, 1, at(0, 0, 0), METAL)
			k:disc(cyan, 2.7, 1.3, at(0, 0, 0), NEON)
			k:ball(WHITE, 0.6, at(-0.5, 0.6, -0.6), NEON)
		end)
	end
	-- Dôme de verre tenu par quatre griffes, avec la potion lumineuse dedans.
	k:ball(
		rgb(196, 240, 255),
		11,
		at(0, 12, 0),
		{ glass = true, alpha = 0.5, shine = 0.2, solid = true }
	)
	local potion = k:ball(pink, 5.4, at(0, 11.4, 0), NEON)
	k:oval(light(pink, 0.4), 3.4, 2.4, 3.4, at(0.6, 13.4, 0), NEON)
	Build.light(potion, pink, 24, 2)
	Build.particles(potion, rgb(255, 190, 240), {
		Rate = 10,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(1.5, 3),
		Lifetime = NumberRange.new(0.8, 1.4),
		SpreadAngle = Vector2.new(35, 35),
	})
	around(4, 5.3, 12.4, function(cf)
		k:oval(GOLD, 0.9, 6.4, 1.1, cf * at(0, -0.4, 0.1, 10, 0, 0), METAL)
	end, 45)
	k:cyl(GOLD, 4.4, 0.9, at(0, 17.2, 0), METAL)
	-- Tourbillon de boules (couleurs des niveaux) qui tourne dans le dôme.
	local swirl = Sculpt.model("Tourbillon", k.parent)
	k:into(swirl, function()
		swirl.PrimaryPart = ghost(k, at(0, 12.6, 0))
		for i = 0, 7 do
			local tierInfo = GameData.PetTiers[i % 4 + 1]
			local color = if tierInfo then tierInfo.color else BULB
			local cf = at(0, 0, 0, 0, i * 45, 0) * at(0, 10.4 + i * 0.5, -3.6)
			k:ball(color, 1, cf, NEON)
			k:oval(light(color, 0.4), 1.8, 0.4, 0.4, cf * at(-1, 0, 0.2, 0, 14, 0), NEON)
		end
	end)
	Build.spin(swirl, 1.6)
	-- Deux tubes de verre sur les côtés : liquide doré à gauche, bleu à droite.
	for _, side in { -1, 1 } do
		local color = if side < 0 then rgb(255, 206, 84) else cyan
		k:group(at(side * 9.6, 0, 0), function()
			k:cyl(GOLD, 4.8, 1, at(0, 2.6, 0), GOLD_HARD)
			k:cyl(rgb(204, 240, 255), 3.8, 7.4, at(0, 6.6, 0), {
				glass = true,
				alpha = 0.5,
				solid = true,
			})
			k:cyl(color, 2.9, 5, at(0, 5.5, 0), NEON)
			for i, y in { 5, 6.8, 8.6 } do
				k:ball(WHITE, 0.7, at((i % 2) * 1 - 0.5, y, -1.3), NEON)
			end
			k:cyl(GOLD, 4.8, 1, at(0, 10.6, 0), GOLD_HARD)
			k:cyl(purple, 3.4, 1.4, at(0, 11.6, 0), HARD)
			-- Mât de l'enseigne, au-dessus du tube.
			k:cyl(GOLD, 0.9, 7.4, at(0, 15.6, 0), GOLD_HARD)
			for i = 0, 2 do
				k:cyl(if i == 1 then pink else cyan, 1.7, 0.5, at(0, 13.6 + i * 1.3, 0), NEON)
			end
		end)
		-- Tuyau coudé entre le tube et le chaudron.
		k:tube(
			{ GOLD },
			{ 0.75, 0.75, 0.75, 0.75 },
			5,
			90,
			at(side * 6, 7.6, 0, 0, side * -90, 0),
			METAL
		)
	end
	-- Pupitre : les 4 niveaux de fusion en boules lumineuses, de gauche à droite.
	k:box(night, 9, 3, 2.6, at(0, 4.4, -6.9, -14, 0, 0), HARD)
	k:box(GOLD, 9.6, 0.6, 3, at(0, 5.9, -6.7, -14, 0, 0), METAL)
	for tier = 1, 4 do
		local tierInfo = GameData.PetTiers[tier]
		local x = -3 + (tier - 1) * 2
		k:disc(GOLD, 1.7, 0.5, at(x, 4.4, -8.2, -14, 0, 0), METAL)
		k:ball(if tierInfo then tierInfo.color else BULB, 1.3, at(x, 4.4, -8.4), NEON)
	end
	-- Enseigne à ampoules entre les deux mâts.
	k:box(GOLD, 21, 4.6, 0.7, at(0, 21, 0), METAL)
	local board = k:box(purple, 20, 3.6, 1, at(0, 21, 0), HARD)
	Build.label(
		board,
		"FUSION MACHINE",
		{ Enum.NormalId.Front, Enum.NormalId.Back },
		BULB,
		rgb(90, 20, 90)
	)
	for i = 0, 10 do
		for _, y in { 19, 23 } do
			k:oval(BULB, 0.7, 0.7, 1.4, at(-9.6 + i * 1.92, y, 0), NEON)
		end
	end
	k:star(rgb(255, 226, 110), 4, 0.8, at(0, 25.2, 0), NEON)
	-- Rond lumineux rose vif devant la machine (vers le centre de la ville). Son nom flotte
	-- au-dessus de l'enseigne : au-dessus du rond, il cachait l'avant de la cuve.
	panelPad(k, at(0, 0.95, -19.5), rgb(235, 40, 165), "FUSION MACHINE", "fuse", "Fuse", {
		lighten = 0,
		labelOn = board,
		labelOffset = Vector3.new(0, 6, 0),
	})
end

------------------------------------------------------------------------
-- Boutique des traînées (demande de Nephos du 21/12 : « un shop de trail au spawn ») : un
-- petit stand à auvent rayé près du point d'apparition, avec des bocaux de couleurs et trois
-- rubans qui tournent au-dessus. Le rond devant ouvre la fenêtre « Trail Shop ».
------------------------------------------------------------------------

function TownModels.trailStand(position: Vector3, lookAt: Vector3, parent: Instance)
	local k = start("BoutiqueTrainees", parent, facing(position, lookAt))
	local wood = rgb(158, 102, 64)
	local violet = rgb(170, 90, 255)
	local colors = { rgb(255, 80, 120), rgb(80, 220, 255), rgb(255, 220, 60) }
	-- Comptoir en planches, frise en zigzag et plateau.
	k:box(rgb(255, 244, 230), 12, 3, 3, at(0, 2.3, 0), HARD)
	k:box(dark(violet, 0.3), 12.4, 0.8, 3.4, at(0, 1.1, 0), HARD)
	for i = -3, 3 do
		k:tri(
			if i % 2 == 0 then violet else colors[2],
			1.7,
			1.6,
			0.3,
			at(i * 1.7, 3.6, -1.55, 0, 0, 180)
		)
	end
	k:box(wood, 13, 0.6, 4, at(0, 4.1, 0), PLANKS)
	-- Bocaux de couleurs sur le comptoir, étagère derrière.
	for i, c in colors do
		k:group(at(-3.8 + (i - 1) * 3.8, 4.4, -0.2), function()
			k:cyl(c, 1.3, 1.6, at(0, 0.9, 0), NEON)
			k:cyl(rgb(220, 240, 255), 1.7, 2.1, at(0, 1.05, 0), { glass = true, alpha = 0.55 })
			k:cyl(GOLD, 1.5, 0.5, at(0, 2.3, 0), METAL)
			k:ball(light(c, 0.4), 0.8, at(0, 2.8, 0))
		end)
	end
	k:box(wood, 11.4, 0.5, 1.4, at(0, 7, 1.9), WOOD)
	for i = 0, 4 do
		local c = ({ rgb(150, 255, 120), colors[1], colors[2], violet, colors[3] })[i + 1]
		k:oval(c, 1.4, 1.5, 1.2, at(-4 + i * 2, 7.9, 1.8), if i % 2 == 0 then NEON else SOFT)
	end
	-- Poteaux torsadés et auvent rayé (violet et blanc).
	for _, x in { -6, 6 } do
		for _, z in { -1.4, 2 } do
			k:cyl(wood, 0.8, if z < 0 then 9 else 9.6, at(x, 5.2, z), WOOD_HARD)
		end
		for i = 0, 2 do
			k:cyl(violet, 1.1, 0.4, at(x, 5.6 + i * 1.2, -1.4))
		end
	end
	awning(k, 14.4, 6.4, 7, violet, at(0, 10.2, 2.4))
	-- Enseigne « TRAILS » avec une comète.
	k:box(GOLD, 10, 3, 0.7, at(0, 12, 1.6), METAL)
	local sign = k:box(rgb(74, 46, 134), 9.2, 2.2, 1, at(0, 12, 1.6), HARD)
	Build.label(sign, "TRAILS", { Enum.NormalId.Front, Enum.NormalId.Back }, rgb(255, 230, 120))
	for _, side in { -1, 1 } do
		k:cyl(wood, 0.6, 2, at(side * 3.6, 10.2, 1.8), WOOD)
		k:star(rgb(255, 226, 90), 2.2, 0.5, at(side * 5.4, 12.6, 1.4, 0, 0, side * 14), NEON)
	end
	-- Trois rubans de couleur qui tournent au-dessus (comme des traînées).
	local ribbons = Sculpt.model("Rubans", k.parent)
	k:into(ribbons, function()
		ribbons.PrimaryPart = ghost(k, at(0, 15.5, 1.6))
		for n, color in colors do
			for i = 0, 5 do
				local cf = at(0, 15.2 + n * 0.8, 1.6, 0, n * 120 + i * 22, 0)
				local size = 1.5 - i * 0.2
				k:oval(color, 1.9, size * 0.5, size, cf * at(0, i * -0.16, -3), NEON)
			end
			k:star(
				light(color, 0.4),
				1.7,
				0.4,
				at(0, 15.3 + n * 0.8, 1.6, 0, n * 120 - 16, 0) * at(0, 0, -3),
				NEON
			)
		end
	end)
	Build.spin(ribbons, 0.8)
	-- Au-dessus du sol de la place (à 0,83) : à 0,2, le rond était caché dessous (21/12).
	panelPad(k, at(0, 0.95, -7.6), violet, "Trail Shop", "trails", "Open", {
		lighten = 0, -- violet franc : éclairci, il paraissait blanc (21/12)
	})
end

------------------------------------------------------------------------
-- Nid du phénix (carte blanche du 29/12) : un grand phénix qui ouvre ses ailes au-dessus de son
-- nid en feu. Le rond devant ouvre la fenêtre « Rebirth ».
------------------------------------------------------------------------

function TownModels.phoenixNest(position: Vector3, lookAt: Vector3, parent: Instance)
	local k = start("NidDuPhenix", parent, facing(position, lookAt))
	local rock, ember = rgb(92, 70, 96), rgb(255, 120, 40)
	local red, orange, yellow = rgb(255, 78, 54), rgb(255, 150, 44), rgb(255, 222, 100)
	-- Socle rond en pierre, bordé d'or, avec des braises tout autour.
	k:cyl(dark(rock, 0.2), 24, 1.2, at(0, 0.9, 0), STONE)
	k:cyl(GOLD, 21.4, 0.7, at(0, 1.7, 0), GOLD_HARD)
	k:cyl(rock, 19.8, 1.4, at(0, 2.2, 0), STONE)
	around(10, 11, 1.65, function(cf, i)
		k:ball(if i % 2 == 0 then ember else yellow, 1, cf, NEON)
	end, 18)
	-- Le nid : des branches croisées et des braises qui brillent entre elles.
	k:cyl(ember, 12.6, 1.6, at(0, 3.6, 0), NEON)
	around(14, 6.5, 3.9, function(cf, i)
		local wood = if i % 2 == 0 then rgb(120, 76, 52) else rgb(92, 58, 44)
		local tilt = if i % 2 == 0 then 16 else -14
		k:cyl(wood, 1.3, 6.2, cf * at(0, (i % 3) * 0.35, 0, 0, 0, 90 + tilt), WOOD_HARD)
	end)
	around(8, 6.1, 5.3, function(cf, i)
		local wood = if i % 2 == 0 then rgb(146, 96, 62) else rgb(108, 68, 48)
		k:cyl(wood, 1, 5.4, cf * at(0, 0, 0, 8, 0, 90 - 20 + (i % 2) * 40), WOOD_HARD)
	end, 11)
	around(6, 4.6, 4.2, function(cf, i)
		k:flame(if i % 2 == 0 then 3.4 else 2.6, cf)
	end, 30)

	-- Le phénix : corps, ventre, tête et bec.
	k:oval(orange, 7.4, 9.6, 6.8, at(0, 10.4, 0.4), HARD)
	k:oval(yellow, 5, 6.6, 3, at(0, 9.8, -2.2))
	for row = 0, 2 do
		for i = -1, 1 do
			if row ~= 1 or i ~= 0 then
				k:oval(
					rgb(255, 188, 70),
					1.5,
					0.9,
					0.5,
					at(
						i * 1.25,
						11.4 - row * 1.5,
						-3.62 + math.abs(i) * 0.2 + row * 0.1,
						0,
						i * 16,
						0
					)
				)
			end
		end
	end
	k:oval(orange, 4.4, 4, 4.4, at(0, 15.4, -0.3))
	k:ball(orange, 6.2, at(0, 18.4, -0.6), HARD)
	k:oval(yellow, 4.6, 2.6, 1.6, at(0, 17.2, -2.9))
	k:cone(rgb(255, 196, 40), 1.9, 2.4, at(0, 17.7, -3.4, -98, 0, 0), 5, METAL)
	k:eyes(1.5, 1.5, at(0, 19, -3.35))
	for _, side in { -1, 1 } do
		k:oval(rgb(255, 128, 120), 1.1, 0.7, 0.4, at(side * 2.2, 17.8, -3, 0, side * -34, 0))
	end
	-- La crête : trois plumes de feu.
	for i = -1, 1 do
		local cf = at(i * 1.1, 21, 0.4, 14, 0, i * -20)
		k:oval(red, 1.5, 5 - math.abs(i) * 1.2, 1.3, cf * at(0, 1.4, 0), NEON)
		k:ball(yellow, 0.9, cf * at(0, 3.9 - math.abs(i) * 0.7, -0.1), NEON)
	end

	-- Les ailes : trois rangées de plumes en éventail, de la plus grande à la plus petite.
	for _, side in { -1, 1 } do
		k:group(at(side * 3, 13, 0.8, 0, side * 14, 0), function()
			for i = 0, 5 do
				local turn = 14 + i * 21
				local length = 13.4 - math.abs(i - 1.5) * 1.3
				local feather = at(0, 0, 0.9 + i * 0.12, 0, 0, side * -turn)
				k:oval(red, 2.9, length, 1, feather * at(0, length / 2 + 0.6, 0))
				k:oval(yellow, 1.3, 2.6, 1.14, feather * at(0, length - 0.6, 0), NEON)
			end
			for i = 0, 4 do
				local feather = at(0, 0, 0.1 + i * 0.1, 0, 0, side * -(22 + i * 22))
				local length = 9 - math.abs(i - 1.5) * 0.9
				k:oval(orange, 2.6, length, 1, feather * at(0, length / 2 + 0.4, 0))
			end
			for i = 0, 3 do
				local feather = at(0, 0, -0.6 + i * 0.1, 0, 0, side * -(28 + i * 25))
				k:oval(yellow, 2.2, 5.2, 1, feather * at(0, 2.8, 0))
			end
			k:ball(orange, 4, at(0, 0, 0))
		end)
	end

	-- La queue : de longues plumes qui retombent derrière le nid, le bout en feu.
	for i = -2, 2 do
		local tip = k:tube(
			{ red, orange },
			{ 1.1, 1.1, 1, 0.9, 0.8 },
			12 - math.abs(i) * 1.2,
			100,
			at(i * 1.1, 7.6, 3.4, 52, 0, 0) * at(0, 0, 0, 0, 0, i * -17)
		)
		k:ball(yellow, 1.8, tip, NEON)
	end

	-- Des œufs dans le nid, et deux vasques de feu sur les côtés.
	for _, side in { -1, 1 } do
		k:oval(rgb(214, 52, 74), 2.4, 3, 2.4, at(side * 3.2, 6, -3.9, 0, 0, side * -12))
		for i = 0, 2 do
			k:tri(yellow, 0.9, 0.9, 0.3, at(side * 3.2 + (i - 1) * 0.72, 5.5, -5.05), NEON)
		end
		k:group(at(side * 9.8, 2.6, -5.6), function()
			k:cyl(GOLD, 2.8, 0.8, at(0, 0.6, 0), GOLD_HARD)
			k:cyl(rock, 1.7, 4.4, at(0, 3, 0), STONE)
			k:cyl(GOLD, 4.2, 1.1, at(0, 5.6, 0), GOLD_HARD)
			k:cyl(ember, 3.4, 0.4, at(0, 6.1, 0), NEON)
			k:flame(4.6, at(0, 6, 0))
		end)
	end
	local fire = ghost(k, at(0, 7, -2))
	Build.light(fire, ember, 28, 1.6)
	Build.particles(fire, yellow, {
		Rate = 9,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(3, 7),
		Lifetime = NumberRange.new(1.4, 2.4),
		SpreadAngle = Vector2.new(50, 50),
	})
	-- Des petites flammes qui tournent autour de lui.
	local orbit = Sculpt.model("Flammes", k.parent)
	k:into(orbit, function()
		orbit.PrimaryPart = ghost(k, at(0, 14, 0))
		for i = 0, 4 do
			local cf = at(0, 0, 0, 0, i * 72, 0) * at(0, 8 + (i % 3) * 2.4, -12.4)
			k:ball(if i % 2 == 0 then yellow else ember, 1.1, cf, NEON)
			k:oval(red, 2.2, 0.6, 0.6, cf * at(-1.1, 0, 0.2, 0, 10, 0), NEON)
		end
	end)
	Build.spin(orbit, 0.7)
	-- La plaque « REBIRTH » au pied du socle.
	k:box(GOLD, 11.4, 3.2, 0.9, at(0, 3.4, -9.6, 12, 0, 0), METAL)
	local sign = k:box(rgb(120, 34, 54), 10.6, 2.4, 1.2, at(0, 3.4, -9.6, 12, 0, 0), HARD)
	Build.label(sign, "REBIRTH", { Enum.NormalId.Front }, rgb(255, 230, 120))
	panelPad(k, at(0, 0.95, -18.4), rgb(255, 96, 40), "REBIRTH", "rebirth", "Open", {
		lighten = 0,
	})
end

------------------------------------------------------------------------
-- Fontaine de la place : trois vasques et, tout en haut, un coffre au trésor ouvert.
------------------------------------------------------------------------

function TownModels.fountain(position: Vector3, parent: Instance)
	local k = start("Fontaine", parent, CFrame.new(position))
	local stone = rgb(214, 218, 232)
	local shade = rgb(168, 174, 200)
	local blue = rgb(96, 200, 255)
	k:cyl(shade, 21, 0.8, at(0, 1.1, 0), HARD)
	k:cyl(stone, 18.4, 2.4, at(0, 1.9, 0), HARD)
	k:ring({ stone, light(stone, 0.5) }, 8.7, 1.5, 0.7, 14, at(0, 3.3, 0), HARD)
	k:cyl(blue, 16.6, 0.5, at(0, 2.95, 0), WATER)
	k:cyl(light(blue, 0.5), 9, 0.52, at(0, 2.96, 0), WATER)
	-- Bornes dorées autour du bassin.
	around(8, 9.3, 2, function(cf, i)
		k:cyl(shade, 1.7, 3.2, cf, HARD)
		k:ball(
			if i % 2 == 0 then GOLD else rgb(120, 220, 255),
			1.5,
			cf * at(0, 2, 0),
			if i % 2 == 0 then METAL else NEON
		)
	end)
	-- Colonne et vasques.
	k:cyl(stone, 4.4, 4.4, at(0, 5, 0), HARD)
	around(4, 2.2, 4.6, function(cf)
		k:oval(shade, 1.6, 4.6, 1.4, cf)
	end)
	k:oval(stone, 11.4, 3, 11.4, at(0, 7.4, 0), HARD)
	k:cyl(shade, 11.8, 0.8, at(0, 7.9, 0), HARD)
	k:cyl(blue, 10.4, 0.5, at(0, 8.2, 0), WATER)
	k:cyl(stone, 2.8, 3, at(0, 9.6, 0), HARD)
	k:oval(stone, 6.4, 2, 6.4, at(0, 11, 0), HARD)
	k:cyl(shade, 6.7, 0.6, at(0, 11.4, 0), HARD)
	-- Filets d'eau qui retombent.
	around(8, 5.8, 5.6, function(cf)
		k:oval(light(blue, 0.45), 1.2, 5.6, 0.5, cf, { glass = true, alpha = 0.3 })
	end, 22)
	around(6, 3.3, 9.8, function(cf)
		k:oval(light(blue, 0.45), 0.9, 3.4, 0.4, cf, { glass = true, alpha = 0.3 })
	end)
	-- Coffre au trésor ouvert.
	local wood = rgb(176, 108, 62)
	k:box(wood, 4, 2, 2.8, at(0, 12.7, 0), WOOD_HARD)
	k:box(GOLD, 4.2, 0.4, 3, at(0, 13.6, 0), METAL)
	k:box(GOLD, 0.5, 2.1, 3, at(-1.4, 12.7, 0), METAL)
	k:box(GOLD, 0.5, 2.1, 3, at(1.4, 12.7, 0), METAL)
	k:group(at(0, 13.8, 1.4, 62, 0, 0), function()
		k:cyl(wood, 2.8, 4, at(0, 0, -1.3, 0, 0, 90), WOOD)
		k:cyl(GOLD, 3, 0.5, at(-1.4, 0, -1.3, 0, 0, 90), METAL)
		k:cyl(GOLD, 3, 0.5, at(1.4, 0, -1.3, 0, 0, 90), METAL)
	end)
	k:coins(1.3, 8, 1.1, at(0, 13.7, -0.1))
	k:gem(rgb(255, 90, 140), 1, at(-0.9, 14.4, -0.4))
	k:gem(rgb(110, 230, 160), 0.9, at(0.9, 14.5, 0.1))
	local jet = ghost(k, at(0, 14.6, 0))
	Build.particles(jet, rgb(150, 220, 255), {
		Rate = 35,
		Speed = NumberRange.new(9, 12),
		SpreadAngle = Vector2.new(25, 25),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -30, 0),
		Lifetime = NumberRange.new(0.7, 1),
	})
end

-- Pavés de la place : une grande rosace autour de la fontaine et quatre coins de repos (banc
-- et bac à fleurs) à côté des réverbères. floor = hauteur du dessus de la place.
function TownModels.plaza(position: Vector3, floor: number, parent: Instance)
	local k = Sculpt.new(parent, CFrame.new(position + Vector3.new(0, floor, 0)), 1, {
		shine = 0.05,
	})
	local warm, pale = rgb(240, 178, 112), rgb(255, 236, 196)
	-- Rosace : deux cercles et seize rayons, très fins (on marche dessus sans les sentir).
	k:cyl(warm, 46, 0.08, at(0, 0, 0), SOFT)
	k:cyl(pale, 43, 0.16, at(0, 0, 0), SOFT)
	around(16, 16.4, 0, function(cf, i)
		k:box(if i % 2 == 0 then warm else light(warm, 0.35), 1.8, 0.24, 8.4, cf, SOFT)
	end)
	k:cyl(warm, 25, 0.32, at(0, 0, 0), SOFT)
	for i = 0, 3 do
		k:group(at(0, 0, 0, 0, 27 + i * 90, 0) * at(0, 0, -57), function()
			-- Banc (il regarde la fontaine) et bac à fleurs.
			for n, z in { 0.7, -0.1 } do
				k:box(rgb(190, 126, 78), 7, 0.4, 0.7, at(0, 1.7 + n * 0.03, z), PLANKS)
			end
			k:box(rgb(190, 126, 78), 7, 1.4, 0.4, at(0, 3, -0.8, 12, 0, 0), PLANKS)
			for _, x in { -2.8, 2.8 } do
				k:box(rgb(78, 72, 110), 0.5, 1.6, 1.9, at(x, 0.8, 0.1), HARD)
				k:box(rgb(78, 72, 110), 0.5, 2.4, 0.4, at(x, 2.6, -1.08, 12, 0, 0), HARD)
			end
			k:box(rgb(206, 190, 168), 9, 1.8, 3, at(0, 0.9, -3.6), STONE)
			k:box(rgb(120, 82, 58), 8.2, 0.3, 2.2, at(0, 1.8, -3.6), SOFT)
			for n = 0, 4 do
				local c = ({
					rgb(255, 120, 160),
					rgb(255, 214, 80),
					WHITE,
					rgb(176, 136, 255),
					rgb(255, 150, 90),
				})[n + 1]
				local x = -3.2 + n * 1.6
				k:oval(rgb(98, 190, 88), 1.9, 1.5, 1.8, at(x, 2.3, -3.6 + (n % 2) * 0.3))
				k:ball(c, 1.1, at(x + 0.2, 3.1, -3.8 + (n % 2) * 0.5))
			end
		end)
	end
end

------------------------------------------------------------------------
-- Entrée de la route des mondes (liste de Nephos du 15/12 : « entrée à refaire ») : deux
-- tours aux toits pointus, un pont avec « WORLDS », un fanion par monde et un portail qui
-- tourne au-dessus. cframe = milieu du sol sous la porte, l'avant (-Z) regarde la ville.
------------------------------------------------------------------------

function TownModels.worldsGate(cframe: CFrame, colors: { Color3 }, parent: Instance)
	local k = start("PorteDesMondes", parent, cframe)
	local stone = rgb(238, 228, 210)
	local shade = rgb(204, 192, 176)
	local violet = rgb(108, 72, 200)
	local opening = 30 -- largeur du passage (la route fait 12)
	local towerW, towerH = 11, 34
	for _, side in { -1, 1 } do
		k:group(at(side * (opening / 2 + towerW / 2), 0, 0), function()
			k:box(shade, towerW + 3, 2.4, towerW + 3, at(0, 1.2, 0), STONE)
			k:box(stone, towerW, towerH, towerW, at(0, 2 + towerH / 2, 0), HARD)
			-- Pierres d'angle, une grande et une petite.
			for i = 0, 6 do
				local s = if i % 2 == 0 then 3 else 2.2
				for _, x in { -1, 1 } do
					for _, z in { -1, 1 } do
						k:box(
							shade,
							s,
							2.2,
							s,
							at(
								x * (towerW / 2 + 0.25 - s / 2),
								4.4 + i * 4.4,
								z * (towerW / 2 + 0.25 - s / 2)
							),
							SOFT
						)
					end
				end
			end
			for _, y in { 12.6, 24 } do
				k:box(GOLD, towerW + 1, 1.1, towerW + 1, at(0, y, 0), METAL)
			end
			-- Couronne de créneaux et toit pointu violet.
			k:box(shade, towerW + 2.4, 1.6, towerW + 2.4, at(0, towerH + 2.4, 0), HARD)
			for i = -1, 1 do
				for _, z in { -1, 1 } do
					k:box(stone, 2.4, 2.6, 1.6, at(i * 4.6, towerH + 4.4, z * 5.8), HARD)
					if i ~= 0 then
						k:box(stone, 1.62, 2.7, 2.4, at(i * 5.8, towerH + 4.45, z * 1.7), HARD)
					end
				end
			end
			k:cone(violet, 11.4, 13, at(0, towerH + 3.2, 0), 8, HARD)
			k:cone(light(violet, 0.2), 6.4, 7.3, at(0, towerH + 9.1, 0), 8)
			k:ball(GOLD, 1.8, at(0, towerH + 16.6, 0), METAL)
			k:cyl(GOLD, 0.4, 5, at(0, towerH + 19, 0), METAL)
			k:tri(
				colors[if side < 0 then 1 else #colors],
				3,
				5,
				0.3,
				at(0.2, towerH + 19.8, 0, 0, 0, -90)
			)
			-- Fenêtres en arc et grand étendard à étoile, devant et derrière.
			for _, turn in { 0, 180 } do
				k:group(at(0, 0, 0, 0, turn, 0) * at(0, 0, -towerW / 2), function()
					k:box(shade, 4, 5, 0.6, at(0, 28.6, 0), SOFT)
					k:box(rgb(255, 224, 140), 2.8, 3.8, 0.9, at(0, 28.4, 0), NEON)
					k:disc(rgb(255, 224, 140), 2.8, 0.94, at(0, 30.3, 0), NEON)
					k:box(violet, 5, 8, 0.4, at(0, 18, -0.6), SOFT)
					k:tri(violet, 5, 2.6, 0.44, at(0, 14, -0.6, 0, 0, 180), SOFT)
					k:box(GOLD, 5.8, 0.6, 0.7, at(0, 22.2, -0.6), METAL)
					k:star(rgb(255, 220, 90), 3.6, 0.3, at(0, 18, -0.9), NEON)
				end)
			end
			-- Torche du passage.
			k:group(at(side * -(towerW / 2 - 1.2), 8, -towerW / 2 - 1), function()
				k:cyl(rgb(112, 74, 46), 0.9, 3.2, at(0, 0, 0, -14, 0, 0), WOOD)
				local cup = k:cyl(GOLD, 1.7, 0.7, at(0, 1.6, -0.4), METAL)
				k:flame(2.2, at(0, 1.8, -0.4))
				Build.light(cup, rgb(255, 170, 80), 18, 1.5)
			end)
			-- Buissons taillés au pied.
			for _, x in { -4.4, 4.4 } do
				k:ball(rgb(96, 190, 84), 3.6, at(x, 1.6, -towerW / 2 - 3.4))
				k:ball(rgb(120, 210, 100), 2.4, at(x, 3.8, -towerW / 2 - 3.4))
			end
		end)
	end
	-- Pont entre les tours, avec un arc dessous et le panneau.
	local lintelY = 26
	k:box(stone, opening + 2, 7, 8, at(0, lintelY, 0), HARD)
	k:box(GOLD, opening + 1, 0.9, 8.7, at(0, lintelY - 3.7, 0), METAL)
	k:box(shade, opening + 1, 1.2, 9, at(0, lintelY + 3.8, 0), HARD)
	for i = -4, 4 do
		k:box(stone, 1.9, 1.9, 8.6, at(i * 3.3, lintelY + 5.2, 0), HARD)
	end
	for _, side in { -1, 1 } do
		k:wedge(
			stone,
			7.4,
			6,
			6,
			at(side * (opening / 2 - 3), lintelY - 7, 0, 0, side * 90, 180),
			HARD
		)
	end
	for _, z in { -1, 1 } do
		k:box(GOLD, opening - 3, 5.6, 0.5, at(0, lintelY + 0.1, z * 4.1), METAL)
	end
	local front = k:box(rgb(90, 60, 170), opening - 4, 4.8, 0.5, at(0, lintelY + 0.1, -4.3), HARD)
	Build.label(front, "WORLDS", { Enum.NormalId.Front }, WHITE)
	local back = k:box(rgb(90, 60, 170), opening - 4, 4.8, 0.5, at(0, lintelY + 0.1, 4.3), HARD)
	Build.label(back, "TOWN", { Enum.NormalId.Back }, WHITE)
	-- Fanions aux couleurs des mondes sous le pont.
	for i, color in colors do
		local t = (i - 0.5) / #colors
		k:tri(
			color,
			1.2,
			1.9,
			0.2,
			at(
				(t - 0.5) * (opening - 5),
				lintelY - 4.4 - math.sin(t * math.pi) * 1.6,
				-3.4,
				0,
				0,
				180
			),
			SOFT
		)
	end
	-- Portail au-dessus du pont : un cadre fixe et une spirale qui tourne dans son plan.
	local centerY = lintelY + 14.6
	k:disc(rgb(70, 44, 140), 13.4, 0.8, at(0, centerY, 0), { neon = true, alpha = 0.35 })
	for _, x in { -1, 1 } do
		k:box(shade, 3, 4, 5, at(x * 7.4, lintelY + 6, 0, 0, 0, x * 20), HARD)
	end
	local ring = Sculpt.model("Anneau", k.parent)
	k:into(ring, function()
		ring.PrimaryPart = ghost(k, at(0, centerY, 0))
		k:group(at(0, centerY, 0), function()
			for i = 0, 15 do
				-- Morceaux croisés sans clignoter : un sur deux plus épais.
				k:box(
					colors[(i % #colors) + 1],
					3.3,
					1.6,
					1.6 + (i % 2) * 0.08,
					at(0, 0, 0, 0, 0, i * 22.5) * at(0, 8, 0),
					NEON
				)
			end
			for i = 0, 3 do
				local cf = at(0, 0, 0, 0, 0, i * 90)
				k:oval(rgb(214, 170, 255), 4.6, 1.3, 1.2, cf * at(1.4, 2, 0, 0, 0, -30), NEON)
				k:oval(rgb(150, 220, 255), 4, 1, 1.24, cf * at(3, 4.2, 0, 0, 0, -44), NEON)
				k:star(rgb(255, 236, 150), 1.6, 1.3, cf * at(0, 5.6, 0), NEON)
			end
			k:ball(WHITE, 2, at(0, 0, 0), NEON)
		end)
	end)
	ring:SetAttribute("SpinAxis", "Z") -- tourne dans son plan, face à la route
	Build.spin(ring, 0.4)
end

return TownModels
