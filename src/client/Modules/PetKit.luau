--!strict
-- Boîte à outils pour dessiner les pets (refonte du 23/12, demande de Nephos : « refaire tous
-- les pets en mieux »). Elle donne les pièces de base : yeux, museau, oreilles, pattes, ailes,
-- queues, cornes, couronnes... Les dessins de chaque pet sont dans PetsWorlds...
-- et PetsSpecial, le montage et les effets dans PetModels.
--
-- Tout est fait avec des Parts (aucune image, aucun modèle importé) :
--   oval = boule étirée, box = bloc, cyl = cylindre debout, tri = triangle,
--   tube = queue ou corne courbée.
--
-- Repère : le centre de la tête est en (0, 0, 0), le pet regarde vers -Z, le haut est +Y.
-- L'unité est la taille de la tête (1 = une tête) : le même dessin marche pour toutes les
-- tailles de pets.

local PetKit = {}
PetKit.__index = PetKit

-- swing : pièces qui se balancent ensemble autour d'une articulation (ailes, queue).
-- now = mouvement de l'image en cours, calculé une fois pour tout le groupe (PetKit.swingNow).
export type Swing = {
	pivot: CFrame,
	back: CFrame, -- inverse de pivot
	angle: number, -- en radians
	speed: number,
	phase: number,
	now: CFrame,
}
-- step : patte qui bouge en marchant ; orbit : décor qui tourne autour du pet (vitesse) ;
-- keep : garde sa couleur quand le pet est fusionné (yeux, bouche...).
export type PetPart = {
	part: BasePart,
	offset: CFrame,
	step: number?,
	orbit: number?,
	swing: Swing?,
	keep: boolean?,
}
-- Aspect d'une pièce : neon (lumineux), glass (verre), rock (texture de pierre du jeu),
-- alpha (transparence), shine (reflet, pour le métal), keep (voir PetPart).
export type Look = {
	neon: boolean?,
	glass: boolean?,
	rock: boolean?,
	alpha: number?,
	shine: number?,
	keep: boolean?,
}
-- Une forme de base (tête, corps) sur laquelle on pose des yeux, des taches, des piquants...
export type Shape = { cf: CFrame, size: Vector3, box: boolean? }

type KitData = {
	model: Model,
	s: number, -- taille de la tête, en studs
	color: Color3,
	parts: { PetPart },
	frame: CFrame, -- repère en cours (voir group)
	step: number?,
	orbit: number?,
	swing: Swing?,
	swings: { Swing },
	low: number, -- point le plus bas, le plus haut et demi-largeur (en têtes)
	high: number,
	wide: number,
	hover: number, -- hauteur au-dessus du sol pour les pets qui flottent
	root: BasePart?, -- pièce de la tête, au centre du repère
	skull: Shape, -- la tête
	torso: Shape, -- le corps
	skins: { Shape }, -- boules déjà dessinées : le visage se pose dessus (voir onSkin)
}
export type Kit = typeof(setmetatable({} :: KitData, PetKit))

local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(32, 24, 44) -- presque noir (yeux, truffes)
local MOUTH = Color3.fromRGB(120, 30, 50)
local TONGUE = Color3.fromRGB(255, 125, 145)
local BLUSH = Color3.fromRGB(255, 125, 150)
PetKit.WHITE = WHITE
PetKit.INK = INK
PetKit.PINK = Color3.fromRGB(255, 160, 185)
PetKit.GOLD = Color3.fromRGB(255, 200, 45)
PetKit.LAVA = Color3.fromRGB(255, 125, 30)

local NEON: Look = { neon = true }
local KEEP: Look = { keep = true }
local GLINT: Look = { neon = true, keep = true }
PetKit.NEON = NEON
PetKit.GLASS = { glass = true, alpha = 0.3 } :: Look
PetKit.METAL = { shine = 0.3 } :: Look
PetKit.ROCK = { rock = true } :: Look

-- Une place : position (en têtes) puis rotation (en degrés).
local function at(x: number, y: number, z: number, rx: number?, ry: number?, rz: number?): CFrame
	return CFrame.new(x, y, z)
		* CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end
PetKit.at = at

function PetKit.light(color: Color3, amount: number?): Color3
	return color:Lerp(WHITE, amount or 0.45)
end
function PetKit.dark(color: Color3, amount: number?): Color3
	return color:Lerp(INK, amount or 0.3)
end
local light, dark = PetKit.light, PetKit.dark

function PetKit.new(model: Model, s: number, color: Color3): Kit
	local none: Shape = { cf = CFrame.new(), size = Vector3.one }
	local data: KitData = {
		model = model,
		s = s,
		color = color,
		parts = {},
		frame = CFrame.new(),
		step = nil,
		orbit = nil,
		swing = nil,
		swings = {},
		low = 0,
		high = 0,
		wide = 0,
		hover = 0,
		root = nil,
		skull = none,
		torso = none,
		skins = {},
	}
	return setmetatable(data, PetKit)
end

------------------------------------------------------------------------
-- Pièces de base
------------------------------------------------------------------------

local function place(self: Kit, p: Part, color: Color3, size: Vector3, cf: CFrame, look: Look?)
	local s = self.s
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Color = color
	p.Size = size * s
	p.Material = Enum.Material.SmoothPlastic
	p.Reflectance = 0.04
	if look then
		if look.neon then
			p.Material = Enum.Material.Neon
		elseif look.glass then
			p.Material = Enum.Material.Glass
		elseif look.rock then
			p.Material = Enum.Material.Slate
		end
		p.Transparency = look.alpha or 0
		if look.shine then
			p.Reflectance = look.shine
		end
	end
	local unit = self.frame * cf
	p.Parent = self.model
	local entry: PetPart = {
		part = p,
		offset = CFrame.new(unit.Position * s) * unit.Rotation,
		step = self.step,
		orbit = self.orbit,
		swing = self.swing,
		keep = look ~= nil and look.keep == true,
	}
	table.insert(self.parts, entry)
	-- Boîte autour du pet, pour le poser au sol, placer son nom et l'écarter des autres.
	if not self.orbit then
		local h = size / 2
		local right, up, back = unit.RightVector, unit.UpVector, unit.LookVector
		local reach = Vector3.new(
			math.sqrt((right.X * h.X) ^ 2 + (up.X * h.Y) ^ 2 + (back.X * h.Z) ^ 2),
			math.sqrt((right.Y * h.X) ^ 2 + (up.Y * h.Y) ^ 2 + (back.Y * h.Z) ^ 2),
			0
		)
		self.low = math.min(self.low, unit.Position.Y - reach.Y)
		self.high = math.max(self.high, unit.Position.Y + reach.Y)
		self.wide = math.max(self.wide, math.abs(unit.Position.X) + reach.X)
	end
