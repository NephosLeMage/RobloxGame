--!strict
-- Dessins des pets qui ne viennent pas d'un monde : œuf du nuage VIP, roue, pass, offres,
-- Celestial, Dominus et Levy. Une fonction par pet : c est sa couleur.
-- Les pièces de base sont dans PetKit, les familles (chien, renard, dragon...) dans PetSpecies.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Icons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Icons"))
local PetKit = require(script.Parent:WaitForChild("PetKit"))
local Species = require(script.Parent:WaitForChild("PetSpecies"))

type Kit = PetKit.Kit
local at, light, dark = PetKit.at, PetKit.light, PetKit.dark
local WHITE, INK, PINK, GOLD, LAVA = PetKit.WHITE, PetKit.INK, PetKit.PINK, PetKit.GOLD, PetKit.LAVA
local NEON, METAL, ROCK = PetKit.NEON, PetKit.METAL, PetKit.ROCK
local rgb = Color3.fromRGB

local CREAM = rgb(255, 244, 225)
local SKY = rgb(150, 210, 255)
local GLOW = rgb(255, 245, 180)
local RED = rgb(225, 45, 60)

local Pets: { [string]: (k: Kit, c: Color3) -> () } = {}

-- Pièce de monnaie avec son étoile, tournée vers -Z.
local function coin(k: Kit, d: number, cf: CFrame)
	k:group(cf, function()
		k:cyl(GOLD, d, d * 0.2, at(0, 0, 0, 90), METAL)
		k:cyl(rgb(255, 225, 110), d * 0.78, d * 0.24, at(0, 0, 0, 90), METAL)
		k:star(rgb(235, 150, 20), d * 0.42, at(0, 0, -d * 0.11))
	end)
end

------------------------------------------------------------------------
-- Nuage VIP et offres
------------------------------------------------------------------------

-- Cloudy : un chiot tout en nuage.
function Pets.nuageon(k: Kit, c: Color3)
	local shade = rgb(215, 232, 255)
	k:quad({ color = c, belly = shade, paw = SKY, w = 0.76, h = 0.68 })
	for i, p in
		{
			{ 0.3, -0.34, 0.08 },
			{ -0.3, -0.34, 0.08 },
			{ 0.32, -0.36, 0.56 },
			{ -0.32, -0.36, 0.56 },
			{ 0, -0.14, 0.5 },
		}
	do
		k:ball(if i % 2 == 0 then shade else c, 0.46, at(p[1], p[2], p[3]))
	end
	k:head(1.06, 0.94, 0.94, c)
	k:eyes({ iris = rgb(80, 150, 255), lid = c })
	k:snout(shade, 0.42, 0.3, 0.36, nil, rgb(80, 110, 170))
	k:sides(function(side)
		-- Oreilles en boules de nuage.
		k:ball(shade, 0.42, at(side * 0.5, 0.18, 0.06))
		k:ball(SKY:Lerp(WHITE, 0.45), 0.36, at(side * 0.6, -0.06, 0.05))
	end)
	for i, p in { { 0, 0.46, -0.06, 0.42 }, { 0.22, 0.4, 0.04, 0.34 }, { -0.22, 0.4, 0.04, 0.34 } } do
		k:ball(if i == 1 then c else shade, p[4], at(p[1], p[2], p[3]))
	end
	k:wag(at(0, -0.34, 0.8, 50), 20, 7, function()
		k:ball(shade, 0.36, at(0, 0.12, 0))
		k:ball(c, 0.42, at(0, 0.36, 0))
	end)
	k:collar(SKY, GLOW)
end

-- Angelo : un ourson ange, avec ses ailes, son auréole et sa petite harpe.
function Pets.angelo(k: Kit, c: Color3)
	k:stand({ belly = WHITE, paw = light(c, 0.5) })
	k:head(1.04, 0.92, 0.9)
	k:eyes({ iris = rgb(90, 160, 255), lid = c })
	k:snout(WHITE, 0.4, 0.3, 0.34, nil, rgb(150, 100, 60))
	k:roundEars(c, WHITE, 0.38, 0.36, 0.36)
	k:featherWings(WHITE, light(c, 0.2), 1.05, at(0.2, -0.46, 0.34))
	k:halo(GLOW, 0.72, 0.32, 9)
	k:heart(rgb(255, 120, 160), 0.24, k:front(k.torso, 0, 0.1) * at(0, 0, -0.02))
end

-- Astralis : un paon des étoiles, la queue en éventail.
function Pets.astralis(k: Kit, c: Color3)
	local teal, violet = rgb(70, 210, 230), rgb(170, 90, 255)
	for i = -3, 3 do
		k:group(at(0, -0.46, 0.44, 8, 0, -i * 25), function()
			local long = 1.36 - math.abs(i) * 0.06
			k:oval(
				if i % 2 == 0 then c else violet,
				0.34,
				long,
				0.09,
				at(0, long / 2, math.abs(i) * 0.012)
			)
			k:oval(teal, 0.25, 0.36, 0.1, at(0, long - 0.22, -0.015))
			k:sparkle(GLOW, 0.2, at(0, long - 0.2, -0.08))
		end)
	end
	k:body(0.72, 0.8, 0.76, at(0, -0.62, 0.1, 12))
	k:oval(light(c, 0.35), 0.5, 0.56, 0.4, at(0, -0.6, -0.1))
	k:head(0.92, 0.88, 0.86)
	k:sides(function(side)
		k:oval(light(c, 0.7), 0.36, 0.4, 0.16, k:front(k.skull, side * 0.22, 0.05))
	end)
	k:eyes({ iris = teal, x = 0.22, y = 0.05 })
	k:beak(GOLD, 0.18, 0.14, 0.26, -0.13)
	for i = -1, 1 do
		k:oval(teal, 0.04, 0.32, 0.04, at(i * 0.1, 0.54, 0.02, 0, 0, -i * 24))
		k:star(GLOW, 0.17, at(i * 0.18, 0.74 - math.abs(i) * 0.04, 0.02), NEON)
	end
	k:flippers(violet, 0.36, -0.42, 0.06, 0.6, 0.34, 26, teal)
	k:feet(GOLD, 0.17, -1.04, 0.9, 0.02)
end

