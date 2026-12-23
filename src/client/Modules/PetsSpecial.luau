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
	-- Casquette.
	k:oval(RED, 0.98, 0.52, 0.94, at(0, 0.3, 0.04, 4))
	k:oval(WHITE, 0.4, 0.34, 0.2, at(0, 0.36, -0.36, -28))
	k:star(GOLD, 0.24, at(0, 0.37, -0.47, -28))
	k:oval(dark(RED, 0.12), 0.7, 0.08, 0.56, at(0, 0.24, -0.6, -8))
	k:ball(WHITE, 0.12, at(0, 0.56, 0.02))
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
			k:box(RED, 0.035, 0.17, 0.035, at(0.014, -0.012, -0.015, 0, 0, -22))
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
-- Dominus (œufs Robux) : la même capuche, un thème chacun
------------------------------------------------------------------------

-- Stone Dominus : taillé dans la roche, de la mousse et des runes.
function Pets.dominuspierre(k: Kit, c: Color3)
	local moss = rgb(105, 170, 75)
	Species.dominus(k, c, {
		trim = dark(c, 0.35),
		glow = rgb(120, 230, 255),
		spike = light(c, 0.2),
		cloth = ROCK,
		spikeLook = ROCK,
	})
	for i, p in
		{
			{ -0.42, 0.42, -0.12, 0.42 },
			{ 0.5, 0.2, 0.16, 0.34 },
			{ -0.46, -0.5, 0.0, 0.4 },
			{ 0.3, 0.46, 0.3, 0.36 },
		}
	do
		k:oval(
			if i % 2 == 0 then light(moss, 0.12) else moss,
			p[4],
			0.17,
			p[4],
			at(p[1], p[2], p[3], 0, 0, -p[1] * 70)
		)
	end
	k:sides(function(side)
		k:box(c, 0.34, 0.3, 0.36, at(side * 0.66, -0.74, -0.1, 10, 20, side * 20), ROCK)
	end)
end

-- Frost Dominus : givre, cristaux et stalactites.
function Pets.dominusgivre(k: Kit, c: Color3)
	Species.dominus(k, c, {
		trim = WHITE,
		glow = rgb(90, 235, 255),
		spike = rgb(200, 240, 255),
		spikeLook = { shine = 0.2 },
	})
	k:sides(function(side)
		k:crystal(rgb(185, 235, 255), 0.2, 0.52, at(side * 0.5, -0.5, 0.12, 0, 0, -side * 40))
		k:crystal(WHITE, 0.15, 0.36, at(side * 0.56, -0.52, -0.08, 0, 0, -side * 62))
	end)
	for i, x in { -0.34, -0.14, 0.12, 0.32 } do
		k:tri(
			rgb(225, 248, 255),
			0.13,
			0.24 + (i % 2) * 0.1,
			0.09,
			at(x, 0.4 - math.abs(x) * 0.25, -0.54, 0, 0, 180),
			{ shine = 0.2 }
		)
	end
end

-- Emerald Dominus : des émeraudes taillées et de l'or.
function Pets.dominusemeraude(k: Kit, c: Color3)
	local gem = rgb(60, 255, 150)
	Species.dominus(
		k,
		c,
		{ trim = GOLD, glow = gem, spike = rgb(30, 220, 120), spikeLook = { shine = 0.3 } }
	)
	k:octa(gem, 0.32, 0.24, 0.3, at(0, 0.6, -0.42, -14), { shine = 0.25 })
	k:sides(function(side)
		k:gem(rgb(30, 220, 120), 0.27, at(side * 0.56, -0.52, 0), { shine = 0.3 })
		k:cyl(GOLD, 0.34, 0.06, at(side * 0.55, -0.6, 0.01, 0, 0, -side * 26), METAL)
	end)
end