end

-- Boule étirée : largeur, hauteur, profondeur.
function PetKit.oval(
	self: Kit,
	color: Color3,
	w: number,
	h: number,
	d: number,
	cf: CFrame,
	look: Look?
): Part
	local p = Instance.new("Part")
	if w == h and h == d then
		p.Shape = Enum.PartType.Ball
	else
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	local size = Vector3.new(w, h, d)
	place(self, p, color, size, cf, look)
	if not (look or self.orbit or self.step or self.swing) then
		table.insert(self.skins, { cf = self.frame * cf, size = size })
	end
	return p
end

function PetKit.ball(self: Kit, color: Color3, d: number, cf: CFrame, look: Look?): Part
	return self:oval(color, d, d, d, cf, look)
end

function PetKit.box(
	self: Kit,
	color: Color3,
	w: number,
	h: number,
	d: number,
	cf: CFrame,
	look: Look?
): Part
	local p = Instance.new("Part")
	place(self, p, color, Vector3.new(w, h, d), cf, look)
	return p
end

-- Cylindre debout (axe Y) : diamètre et hauteur.
function PetKit.cyl(self: Kit, color: Color3, d: number, h: number, cf: CFrame, look: Look?): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	place(self, p, color, Vector3.new(h, d, d), cf * CFrame.Angles(0, 0, math.pi / 2), look)
	return p
end

-- Triangle plat, base posée en cf et pointe vers +Y (deux coins dos à dos).
function PetKit.tri(
	self: Kit,
	color: Color3,
	w: number,
	h: number,
	d: number,
	cf: CFrame,
	look: Look?
)
	for _, side in { -1, 1 } do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Wedge
		local turn = CFrame.Angles(0, -side * math.pi / 2, 0)
		place(
			self,
			p,
			color,
			Vector3.new(d, h, w / 2),
			cf * at(side * w / 4, h / 2, 0) * turn,
			look
		)
	end
end

-- Tube souple (queue, corne, tentacule) : une suite de boules étirées. Il part de cf vers +Y,
-- et se courbe de `bend` degrés au total (vers +Z). radii = rayon à chaque morceau.
-- colors : une couleur, ou plusieurs qui alternent. Renvoie la place du bout.
function PetKit.tube(
	self: Kit,
	colors: Color3 | { Color3 },
	radii: { number },
	length: number,
	bend: number,
	cf: CFrame,
	look: Look?
): CFrame
	local n = #radii
	local seg = length / n
	local here = cf
	for i, r in radii do
		local color = if typeof(colors) == "Color3"
			then colors
			else (colors :: { Color3 })[(i - 1) % #(colors :: { Color3 }) + 1]
		local turn = CFrame.Angles(math.rad(bend / n), 0, 0)
		here = here * CFrame.new(0, seg / 2, 0)
		self:oval(color, r * 2, math.max(seg * 1.9, seg + r * 1.35), r * 2, here, look)
		here = here * CFrame.new(0, seg / 2, 0) * turn
	end
	return here
end

------------------------------------------------------------------------
-- Groupes : repère local, symétrie, animations
------------------------------------------------------------------------

-- Dessine dans un repère déplacé.
function PetKit.group(self: Kit, cf: CFrame, draw: () -> ())
	local before = self.frame
	self.frame = before * cf
	draw()
	self.frame = before
end

-- Pièces qui se balancent autour de l'axe X de cf (angle en degrés). Dedans, le repère est cf.
function PetKit.swinging(
	self: Kit,
	cf: CFrame,
	angle: number,
	speed: number,
	phase: number,
	draw: () -> ()
)
	local before = self.swing
	local joint = self.frame * cf
	local pivot = CFrame.new(joint.Position * self.s) * joint.Rotation
	local swing: Swing = {
		pivot = pivot,
		back = pivot:Inverse(),
		angle = math.rad(angle),
		speed = speed,
		phase = phase,
		now = CFrame.new(),
	}
	table.insert(self.swings, swing)
	self.swing = swing
	self:group(cf, draw)
	self.swing = before
end

-- Place du groupe à l'instant t (à multiplier par l'offset de chaque pièce).
function PetKit.swingNow(swing: Swing, t: number): CFrame
	return swing.pivot
		* CFrame.Angles(math.sin(t * swing.speed + swing.phase) * swing.angle, 0, 0)
		* swing.back
end

-- Queue qui remue de gauche à droite : elle part de cf vers +Y.
function PetKit.wag(self: Kit, cf: CFrame, angle: number, speed: number, draw: () -> ())
	-- L'axe du balancement est X : on tourne le repère d'un quart de tour, puis on le remet.
	local quarter = CFrame.Angles(0, math.pi / 2, 0)
	self:swinging(cf * quarter, angle, speed, 0, function()
		self:group(quarter:Inverse(), draw)
	end)
end

-- Pièces qui tournent autour du pet.
function PetKit.turning(self: Kit, speed: number, draw: () -> ())
	self.orbit = speed
	draw()
	self.orbit = nil
end

-- Une patte (phase 0 ou math.pi : les pattes en diagonale bougent ensemble).
function PetKit.leg(self: Kit, phase: number, draw: () -> ())
	self.step = phase
	draw()
	self.step = nil
end

function PetKit.sides(_self: Kit, draw: (side: number) -> ())
	draw(-1)
	draw(1)
end

------------------------------------------------------------------------
-- Tête, corps, et places sur leur surface
------------------------------------------------------------------------

function PetKit.head(self: Kit, w: number, h: number, d: number, color: Color3?, look: Look?): Shape
	self.root = self:oval(color or self.color, w, h, d, CFrame.new(), look)
	self.skull = { cf = CFrame.new(), size = Vector3.new(w, h, d) }
	return self.skull
end

function PetKit.body(
	self: Kit,
	w: number,
	h: number,
	d: number,
	cf: CFrame,
	color: Color3?,
	look: Look?
): Shape
	self:oval(color or self.color, w, h, d, cf, look)
	self.torso = { cf = cf, size = Vector3.new(w, h, d) }
	return self.torso