-- Halo Lamb : un agneau ange tout doux.
function Pets.agneauhalo(k: Kit, c: Color3)
	Species.sheep(
		k,
		{ WHITE, light(c, 0.35), rgb(255, 235, 245) },
		rgb(255, 226, 205),
		rgb(110, 150, 255)
	)
	k:featherWings(WHITE, GLOW, 0.92, at(0.32, -0.3, 0.42))
	k:halo(GLOW, 0.8, 0.34, 10)
	k:heart(rgb(255, 130, 170), 0.2, k:front(k.skull, 0, 0.24) * at(0, 0, -0.02))
	k:collar(rgb(255, 170, 200), GOLD, -0.42, 0.66)
end

-- Starry : une étoile en peluche.
function Pets.etoilou(k: Kit, c: Color3)
	k.hover = 0.15
	k:head(1.02, 0.98, 0.72)
	for i = 0, 4 do
		local turn = at(0, 0, 0.02, 0, 0, i * 72)
		-- Les branches du bas servent de jambes, celles du côté de bras.
		k:oval(c, 0.6, 0.86, 0.5, turn * at(0, 0.44, 0))
		k:oval(light(c, 0.3), 0.32, 0.34, 0.42, turn * at(0, 0.74, 0))
	end
	k:eyes({ iris = rgb(255, 130, 40), x = 0.22, size = 1.1 })
	k:mouth("open", -0.17, 1.15)
	k:sides(function(side)
		k:oval(rgb(255, 160, 60), 0.3, 0.17, 0.42, at(side * 0.5, -0.84, -0.06))
	end)
	k:sides(function(side)
		k:heart(rgb(255, 90, 130), 0.24, at(side * 0.13, 0.46, -0.3, -12, 0, side * -90))
	end)
	k:ball(rgb(255, 60, 110), 0.13, at(0, 0.46, -0.36))
	k:turning(1.4, function()
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3
			k:sparkle(
				WHITE,
				0.26,
				at(math.sin(a) * 1.1, 0.3 - i * 0.25, math.cos(a) * 1.1, 0, math.deg(a), 0)
			)
		end
	end)
end

------------------------------------------------------------------------
-- Pass
------------------------------------------------------------------------

-- Pass Pup : un chiot en casquette, son ticket dans la patte.
function Pets.chiotpass(k: Kit, c: Color3)
	k:stand({ belly = CREAM, paw = CREAM })
	k:head(1.04, 0.92, 0.92)
	k:oval(CREAM, 0.3, 0.6, 0.2, k:front(k.skull, 0, 0.16))
	k:eyes({ iris = rgb(50, 110, 210), lid = c })
	k:snout(CREAM, 0.44, 0.31, 0.38)
	k:floppyEars(dark(c, 0.25))
	-- Casquette violette, avec son étoile.
	local cap = rgb(125, 80, 225)
	k:oval(cap, 0.98, 0.52, 0.94, at(0, 0.3, 0.04, 4))
	k:star(GOLD, 0.3, at(0, 0.38, -0.42, -28))
	k:oval(GOLD, 0.7, 0.08, 0.56, at(0, 0.24, -0.6, -8))
	k:ball(GOLD, 0.12, at(0, 0.56, 0.02))
	-- Ticket.
	k:group(at(0.5, -0.66, -0.34, -10, -14, -16), function()
		k:box(GOLD, 0.34, 0.52, 0.05, at(0, 0, 0), METAL)
		k:box(CREAM, 0.26, 0.42, 0.09, at(0, 0, 0))
		k:star(RED, 0.2, at(0, 0.04, -0.045))
	end)
	k:wag(at(0, -0.78, 0.28, 76), 22, 9, function()
		k:oval(c, 0.17, 0.44, 0.17, at(0, 0.2, 0))
		k:ball(CREAM, 0.2, at(0, 0.42, 0))
	end)
end

-- Royal Lion : le roi, sa crinière, sa couronne et sa cape d'hermine.
function Pets.lionroyal(k: Kit, c: Color3)
	local hair = rgb(190, 95, 30)
	Species.feline(k, c, CREAM, rgb(200, 110, 20), hair)
	Species.mane(k, { hair, rgb(225, 125, 40) }, 0.5, 0.42, 12)
	Species.mane(k, { dark(hair, 0.15), hair }, 0.34, 0.5, 6)
	k:crown(at(0, 0.5, 0.0, -6), 0.62, rgb(80, 170, 255))
	-- Cape rouge posée sur le dos.
	k:oval(RED, 0.9, 0.5, 1.02, at(0, -0.28, 0.42, 6))
	k:oval(RED, 0.94, 0.72, 0.28, at(0, -0.5, 0.9, -14))
	k:oval(WHITE, 0.96, 0.17, 0.3, at(0, -0.82, 0.98, -14))
	for i = -1, 1 do
		k:oval(INK, 0.07, 0.1, 0.05, at(i * 0.27, -0.82, 1.13 - math.abs(i) * 0.03, -14))
	end
	k:gem(rgb(80, 170, 255), 0.19, at(0, -0.46, -0.33), NEON)
	k:oval(GOLD, 0.6, 0.12, 0.24, at(0, -0.44, -0.2, 20), METAL)
end

