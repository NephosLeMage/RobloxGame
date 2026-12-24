--!strict
-- Boîte à outils pour dessiner tous les objets du jeu qui ne sont pas des pets (refonte du
-- 23/12, demande de Nephos : « refais ça avec toutes les textures du jeu ») : coffres, œufs,
-- ennemis, arbres, monuments, ville, décorations. Les pets ont la leur (client/PetKit).
--
-- Tout est fait avec des Parts (aucune image, aucun modèle importé) :
--   box = bloc, ball / oval = boule, cyl = cylindre debout, disc = rond qui regarde vers -Z,
--   tri = triangle (toit, pointe), crystal = cristal taillé, star = étoile, tube = tige courbe...
--
-- Repère : on dessine autour de (0, 0, 0), l'avant est -Z, le haut est +Y. Le kit pose ensuite
-- tout au bon endroit du monde (frame) et à la bonne taille (scale).
--
-- Règle : deux faces ne doivent jamais être au même niveau (elles clignotent) : toujours les
-- décaler d'au moins 0,03 stud.

local Sculpt = {}
Sculpt.__index = Sculpt

-- Aspect d'une pièce. mat : matière (elle choisit la texture du pack, voir TexturePack),
-- solid : on s'y cogne, smooth : jamais de picots (visages), shadow : fait une ombre.
export type Look = {
	neon: boolean?,
	glass: boolean?,
	alpha: number?, -- transparence
	shine: number?, -- reflet (métal)
	mat: Enum.Material?,
	solid: boolean?,
	smooth: boolean?,
	shadow: boolean?,
	name: string?,
}
export type Options = {
	weld: BasePart?, -- pièces mobiles soudées à celle-ci (ennemis) au lieu d'être ancrées
	shine: number?, -- reflet de base
	shadows: boolean?, -- false : aucune ombre
	solid: boolean?, -- true : tout est solide, sauf avis contraire
	smooth: boolean?, -- true : jamais de picots
}
type KitData = {
	parent: Instance,
	frame: CFrame,
	scale: number,
	options: Options,
	root: BasePart?, -- première pièce posée
}
export type Kit = typeof(setmetatable({} :: KitData, Sculpt))

local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(35, 26, 46)
Sculpt.WHITE = WHITE
Sculpt.INK = INK
Sculpt.GOLD = Color3.fromRGB(255, 200, 55)
Sculpt.BULB = Color3.fromRGB(255, 240, 180)

Sculpt.NEON = { neon = true } :: Look
Sculpt.SOLID = { solid = true } :: Look
Sculpt.METAL = { shine = 0.28 } :: Look
Sculpt.WOOD = { mat = Enum.Material.Wood } :: Look
Sculpt.STONE = { mat = Enum.Material.Slate } :: Look

-- Une place : position puis rotation en degrés.
function Sculpt.at(x: number, y: number, z: number, rx: number?, ry: number?, rz: number?): CFrame
	return CFrame.new(x, y, z)
		* CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end
local at = Sculpt.at

function Sculpt.light(color: Color3, amount: number?): Color3
	return color:Lerp(WHITE, amount or 0.3)
end
function Sculpt.dark(color: Color3, amount: number?): Color3
	return color:Lerp(INK, amount or 0.25)
end
local light = Sculpt.light

function Sculpt.new(parent: Instance, frame: CFrame, scale: number?, options: Options?): Kit
	local data: KitData = {
		parent = parent,
		frame = frame,
		scale = scale or 1,
		options = options or {},
		root = nil,
	}
	return setmetatable(data, Sculpt)
end

-- Un modèle vide, envoyé d'un coup aux joueurs (StreamingEnabled).
function Sculpt.model(name: string, parent: Instance?): Model
	local m = Instance.new("Model")
	m.Name = name
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	if parent then
		m.Parent = parent
	end
	return m
end

------------------------------------------------------------------------
-- Pièces de base
------------------------------------------------------------------------