end

local function facing(p: Vector3, normal: Vector3): CFrame
	local up = if math.abs(normal.Y) > 0.98 then Vector3.zAxis else Vector3.yAxis
	return CFrame.lookAt(p, p + normal, up)
end

-- Point de la face avant à (x, y) du centre de la forme ; -Z y pointe vers l'extérieur.
function PetKit.front(_self: Kit, shape: Shape, x: number, y: number): CFrame
	local h = shape.size / 2
	if shape.box then
		return shape.cf * CFrame.new(x, y, -h.Z)
	end
	local rest = math.max(0.02, 1 - (x / h.X) ^ 2 - (y / h.Y) ^ 2)
	local p = Vector3.new(x, y, -h.Z * math.sqrt(rest))
	local normal = Vector3.new(p.X / h.X ^ 2, p.Y / h.Y ^ 2, p.Z / h.Z ^ 2).Unit
	return shape.cf * facing(p, normal)
end

-- Avance une pièce du visage jusqu'à la peau : sans ça, une tache claire dessinée avant sur la
-- figure (singe, hibou) cacherait les yeux.
local function onSkin(self: Kit, cf: CFrame): CFrame
	local here = self.frame * cf
	local best, normal = 0, nil :: Vector3?
	for _, skin in self.skins do
		-- Rayon le long de Z contre la boule étirée, ramenée à une sphère de rayon 1.
		local h = skin.size / 2
		local p = skin.cf:PointToObjectSpace(here.Position) / h
		local v = skin.cf:VectorToObjectSpace(Vector3.zAxis) / h
		local a, b, c = v:Dot(v), p:Dot(v), p:Dot(p) - 1
		local delta = b * b - a * c
		if delta > 0 then
			local near, far = (-b - math.sqrt(delta)) / a, (-b + math.sqrt(delta)) / a
			if near < best and near > -0.25 and far > -0.02 then
				best = near
				normal = skin.cf:VectorToWorldSpace((p + v * near) / h).Unit
			end
		end
	end
	if not normal then
		return cf
	end
	local position = here.Position + Vector3.new(0, 0, best)
	return self.frame:Inverse() * facing(position, (normal + here.LookVector * 2).Unit)
end

-- Point de la surface dans une direction depuis le centre ; -Z y pointe vers l'extérieur.
function PetKit.toward(_self: Kit, shape: Shape, x: number, y: number, z: number): CFrame
	local h = shape.size / 2
	local k = 1 / math.sqrt((x / h.X) ^ 2 + (y / h.Y) ^ 2 + (z / h.Z) ^ 2)
	local p = Vector3.new(x * k, y * k, z * k)
	local normal = Vector3.new(p.X / h.X ^ 2, p.Y / h.Y ^ 2, p.Z / h.Z ^ 2).Unit
	return shape.cf * facing(p, normal)
end

-- Pareil, mais +Y pointe vers l'extérieur (pour ce qui pousse : cornes, piquants, feuilles).
function PetKit.grow(self: Kit, shape: Shape, x: number, y: number, z: number): CFrame
	return self:toward(shape, x, y, z) * CFrame.Angles(-math.pi / 2, 0, 0)
end

-- Taches rondes collées sur une forme. dirs = directions depuis le centre, d = diamètre.
function PetKit.spots(
	self: Kit,
	shape: Shape,
	color: Color3,
	d: number,
	dirs: { { number } },
	look: Look?
)
	for i, dir in dirs do
		local size = d * (1 - (i % 3) * 0.15)
		self:oval(color, size, size, 0.05, self:toward(shape, dir[1], dir[2], dir[3]), look)
	end
end

-- Rayures : anneaux autour d'une forme ronde, le long de son axe Z (axis = "z", défaut) ou de
-- son axe Y ("y"). spots = places entre -1 et 1. La forme doit être ronde vue de cet axe.
function PetKit.rings(
	self: Kit,
	shape: Shape,
	color: Color3,
	width: number,
	spots: { number },
	axis: string?,
	look: Look?
)
	local size = shape.size
	for _, v in spots do
		local k = math.sqrt(math.max(0.05, 1 - v * v))
		if axis == "y" then
			self:cyl(
				color,
				math.max(size.X, size.Z) * k + 0.02,
				width,
				shape.cf * CFrame.new(0, v * size.Y / 2, 0),
				look
			)
		else
			self:cyl(
				color,
				math.max(size.X, size.Y) * k + 0.02,
				width,
				shape.cf * CFrame.new(0, 0, v * size.Z / 2) * CFrame.Angles(math.pi / 2, 0, 0),
				look
			)
		end
	end
end

------------------------------------------------------------------------
-- Visage
------------------------------------------------------------------------

export type Eyes = {
	kind: string?, -- "cute" (défaut), "big", "glow", "happy", "sleepy", "angry"
	iris: Color3?,
	x: number?,
	y: number?,
	size: number?,
	lid: Color3?, -- couleur de la paupière (défaut : la couleur du pet)
	cheeks: boolean?, -- joues roses (oui par défaut)
	on: Shape?, -- forme qui porte les yeux (défaut : la tête)
}

