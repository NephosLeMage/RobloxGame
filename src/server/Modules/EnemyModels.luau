--!strict
-- Le dessin des ennemis des mondes (demande de Nephos du 20/12), tout en Parts (aucune image).
-- Un ennemi par biome : abeille, souche, requin des sables, momie, scorpion, bonhomme de
-- neige, golem, slime, champignon, fantôme, étoile, tiki, poisson-globe, nuage d'orage,
-- robot et œil du vide. Ils ont tous des yeux en colère.
--
-- Chaque modèle a une pièce invisible « Root » au centre du corps. EnemySystem la déplace ;
-- les autres pièces y sont soudées et suivent. Rien ne touche ni ne bloque les joueurs.
-- L'avant du modèle est -Z (il regarde son joueur).

local EnemyModels = {}

export type Built = {
	model: Model,
	root: Part,
	height: number, -- hauteur du centre (Root) au-dessus du sol
	flying: boolean, -- vole et flotte (abeille, fantôme...) au lieu de sautiller
	radius: number, -- rayon du corps (pour le toucher avec le marteau)
	status: TextLabel, -- petite ligne sous le nom (« Stunned! »...)
	stars: ParticleEmitter, -- étoiles quand il est assommé
	smoke: ParticleEmitter, -- fumée quand il apparaît ou disparaît
}