-- Levy : le pet troll des admins. Avec l'image envoyée sur Roblox, un simple cube avec l'image
-- sur chaque face. Sinon : cheveux noirs, lunettes, moustache, barbichette et sweat rouge.
function Pets.levy(k: Kit, c: Color3)
	if Icons.levyFace ~= 0 then
		local cube = k:box(WHITE, 1, 1, 1, at(0, 0, 0), { keep = true })
		k.root = cube
		for _, face in Enum.NormalId:GetEnumItems() do
			local decal = Instance.new("Decal")
			decal.Texture = `rbxassetid://{Icons.levyFace}`
			decal.Face = face
			decal.Parent = cube
		end
		return
	end
	local hair, hoodie, steel = rgb(30, 25, 25), rgb(190, 20, 30), rgb(150, 150, 160)
	k.root = k:box(c, 1, 1, 1, at(0, 0, 0))
	k.skull = { cf = CFrame.new(), size = Vector3.one, box = true }
	k:box(hair, 1.06, 0.22, 1.06, at(0, 0.46, 0))
	k:box(hair, 1.08, 0.5, 0.26, at(0, 0.27, 0.41))
	k:box(hair, 0.4, 0.12, 0.1, at(0.2, 0.36, -0.53, 0, 0, -8))
	k:sides(function(side)
		k:box(hair, 0.07, 0.34, 0.8, at(side * 0.52, 0.27, 0.1))
		k:box(dark(c, 0.1), 0.1, 0.22, 0.17, at(side * 0.54, -0.02, -0.02))
		-- Gros yeux ronds écarquillés, puis la monture des lunettes.
		k:oval(WHITE, 0.32, 0.32, 0.08, at(side * 0.21, 0.08, -0.51), { keep = true })
		k:oval(INK, 0.11, 0.11, 0.06, at(side * 0.2, 0.08, -0.54), { keep = true })
		for _, d in { -0.18, 0.18 } do
			k:box(steel, 0.4, 0.035, 0.05, at(side * 0.21, 0.08 + d, -0.57), { keep = true })
			k:box(steel, 0.035, 0.33, 0.045, at(side * 0.21 + d, 0.08, -0.57), { keep = true })
		end
	end)
	k:box(steel, 0.08, 0.035, 0.05, at(0, 0.1, -0.57), { keep = true })
	k:box(hair, 0.4, 0.08, 0.07, at(0, -0.2, -0.52), { keep = true })
	k:box(rgb(170, 60, 70), 0.18, 0.05, 0.05, at(0, -0.28, -0.51), { keep = true })
	k:box(hair, 0.28, 0.17, 0.09, at(0, -0.42, -0.52), { keep = true })
	-- Sweat à capuche.
	k:stand({ color = hoodie, paw = rgb(40, 42, 60), w = 0.8, h = 0.72, y = -0.82, l = 0.66 })
	k:oval(dark(hoodie, 0.15), 1, 0.4, 0.8, at(0, -0.56, 0.2))
	k:sides(function(side)
		k:oval(WHITE, 0.045, 0.26, 0.045, at(side * 0.1, -0.76, -0.33, 8, 0, side * 5))
	end)
	k:oval(dark(hoodie, 0.18), 0.46, 0.2, 0.2, at(0, -1.0, -0.27))
end

------------------------------------------------------------------------
-- Bébés du Giant Mimic
------------------------------------------------------------------------

-- Un petit coffre vivant : le couvercle est sa tête, la caisse son corps, la langue pend.
local function babyMimic(k: Kit, wood: Color3, lid: Color3, trim: Color3, iris: Color3)
	local inside, tongue = rgb(112, 18, 52), rgb(255, 115, 145)
	k.root = k:box(lid, 1.14, 0.46, 0.9, at(0, 0, 0))
	k.skull = { cf = at(0, 0.08, 0), size = Vector3.new(1.14, 0.8, 0.92), box = true }
	k:cyl(lid, 0.88, 1.12, at(0, 0.2, 0, 0, 0, 90))
	k:sides(function(side)
		k:cyl(trim, 0.94, 0.13, at(side * 0.44, 0.2, 0, 0, 0, 90), METAL)
		k:box(trim, 0.13, 0.42, 0.96, at(side * 0.44, 0.01, 0), METAL)
	end)
	k:box(trim, 1.24, 0.11, 1, at(0, -0.23, 0), METAL)
	-- Bouche ouverte, dents et langue.
	k:box(inside, 1.02, 0.26, 0.76, at(0, -0.38, 0.03), { keep = true })
	for i, x in { -0.42, -0.15, 0.15, 0.42 } do
		local h = if i == 1 or i == 4 then 0.2 else 0.13
		k:tri(WHITE, 0.15, h, 0.07, at(x, -0.27, -0.44, 0, 0, 180), { keep = true })
	end
	k:oval(tongue, 0.44, 0.12, 0.5, at(0.05, -0.47, -0.36), { keep = true })
	k:oval(tongue, 0.4, 0.4, 0.12, at(0.05, -0.6, -0.56, -10), { keep = true })
	-- Caisse.
	k:box(wood, 1.1, 0.56, 0.84, at(0, -0.8, 0))
	k:box(trim, 1.2, 0.1, 0.94, at(0, -0.53, 0), METAL)
	k:box(trim, 1.2, 0.11, 0.94, at(0, -1.045, 0), METAL)
	k:sides(function(side)
		k:box(trim, 0.13, 0.5, 0.92, at(side * 0.44, -0.8, 0), METAL)
		k:ball(light(trim, 0.5), 0.09, at(side * 0.44, -0.8, -0.47), METAL)
	end)
	k:feet(dark(wood, 0.2), 0.32, -1.18, 0.3, -0.1)
	k:eyes({ iris = iris, y = 0.06, x = 0.25, size = 1.15, lid = lid })
end

-- Chompy : le bébé mimic violet, une pièce qui lui tourne autour.
function Pets.croquecoffre(k: Kit, c: Color3)
	babyMimic(k, rgb(118, 62, 150), c, GOLD, rgb(255, 200, 40))
	-- Petites cornes.
	k:sides(function(side)
		k:oval(CREAM, 0.16, 0.34, 0.16, at(side * 0.4, 0.66, 0.05, 0, 0, side * -26))
		k:oval(WHITE, 0.1, 0.22, 0.1, at(side * 0.5, 0.82, 0.05, 0, 0, side * -40))
	end)
	k:turning(1.4, function()
		coin(k, 0.38, at(0, 0.1, -1.05))
		coin(k, 0.38, at(0, -0.5, 1.05))
	end)
end

-- Royal Chompy : tout en or, velours rouge, couronne et joyaux.
function Pets.croqueroyal(k: Kit, c: Color3)
	babyMimic(k, rgb(190, 30, 60), c, rgb(255, 232, 140), rgb(225, 45, 90))
	k:crown(at(0, 0.62, 0, -4), 0.62, rgb(80, 220, 255), light(c, 0.2))
	k:gem(rgb(255, 80, 130), 0.2, at(0, 0.42, -0.42), NEON)
	k:turning(1.6, function()
		for i = 0, 3 do
			local a = i * math.pi / 2
			local place =
				at(math.sin(a) * 1.08, if i % 2 == 0 then 0.25 else -0.45, math.cos(a) * 1.08)
			if i % 2 == 0 then
				coin(k, 0.32, place)
			else
				k:gem(if i == 1 then rgb(80, 220, 255) else rgb(110, 240, 130), 0.24, place, NEON)
			end
		end
	end)
end

------------------------------------------------------------------------
-- Roue
------------------------------------------------------------------------