function PetKit.eyes(self: Kit, options: Eyes?)
	local o: Eyes = options or {}
	local kind = o.kind or "cute"
	local x, y, e = o.x or 0.23, o.y or 0.03, o.size or 1
	local iris = o.iris or light(self.color, 0.35)
	local shape = o.on or self.skull
	self:sides(function(side)
		self:group(onSkin(self, self:front(shape, side * x, y)), function()
			if kind == "glow" then
				self:oval(INK, 0.3 * e, 0.2 * e, 0.06, at(0, 0, 0, 0, 0, side * 16), KEEP)
				self:oval(iris, 0.24 * e, 0.12 * e, 0.08, at(0, 0, 0, 0, 0, side * 16), GLINT)
				return
			elseif kind == "happy" then
				for _, k in { -1, 1 } do
					self:oval(
						INK,
						0.16 * e,
						0.055 * e,
						0.06,
						at(k * 0.055 * e, 0, 0, 0, 0, k * -38),
						KEEP
					)
				end
				return
			end
			if kind == "big" then
				self:oval(WHITE, 0.32 * e, 0.35 * e, 0.09, at(0, 0, 0), KEEP)
				self:oval(iris, 0.23 * e, 0.27 * e, 0.07, at(-side * 0.02, -0.01, -0.02), KEEP)
				self:oval(INK, 0.15 * e, 0.19 * e, 0.06, at(-side * 0.02, -0.01, -0.035), KEEP)
			else
				-- Grand iris, pupille, et un croissant clair en bas : le regard brille.
				self:oval(INK, 0.24 * e, 0.33 * e, 0.09, at(0, 0, 0), KEEP)
				self:oval(iris, 0.2 * e, 0.24 * e, 0.06, at(0, -0.035 * e, -0.02), KEEP)
				self:oval(INK, 0.13 * e, 0.17 * e, 0.05, at(0, -0.005 * e, -0.032), KEEP)
				self:oval(
					light(iris, 0.5),
					0.13 * e,
					0.065 * e,
					0.05,
					at(0, -0.112 * e, -0.027),
					KEEP
				)
			end
			self:oval(WHITE, 0.095 * e, 0.11 * e, 0.04, at(0.045 * e, 0.075 * e, -0.048), GLINT)
			self:oval(WHITE, 0.045 * e, 0.045 * e, 0.04, at(-0.05 * e, -0.05 * e, -0.048), GLINT)
			if kind == "sleepy" then
				self:oval(o.lid or self.color, 0.32 * e, 0.24 * e, 0.17, at(0, 0.11 * e, 0))
			elseif kind == "angry" then
				self:oval(
					o.lid or self.color,
					0.36 * e,
					0.17 * e,
					0.17,
					at(0, 0.15 * e, 0, 0, 0, side * 20)
				)
			end
		end)
		if o.cheeks ~= false and kind ~= "glow" then
			local cheek = onSkin(self, self:front(shape, side * math.min(x + 0.11, 0.36), y - 0.2))
			self:oval(BLUSH, 0.15, 0.09, 0.04, cheek, KEEP)
		end
	end)
end

-- Bouche : "smile" (petit sourire), "grin" (grand sourire de grenouille), "open" (bouche ouverte
-- avec la langue), "fangs" (ouverte avec deux crocs).
function PetKit.mouth(self: Kit, kind: string?, y: number?, size: number?, on: Shape?)
	local shape = on or self.skull
	local e = size or 1
	local my = y or -0.17
	if kind == "grin" then
		for i = -2, 2 do
			local bend = i * i * 0.022 * e
			self:oval(
				INK,
				0.19 * e,
				0.036,
				0.05,
				onSkin(self, self:front(shape, i * 0.13 * e, my + bend)) * at(0, 0, 0, 0, 0, i * 11),
				KEEP
			)
		end
		return
	end
	self:group(onSkin(self, self:front(shape, 0, my)), function()
		if kind == "open" or kind == "fangs" then
			-- Bouche en sourire : plate en haut, ronde en bas, les coins qui remontent (24/12 :
			-- toute ronde, elle donnait un air inquiet).
			self:oval(MOUTH, 0.23 * e, 0.17 * e, 0.06, at(0, -0.03 * e, 0), KEEP)
			self:sides(function(side)
				self:oval(
					MOUTH,
					0.14 * e,
					0.075 * e,
					0.055,
					at(side * 0.072 * e, 0.012 * e, 0.002, 0, -side * 6, side * 22),
					KEEP
				)
			end)
			self:oval(TONGUE, 0.14 * e, 0.075 * e, 0.05, at(0, -0.075 * e, -0.015), KEEP)
			if kind == "open" then
				self:oval(WHITE, 0.18 * e, 0.045 * e, 0.045, at(0, 0.022 * e, -0.014), KEEP)
			end
			if kind == "fangs" then
				self:sides(function(side)
					self:tri(
						WHITE,
						0.05 * e,
						0.08 * e,
						0.04,
						at(side * 0.055 * e, 0.06 * e, -0.02, 0, 0, 180),
						KEEP
					)
				end)
			end
		else
			self:oval(INK, 0.11 * e, 0.036, 0.05, at(0, -0.012 * e, 0), KEEP)
			self:sides(function(side)
				self:oval(
					INK,
					0.1 * e,
					0.036,
					0.05,
					at(side * 0.075 * e, 0.012 * e, 0.003, 0, 0, side * 40),
					KEEP
				)
			end)
		end
	end)
end

-- Museau de chien, d'ours, de renard... : une boule claire, la truffe et la bouche ouverte.
function PetKit.snout(
	self: Kit,
	color: Color3,
	w: number?,
	h: number?,
	d: number?,
	y: number?,
	nose: Color3?
)
	local sw, sh, sd, sy = w or 0.44, h or 0.32, d or 0.4, y or -0.15
	local base = self:front(self.skull, 0, sy).Position
	local z = base.Z + sd * 0.12
	self:oval(MOUTH, sw * 0.42, sh * 0.62, sd * 0.6, at(0, sy - sh * 0.42, z + 0.02), KEEP)
	self:oval(TONGUE, sw * 0.27, sh * 0.35, sd * 0.6, at(0, sy - sh * 0.5, z - 0.02), KEEP)
	self:oval(color, sw, sh, sd, at(0, sy, z))
	self:oval(nose or INK, 0.16, 0.11, 0.1, at(0, sy + sh * 0.24, z - sd * 0.42), KEEP)
	-- Le sourire sous la truffe : deux petits traits qui remontent sur les joues du museau.
	local muzzle: Shape = { cf = at(0, sy, z), size = Vector3.new(sw, sh, sd) }
	self:sides(function(side)
		self:oval(
			INK,
			sw * 0.32,
			0.028,
			0.03,
			self:front(muzzle, side * sw * 0.15, -sh * 0.13) * at(0, 0, 0, 0, 0, side * 24),
			KEEP
		)
	end)
end

-- Museau de chat : deux petites joues rondes, le nez et la bouche ouverte.
function PetKit.puffs(self: Kit, color: Color3, nose: Color3?, y: number?, size: number?)
	local e, py = size or 1, y or -0.16
	local z = self:front(self.skull, 0, py).Position.Z
	self:oval(MOUTH, 0.13 * e, 0.17 * e, 0.12, at(0, py - 0.075 * e, z + 0.01), KEEP)
	self:sides(function(side)
		self:oval(color, 0.2 * e, 0.16 * e, 0.17 * e, at(side * 0.085 * e, py, z + 0.01))
	end)
	self:oval(nose or PetKit.PINK, 0.1 * e, 0.07 * e, 0.08, at(0, py + 0.07 * e, z - 0.06), KEEP)