-- Shadow Dominus : des cornes, des ailes de nuit et des flammes noires.
function Pets.dominusombre(k: Kit, c: Color3)
	local glow = rgb(190, 70, 255)
	Species.dominus(k, c, { trim = rgb(35, 24, 52), glow = glow, spike = rgb(35, 24, 52) })
	k:batWings(rgb(35, 24, 52), dark(glow, 0.35), 1.2, at(0.26, -0.5, 0.42))
	k:sides(function(side)
		k:tube(
			{ rgb(35, 24, 52), rgb(70, 45, 105), glow },
			{ 0.15, 0.12, 0.05 },
			0.66,
			-80,
			at(side * 0.5, 0.3, 0.04, 0, side * 90, 0) * CFrame.Angles(math.rad(64), 0, 0)
		)
	end)
end

-- Golden Dominus : tout en or, avec couronne, lauriers et ailes.
function Pets.dominusdore(k: Kit, c: Color3)
	local pale = rgb(255, 238, 150)
	Species.dominus(
		k,
		c,
		{ trim = pale, glow = rgb(255, 120, 40), spike = pale, cloth = { shine = 0.28 } }
	)
	k:featherWings(c, pale, 1.3, at(0.3, -0.46, 0.4), { shine = 0.25 })
	k:sides(function(side)
		for i = 0, 2 do
			k:leaf(
				rgb(235, 165, 20),
				0.17,
				0.3,
				at(
					side * (0.56 + i * 0.03),
					0.02 + i * 0.17,
					-0.2 + i * 0.04,
					-20,
					0,
					-side * (62 - i * 18)
				)
			)
		end
	end)
	k:gem(RED, 0.24, at(0, 0.52, -0.5), NEON)
	k:turning(1.4, function()
		for i = 0, 3 do
			local a = i * math.pi / 2
			k:cyl(
				GOLD,
				0.26,
				0.06,
				at(math.sin(a) * 1.3, 0.1, math.cos(a) * 1.3, 90, math.deg(a), 0),
				METAL
			)
		end
	end)
end

-- Crimson Dominus : du sang et des flammes, de grandes cornes de bélier.
function Pets.dominuscramoisi(k: Kit, c: Color3)
	Species.dominus(
		k,
		c,
		{ trim = rgb(60, 16, 26), glow = rgb(255, 190, 60), spike = LAVA, spikeLook = NEON }
	)
	k:sides(function(side)
		k:tube(
			{ rgb(60, 16, 26), rgb(95, 26, 38) },
			{ 0.19, 0.18, 0.16, 0.13, 0.1, 0.06 },
			1.3,
			-250,
			at(side * 0.5, 0.26, 0.02, 0, side * 90, 0) * CFrame.Angles(math.rad(48), 0, 0)
		)
		k:tri(LAVA, 0.27, 0.5, 0.1, at(side * 0.5, -0.5, 0.1, 0, 0, -side * 42), NEON)
	end)
end

-- Crystal Dominus : une capuche de verre et des ailes de cristal.
function Pets.dominuscristal(k: Kit, c: Color3)
	local lilac = rgb(215, 180, 255)
	Species.dominus(k, c, {
		trim = lilac,
		glow = rgb(255, 120, 230),
		spike = WHITE,
		cloth = { shine = 0.3 },
		spikeLook = { shine = 0.35 },
	})
	k:sides(function(side)
		k:swinging(at(side * 0.34, -0.5, 0.4, 0, side * 90, 0), 10, 4, 0, function()
			k:group(CFrame.Angles(0, -side * math.pi / 2 - side * 0.35, 0), function()
				for i = 0, 2 do
					k:crystal(
						({ c, lilac, rgb(255, 190, 235) })[i + 1],
						0.24,
						1.16 - i * 0.26,
						at(0, 0, i * 0.04, 0, 0, -side * (36 + i * 34)),
						{ shine = 0.25 }
					)
				end
			end)
		end)
	end)
end