-- Lucky Cat : le chat porte-bonheur, la patte levée, assis avec sa grande pièce.
function Pets.chatchance(k: Kit, c: Color3)
	local fur, spot = rgb(255, 250, 240), rgb(255, 150, 60)
	k:body(0.94, 0.86, 0.8, at(0, -0.76, 0.08), fur)
	k:head(1.12, 0.94, 0.92, fur)
	k:oval(spot, 0.5, 0.44, 0.3, k:front(k.skull, 0.27, 0.28))
	k:eyes({ iris = rgb(60, 180, 90), kind = "happy", y = 0.03, size = 1.3, x = 0.25 })
	k:puffs(WHITE)
	k:whiskers()
	k:pointyEars(fur, RED, 0.4, 0.4, 0.31, 0.29, 14)
	-- Patte levée qui salue.
	k:swinging(at(-0.42, -0.6, -0.04), 26, 5, 0, function()
		k:oval(fur, 0.27, 0.62, 0.28, at(-0.12, 0.26, -0.04, 0, 0, 16))
		k:ball(fur, 0.34, at(-0.2, 0.58, -0.06))
		for i = -1, 1 do
			k:oval(PINK, 0.08, 0.08, 0.05, at(-0.2 + i * 0.09, 0.64 - math.abs(i) * 0.03, -0.22))
		end
	end)
	k:oval(fur, 0.27, 0.48, 0.28, at(0.42, -0.74, -0.14, 30, 0, 14))
	k:sides(function(side)
		k:oval(fur, 0.38, 0.26, 0.46, at(side * 0.3, -1.12, -0.2))
		k:oval(PINK, 0.2, 0.14, 0.06, at(side * 0.3, -1.12, -0.42))
	end)
	-- Collier rouge, grelot, et la pièce d'or.
	k:oval(RED, 0.82, 0.17, 0.74, at(0, -0.46, 0.04))
	k:ball(GOLD, 0.21, at(0, -0.51, -0.34), METAL)
	coin(k, 0.56, at(0.12, -0.84, -0.42, 6, -6, -8))
	k:wag(at(0, -1.02, 0.42, 60), 16, 4, function()
		k:tube({ fur, spot }, { 0.11, 0.11, 0.1, 0.1, 0.1 }, 0.8, -90, at(0, 0, 0))
	end)
	-- Petit coussin de la couleur du pet.
	k:oval(c, 1.3, 0.24, 1.16, at(0, -1.24, 0.04))
	k:sides(function(side)
		k:ball(GOLD, 0.13, at(side * 0.6, -1.22, -0.28), METAL)
	end)
end

-- Jackpot Dragon : le dragon du casino, trois 7 sur le ventre et des pièces autour.
function Pets.dragonjackpot(k: Kit, c: Color3)
	Species.dragon(k, c, {
		belly = rgb(255, 240, 200),
		horn = { GOLD, rgb(255, 235, 150) },
		bone = GOLD,
		skin = rgb(255, 215, 90),
		iris = rgb(255, 190, 30),
		spike = GOLD,
		wings = 1.2,
		skinLook = METAL,
		hornLook = METAL,
		spikeLook = METAL,
	})
	-- Machine à sous sur le ventre : trois 7.
	k:box(RED, 0.62, 0.34, 0.12, at(0, -0.76, -0.31, 6), { shine = 0.15 })
	k:box(GOLD, 0.7, 0.08, 0.16, at(0, -0.57, -0.3, 6), METAL)
	k:box(GOLD, 0.7, 0.08, 0.16, at(0, -0.95, -0.27, 6), METAL)
	for i = -1, 1 do
		k:group(at(i * 0.19, -0.76, -0.385, 6), function()
			k:box(WHITE, 0.16, 0.25, 0.04, at(0, 0, 0))
			k:box(RED, 0.1, 0.035, 0.04, at(0, 0.07, -0.015))
			k:box(RED, 0.035, 0.17, 0.035, at(-0.014, -0.012, -0.015, 0, 0, 22))
		end)
	end
	-- Dé sur la tête.
	k:group(at(0, 0.6, -0.02, 14, 30, 10), function()
		k:box(WHITE, 0.3, 0.3, 0.3, at(0, 0, 0))
		k:oval(RED, 0.1, 0.1, 0.04, at(0, 0, -0.15))
		for _, d in { -0.07, 0.07 } do
			k:oval(INK, 0.07, 0.04, 0.07, at(d, 0.15, d))
		end
	end)
	k:turning(1.3, function()
		for i = 0, 3 do
			local a = i * math.pi / 2 + 0.6
			k:cyl(
				GOLD,
				0.27,
				0.06,
				at(
					math.sin(a) * 1.24,
					-0.2 + (i % 2) * 0.35,
					math.cos(a) * 1.24,
					90,
					math.deg(a),
					0
				),
				METAL
			)
		end
	end)
end

------------------------------------------------------------------------
-- Celestial
------------------------------------------------------------------------

-- Dawn Seraph : un ange de l'aube à six ailes.
function Pets.aubeceleste(k: Kit, c: Color3)
	local pearl, rose = rgb(255, 250, 238), rgb(255, 190, 170)
	k.hover = 0.7
	k:head(1, 0.96, 0.92, pearl)
	k:eyes({ iris = rgb(255, 170, 50), x = 0.23, y = 0 })
	k:mouth("open", -0.19)
	-- Cheveux de lumière et diadème.
	k:oval(c, 1.08, 0.72, 0.98, at(0, 0.22, 0.12))
	k:oval(c, 1, 0.9, 0.6, at(0, -0.08, 0.28))
	k:sides(function(side)
		k:oval(c, 0.44, 0.27, 0.3, at(side * 0.24, 0.3, -0.33, 0, side * -20, side * -28))
		k:tube(
			{ c, light(c, 0.3) },
			{ 0.12, 0.13, 0.1, 0.06 },
			0.7,
			40,
			at(side * 0.45, 0.06, 0, 180, 0, 0)
		)
	end)
	k:oval(GOLD, 0.94, 0.08, 0.92, at(0, 0.32, -0.04, 10), METAL)
	k:gem(LAVA, 0.17, at(0, 0.4, -0.49), NEON)
	-- Robe qui flotte.
	k:body(0.66, 0.62, 0.58, at(0, -0.62, 0.04), pearl)
	k:tube(
		{ pearl, light(c, 0.35), rose },
		{ 0.34, 0.38, 0.36, 0.24, 0.1 },
		0.9,
		26,
		at(0, -0.66, 0.06, 180)
	)
	k:oval(GOLD, 0.62, 0.12, 0.56, at(0, -0.72, 0.04), METAL)
	k:flippers(pearl, 0.32, -0.46, -0.06, 0.46, 0.22, 34, rose)
	k:sparkle(GLOW, 0.3, k:front(k.torso, 0, 0.1) * at(0, 0, -0.04))
	-- Six ailes.
	k:featherWings(WHITE, rose, 1.25, at(0.2, -0.4, 0.34))
	k:sides(function(side)
		k:swinging(at(side * 0.2, -0.62, 0.32, 0, side * 90, 0), 12, 4, 1, function()
			k:group(CFrame.Angles(0, -side * math.pi / 2 - side * 0.4, 0), function()
				for i = 0, 1 do
					local turn = at(0, 0, i * 0.03, 0, 0, -side * (122 + i * 24))
					k:oval(
						if i == 0 then light(c, 0.4) else rose,
						0.22,
						0.82 - i * 0.2,
						0.08,
						turn * at(0, 0.38, 0)
					)
				end
			end)
		end)
		k:swinging(at(side * 0.16, -0.24, 0.4, 0, side * 90, 0), 10, 4, 2, function()
			k:group(CFrame.Angles(0, -side * math.pi / 2 - side * 0.3, 0), function()
				k:oval(
					light(c, 0.4),
					0.24,
					0.96,
					0.08,
					at(0, 0, 0, 0, 0, -side * 30) * at(0, 0.52, 0)
				)
			end)
		end)
	end)
	k:halo(GLOW, 0.82, 0.42, 12)