end

-- Moustaches de chat.
function PetKit.whiskers(self: Kit, color: Color3?, y: number?)
	self:sides(function(side)
		for _, k in { -1, 1 } do
			local cf = self:front(self.skull, side * 0.32, (y or -0.15) + k * 0.035).Position
			self:box(
				color or INK,
				0.26,
				0.018,
				0.018,
				at(cf.X + side * 0.1, cf.Y, cf.Z - 0.02, 0, side * 25, side * k * 8),
				KEEP
			)
		end
	end)
end

-- Bec : une boule pointue (petit), ou plus grand et crochu.
function PetKit.beak(self: Kit, color: Color3, w: number?, h: number?, d: number?, y: number?)
	local py = y or -0.1
	local z = self:front(self.skull, 0, py).Position.Z
	local bw, bh, bd = w or 0.2, h or 0.14, d or 0.26
	self:oval(dark(color, 0.18), bw * 0.8, bh * 0.7, bd * 0.8, at(0, py - bh * 0.35, z), KEEP)
	self:oval(color, bw, bh, bd, at(0, py, z - 0.02, -8), KEEP)
end

-- Yeux au bout de tiges, ou posés sur le haut de la tête (crabe, escargot, grenouille).
-- d = diamètre ; stalk = couleur de la tige (aucune si nil) ; socket = boule autour de l'œil.
function PetKit.stalkEyes(
	self: Kit,
	x: number,
	y: number,
	z: number,
	d: number,
	iris: Color3,
	stalk: Color3?,
	socket: Color3?
)
	self:sides(function(side)
		if stalk then
			self:oval(
				stalk,
				0.1,
				math.max(0.2, y * 0.8),
				0.1,
				at(side * x * 0.9, y * 0.62, z + 0.04, 0, 0, -side * 6)
			)
		end
		if socket then
			self:ball(socket, d * 1.22, at(side * x, y, z + d * 0.2))
		end
		self:ball(WHITE, d, at(side * x, y, z), KEEP)
		self:oval(iris, d * 0.7, d * 0.74, d * 0.3, at(side * x * 0.96, y, z - d * 0.38), KEEP)
		self:oval(INK, d * 0.46, d * 0.54, d * 0.2, at(side * x * 0.95, y, z - d * 0.47), KEEP)
		self:ball(WHITE, d * 0.2, at(side * x + d * 0.1, y + d * 0.16, z - d * 0.52), GLINT)
	end)
end

------------------------------------------------------------------------
-- Oreilles et cornes
------------------------------------------------------------------------

-- Oreilles pointues (chat, renard, loup) : triangle avec l'intérieur plus clair.
function PetKit.pointyEars(
	self: Kit,
	color: Color3,
	inner: Color3,
	w: number?,
	h: number?,
	x: number?,
	y: number?,
	tilt: number?
)
	local ew, eh = w or 0.36, h or 0.42
	self:sides(function(side)
		self:group(
			at(side * (x or 0.27), y or 0.3, 0.04, 6, side * -10, -side * (tilt or 16)),
			function()
				self:tri(color, ew, eh, 0.14, at(0, 0, 0))
				self:tri(inner, ew * 0.58, eh * 0.66, 0.05, at(0, 0.03, -0.065))
			end
		)
	end)
end

-- Grandes oreilles de lapin. fold = true : l'oreille droite est pliée.
function PetKit.longEars(self: Kit, color: Color3, inner: Color3, h: number?, fold: boolean?)
	local eh = h or 0.75
	self:sides(function(side)
		self:group(at(side * 0.19, 0.34, 0.06, 8, 0, -side * 10), function()
			if fold and side == 1 then
				self:oval(color, 0.24, eh * 0.7, 0.15, at(0, eh * 0.28, 0))
				self:oval(
					color,
					0.24,
					eh * 0.62,
					0.15,
					at(side * 0.13, eh * 0.52, -0.02, 0, 0, -side * 125)
				)
				self:oval(inner, 0.13, eh * 0.4, 0.06, at(0, eh * 0.28, -0.06))
			else
				self:oval(color, 0.24, eh, 0.15, at(0, eh * 0.42, 0))
				self:oval(inner, 0.13, eh * 0.7, 0.06, at(0, eh * 0.42, -0.06))
			end
		end)
	end)
end

-- Oreilles rondes (ours, singe, souris).
function PetKit.roundEars(
	self: Kit,
	color: Color3,
	inner: Color3,
	d: number?,
	x: number?,
	y: number?
)
	local e = d or 0.34
	self:sides(function(side)
		local px, py = side * (x or 0.36), y or 0.34
		self:oval(color, e, e, e * 0.55, at(px, py, 0.02))
		self:oval(inner, e * 0.6, e * 0.6, e * 0.3, at(px, py, 0.02 - e * 0.17))
	end)
end

-- Oreilles tombantes (chien).
function PetKit.floppyEars(self: Kit, color: Color3, h: number?)
	local eh = h or 0.52
	self:sides(function(side)
		self:swinging(at(side * 0.4, 0.28, 0.02, 0, side * 90, 0), 6, 3, 0, function()
			self:group(CFrame.Angles(0, -side * math.pi / 2, 0), function()
				self:oval(color, 0.16, eh, 0.32, at(side * 0.08, -eh * 0.36, 0, 0, 0, side * 14))
			end)
		end)
	end)
end

-- Une paire de cornes courbées. spread = écart en degrés, bend = courbure vers l'arrière.
function PetKit.horns(
	self: Kit,
	colors: Color3 | { Color3 },
	x: number,
	y: number,
	length: number,
	r: number,
	spread: number,
	bend: number,
	z: number?,
	look: Look?
)
	self:sides(function(side)
		self:tube(
			colors,
			{ r, r * 0.8, r * 0.58, r * 0.34 },
			length,
			bend,
			at(side * x, y, z or 0.02, 0, side * -spread * 0.6, -side * spread),
			look
		)
	end)
end