-- Void Dominus : le vide, des tentacules sous la cape et un œil au front.
function Pets.dominusvide(k: Kit, c: Color3)
	local glow, black = rgb(120, 255, 240), rgb(24, 12, 44)
	Species.dominus(
		k,
		c,
		{ trim = black, glow = glow, spike = black, spikeLook = { shine = 0.15 } }
	)
	k:oval(WHITE, 0.42, 0.27, 0.12, at(0, 0.5, -0.5, -20), { keep = true })
	k:oval(glow, 0.21, 0.23, 0.1, at(0, 0.5, -0.54, -20), { neon = true, keep = true })
	k:oval(INK, 0.08, 0.2, 0.08, at(0, 0.5, -0.57, -20), { keep = true })
	for i = 0, 5 do
		local a = (i + 0.5) / 6 * math.pi * 2
		k:swinging(
			at(math.sin(a) * 0.36, -1.0, -math.cos(a) * 0.32 + 0.08, 0, -math.deg(a), 0),
			10,
			2.6,
			i,
			function()
				k:tube(
					{ black, c },
					{ 0.15, 0.13, 0.1, 0.06 },
					0.72,
					-150,
					at(0, 0, 0, 160) * CFrame.Angles(0, math.pi, 0)
				)
			end
		)
	end
end

local RAINBOW = {
	rgb(255, 70, 90),
	rgb(255, 160, 50),
	rgb(255, 230, 70),
	rgb(80, 225, 110),
	rgb(70, 170, 255),
	rgb(180, 100, 255),
}

-- Rainbow Dominus : une couronne et un arc de toutes les couleurs.
function Pets.dominusarcenciel(k: Kit, c: Color3)
	Species.dominus(
		k,
		c,
		{ trim = WHITE, glow = rgb(255, 250, 200), spike = rgb(255, 230, 70), spikeLook = NEON }
	)
	for i, color in RAINBOW do
		local a = math.rad((i - 3.5) * 27)
		k:oval(
			color,
			0.3,
			0.72,
			0.13,
			at(math.sin(a) * 1.02, math.cos(a) * 1.02 - 0.02, 0.24, 0, 0, -math.deg(a)),
			NEON
		)
		-- Rubans arc-en-ciel sous la cape.
		k:wag(at((i - 3.5) * 0.15, -1.08, 0.36, 150), 10, 3, function()
			k:oval(color, 0.13, 0.62, 0.06, at(0, 0.26, 0))
		end)
	end
	k:sides(function(side)
		k:star(rgb(255, 230, 70), 0.34, at(side * 0.5, -0.5, -0.2, 0, -side * 24, 0))
	end)
end

-- Robux Dominus : le meilleur pet du jeu. Vert et or, billets, gemmes et double anneau.
function Pets.dominusrobux(k: Kit, c: Color3)
	local mint = rgb(150, 255, 180)
	Species.dominus(k, c, { trim = GOLD, glow = mint, spike = GOLD, cloth = { shine = 0.2 } })
	k:featherWings(c, GOLD, 1.45, at(0.3, -0.42, 0.4), { shine = 0.15 })
	k:gem(mint, 0.3, at(0, 0.6, -0.44), NEON)
	k:sides(function(side)
		k:gem(GOLD, 0.27, at(side * 0.56, -0.5, -0.04), METAL)
	end)
	-- Pièces à gemme verte et billets en orbite.
	k:turning(1.2, function()
		for i = 0, 5 do
			local a = i * math.pi / 3
			local spot =
				at(math.sin(a) * 1.38, 0.12 + (i % 2) * 0.24, math.cos(a) * 1.38, 0, math.deg(a), 0)
			if i % 2 == 0 then
				k:cyl(GOLD, 0.32, 0.07, spot * at(0, 0, 0, 90), METAL)
				k:gem(c, 0.13, spot)
			else
				k:box(rgb(70, 190, 110), 0.38, 0.2, 0.05, spot * at(0, 0, 0, 0, 0, 14))
				k:oval(mint, 0.13, 0.13, 0.08, spot)
			end
		end
	end)
end

return Pets