end

-- Moon Warden : un loup de lune en armure, le croissant dans le dos.
function Pets.lunaire(k: Kit, c: Color3)
	local steel, night, glow = rgb(225, 232, 250), rgb(60, 66, 130), rgb(150, 220, 255)
	Species.fox(k, c, WHITE, night, rgb(120, 200, 255), 0.56)
	-- Croissant de lune dressé dans le dos.
	for i = 0, 8 do
		local a = math.rad(-116 + i * 29)
		local thick = 0.34 - math.abs(i - 4) * 0.06
		k:oval(
			GLOW,
			0.68,
			thick,
			0.13,
			at(math.sin(a) * 0.94, 0.16 - math.cos(a) * 0.94, 0.72, 0, 0, math.deg(a)),
			NEON
		)
	end
	-- Armure : casque, plastron, épaulières, jambières.
	k:oval(steel, 0.56, 0.17, 0.5, at(0, 0.38, -0.18, 24), METAL)
	k:tri(steel, 0.34, 0.34, 0.08, at(0, 0.14, -0.5, 14), METAL)
	k:gem(glow, 0.17, at(0, 0.3, -0.51), NEON)
	k:oval(steel, 0.7, 0.56, 0.4, at(0, -0.52, -0.06, 14), METAL)
	k:oval(night, 0.36, 0.34, 0.2, at(0, -0.5, -0.2, 14))
	k:sparkle(glow, 0.27, at(0, -0.5, -0.33))
	k:oval(night, 0.76, 0.5, 0.6, at(0, -0.32, 0.46))
	k:oval(steel, 0.8, 0.2, 0.66, at(0, -0.24, 0.46), METAL)
	k:sides(function(side)
		k:oval(steel, 0.28, 0.42, 0.42, at(side * 0.35, -0.5, 0.1, 0, 0, side * 14), METAL)
		k:oval(glow, 0.06, 0.24, 0.07, at(side * 0.49, -0.5, 0.08, 0, 0, side * 14), NEON)
		k:cyl(steel, 0.29, 0.17, at(side * 0.19, -0.82, 0.06), METAL)
		k:cyl(steel, 0.29, 0.17, at(side * 0.19, -0.82, 0.62), METAL)
	end)
	k:turning(0.9, function()
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3
			k:sparkle(
				WHITE,
				0.24,
				at(math.sin(a) * 1.15, 0.36, math.cos(a) * 1.15, 0, math.deg(a), 0)
			)
		end
	end)
end

-- Sun Phoenix : le phénix du soleil, des rayons dans le dos.
function Pets.solaire(k: Kit, c: Color3)
	local fire, sun = rgb(255, 90, 40), rgb(255, 225, 90)
	Species.bird(k, c, {
		belly = sun,
		tip = fire,
		beak = GOLD,
		iris = rgb(230, 70, 20),
		crest = { fire, sun, WHITE, sun, fire },
		tail = { fire, sun, c },
		wings = 1.45,
		glow = true,
	})
	-- Soleil derrière lui.
	k:swinging(at(0, -0.2, 0.62, 0, 90, 0), 12, 1.5, 0, function()
		k:group(CFrame.Angles(0, -math.pi / 2, 0), function()
			k:cyl(sun, 1.66, 0.06, at(0, 0, 0, 90), NEON)
			k:cyl(LAVA, 1.3, 0.09, at(0, 0, 0, 90), NEON)
			for i = 0, 7 do
				k:tri(
					LAVA,
					0.3,
					0.42,
					0.05,
					CFrame.Angles(0, 0, math.rad(i * 45)) * at(0, 0.8, 0),
					NEON
				)
			end
		end)
	end)
	k:gem(sun, 0.2, k:front(k.skull, 0, 0.3), NEON)
	k:collar(GOLD, WHITE, -0.42, 0.62)
	k:sides(function(side)
		k:oval(
			fire,
			0.24,
			0.09,
			0.06,
			k:front(k.skull, side * 0.36, 0.2) * at(0, 0, 0, 0, 0, side * 34)
		)
	end)
end

-- Cosmo Drake : un dragon-galaxie, des planètes en orbite.
function Pets.cosmos(k: Kit, c: Color3)
	local night, pinky, teal = rgb(70, 50, 170), rgb(255, 130, 230), rgb(110, 230, 255)
	Species.dragon(k, c, {
		belly = rgb(225, 205, 255),
		horn = { night, teal },
		bone = night,
		skin = pinky,
		iris = teal,
		spike = teal,
		wings = 1.4,
		spikeLook = NEON,
	})
	k:spots(
		k.skull,
		GLOW,
		0.1,
		{ { 0.6, 0.7, -0.5 }, { -0.7, 0.6, -0.4 }, { 0.8, 0.2, 0.4 }, { -0.8, 0.3, 0.5 } },
		NEON
	)
	k:sparkle(GLOW, 0.32, k:front(k.skull, 0, 0.29) * at(0, 0, -0.03))
	-- Galaxie sur le ventre.
	k:oval(night, 0.46, 0.46, 0.1, k:front(k.torso, 0, 0.02) * at(0, 0, 0.0))
	k:group(k:front(k.torso, 0, 0.02) * at(0, 0, -0.06), function()
		k:ball(WHITE, 0.13, at(0, 0, 0), NEON)
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			k:oval(
				if i % 2 == 0 then teal else pinky,
				0.17,
				0.06,
				0.04,
				at(math.sin(a) * 0.14, math.cos(a) * 0.14, 0, 0, 0, -math.deg(a) + 28),
				NEON
			)
		end
	end)
	k:turning(1, function()
		k:ball(rgb(255, 170, 90), 0.36, at(1.3, 0.2, 0))
		k:cyl(rgb(255, 225, 160), 0.6, 0.04, at(1.3, 0.2, 0, 16, 0, 20), NEON)
		k:ball(teal, 0.26, at(-0.8, 0.5, 1.05))
		k:ball(pinky, 0.2, at(-0.7, -0.1, -1.1))
	end)