type Kit = {
	block: (size: Vector3, color: Color3, offset: CFrame, neon: boolean?) -> Part,
	ball: (diameter: number, color: Color3, offset: CFrame, neon: boolean?) -> Part,
	oval: (size: Vector3, color: Color3, offset: CFrame, neon: boolean?) -> Part,
	-- Cylindre couché le long de X (tourner l'offset pour le mettre debout).
	cyl: (length: number, diameter: number, color: Color3, offset: CFrame, neon: boolean?) -> Part,
	wedge: (size: Vector3, color: Color3, offset: CFrame) -> WedgePart,
	-- Deux yeux en colère sur l'avant : blanc, pupille rouge et sourcil penché.
	-- Avec glow : des fentes lumineuses de cette couleur à la place.
	eyes: (y: number, z: number, spread: number, size: number, glow: Color3?) -> (),
}

local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(35, 25, 40)
local RED = Color3.fromRGB(255, 40, 40)

local function at(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end

-- Angles en degrés.
local function rot(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

-- Debout (pour les cylindres, couchés le long de X par défaut).
local UP = rot(0, 0, 90)

local function makeKit(model: Model, root: Part, k: number): Kit
	local function place(p: BasePart, offset: CFrame)
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = root.CFrame * CFrame.new(offset.Position * k) * offset.Rotation
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = p
		weld.Parent = p
		p.Parent = model
	end
	local function new(
		shape: Enum.PartType,
		size: Vector3,
		color: Color3,
		offset: CFrame,
		neon: boolean?
	): Part
		local p = Instance.new("Part")
		p.Shape = shape
		p.Size = size * k
		p.Color = color
		p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		place(p, offset)
		return p
	end

	local kit = {} :: Kit
	kit.block = function(size: Vector3, color: Color3, offset: CFrame, neon: boolean?): Part
		return new(Enum.PartType.Block, size, color, offset, neon)
	end
	kit.ball = function(diameter: number, color: Color3, offset: CFrame, neon: boolean?): Part
		return new(Enum.PartType.Ball, Vector3.one * diameter, color, offset, neon)
	end
	kit.oval = function(size: Vector3, color: Color3, offset: CFrame, neon: boolean?): Part
		local p = new(Enum.PartType.Block, size, color, offset, neon)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end
	kit.cyl = function(
		length: number,
		diameter: number,
		color: Color3,
		offset: CFrame,
		neon: boolean?
	): Part
		return new(
			Enum.PartType.Cylinder,
			Vector3.new(length, diameter, diameter),
			color,
			offset,
			neon
		)
	end
	kit.wedge = function(size: Vector3, color: Color3, offset: CFrame): WedgePart
		local p = Instance.new("WedgePart")
		p.Size = size * k
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		place(p, offset)
		return p
	end
	kit.eyes = function(y: number, z: number, spread: number, size: number, glow: Color3?)
		for _, side in { -1, 1 } do
			local x = side * spread
			if glow then
				kit.block(
					Vector3.new(size * 1.1, size * 0.35, 0.15),
					glow,
					at(x, y, z - 0.05) * rot(0, 0, side * 18),
					true
				)
			else
				kit.ball(size, WHITE, at(x, y, z))
				kit.ball(size * 0.45, RED, at(x, y - size * 0.05, z - size * 0.33), true)
				-- Sourcils penchés vers le milieu : l'air méchant.
				kit.block(
					Vector3.new(size * 1.2, size * 0.25, size * 0.3),
					DARK,
					at(x, y + size * 0.55, z - size * 0.2) * rot(0, 0, side * 20)
				)
			end
		end
	end
	return kit
end

-- Un dessin par sorte d'ennemi. Renvoie (hauteur du centre, vole ?, rayon).
type Drawer = (kit: Kit, color: Color3, accent: Color3) -> (number, boolean, number)

local DRAWERS: { [string]: Drawer } = {}

DRAWERS.bee = function(kit: Kit, color: Color3, accent: Color3): (number, boolean, number)
	kit.oval(Vector3.new(3, 2.6, 3.6), color, at(0, 0, 0.3))
	for _, z in { 0.1, 1.1 } do
		kit.cyl(0.5, 2.75, accent, at(0, 0, z) * rot(0, 90, 0))
	end
	kit.ball(2.1, color, at(0, 0.3, -1.6))
	kit.eyes(0.55, -2.5, 0.45, 0.6)
	for _, side in { -1, 1 } do
		local wing = kit.oval(
			Vector3.new(0.2, 1.6, 2.4),
			WHITE,
			at(side * 1.2, 1.4, 0.3) * rot(0, 0, side * -30)
		)
		wing.Transparency = 0.35
		kit.block(
			Vector3.new(0.12, 0.9, 0.12),
			accent,
			at(side * 0.4, 1.6, -1.8) * rot(0, 0, side * -20)
		)
		kit.ball(0.3, accent, at(side * 0.55, 2.05, -1.8))
	end
	kit.wedge(Vector3.new(0.4, 0.5, 1.2), accent, at(0, -0.1, 2.5) * rot(0, 180, 0))
	return 4.2, true, 1.8
end

DRAWERS.stump = function(kit: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local wood = color:Lerp(DARK, 0.25)
	kit.cyl(3.6, 3.4, color, UP)
	kit.cyl(0.25, 3.1, color:Lerp(WHITE, 0.35), at(0, 1.85, 0) * UP)
	for _, d in { 0.4, 0.9, 1.4 } do
		kit.cyl(0.28, 3.1 - d * 1.6, wood, at(0, 1.86, 0) * UP)
	end
	kit.ball(1.3, accent, at(0.7, 2.3, 0.4))
	kit.ball(0.9, accent, at(-0.5, 2.2, 0.7))
	for i = 0, 3 do
		local angle = i * 90 + 45
		kit.block(Vector3.new(0.7, 0.6, 1.4), wood, rot(0, angle, 0) * at(0, -1.55, -1.6))
	end
	kit.eyes(0.5, -1.7, 0.7, 0.8)
	kit.block(Vector3.new(1.4, 0.3, 0.1), DARK, at(0, -0.5, -1.72))
	return 1.8, false, 1.8
end

DRAWERS.shark = function(kit: Kit, color: Color3, accent: Color3): (number, boolean, number)
	kit.oval(Vector3.new(2.4, 2.2, 6), color, at(0, 0, 0))
	kit.oval(Vector3.new(2, 1.2, 5), accent, at(0, -0.5, -0.2))
	kit.wedge(Vector3.new(0.4, 2, 2), color, at(0, 1.8, 0.4))
	kit.block(Vector3.new(0.3, 2.2, 1.2), color, at(0, 0.5, 3.2) * rot(25, 0, 0))
	for _, side in { -1, 1 } do
		kit.wedge(
			Vector3.new(0.25, 0.8, 1.4),
			color,
			at(side * 1.3, -0.5, -0.3) * rot(0, 0, side * -60)
		)
	end
	kit.block(Vector3.new(1.6, 0.45, 0.1), DARK, at(0, -0.35, -2.85))
	for i = -2, 2 do
		kit.wedge(Vector3.new(0.18, 0.3, 0.1), WHITE, at(i * 0.3, -0.25, -2.92) * rot(0, 0, 180))
	end
	kit.eyes(0.4, -2.45, 0.85, 0.55)
	return 1.3, false, 2.4
end

DRAWERS.mummy = function(kit: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local band = color:Lerp(DARK, 0.2)
	kit.block(Vector3.new(2.2, 2.4, 1.2), color, at(0, 0, 0))
	kit.block(Vector3.new(1.6, 1.6, 1.6), color, at(0, 2, 0))
	for _, side in { -1, 1 } do
		kit.block(Vector3.new(0.9, 1.6, 1), color, at(side * 0.55, -2, 0))
		kit.block(Vector3.new(0.7, 0.7, 2.1), color, at(side * 1.45, 0.6, -0.8))
	end
	for i, y in { -0.7, 0.1, 0.8, 1.6, 2.5 } do
		local z = if y > 1.2 then -0.82 else -0.62
		kit.block(
			Vector3.new(if y > 1.2 then 1.7 else 2.3, 0.18, 0.08),
			band,
			at(0, y, z) * rot(0, 0, if i % 2 == 0 then 8 else -8)
		)
	end
	kit.eyes(2.1, -0.82, 0.35, 0.5, accent)
	return 2.8, false, 1.5
end

DRAWERS.scorpion = function(kit: Kit, color: Color3, accent: Color3): (number, boolean, number)
	kit.oval(Vector3.new(2.6, 1.2, 3.4), color, at(0, 0, 0.2))
	kit.oval(Vector3.new(2, 1, 1.4), color, at(0, 0.05, -1.7))
	for _, side in { -1, 1 } do
		for i = -1, 1 do
			kit.block(
				Vector3.new(1.6, 0.25, 0.25),
				color:Lerp(DARK, 0.3),
				at(side * 1.4, -0.35, i * 0.8) * rot(0, 0, side * 30)
			)
		end
		kit.block(
			Vector3.new(0.4, 0.35, 1.4),
			color,
			at(side * 1.2, 0, -2.4) * rot(0, side * -25, 0)
		)
		kit.ball(0.9, color:Lerp(DARK, 0.15), at(side * 1.55, 0.05, -3.2))
	end
	-- La queue qui se recourbe au-dessus du dos.
	local points = { at(0, 0.5, 1.9), at(0, 1.3, 2.3), at(0, 2.2, 2.1), at(0, 2.8, 1.4) }
	for i, offset in points do
		kit.ball(0.9 - i * 0.1, color, offset)
	end
	kit.wedge(Vector3.new(0.3, 0.5, 0.8), accent, at(0, 2.75, 0.8) * rot(180, 0, 0))
	kit.ball(0.35, accent, at(0, 2.75, 0.7), true)
	kit.eyes(0.4, -2.35, 0.4, 0.45)
	return 1.1, false, 2
end

DRAWERS.snowman = function(kit: Kit, color: Color3, accent: Color3): (number, boolean, number)
	kit.ball(3.4, color, at(0, 0, 0))
	kit.ball(2.6, color, at(0, 2.3, 0))
	kit.ball(1.9, color, at(0, 4, 0))
	kit.cyl(1.2, 0.35, accent, at(0, 3.95, -1.3) * rot(0, 90, 0))
	kit.cyl(0.15, 2, DARK, at(0, 4.85, 0) * UP)
	kit.cyl(1.1, 1.3, DARK, at(0, 5.4, 0) * UP)
	kit.cyl(0.25, 1.35, RED, at(0, 5.05, 0) * UP)
	for _, side in { -1, 1 } do
		kit.block(
			Vector3.new(1.8, 0.2, 0.2),
			Color3.fromRGB(110, 75, 45),
			at(side * 2, 2.7, 0) * rot(0, 0, side * 30)
		)
	end
	for _, y in { 2.7, 2.2, 1.7 } do
		kit.ball(0.3, DARK, at(0, y, -1.27))
	end
	kit.eyes(4.25, -0.85, 0.35, 0.45)
	return 1.7, false, 1.8
end

DRAWERS.golem = function(kit: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local dark = color:Lerp(DARK, 0.25)
	kit.block(Vector3.new(3.4, 3, 2.2), color, at(0, 0, 0))
	kit.block(Vector3.new(1.8, 1.4, 1.6), dark, at(0, 2.2, -0.2))
	for _, side in { -1, 1 } do
		kit.block(Vector3.new(1.2, 3.2, 1.2), dark, at(side * 2.35, -0.4, 0) * rot(0, 0, side * 8))
		kit.block(Vector3.new(1.4, 1.2, 1.4), color, at(side * 2.5, -2.1, 0))
		kit.block(Vector3.new(1.2, 1.6, 1.3), dark, at(side * 0.9, -2.3, 0))
		kit.block(
			Vector3.new(0.6, 1.4, 0.6),
			accent,
			at(side * 1.6, 1.8, 0.3) * rot(20, 0, side * -25),
			true
		)
	end
	kit.block(Vector3.new(1.4, 1, 0.1), accent, at(0, 0.2, -1.12), true)
	kit.eyes(2.3, -1.02, 0.42, 0.55, accent)
	return 3.1, false, 2.2
end

DRAWERS.blob = function(kit: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local body = kit.oval(Vector3.new(3.8, 3.2, 3.8), color, at(0, 0, 0))
	body.Transparency = 0.15
	kit.ball(1.4, accent, at(0, -0.2, 0.3), true)
	for i = 0, 4 do
		local angle = i * 72
		kit.ball(0.7, color, rot(0, angle, 0) * at(0, -1.3, -1.6))
	end
	kit.ball(0.5, accent, at(1, 1.2, -1.2), true)
	kit.ball(0.4, accent, at(-1.2, 0.7, -1.3), true)
	kit.eyes(0.45, -1.7, 0.6, 0.75)
	kit.block(Vector3.new(1.2, 0.3, 0.1), DARK, at(0, -0.45, -1.82))
	return 1.6, false, 1.9
end

DRAWERS.shroom = function(kit: Kit, color: Color3, accent: Color3): (number, boolean, number)
	kit.cyl(2.4, 2, accent, at(0, 0, 0) * UP)
	kit.oval(Vector3.new(4.6, 2.4, 4.6), color, at(0, 1.6, 0))
	for i = 0, 5 do
		local angle = i * 60
		kit.ball(0.6, WHITE, rot(0, angle, 0) * at(0, 2, -1.7))
	end
	kit.ball(0.8, WHITE, at(0, 2.8, 0))
	for _, side in { -1, 1 } do
		kit.oval(Vector3.new(0.8, 0.5, 1.1), color:Lerp(DARK, 0.3), at(side * 0.55, -1.2, -0.3))
	end
	kit.eyes(0.15, -1.05, 0.42, 0.55)
	kit.block(Vector3.new(0.8, 0.25, 0.1), DARK, at(0, -0.55, -1.02))
	return 1.45, false, 2.3
end

DRAWERS.ghost = function(kit: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local body = kit.oval(Vector3.new(2.8, 3.6, 2.8), color, at(0, 0, 0))
	body.Transparency = 0.25
	for i = 0, 5 do
		local angle = i * 60
		local tail = kit.ball(0.9, color, rot(0, angle, 0) * at(0, -1.6, -0.9))
		tail.Transparency = 0.25
	end
	for _, side in { -1, 1 } do
		local arm = kit.oval(
			Vector3.new(0.6, 0.6, 1.6),
			color,
			at(side * 1.4, 0, -0.7) * rot(0, side * -20, 0)
		)
		arm.Transparency = 0.25
	end
	kit.eyes(0.6, -1.35, 0.45, 0.6, accent)
	kit.oval(Vector3.new(0.7, 0.8, 0.2), DARK, at(0, -0.3, -1.3))
	return 4, true, 1.5
end

DRAWERS.star = function(kit: Kit, color: Color3, accent: Color3): (number, boolean, number)
	kit.ball(2.4, color, at(0, 0, 0))
	for i = 0, 4 do
		local angle = i * 72
		kit.block(Vector3.new(1.1, 2.4, 0.9), color, rot(0, 0, angle) * at(0, 1.5, 0))
		kit.block(Vector3.new(0.4, 0.4, 0.95), accent, rot(0, 0, angle) * at(0, 2.6, 0), true)
	end
	kit.eyes(0.3, -1.05, 0.45, 0.55, accent)
	kit.block(Vector3.new(0.9, 0.2, 0.1), accent, at(0, -0.45, -1.12), true)
	return 4.5, true, 2
end

DRAWERS.tiki = function(kit: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local dark = color:Lerp(DARK, 0.3)
	kit.block(Vector3.new(2.6, 4, 1.6), color, at(0, 0, 0))
	for i = -2, 2 do
		kit.block(
			Vector3.new(0.4, 1.6, 0.3),
			if i % 2 == 0 then accent else RED,
			at(i * 0.5, 2.6, 0.2) * rot(0, 0, i * -15)
		)
	end
	kit.block(Vector3.new(2.7, 0.3, 1.7), dark, at(0, 0.3, 0))
	kit.eyes(1.1, -0.95, 0.6, 0.75)
	kit.block(Vector3.new(1.8, 0.8, 0.12), DARK, at(0, -0.9, -0.82))
	for i = -2, 2 do
		kit.block(Vector3.new(0.25, 0.3, 0.1), WHITE, at(i * 0.35, -0.65, -0.9))
	end
	for _, side in { -1, 1 } do
		kit.block(Vector3.new(0.8, 1, 0.9), dark, at(side * 0.7, -2.4, 0))
	end
	return 2.8, false, 1.6
end

DRAWERS.puffer = function(kit: Kit, color: Color3, accent: Color3): (number, boolean, number)
	kit.ball(3.2, color, at(0, 0, 0))
	kit.oval(Vector3.new(2.4, 1.4, 2.4), color:Lerp(WHITE, 0.5), at(0, -0.9, 0))
	-- Piquants tout autour (directions régulières sur une boule).
	local count = 16
	for i = 0, count - 1 do
		local y = 1 - (i + 0.5) / count * 2
		local r = math.sqrt(1 - y * y)
		local angle = i * 2.4
		local direction = Vector3.new(math.cos(angle) * r, y, math.sin(angle) * r)
		local position = direction * 1.65
		kit.block(Vector3.new(0.22, 0.22, 0.9), accent, CFrame.lookAt(position, position * 2))
	end
	kit.wedge(Vector3.new(0.3, 1.2, 1), color, at(0, 0.2, 1.9))
	kit.eyes(0.35, -1.45, 0.6, 0.65)
	kit.ball(0.5, DARK, at(0, -0.4, -1.55))
	return 3, true, 1.9
end

DRAWERS.cloud = function(kit: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local parts = {
		{ 2.6, at(0, 0, 0) },
		{ 2, at(-1.5, -0.2, 0.2) },
		{ 2, at(1.5, -0.2, 0.2) },
		{ 1.8, at(-0.7, 0.9, 0.4) },
		{ 1.7, at(0.9, 0.8, 0.5) },
	}
	for _, info in parts do
		kit.ball(info[1] :: number, color, info[2] :: CFrame)
	end
	-- Éclair sous le nuage.
	kit.block(Vector3.new(0.35, 1.2, 0.3), accent, at(0.2, -1.6, 0) * rot(0, 0, 25), true)
	kit.block(Vector3.new(0.35, 1.2, 0.3), accent, at(-0.05, -2.4, 0) * rot(0, 0, -25), true)
	kit.block(Vector3.new(0.35, 1, 0.3), accent, at(0.2, -3.1, 0) * rot(0, 0, 25), true)
	kit.eyes(0.2, -1.2, 0.5, 0.6)
	kit.block(Vector3.new(1, 0.22, 0.1), DARK, at(0, -0.5, -1.15))
	return 5.5, true, 2.3
end

DRAWERS.robot = function(kit: Kit, color: Color3, accent: Color3): (number, boolean, number)
	local metal = color:Lerp(WHITE, 0.25)
	kit.block(Vector3.new(2.6, 2.2, 2), color, at(0, 0, 0))
	kit.block(Vector3.new(2, 1.6, 1.8), metal, at(0, 1.9, 0))
	kit.block(Vector3.new(1.7, 0.45, 0.1), accent, at(0, 2, -0.92), true)
	kit.block(Vector3.new(0.1, 0.8, 0.1), DARK, at(0, 3.1, 0))
	kit.ball(0.35, accent, at(0, 3.55, 0), true)
	kit.block(Vector3.new(1.2, 0.2, 0.1), Color3.fromRGB(255, 60, 200), at(-0.4, -0.3, -1.02), true)
	kit.block(Vector3.new(0.6, 0.2, 0.1), accent, at(0.6, 0.3, -1.02), true)
	for _, side in { -1, 1 } do
		kit.block(Vector3.new(0.6, 2, 0.6), metal, at(side * 1.65, -0.2, 0))
		kit.block(Vector3.new(0.8, 1.4, 0.9), DARK, at(side * 0.6, -1.8, 0))
	end
	kit.eyes(2.05, -0.95, 0.45, 0.35, RED)
	return 2.5, false, 1.6
end

DRAWERS.eye = function(kit: Kit, color: Color3, accent: Color3): (number, boolean, number)
	kit.ball(3.4, color, at(0, 0, 0))
	kit.oval(Vector3.new(2.6, 2.6, 0.9), WHITE, at(0, 0, -1.3))
	kit.ball(1.3, accent, at(0, 0, -1.55), true)
	kit.ball(0.6, DARK, at(0, 0, -2))
	-- Paupières en colère.
	for _, side in { -1, 1 } do
		kit.block(
			Vector3.new(1.6, 0.35, 0.4),
			DARK,
			at(side * 0.6, 1.3, -1.6) * rot(0, 0, side * 22)
		)
	end
	for i = 0, 3 do
		local angle = i * 90 + 45
		kit.block(
			Vector3.new(0.35, 1.8, 0.35),
			color,
			rot(0, angle, 0) * at(0, -2, -1) * rot(-25, 0, 0)
		)
		kit.ball(0.45, accent, rot(0, angle, 0) * at(0, -2.9, -1.4), true)
	end
	return 4.5, true, 1.9
end

-- Construit l'ennemi `info` à `cframe` (au sol), à la taille `scale`.
function EnemyModels.build(
	name: string,
	kind: string,
	color: Color3,
	accent: Color3,
	scale: number,
	cframe: CFrame
): Built
	local model = Instance.new("Model")
	model.Name = name
	local drawer = DRAWERS[kind] or DRAWERS.blob

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one * 2 * scale
	root.Transparency = 1
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	root.Anchored = false
	root.Parent = model
	model.PrimaryPart = root

	-- On dessine à l'endroit final : le centre est posé plus haut une fois la hauteur connue.
	-- (Les pièces sont placées par rapport à Root, puis tout monte ensemble.)
	root.CFrame = cframe
	local kit = makeKit(model, root, scale)
	local height, flying, radius = drawer(kit, color, accent)
	height *= scale
	radius *= scale
	model:PivotTo(cframe * CFrame.new(0, height, 0))

	-- Nom au-dessus (seul son joueur le voit : EnemyController cache les autres ennemis).
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Etiquette"
	billboard.Size = UDim2.fromOffset(220, 46)
	billboard.StudsOffset = Vector3.new(0, 4 * scale, 0)
	billboard.MaxDistance = 120
	billboard.Parent = root
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, 0, 0.6, 0)
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.Text = name
	title.TextColor3 = Color3.fromRGB(255, 90, 80)
	title.TextStrokeTransparency = 0.2
	title.Parent = billboard
	local status = Instance.new("TextLabel")
	status.Name = "Etat"
	status.BackgroundTransparency = 1
	status.Position = UDim2.fromScale(0, 0.6)
	status.Size = UDim2.new(1, 0, 0.4, 0)
	status.Font = Enum.Font.FredokaOne
	status.TextScaled = true
	status.Text = "is chasing you!"
	status.TextColor3 = Color3.fromRGB(255, 255, 255)
	status.TextStrokeTransparency = 0.3
	status.Parent = billboard

	-- Petites étincelles de sa couleur, et des étoiles quand il est assommé.
	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(accent)
	sparks.LightEmission = 0.6
	sparks.Rate = 3
	sparks.Lifetime = NumberRange.new(0.6, 1.2)
	sparks.Speed = NumberRange.new(0.5, 1.5)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Size = NumberSequence.new(0.35 * scale, 0)
	sparks.Parent = root
	local stars = Instance.new("ParticleEmitter")
	stars.Name = "Etoiles"
	stars.Color = ColorSequence.new(Color3.fromRGB(255, 230, 90))
	stars.LightEmission = 1
	stars.Enabled = false
	stars.Speed = NumberRange.new(4, 8)
	stars.Lifetime = NumberRange.new(0.4, 0.7)
	stars.SpreadAngle = Vector2.new(180, 180)
	stars.Size = NumberSequence.new(0.7, 0)
	stars.Parent = root
	-- Contour sombre : il ne se fond plus dans le sol de son monde (contrôle du 20/12 : le
	-- scorpion rouge sur le sol rouge du canyon).
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = Color3.fromRGB(25, 15, 30)
	outline.OutlineTransparency = 0
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = model
	-- Nuage de fumée quand il apparaît ou disparaît (20/12, « plus d'effets »).
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Fumee"
	smoke.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.5))
	smoke.Enabled = false
	smoke.Speed = NumberRange.new(3, 7)
	smoke.Lifetime = NumberRange.new(0.5, 0.9)
	smoke.SpreadAngle = Vector2.new(180, 180)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.RotSpeed = NumberRange.new(-90, 90)
	smoke.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.2 * scale),
		NumberSequenceKeypoint.new(1, 3 * scale),
	})
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Parent = root

	return {
		model = model,
		root = root,
		height = height,
		flying = flying,
		radius = radius,
		status = status,
		stars = stars,
		smoke = smoke,
	}
end

return EnemyModels