local function place(self: Kit, p: BasePart, color: Color3, size: Vector3, cf: CFrame, look: Look?)
	local options = self.options
	local l: Look = look or {}
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Color = color
	p.Size = size * self.scale
	p.Material = if l.neon
		then Enum.Material.Neon
		elseif l.glass then Enum.Material.Glass
		else l.mat or Enum.Material.SmoothPlastic
	p.Transparency = l.alpha or 0
	p.Reflectance = l.shine or options.shine or 0
	if l.name then
		p.Name = l.name
	end
	if l.smooth or options.smooth then
		p:SetAttribute("Lisse", true) -- TexturePack n'y met pas de picots
	end
	p.CFrame = self.frame * CFrame.new(cf.Position * self.scale) * cf.Rotation
	local solid = l.solid
	if solid == nil then
		solid = options.solid == true and not l.neon
	end
	p.CanCollide = solid == true
	p.CanTouch = false
	p.CanQuery = solid == true
	-- Pièces fines ou petites, lumières et verre : pas d'ombre (plus léger pour les téléphones).
	local thickness = math.min(p.Size.X, p.Size.Y, p.Size.Z)
	local longest = math.max(p.Size.X, p.Size.Y, p.Size.Z)
	p.CastShadow = if l.shadow ~= nil
		then l.shadow
		else options.shadows ~= false
			and thickness > 1
			and longest >= 4
			and not l.neon
			and not l.glass
	local weldTo = options.weld
	if weldTo then
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = weldTo
		weld.Part1 = p
		weld.Parent = p
	else
		p.Anchored = true
	end
	p.Parent = self.parent
	self.root = self.root or p
end