-- Bois de cerf.
function PetKit.antlers(self: Kit, color: Color3, size: number?, look: Look?)
	local e = size or 1
	self:sides(function(side)
		self:group(at(side * 0.2, 0.36, 0.05, 10, 0, -side * 28), function()
			self:oval(color, 0.09 * e, 0.62 * e, 0.09 * e, at(0, 0.27 * e, 0), look)
			self:oval(
				color,
				0.07 * e,
				0.34 * e,
				0.07 * e,
				at(side * 0.13 * e, 0.36 * e, 0, 0, 0, -side * 55),
				look
			)
			self:oval(
				color,
				0.07 * e,
				0.3 * e,
				0.07 * e,
				at(-side * 0.09 * e, 0.5 * e, 0, 0, 0, side * 35),
				look
			)
		end)
	end)
end

-- Corne de licorne (torsadée : deux couleurs qui alternent).
function PetKit.unicornHorn(self: Kit, a: Color3, b: Color3, length: number?, look: Look?)
	local from = self:front(self.skull, 0, 0.3)
	self:tube(
		{ a, b },
		{ 0.085, 0.074, 0.062, 0.048, 0.03 },
		length or 0.5,
		0,
		at(0, 0.32, from.Position.Z + 0.08, -28),
		look
	)
end

------------------------------------------------------------------------
-- Corps
------------------------------------------------------------------------

export type Frame = {
	color: Color3?, -- corps et pattes
	belly: Color3?, -- poitrail ou ventre
	paw: Color3?, -- bout des pattes
	w: number?,
	h: number?,
	l: number?, -- longueur (quatre pattes) ou épaisseur (debout)
	y: number?,
	leg: number?, -- épaisseur des pattes
	look: Look?,
}

-- Corps à quatre pattes (chien, chat, renard...), derrière la tête.
function PetKit.quad(self: Kit, options: Frame?): Shape
	local o: Frame = options or {}
	local color = o.color or self.color
	local w, h, l = o.w or 0.7, o.h or 0.6, o.l or 0.98
	local y, z = o.y or -0.52, 0.34
	local paw = o.paw or light(color, 0.35)
	local r = o.leg or 0.23
	local shape = self:body(w, h, l, at(0, y, z), color, o.look)
	if o.belly then
		self:oval(o.belly, w * 0.72, h * 0.8, l * 0.5, at(0, y + 0.02, z - l * 0.29))
	end
	self:sides(function(side)
		for _, back in { 0, 1 } do
			self:leg(if (side == 1) == (back == 1) then 0 else math.pi, function()
				local lz = z - l * 0.27 + back * l * 0.56
				self:oval(color, r, 0.42, r * 1.1, at(side * w * 0.3, y - 0.3, lz), o.look)
				self:oval(paw, r * 1.1, 0.16, r * 1.35, at(side * w * 0.3, y - 0.47, lz - 0.04))
			end)
		end
	end)
	return shape
end

-- Corps debout sur deux pieds (ours, singe, pingouin...), sous la tête.
function PetKit.stand(self: Kit, options: Frame?, noArms: boolean?): Shape
	local o: Frame = options or {}
	local color = o.color or self.color
	local w, h, l = o.w or 0.7, o.h or 0.66, o.l or 0.58
	local y = o.y or -0.66
	local paw = o.paw or dark(color, 0.12)
	local shape = self:body(w, h, l, at(0, y, 0.06), color, o.look)
	if o.belly then
		self:oval(o.belly, w * 0.7, h * 0.76, l * 0.6, at(0, y - 0.02, 0.06 - l * 0.24))
	end
	self:sides(function(side)
		self:leg(if side == 1 then 0 else math.pi, function()
			self:oval(paw, 0.28, 0.19, 0.38, at(side * w * 0.27, y - h * 0.48, -0.03))
		end)
		if not noArms then
			self:oval(
				color,
				0.2,
				0.42,
				0.22,
				at(side * w * 0.52, y + 0.06, -0.02, 12, 0, side * 28),
				o.look
			)
		end
	end)
	return shape
end

-- Queue touffue (renard, écureuil) : le bout est d'une autre couleur.
function PetKit.bushyTail(self: Kit, color: Color3, tip: Color3, size: number?, look: Look?)
	local e = size or 1
	self:wag(at(0, -0.42, 0.78, 58), 14, 4, function()
		self:oval(color, 0.2 * e, 0.36 * e, 0.2 * e, at(0, 0.1 * e, 0))
		self:oval(color, 0.36 * e, 0.62 * e, 0.36 * e, at(0, 0.4 * e, 0.03 * e, -14), look)
		self:oval(tip, 0.26 * e, 0.4 * e, 0.26 * e, at(0, 0.68 * e, -0.04 * e, -22), look)
	end)
end

-- Queue fine qui se redresse (chat, lion, singe) ; tip = couleur du bout.
function PetKit.thinTail(self: Kit, color: Color3, tip: Color3?, ball: number?, bend: number?)
	self:wag(at(0, -0.4, 0.78, 70), 14, 3.5, function()
		local r = 0.065
		local top = self:tube(color, { r, r, r, r, r }, 0.72, bend or -100, at(0, 0, 0))
		if tip then
			local d = ball or 0.16
			self:oval(tip, d, d * 1.25, d, top)
		end
	end)
end

-- Deux petits pieds (oiseaux, blobs) ; toes = longueur.
function PetKit.feet(self: Kit, color: Color3, x: number, y: number, size: number?, z: number?)
	local e = size or 1
	self:sides(function(side)
		self:leg(if side == 1 then 0 else math.pi, function()
			self:oval(
				color,
				0.28 * e,
				0.16 * e,
				0.4 * e,
				at(side * x, y, z or -0.06, 0, -side * 10, 0)
			)
		end)
	end)
end

-- Ailes courtes ou nageoires collées sur les côtés (pingouin, hibou, phoque), qui battent un peu.
function PetKit.flippers(
	self: Kit,
	color: Color3,
	x: number,
	y: number,
	z: number,
	length: number,
	w: number,
	spread: number?,
	tip: Color3?
)
	self:sides(function(side)
		self:swinging(at(side * x, y, z, 0, side * 90, 0), 9, 4, 0, function()
			self:group(
				CFrame.Angles(0, -side * math.pi / 2, 0) * at(0, 0, 0, 0, 0, side * (spread or 24)),
				function()
					self:oval(color, 0.14, length, w, at(0, -length * 0.42, 0))
					if tip then
						self:oval(tip, 0.15, length * 0.4, w * 0.75, at(0, -length * 0.72, 0))
					end
				end
			)
		end)
	end)
