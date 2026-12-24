--!strict
-- La tour de l'horloge derrière la maison (amélioration « Base Upgrade » ; redessinée le 24/12 :
-- plus de tour d'hôtel, Nephos ne veut plus rien de casino sur les bases, sauf Devil Jackpot
-- qui garde CasinoTower). Elle grandit à chaque niveau : 3, 5 puis 7 étages. Niveau 2 : la
-- grande horloge. Niveau 3 : un clocher ouvert avec sa cloche d'or, et un toit doré.
--
-- Repère : celui de la base (centre du terrain au sol, -Z vers la ville). Le mur du fond de la
-- maison est à z = 19 : la tour va de z = 21,5 à z = 31,5.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HouseModels = require(Shared:WaitForChild("HouseModels"))
local Sculpt = require(Shared:WaitForChild("Sculpt"))
local Build = require(script.Parent:WaitForChild("Build"))

local ClockTower = {}

type Kit = Sculpt.Kit
type Look = Sculpt.Look

local at, light, dark = Sculpt.at, Sculpt.light, Sculpt.dark
local rgb = Color3.fromRGB
local WHITE, INK, GOLD, NEON = Sculpt.WHITE, Sculpt.INK, Sculpt.GOLD, Sculpt.NEON
local STONE = rgb(178, 172, 190)
local BRASS: Look = { mat = Enum.Material.Foil, shine = 0.1 }
local SMOOTH: Look = { smooth = true, shadow = false }

local FLOOR_HEIGHT = 7
local HALF = 6 -- demi-largeur de la tour
local FRONT_Z = 21.5
local DEPTH = 10
local MID_Z = FRONT_Z + DEPTH / 2
local BOTTOM = 1.6

-- Toit pointu à huit pans, avec son rebord et sa girouette. cf = centre du bas.
local function spire(k: Kit, color: Color3, d: number, h: number, cf: CFrame, flag: Color3)
	k:cyl(dark(color, 0.18), d + 0.6, 0.7, cf * at(0, 0.35, 0))
	k:cone(color, d, h, cf * at(0, 0.7, 0), 8)
	k:ball(GOLD, 1.2, cf * at(0, h + 0.8, 0), BRASS)
	k:cyl(GOLD, 0.28, 3, cf * at(0, h + 2.4, 0), BRASS)
	k:tri(flag, 1.5, 2.4, 0.16, cf * at(0.1, h + 3.1, 0, 0, 0, -90), SMOOTH)
end

-- Un cadran d'horloge (face vers -Z du repère) : bord doré, douze heures et deux aiguilles.
local function dial(k: Kit, d: number, cf: CFrame)
	k:group(cf, function()
		k:disc(GOLD, d + 1, 0.6, at(0, 0, 0), BRASS)
		k:disc(rgb(255, 250, 230), d, 0.7, at(0, 0, 0), SMOOTH)
		for i = 0, 11 do
			local a = math.rad(i * 30)
			local big = i % 3 == 0
			k:box(
				INK,
				if big then 0.4 else 0.24,
				if big then 0.9 else 0.5,
				0.8,
				at(math.sin(a) * d * 0.4, math.cos(a) * d * 0.4, 0, 0, 0, -i * 30),
				SMOOTH
			)
		end
		k:box(INK, 0.44, d * 0.27, 0.9, at(0, 0, 0, 0, 0, 58) * at(0, d * 0.11, 0), SMOOTH)
		k:box(INK, 0.32, d * 0.38, 1, at(0, 0, 0, 0, 0, -60) * at(0, d * 0.16, 0), SMOOTH)
		k:disc(GOLD, 0.9, 1.1, at(0, 0, 0), BRASS)
	end)
end