-- Bloc : largeur, hauteur, profondeur.
function Sculpt.box(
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

-- Boule étirée.
function Sculpt.oval(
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
	place(self, p, color, Vector3.new(w, h, d), cf, look)
	return p
end

function Sculpt.ball(self: Kit, color: Color3, d: number, cf: CFrame, look: Look?): Part
	return self:oval(color, d, d, d, cf, look)
end

-- Cylindre debout (axe Y) : diamètre, hauteur.
function Sculpt.cyl(self: Kit, color: Color3, d: number, h: number, cf: CFrame, look: Look?): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	place(self, p, color, Vector3.new(h, d, d), cf * CFrame.Angles(0, 0, math.pi / 2), look)
	return p
end

-- Rond qui regarde vers -Z (bouton, cible, roue) : diamètre, épaisseur.
function Sculpt.disc(self: Kit, color: Color3, d: number, t: number, cf: CFrame, look: Look?): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	place(self, p, color, Vector3.new(t, d, d), cf * CFrame.Angles(0, math.pi / 2, 0), look)
	return p
end

-- Coin : la pente monte de l'avant (-Z) vers l'arrière (+Z).
function Sculpt.wedge(
	self: Kit,
	color: Color3,
	w: number,
	h: number,
	d: number,
	cf: CFrame,
	look: Look?
): WedgePart
	local p = Instance.new("WedgePart")
	place(self, p, color, Vector3.new(w, h, d), cf, look)
	return p
end

-- Triangle vu de face : base centrée en cf, pointe vers +Y (toit, dent, pic plat).
function Sculpt.tri(
	self: Kit,
	color: Color3,
	w: number,
	h: number,
	d: number,
	cf: CFrame,
	look: Look?
)
	for _, side in { -1, 1 } do
		self:wedge(color, d, h, w / 2, cf * at(side * w / 4, h / 2, 0, 0, -side * 90, 0), look)
	end
end

------------------------------------------------------------------------
-- Formes composées
------------------------------------------------------------------------

-- Dessine dans un repère déplacé.
function Sculpt.group(self: Kit, cf: CFrame, draw: () -> ())
	local before = self.frame
	self.frame = before * CFrame.new(cf.Position * self.scale) * cf.Rotation
	draw()
	self.frame = before
end

-- Dessine dans un autre modèle (pièces animées : ailes de moulin, anneaux...).
function Sculpt.into(self: Kit, parent: Instance, draw: () -> ())
	local before = self.parent
	self.parent = parent
	draw()
	self.parent = before
end

-- n fois le même dessin, tout autour de l'axe Y à la distance r. -Z y pointe vers l'extérieur.
function Sculpt.around(
	n: number,
	r: number,
	y: number,
	draw: (cf: CFrame, i: number) -> (),
	turn: number?
)
	for i = 0, n - 1 do
		draw(
			CFrame.Angles(0, math.rad(turn or 0) + i / n * math.pi * 2, 0) * CFrame.new(0, y, -r),
			i
		)
	end
end

-- Cristal taillé : une colonne tournée et une pointe claire. Base en cf, pointe vers +Y.
function Sculpt.crystal(self: Kit, color: Color3, w: number, h: number, cf: CFrame, look: Look?)
	local l = look or { neon = true, alpha = 0.1 } :: Look
	local body = h * 0.68
	self:box(color, w, body, w, cf * CFrame.new(0, body / 2, 0), l)
	self:tri(light(color, 0.3), w * 0.98, h - body, w * 0.98, cf * CFrame.new(0, body, 0), l)
end

-- Pierre précieuse à facettes : deux blocs croisés posés sur la pointe.
function Sculpt.gem(self: Kit, color: Color3, d: number, cf: CFrame, look: Look?)
	local l = look or { neon = true } :: Look
	local side = d * 0.6
	self:box(color, side, side, side, cf * at(0, 0, 0, 45, 0, 35.26), l)
	self:box(
		light(color, 0.25),
		side * 0.94,
		side * 0.94,
		side * 0.94,
		cf * at(0, 0, 0, 45, 60, 35.26),
		l
	)
end

-- Étoile à 5 branches qui regarde vers -Z (d = diamètre, t = épaisseur). Trois grands
-- triangles suffisent : chacun donne deux branches et le milieu.
function Sculpt.star(self: Kit, color: Color3, d: number, t: number, cf: CFrame, look: Look?)
	local r = d / 2
	for i, turn in { 0, 72, 288 } do
		-- Un cran d'épaisseur en plus par triangle : ils se croisent sans clignoter.
		self:tri(
			color,
			r * 1.902,
			r * 0.691,
			t + i * math.max(0.03, d * 0.02),
			cf * at(0, 0, 0, 0, 0, turn) * at(0, r * 0.309, 0, 0, 0, 180),
			look
		)
	end
end

-- Fleur couchée (cœur vers +Y) : n pétales ronds.
function Sculpt.bloom(
	self: Kit,
	color: Color3,
	d: number,
	cf: CFrame,
	heart: Color3?,
	petals: number?
)
	local n = petals or 5
	Sculpt.around(n, d * 0.3, 0, function(petal)
		self:oval(color, d * 0.42, d * 0.16, d * 0.5, cf * petal * at(0, 0, 0, 14, 0, 0))
	end)
	self:oval(
		heart or Color3.fromRGB(255, 215, 70),
		d * 0.34,
		d * 0.24,
		d * 0.34,
		cf * CFrame.new(0, d * 0.05, 0)
	)
end

-- Tige souple : une suite de boules étirées. Part de cf vers +Y, se courbe de `bend` degrés au
-- total vers +Z. radii = rayon à chaque morceau. Renvoie la place du bout.
function Sculpt.tube(
	self: Kit,
	colors: { Color3 },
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
		here = here * CFrame.new(0, seg / 2, 0)
		self:oval(
			colors[(i - 1) % #colors + 1],
			r * 2,
			math.max(seg * 1.6, seg + r * 1.2),
			r * 2,
			here,
			look
		)
		here = here * CFrame.new(0, seg / 2, 0) * at(0, 0, 0, bend / n, 0, 0)
	end
	return here
end

-- Anneau de n blocs couché autour de Y : rayon, largeur (vers l'extérieur) et hauteur.
function Sculpt.ring(
	self: Kit,
	colors: { Color3 },
	r: number,
	w: number,
	h: number,
	n: number,
	cf: CFrame,
	look: Look?
)
	local length = 2 * (r + w / 2) * math.tan(math.pi / n)
	Sculpt.around(n, r, 0, function(piece, i)
		-- Un morceau sur deux un peu plus haut : ils se touchent sans clignoter.
		local extra = (i % 2) * 0.06
		self:box(colors[i % #colors + 1], length, h + extra, w + extra, cf * piece, look)
	end)
end

-- Cône à n faces bien nettes (toit pointu, sapin, corne) : chaque face est un triangle plat
-- penché vers la pointe. cf = centre du bas. Deux pièces par face.
function Sculpt.cone(
	self: Kit,
	color: Color3,
	d: number,
	h: number,
	cf: CFrame,
	n: number?,
	look: Look?
): { WedgePart }
	local count = n or 7
	local r = d / 2
	local base = 2 * r * math.tan(math.pi / count)
	local slant = math.sqrt(r * r + h * h)
	local thick = math.max(0.1, d * 0.06)
	local lean = math.deg(math.atan2(r, h))
	local pieces: { WedgePart } = {}
	Sculpt.around(count, r, 0, function(piece)
		local face = cf * piece * at(0, 0, 0, lean, 0, 0)
		for _, side in { -1, 1 } do
			local half = face * at(side * base / 4, slant / 2, thick / 2, 0, -side * 90, 0)
			table.insert(pieces, self:wedge(color, thick, slant, base / 2, half, look))
		end
	end)
	return pieces
end

-- Flamme en trois couleurs, base en cf.
function Sculpt.flame(self: Kit, h: number, cf: CFrame, outer: Color3?, inner: Color3?)
	local o = outer or Color3.fromRGB(255, 110, 30)
	local i = inner or Color3.fromRGB(255, 225, 90)
	self:oval(o, h * 0.62, h * 0.72, h * 0.62, cf * CFrame.new(0, h * 0.33, 0), Sculpt.NEON)
	self:oval(
		o:Lerp(i, 0.45),
		h * 0.36,
		h * 0.8,
		h * 0.36,
		cf * at(0.06 * h, h * 0.56, 0, 0, 0, -8),
		Sculpt.NEON
	)
	self:oval(i, h * 0.34, h * 0.5, h * 0.34, cf * CFrame.new(0, h * 0.27, -h * 0.17), Sculpt.NEON)
end

-- Tas de pièces d'or autour de cf (rayon r).
function Sculpt.coins(self: Kit, r: number, n: number, d: number, cf: CFrame)
	for i = 0, n - 1 do
		local a = i * 2.4
		local far = r * math.sqrt((i + 0.5) / n)
		self:cyl(
			if i % 3 == 0 then light(Sculpt.GOLD, 0.25) else Sculpt.GOLD,
			d,
			d * 0.2,
			cf
				* at(
					math.cos(a) * far,
					d * 0.1 + i * 0.035,
					math.sin(a) * far,
					(i % 3) * 14 - 10,
					i * 50,
					(i % 4) * 10 - 12
				),
			Sculpt.METAL
		)
	end
end

------------------------------------------------------------------------
-- Visages (ennemis, coffres et décors qui ont une tête)
------------------------------------------------------------------------

-- Deux yeux ronds et brillants. angry = sourcils penchés. iris = couleur de l'œil.
function Sculpt.eyes(
	self: Kit,
	spread: number,
	size: number,
	cf: CFrame,
	iris: Color3?,
	angry: boolean?
)
	local smooth: Look = { smooth = true, shadow = false }
	local glint: Look = { neon = true }
	for _, side in { -1, 1 } do
		local eye = cf * CFrame.new(side * spread, 0, 0)
		self:oval(WHITE, size, size * 1.12, size * 0.5, eye, smooth)
		self:oval(
			iris or INK,
			size * 0.66,
			size * 0.76,
			size * 0.3,
			eye * CFrame.new(-side * size * 0.06, -size * 0.04, -size * 0.17),
			smooth
		)
		self:oval(
			INK,
			size * 0.38,
			size * 0.5,
			size * 0.2,
			eye * CFrame.new(-side * size * 0.06, -size * 0.04, -size * 0.26),
			smooth
		)
		self:ball(WHITE, size * 0.2, eye * CFrame.new(size * 0.1, size * 0.18, -size * 0.32), glint)
		if angry then
			self:box(
				INK,
				size * 1.25,
				size * 0.3,
				size * 0.36,
				eye * at(0, size * 0.6, -size * 0.2, 0, 0, side * 22),
				smooth
			)
		end
	end
end

-- Bouche méchante : un trou sombre avec des dents en haut et en bas.
function Sculpt.fangs(self: Kit, w: number, h: number, cf: CFrame, teeth: number?, inside: Color3?)
	local smooth: Look = { smooth = true, shadow = false }
	self:box(inside or Color3.fromRGB(95, 20, 45), w, h, h * 0.25, cf, smooth)
	local n = teeth or 4
	local step = w / n
	for i = 0, n - 1 do
		local x = -w / 2 + (i + 0.5) * step
		self:box(
			WHITE,
			step * 0.52,
			step * 0.52,
			h * 0.2,
			cf * at(x, h * 0.47, -h * 0.06, 0, 0, 45),
			smooth
		)
	end
end

-- Sourire : un trait courbe en trois morceaux.
function Sculpt.smile(self: Kit, w: number, cf: CFrame, color: Color3?)
	local smooth: Look = { smooth = true, shadow = false }
	local c = color or INK
	self:box(c, w * 0.5, w * 0.13, w * 0.12, cf, smooth)
	for _, side in { -1, 1 } do
		self:box(
			c,
			w * 0.36,
			w * 0.12,
			w * 0.11,
			cf * at(side * w * 0.36, w * 0.09, 0, 0, 0, side * 35),
			smooth
		)
	end
end

return Sculpt