end

------------------------------------------------------------------------
-- Dominus (œufs Robux) : la même capuche (Species.dominus), un thème chacun
------------------------------------------------------------------------

-- Une corne : elle part du côté de la capuche, monte et se courbe. side = -1 ou 1.
local function dominusHorn(
	k: Kit,
	colors: Color3 | { Color3 },
	side: number,
	radii: { number },
	length: number,
	bend: number,
	spread: number
)
	k:tube(
		colors,
		radii,
		length,
		bend,
		at(side * 0.46, 0.34, 0, 0, side * 90, 0) * CFrame.Angles(math.rad(spread), 0, 0)
	)
end

-- Un anneau de rayons derrière la capuche. draw reçoit le numéro et la place du rayon (+Y = vers
-- l'extérieur), de `from` à `to` degrés (0 = en haut).
local function dominusRays(
	k: Kit,
	count: number,
	from: number,
	to: number,
	radius: number,
	z: number,
	draw: (i: number, cf: CFrame) -> ()
)
	for i = 0, count - 1 do
		local a = from + (to - from) * i / (count - 1)
		draw(i, at(0, 0.02, z, 0, 0, -a) * at(0, radius, 0))
	end
end

-- Stone Dominus : taillé dans la roche, fissures qui brillent, mousse et petites cornes.
function Pets.dominuspierre(k: Kit, c: Color3)
	local moss, glow = rgb(105, 170, 75), rgb(120, 230, 255)
	local stone = light(c, 0.22)
	Species.dominus(k, c, {
		trim = stone,
		trimLook = ROCK,
		glow = glow,
		cloth = ROCK,
		hem = { dark(c, 0.2), dark(c, 0.36) },
	})
	-- Cornes en blocs.
	k:sides(function(side)
		k:box(stone, 0.26, 0.34, 0.26, at(side * 0.56, 0.5, 0, 0, 0, -side * 34), ROCK)
		k:box(dark(c, 0.1), 0.19, 0.3, 0.19, at(side * 0.68, 0.76, 0, 0, 0, -side * 14), ROCK)
		k:tri(stone, 0.17, 0.24, 0.17, at(side * 0.71, 0.9, 0, 0, 0, side * 4), ROCK)
		k:box(stone, 0.4, 0.3, 0.44, at(side * 0.64, -0.6, 0.02, 10, side * 20, side * 20), ROCK)
		k:oval(moss, 0.4, 0.13, 0.42, at(side * 0.64, -0.44, 0.02, 0, 0, side * 14))
	end)
	-- Fissures sur la capuche.
	for _, p in { { 0.47, 0.42, 34, 0.3 }, { 0.56, 0.24, -22, 0.24 }, { -0.5, 0.36, -30, 0.32 } } do
		k:box(
			glow,
			0.045,
			p[4],
			0.05,
			k:toward(k.skull, p[1], p[2], -0.42) * at(0, 0, 0, 0, 0, p[3]),
			NEON
		)
	end
	for i, p in { { 0.16, 0.66, 0.06, 0.52 }, { -0.24, 0.58, 0.2, 0.44 }, { 0.3, 0.5, 0.36, 0.4 } } do
		k:oval(
			if i % 2 == 0 then light(moss, 0.14) else moss,
			p[4],
			0.2,
			p[4],
			at(p[1], p[2], p[3], 14, 0, -p[1] * 60)
		)
	end
	k:flower(WHITE, GOLD, 0.24, at(-0.3, 0.68, 0.06, -40, 20, 0))
end

-- Frost Dominus : col de fourrure blanche, couronne de glace et stalactites.
function Pets.dominusgivre(k: Kit, c: Color3)
	local ice, glass = rgb(190, 236, 255), { shine = 0.22 } :: PetKit.Look
	Species.dominus(k, c, {
		trim = { WHITE, rgb(236, 248, 255) },
		trimLook = {},
		fur = true,
		glow = rgb(90, 235, 255),
		bare = true,
	})
	dominusRays(k, 5, -58, 58, 0.56, 0.06, function(i, cf)
		local long = 0.72 - math.abs(i - 2) * 0.14
		k:crystal(if i % 2 == 0 then ice else rgb(140, 214, 255), 0.21, long, cf, glass)
	end)
	k:sides(function(side)
		k:crystal(ice, 0.2, 0.5, at(side * 0.54, -0.6, 0.12, 0, 0, -side * 44), glass)
		k:crystal(WHITE, 0.15, 0.36, at(side * 0.58, -0.66, -0.12, 0, 0, -side * 66), glass)
	end)
	-- Glaçons sous la robe.
	for i = 0, 8 do
		local a = i / 9 * math.pi * 2
		k:tri(
			if i % 2 == 0 then ice else WHITE,
			0.24,
			0.52 - (i % 3) * 0.13,
			0.16,
			at(math.sin(a) * 0.36, -1.24, -math.cos(a) * 0.3 + 0.12, 0, -math.deg(a), 180),
			glass
		)
	end
	k:turning(0.8, function()
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3
			k:sparkle(
				WHITE,
				0.28,
				at(math.sin(a) * 1.16, 0.1 + i * 0.2, math.cos(a) * 1.16, 0, math.deg(a), 0)
			)
		end
	end)
end

-- Emerald Dominus : galon d'or, grosse émeraude au front et diadème.
function Pets.dominusemeraude(k: Kit, c: Color3)
	local gem, cut = rgb(40, 235, 130), { shine = 0.3 } :: PetKit.Look
	Species.dominus(k, c, { trim = GOLD, glow = rgb(90, 255, 170), hem = { dark(c, 0.3), GOLD } })
	k:octa(gem, 0.36, 0.3, 0.34, at(0, 0.78, -0.72, -14), cut)
	dominusRays(k, 5, -66, 66, 0.6, -0.02, function(i, cf)
		local long = 0.5 - math.abs(i - 2) * 0.08
		k:oval(GOLD, 0.15, long, 0.12, cf * at(0, long * 0.4, 0), METAL)
		if i ~= 2 then
			k:gem(gem, 0.18, cf * at(0, long * 0.96, 0), cut)
		end
	end)
	k:sides(function(side)
		k:cyl(GOLD, 0.44, 0.08, at(side * 0.56, -0.5, 0.04, 0, 0, -side * 28), METAL)
		k:gem(gem, 0.3, at(side * 0.59, -0.42, 0.04), cut)
	end)
	k:turning(1, function()
		for i = 0, 3 do
			local a = i * math.pi / 2
			k:gem(
				if i % 2 == 0 then gem else rgb(150, 255, 200),
				0.2,
				at(math.sin(a) * 1.22, -0.1 + (i % 2) * 0.4, math.cos(a) * 1.22),
				cut
			)
		end
	end)
end

-- Shadow Dominus : longues cornes, ailes de nuit, robe en lambeaux et flammes violettes.
function Pets.dominusombre(k: Kit, c: Color3)
	local night, glow = rgb(38, 26, 56), rgb(196, 80, 255)
	Species.dominus(k, c, { trim = night, glow = glow, hem = { night, dark(c, 0.3) } })
	k:batWings(night, dark(glow, 0.3), 1.3, at(0.3, -0.56, 0.42))
	k:sides(function(side)
		dominusHorn(
			k,
			{ night, night, rgb(74, 46, 112), rgb(110, 60, 170), glow },
			side,
			{ 0.17, 0.15, 0.12, 0.09, 0.05 },
			0.95,
			-88,
			66
		)
		-- Flammes sur les épaules.
		for i = 0, 1 do
			k:oval(
				if i == 0 then glow else rgb(120, 50, 200),
				0.17 - i * 0.03,
				0.42 - i * 0.08,
				0.17,
				at(
					side * (0.5 + i * 0.13),
					-0.42 - i * 0.02,
					0.06 + i * 0.12,
					0,
					0,
					-side * (10 + i * 20)
				),
				NEON
			)
		end
	end)
end

-- Golden Dominus : tout en or, un soleil derrière la tête, des lauriers et des ailes.
function Pets.dominusdore(k: Kit, c: Color3)
	local pale, deep = rgb(255, 240, 170), rgb(226, 148, 20)
	Species.dominus(k, c, {
		trim = pale,
		glow = rgb(255, 120, 40),
		robe = deep,
		hem = { deep, pale },
		cloth = { shine = 0.26 },
	})
	-- Le soleil : un disque et des rayons, un long et un court.
	k:cyl(pale, 1.62, 0.06, at(0, 0.1, 0.42, 90), METAL)
	k:cyl(deep, 1.38, 0.09, at(0, 0.1, 0.42, 90), METAL)
	dominusRays(k, 7, -108, 108, 0.84, 0.42, function(i, cf)
		k:tri(
			if i % 2 == 0 then GOLD else pale,
			0.26,
			if i % 2 == 0 then 0.46 else 0.28,
			0.07,
			cf,
			METAL
		)
	end)
	k:featherWings(c, pale, 1.35, at(0.32, -0.5, 0.46), { shine = 0.22 })
	k:sides(function(side)
		for i = 0, 3 do
			k:leaf(
				deep,
				0.17,
				0.3,
				at(
					side * (0.62 - i * 0.05),
					0.02 + i * 0.16,
					-0.36 - i * 0.05,
					-20,
					0,
					-side * (66 - i * 18)
				)
			)
		end
	end)
	k:gem(RED, 0.27, at(0, 0.76, -0.78), NEON)
end

-- Crimson Dominus : cornes de bélier, flammes et braises.
function Pets.dominuscramoisi(k: Kit, c: Color3)
	local coal, bone = rgb(58, 18, 28), rgb(110, 34, 44)
	Species.dominus(k, c, {
		trim = coal,
		glow = rgb(255, 196, 70),
		robe = coal,
		hem = { LAVA, rgb(225, 45, 40), rgb(255, 190, 60) },
	})
	k:sides(function(side)
		dominusHorn(
			k,
			{ coal, bone },
			side,
			{ 0.22, 0.21, 0.19, 0.16, 0.13, 0.1, 0.06 },
			1.55,
			-280,
			44
		)
		k:oval(LAVA, 0.3, 0.52, 0.28, at(side * 0.56, -0.44, 0.08, 0, 0, -side * 24), NEON)
		k:oval(GOLD, 0.17, 0.32, 0.2, at(side * 0.55, -0.5, -0.02, 0, 0, -side * 24), NEON)
	end)
	-- Une flamme au front.
	k:oval(rgb(225, 45, 40), 0.3, 0.52, 0.26, at(0, 0.88, -0.56, -10), NEON)
	k:oval(LAVA, 0.21, 0.36, 0.24, at(0, 0.83, -0.62, -10), NEON)
	k:oval(GOLD, 0.12, 0.22, 0.2, at(0, 0.79, -0.68, -10), NEON)
	k:turning(1.6, function()
		for i = 0, 4 do
			local a = i * math.pi * 2 / 5
			k:ball(
				if i % 2 == 0 then LAVA else GOLD,
				0.12,
				at(math.sin(a) * 1.2, -0.5 + (i % 3) * 0.4, math.cos(a) * 1.2),
				NEON
			)
		end
	end)
end

-- Crystal Dominus : une couronne et des ailes de cristal.
function Pets.dominuscristal(k: Kit, c: Color3)
	local lilac, rose, cut = rgb(215, 180, 255), rgb(255, 170, 230), { shine = 0.28 } :: PetKit.Look
	Species.dominus(k, c, {
		trim = lilac,
		trimLook = cut,
		glow = rgb(255, 120, 230),
		hem = { lilac, c, rose },
		cloth = { shine = 0.2 },
	})
	dominusRays(k, 7, -72, 72, 0.54, 0.08, function(i, cf)
		local long = 0.84 - math.abs(i - 3) * 0.13
		k:crystal(({ c, lilac, rose })[i % 3 + 1], 0.2, long, cf, cut)
	end)
	k:sides(function(side)
		k:swinging(at(side * 0.36, -0.56, 0.44, 0, side * 90, 0), 10, 4, 0, function()
			k:group(CFrame.Angles(0, -side * math.pi / 2 - side * 0.35, 0), function()
				for i = 0, 3 do
					k:crystal(
						({ c, lilac, rose, WHITE })[i + 1],
						0.25 - i * 0.02,
						1.3 - i * 0.26,
						at(0, 0, i * 0.04, 0, 0, -side * (30 + i * 28)),
						cut
					)
				end
			end)
		end)
	end)
end

-- Void Dominus : le vide. Des étoiles au fond de la capuche, un œil au front, des tentacules.
function Pets.dominusvide(k: Kit, c: Color3)
	local glow, black = rgb(120, 255, 240), rgb(26, 14, 48)
	Species.dominus(
		k,
		c,
		{ trim = black, trimLook = { shine = 0.16 }, glow = glow, robe = black, bare = true }
	)
	k:sides(function(side)
		dominusHorn(k, { black, c, black, glow }, side, { 0.18, 0.15, 0.11, 0.06 }, 0.82, 70, 58)
	end)
	-- L'œil au front.
	k:group(at(0, 0.8, -0.66, -24), function()
		k:oval(WHITE, 0.44, 0.28, 0.14, at(0, 0, 0), { keep = true })
		k:oval(glow, 0.22, 0.24, 0.1, at(0, 0, -0.045), { neon = true, keep = true })
		k:oval(INK, 0.08, 0.2, 0.08, at(0, 0, -0.075), { keep = true })
	end)
	-- Des étoiles dans le noir.
	for _, p in
		{
			{ 0.24, -0.26, 0.05 },
			{ -0.12, -0.34, 0.035 },
			{ -0.26, 0.24, 0.045 },
			{ 0.1, 0.3, 0.035 },
		}
	do
		k:ball(WHITE, p[3], at(p[1], p[2], -0.53 + p[1] * p[1] * 0.6), { neon = true, keep = true })
	end
	for i = 0, 6 do
		local a = (i + 0.5) / 7 * math.pi * 2
		k:swinging(
			at(math.sin(a) * 0.36, -1.12, -math.cos(a) * 0.3 + 0.12, 0, -math.deg(a), 0),
			10,
			2.6,
			i,
			function()
				k:tube(
					{ black, black, c, glow },
					{ 0.17, 0.14, 0.11, 0.06 },
					0.8,
					-150,
					at(0, 0, 0, 160) * CFrame.Angles(0, math.pi, 0)
				)
			end
		)
	end
	-- Un anneau penché qui tourne autour de lui.
	k:turning(0.9, function()
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			k:oval(
				if i % 2 == 0 then glow else c,
				0.34,
				0.07,
				0.07,
				at(0, -0.1, 0, 0, 0, 16)
					* at(math.sin(a) * 1.24, 0, math.cos(a) * 1.24, 0, math.deg(a), 0),
				NEON
			)
		end
	end)
end

local RAINBOW = {
	rgb(255, 70, 90),
	rgb(255, 160, 50),
	rgb(255, 230, 70),
	rgb(80, 225, 110),
	rgb(70, 170, 255),
	rgb(180, 100, 255),
}

-- Rainbow Dominus : le galon, la robe et l'arc derrière lui, de toutes les couleurs.
function Pets.dominusarcenciel(k: Kit, c: Color3)
	Species.dominus(k, c, {
		trim = RAINBOW,
		trimLook = { shine = 0.1 },
		glow = rgb(255, 250, 200),
		robe = WHITE,
		hem = RAINBOW,
		eyes = "wide",
	})
	-- L'arc-en-ciel : trois bandes, qui finissent dans des nuages.
	for band = 0, 2 do
		dominusRays(k, 9, -92, 92, 0.94 + band * 0.13, 0.34, function(_, cf)
			k:oval(RAINBOW[5 - band * 2], 0.46, 0.17, 0.12, cf)
		end)
	end
	k:sides(function(side)
		for i, p in { { 1.06, -0.12, 0.42 }, { 0.84, -0.16, 0.34 }, { 1.26, -0.18, 0.32 } } do
			k:ball(if i == 1 then WHITE else rgb(236, 244, 255), p[3], at(side * p[1], p[2], 0.34))
		end
	end)
	k:star(GOLD, 0.42, at(0, 0.82, -0.78, -10), { shine = 0.2 })
	k:sides(function(side)
		k:star(GOLD, 0.34, at(side * 0.58, -0.5, -0.24, -10, -side * 28, 0), { shine = 0.2 })
	end)
end

-- Robux Dominus : le meilleur pet du jeu. Vert et or, une couronne, des ailes d'or, et des
-- pièces à gemme et des billets qui tournent autour de lui.
function Pets.dominusrobux(k: Kit, c: Color3)
	local mint, cash = rgb(150, 255, 180), rgb(70, 190, 110)
	Species.dominus(k, c, {
		trim = GOLD,
		glow = mint,
		hem = { GOLD, dark(c, 0.3) },
		cloth = { shine = 0.16 },
	})
	-- La couronne, autour de la capuche.
	dominusRays(k, 5, -72, 72, 0.6, -0.04, function(i, cf)
		local long = 0.62 - math.abs(i - 2) * 0.13
		k:tri(GOLD, 0.26, long, 0.12, cf, METAL)
		k:ball(if i % 2 == 1 then mint else RED, 0.13, cf * at(0, long + 0.02, 0), NEON)
	end)
	k:octa(mint, 0.34, 0.28, 0.32, at(0, 0.76, -0.74, -14), { shine = 0.25 })
	k:featherWings(GOLD, c, 1.5, at(0.32, -0.5, 0.46), { shine = 0.18 })
	k:sides(function(side)
		k:cyl(GOLD, 0.46, 0.08, at(side * 0.56, -0.5, 0.04, 0, 0, -side * 28), METAL)
		k:gem(mint, 0.3, at(side * 0.59, -0.42, 0.04), NEON)
	end)
	k:turning(1.2, function()
		for i = 0, 5 do
			local a = i * math.pi / 3
			local spot =
				at(math.sin(a) * 1.42, 0.02 + (i % 2) * 0.24, math.cos(a) * 1.42, 0, math.deg(a), 0)
			if i % 2 == 0 then
				k:cyl(GOLD, 0.34, 0.07, spot * at(0, 0, 0, 90), METAL)
				k:gem(c, 0.14, spot)
			else
				k:box(cash, 0.4, 0.21, 0.05, spot * at(0, 0, 0, 0, 0, 14))
				k:oval(mint, 0.13, 0.13, 0.08, spot)
			end
		end
	end)
end

return Pets