-- Construit la tour du niveau `level` (1 à 3), aux couleurs `p` de la maison.
function ClockTower.build(
	center: CFrame,
	level: number,
	p: HouseModels.Palette,
	parent: Instance,
	seed: number
): Model
	local model = Instance.new("Model")
	model.Name = "TourHorloge"
	local k = Sculpt.new(model, center, 1, {})
	local rng = Random.new(seed)
	level = math.clamp(level, 1, 3)
	local floors = 1 + 2 * level
	local height = floors * FLOOR_HEIGHT
	local top = BOTTOM + height
	local width = HALF * 2
	local neon = p.roofMaterial == Enum.Material.Neon
	local roof = if neon then rgb(54, 42, 96) else p.roof
	local stone: Look = { solid = true, mat = Enum.Material.Cobblestone }
	local wall: Look = { solid = true, mat = p.wallMaterial }

	-- Socle (on peut marcher dessus), corps de la tour et poutres des coins.
	k:box(STONE, 22, BOTTOM, DEPTH + 2.6, at(0, BOTTOM / 2, MID_Z + 0.1), stone)
	k:box(p.wall, width, height, DEPTH, at(0, BOTTOM + height / 2, MID_Z), wall)
	k:box(STONE, width + 0.9, 2.4, DEPTH + 0.9, at(0, BOTTOM + 1.2, MID_Z), stone)
	for _, x in { -1, 1 } do
		for _, z in { FRONT_Z, FRONT_Z + DEPTH } do
			k:box(p.beam, 1.5, height, 1.5, at(x * HALF, BOTTOM + height / 2, z), p.beamLook)
		end
	end

	local function window(cf: CFrame)
		local lit = rng:NextNumber() < 0.75
		local color = if lit then p.window else rgb(74, 82, 116)
		local look: Look = if lit then NEON else { glass = true }
		k:box(p.trim, 2.5, 3.2, 0.4, cf)
		k:disc(p.trim, 2.5, 0.38, cf * at(0, 1.6, 0))
		k:box(color, 1.8, 2.8, 0.5, cf, look)
		k:disc(color, 1.8, 0.52, cf * at(0, 1.4, 0), look)
		k:box(p.trim, 0.24, 3.6, 0.6, cf * at(0, 0.35, 0), SMOOTH)
	end
	-- (Les trois premiers étages de la façade sont cachés par la maison : rien devant.)
	local clockFloor = if level >= 2 then floors - 1 else -1
	for floor = 0, floors - 1 do
		local y = BOTTOM + floor * FLOOR_HEIGHT
		if floor > 0 then
			k:box(p.beam, width + 1, 0.8, DEPTH + 1, at(0, y, MID_Z), p.beamLook)
		end
		if floor ~= clockFloor then
			if floor > 2 then
				for _, x in { -2.6, 2.6 } do
					window(at(x, y + 3.6, FRONT_Z))
				end
			end
			for _, side in { -1, 1 } do
				window(at(side * HALF, y + 3.6, MID_Z, 0, 90, 0))
			end
			window(at(0, y + 3.6, FRONT_Z + DEPTH))
		end
	end

	-- Deux petites ailes au toit penché, une de chaque côté.
	for _, side in { -1, 1 } do
		local h = 9 + level * 1.5
		k:box(p.wall, 4, h, 7, at(side * 8, BOTTOM + h / 2, MID_Z), wall)
		k:wedge(roof, 7.8, 3.4, 4.8, at(side * 8.2, BOTTOM + h + 1.7, MID_Z, 0, -side * 90, 0), {
			solid = true,
			mat = Enum.Material.RoofShingles,
		})
		window(at(side * 10, BOTTOM + 4.4, MID_Z, 0, 90, 0))
		k:box(p.beam, 4.3, 0.6, 7.4, at(side * 8, BOTTOM + h, MID_Z), p.beamLook)
	end

	k:box(p.trim, width + 2, 0.9, DEPTH + 2, at(0, top + 0.2, MID_Z))
	if level >= 2 then
		local y = top - 3.7
		dial(k, 5.6, at(0, y, FRONT_Z - 0.3))
		for _, side in { -1, 1 } do
			dial(k, 5, at(side * (HALF + 0.3), y, MID_Z, 0, -side * 90, 0))
		end
	end
	local roofTop = at(0, top + 0.6, MID_Z)
	if level < 3 then
		spire(k, roof, 13.4, 9, roofTop, p.shutter)
	else
		-- Clocher ouvert : quatre poteaux, la cloche et un toit doré.
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				k:box(p.beam, 1, 5.4, 1, roofTop * at(x * 3.7, 2.7, z * 3.4), p.beamLook)
			end
		end
		for _, z in { -3.4, 3.4 } do
			k:box(p.trim, 7, 1, 0.4, roofTop * at(0, 0.9, z))
		end
		for _, x in { -3.7, 3.7 } do
			k:box(p.trim, 0.4, 1, 6.6, roofTop * at(x, 0.9, 0))
		end
		k:cyl(GOLD, 1.5, 1, roofTop * at(0, 4.6, 0), BRASS)
		k:oval(GOLD, 2.6, 3.2, 2.6, roofTop * at(0, 3.3, 0), BRASS)
		k:cyl(GOLD, 3.4, 0.7, roofTop * at(0, 2.1, 0), BRASS)
		k:ball(dark(GOLD, 0.35), 0.9, roofTop * at(0, 1.6, 0), BRASS)
		spire(k, GOLD, 11, 6.4, roofTop * at(0, 5.4, 0), p.shutter)
		local glow = k:box(WHITE, 0.5, 0.5, 0.5, roofTop * at(0, 5, 0), {
			alpha = 1,
			shadow = false,
		})
		Build.light(glow, light(GOLD, 0.2), 30, 1.6)
	end
	model.Parent = parent
	return model
end

return ClockTower