end

-- Queue de poisson ou de baleine au bout du corps (horizontale : flat = true).
function PetKit.fluke(self: Kit, color: Color3, size: number, cf: CFrame, flat: boolean?)
	local turn = if flat then CFrame.new() else CFrame.Angles(0, 0, math.pi / 2)
	self:swinging(cf * turn, 16, 4, 0, function()
		self:sides(function(side)
			self:oval(
				color,
				size * 0.34,
				size * 0.1,
				size * 0.78,
				at(side * size * 0.24, 0, size * 0.3, 0, side * 38, 0)
			)
		end)
	end)
end

-- Queue d'oiseau : trois plumes en éventail.
function PetKit.birdTail(self: Kit, colors: { Color3 }, length: number, cf: CFrame, w: number?)
	self:swinging(cf, 8, 3, 0, function()
		for i = -1, 1 do
			local color = colors[(i + 1) % #colors + 1]
			self:oval(
				color,
				w or 0.2,
				length,
				0.08,
				at(0, 0, math.abs(i) * 0.02, 0, 0, i * 22) * at(0, length * 0.44, 0)
			)
		end
	end)
end

------------------------------------------------------------------------
-- Ailes
------------------------------------------------------------------------

-- Ailes en plumes : 4 plumes en éventail, qui battent doucement.
function PetKit.featherWings(
	self: Kit,
	color: Color3,
	tip: Color3?,
	size: number?,
	cf: CFrame?,
	look: Look?
)
	local e = size or 1
	local base = cf or at(0.24, -0.34, 0.36)
	local wingTip: Color3 = tip or color
	self:sides(function(side)
		local spot = CFrame.new(side * base.X, base.Y, base.Z) * base.Rotation
		self:swinging(spot * CFrame.Angles(0, side * math.pi / 2, 0), 16, 5, 0, function()
			self:group(CFrame.Angles(0, -side * math.pi / 2 - side * math.rad(28), 0), function()
				for i = 0, 3 do
					local long = ({ 0.85, 0.78, 0.62, 0.44 })[i + 1] * e
					local turn = at(0, 0, i * 0.03, 0, 0, -side * (38 + i * 27))
					local shade = if i % 2 == 0 then color else dark(color, 0.07)
					self:oval(shade, 0.24 * e, long, 0.08, turn * at(0, long * 0.48, 0), look)
					if tip and i < 3 then
						self:oval(
							wingTip,
							0.18 * e,
							long * 0.36,
							0.09,
							turn * at(0, long * 0.82, 0),
							look
						)
					end
				end
			end)
		end)
	end)
end

-- Ailes de dragon ou de chauve-souris : os et membrane en pointes.
function PetKit.batWings(
	self: Kit,
	bone: Color3,
	skin: Color3,
	size: number?,
	cf: CFrame?,
	look: Look?
)
	local e = size or 1
	local base = cf or at(0.2, -0.3, 0.38)
	self:sides(function(side)
		local spot = CFrame.new(side * base.X, base.Y, base.Z) * base.Rotation
		self:swinging(spot * CFrame.Angles(0, side * math.pi / 2, 0), 18, 5, 0, function()
			self:group(CFrame.Angles(0, -side * math.pi / 2 - side * math.rad(24), 0), function()
				-- Trois doigts en éventail, un triangle de membrane pendu à chacun.
				for i = 0, 2 do
					local long = ({ 0.98, 0.86, 0.62 })[i + 1] * e
					local turn = CFrame.Angles(0, 0, math.rad(-side * (34 + i * 34)))
					self:oval(bone, 0.075, long, 0.075, turn * at(0, long * 0.48, 0))
					self:tri(
						skin,
						long * 0.78,
						long * 0.86,
						0.045,
						turn * at(side * long * 0.2, long * 0.06, 0.005 * i, 0, 0, -side * 17),
						look
					)
				end
				self:ball(bone, 0.13 * e, at(0, 0, 0))
			end)
		end)
	end)
end

-- Ailes d'insecte : transparentes, elles battent vite.
function PetKit.bugWings(self: Kit, color: Color3, size: number?, cf: CFrame?)
	local e = size or 1
	local base = cf or at(0.12, -0.1, 0.36)
	self:sides(function(side)
		local spot = CFrame.new(side * base.X, base.Y, base.Z) * base.Rotation
		self:swinging(spot * CFrame.Angles(0, side * math.pi / 2, 0), 22, 26, 0, function()
			self:group(CFrame.Angles(0, -side * math.pi / 2 - side * math.rad(20), 0), function()
				local see: Look = { alpha = 0.3, shine = 0.1 }
				self:oval(
					color,
					0.36 * e,
					0.8 * e,
					0.05,
					at(side * 0.26 * e, 0.28 * e, 0, 0, 0, -side * 48),
					see
				)
				self:oval(
					light(color, 0.4),
					0.26 * e,
					0.54 * e,
					0.05,
					at(side * 0.24 * e, -0.02, 0.02, 0, 0, -side * 98),
					see
				)
			end)
		end)
	end)
end

------------------------------------------------------------------------
-- Accessoires
------------------------------------------------------------------------

-- Couronne posée en cf : bandeau, pointes et gemmes.
function PetKit.crown(self: Kit, cf: CFrame, d: number?, gem: Color3?, gold: Color3?)
	local w = d or 0.52
	local color = gold or PetKit.GOLD
	local metal: Look = { shine = 0.25 }
	self:group(cf, function()
		self:cyl(color, w, 0.13, at(0, 0.05, 0), metal)
		self:cyl(dark(color, 0.45), w * 0.84, 0.02, at(0, 0.12, 0))
		for i = 0, 5 do
			local a = i * math.pi / 3
			local x, z = math.sin(a) * w * 0.44, -math.cos(a) * w * 0.44
			self:oval(color, 0.1, 0.26, 0.07, at(x, 0.15, z, 0, -math.deg(a), 0), metal)
			if i % 2 == 0 then
				self:ball(
					gem or Color3.fromRGB(255, 50, 90),
					0.075,
					at(x * 1.14, 0.06, z * 1.14),
					NEON
				)
			end
		end
	end)
end

-- Auréole : un anneau de petites perles lumineuses.
function PetKit.halo(self: Kit, color: Color3, y: number, r: number?, count: number?)
	local n = count or 10
	local radius = r or 0.34
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		self:oval(
			color,
			radius * 2 * math.pi / n * 1.25,
			0.06,
			0.07,
			at(math.sin(a) * radius, y, math.cos(a) * radius, 0, math.deg(a), 0),
			NEON
		)
	end
end

-- Étoile qui brille : quatre branches fines.
function PetKit.sparkle(self: Kit, color: Color3, size: number, cf: CFrame)
	self:oval(color, size * 0.26, size, size * 0.2, cf, NEON)
	self:oval(color, size, size * 0.26, size * 0.2, cf, NEON)
end

-- Étoile ronde à cinq branches.
function PetKit.star(self: Kit, color: Color3, size: number, cf: CFrame, look: Look?)
	for i = 0, 4 do
		self:oval(
			color,
			size * 0.38,
			size * 0.62,
			size * 0.26,
			cf * CFrame.Angles(0, 0, math.rad(i * 72)) * at(0, size * 0.24, 0),
			look
		)
	end
end

-- Cœur gonflé : deux ovales croisés.
function PetKit.heart(self: Kit, color: Color3, size: number, cf: CFrame, look: Look?)
	self:sides(function(side)
		self:oval(
			color,
			size * 0.56,
			size * 0.98,
			size * 0.46,
			cf * at(side * size * 0.17, 0, 0, 0, 0, -side * 40),
			look
		)
	end)
end

-- Fleur à cinq pétales, tournée vers -Z.
function PetKit.flower(self: Kit, petal: Color3, heart: Color3, size: number, cf: CFrame)
	for i = 0, 4 do
		self:oval(
			petal,
			size * 0.42,
			size * 0.46,
			size * 0.16,
			cf * CFrame.Angles(0, 0, math.rad(i * 72)) * at(0, size * 0.28, 0)
		)
	end
	self:ball(heart, size * 0.32, cf * at(0, 0, -size * 0.05))
end

-- Feuille plate qui pousse vers +Y depuis cf.
function PetKit.leaf(self: Kit, color: Color3, w: number, h: number, cf: CFrame)
	self:oval(color, w, h, w * 0.22, cf * at(0, h * 0.46, 0))
	self:oval(dark(color, 0.22), w * 0.1, h * 0.8, w * 0.27, cf * at(0, h * 0.44, 0))
end

-- Cristal : un bloc et sa pointe en biseau, qui pousse vers +Y depuis cf.
function PetKit.crystal(self: Kit, color: Color3, w: number, h: number, cf: CFrame, look: Look?)
	local style: Look = look or { shine = 0.18 }
	local turned = cf * CFrame.Angles(0, math.rad(28), 0)
	self:box(color, w, h * 0.62, w * 0.8, turned * at(0, h * 0.31, 0), style)
	self:tri(light(color, 0.4), w, h * 0.38, w * 0.8, turned * at(0, h * 0.62, 0), style)
end

-- Petite gemme : un cube posé sur sa pointe (une seule pièce).
function PetKit.gem(self: Kit, color: Color3, size: number, cf: CFrame, look: Look?)
	self:box(
		color,
		size,
		size,
		size,
		cf
			* CFrame.Angles(0, 0, math.rad(45))
			* CFrame.Angles(math.rad(35), 0, 0)
			* CFrame.Angles(0, math.rad(45), 0),
		look
	)
end

-- Grosse gemme à huit faces (vrai octaèdre, 16 pièces) : largeur w, moitié haute h1, moitié basse h2.
function PetKit.octa(
	self: Kit,
	color: Color3,
	w: number,
	h1: number,
	h2: number,
	cf: CFrame,
	look: Look?
)
	self:group(cf, function()
		for half, h in { h1, h2 } do
			local flip = if half == 1 then CFrame.new() else CFrame.Angles(0, 0, math.pi)
			local tilt = math.deg(math.atan2(w / 2, h))
			local long = math.sqrt(h * h + w * w / 4)
			for i = 0, 3 do
				local shade = if i % 2 == half % 2 then color else light(color, 0.22)
				self:tri(
					shade,
					w,
					long,
					0.04,
					flip * CFrame.Angles(0, i * math.pi / 2, 0) * at(0, 0, -w / 2, tilt),
					look
				)
			end
		end
	end)
end

-- Écharpe autour du cou, avec un pan qui pend.
function PetKit.scarf(self: Kit, color: Color3, stripe: Color3, y: number?, w: number?, z: number?)
	local py, sw, pz = y or -0.42, w or 0.66, z or 0.02
	self:oval(color, sw, 0.2, sw, at(0, py, pz))
	self:oval(color, 0.18, 0.36, 0.09, at(0.17, py - 0.2, pz - sw * 0.44, -8, 0, 8))
	self:oval(stripe, 0.19, 0.08, 0.1, at(0.185, py - 0.28, pz - sw * 0.45, -8, 0, 8))
end

-- Collier avec une médaille ronde.
function PetKit.collar(self: Kit, color: Color3, tag: Color3, y: number?, w: number?, z: number?)
	local py, cw, pz = y or -0.42, w or 0.58, z or 0.1
	self:oval(color, cw, 0.14, cw, at(0, py, pz, 12))
	self:oval(tag, 0.17, 0.17, 0.08, at(0, py - 0.13, pz - cw * 0.5), { shine = 0.25 })
end

-- Coquille en spirale (escargot, lapin-coquillage) : des ovales de plus en plus petits.
function PetKit.spiralShell(self: Kit, a: Color3, b: Color3, size: number, cf: CFrame)
	self:group(cf, function()
		self:oval(a, size * 0.62, size, size, at(0, 0, 0))
		self:sides(function(side)
			for i = 1, 3 do
				local d = size * ({ 0.78, 0.52, 0.26 })[i]
				local turn = i * 100
				local off = size * ({ 0.05, 0.09, 0.1 })[i]
				self:oval(
					if i % 2 == 1 then b else a,
					size * 0.12,
					d,
					d,
					at(
						side * size * ({ 0.25, 0.29, 0.33 })[i],
						math.cos(math.rad(turn)) * off,
						math.sin(math.rad(turn)) * off
					)
				)
			end
		end)
	end)
end

return PetKit
