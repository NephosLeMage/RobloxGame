--!strict
-- La route qui traverse tous les mondes (redessinée le 23/12 : avant, deux bandes unies
-- recolorées). Chaque monde a la sienne : dalles de pierre, rondins, ponton en planches, tapis
-- rouge, piste néon, gaufre... Elle suit une vraie courbe, sans cassure.
--
-- WorldSystem décide où elle passe et de quelles couleurs (elles se mélangent près d'un monde
-- voisin). Ici, seulement le dessin.
--
-- Hauteurs : le sol monte jusqu'à 0,1 ; la route est entre 0,1 et 0,45 et n'est pas solide, on
-- marche dessus sans accrocher.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))

local Roads = {}

type Look = Sculpt.Look

local at, light, dark = Sculpt.at, Sculpt.light, Sculpt.dark
local rgb = Color3.fromRGB
local WHITE, GOLD = Sculpt.WHITE, Sculpt.GOLD
local M = Enum.Material

local PIECE = 25 -- longueur d'un morceau de route
local OVERLAP = 2.4 -- les morceaux se recouvrent un peu dans les virages

-- Un morceau de route en train d'être dessiné.
type Piece = {
	k: Sculpt.Kit,
	from: number,
	to: number,
	index: number,
	width: number,
	color: Color3, -- couleur de la route dans ce monde
	random: Random,
	-- Une place sur la route : distance parcourue, décalage sur le côté, hauteur. -Z y suit la
	-- route vers l'avant.
	on: (distance: number, x: number, y: number) -> CFrame,
	-- Longue bande d'un bout à l'autre du morceau : décalage, largeur, et hauteur du dessus.
	strip: (color: Color3, x: number, width: number, top: number, look: Look?) -> (),
}

local styles: { [string]: (Piece) -> () } = {}

-- Rangées de dalles un peu irrégulières. rows = nombre de rangées, split = deux par rangée.
local function slabs(p: Piece, rows: number, look: Look?, colors: { Color3 }, drop: number?)
	local long = (p.to - p.from) / rows
	for i = 1, rows do
		local d = p.from + (i - 0.5) * long
		local cut = p.random:NextNumber(0.36, 0.64)
		local x = -p.width / 2
		for side, part in { cut, 1 - cut } do
			local w = p.width * part
			local color = colors[p.random:NextInteger(1, #colors)]
			p.k:box(
				color,
				w - 0.45,
				0.3,
				long - 0.6 - side * 0.1,
				p.on(d, x + w / 2, 0.26 - (drop or 0) + p.random:NextNumber(0, 0.05))
					* CFrame.Angles(0, math.rad(p.random:NextNumber(-1.2, 1.2)), 0),
				look
			)
			x += w
		end
	end
end

-- Petits objets le long des deux bords.
local function edges(p: Piece, count: number, draw: (cf: CFrame, i: number) -> ())
	for i = 1, count do
		local d = p.from + (i - 0.5 + p.random:NextNumber(-0.3, 0.3)) / count * (p.to - p.from)
		local side = if (i + p.index) % 2 == 0 then -1 else 1
		draw(
			p.on(d, side * (p.width / 2 + p.random:NextNumber(1, 1.8)), 0.1)
				* CFrame.Angles(0, p.random:NextNumber(0, 6), 0),
			i
		)
	end
end

-- Cailloux posés au bord.
local function stones(p: Piece, count: number, color: Color3)
	edges(p, count, function(cf)
		local s = p.random:NextNumber(1, 1.9)
		p.k:oval(
			color:Lerp(WHITE, p.random:NextNumber(0, 0.18)),
			s * 1.3,
			s * 0.8,
			s,
			cf * at(0, s * 0.2, 0),
			{ mat = M.Slate }
		)
	end)
end

------------------------------------------------------------------------
-- Un style par monde
------------------------------------------------------------------------

-- Pierre claire (ville, ruines, étoiles...) : joints foncés, dalles irrégulières.
function styles.dalles(p: Piece)
	local stone: Look = { mat = M.Cobblestone }
	p.strip(dark(p.color, 0.3), 0, p.width + 2.4, 0.27, stone)
	slabs(p, 3, stone, { p.color, light(p.color, 0.14), dark(p.color, 0.07) })
end

-- L'anneau de la ville : les mêmes dalles, plus grandes.
function styles.anneau(p: Piece)
	local stone: Look = { mat = M.Cobblestone }
	p.strip(dark(p.color, 0.3), 0, p.width + 2.4, 0.21, stone)
	-- Un peu plus bas que la grande route, qu'il croise.
	slabs(p, 2, stone, { p.color, light(p.color, 0.14), dark(p.color, 0.07) }, 0.09)
end

-- Dalles étoilées : une grande étoile d'or de temps en temps.
function styles.etoiles(p: Piece)
	styles.dalles(p)
	if p.index % 3 == 1 then
		p.k:star(GOLD, 6, 0.12, p.on((p.from + p.to) / 2, 0, 0.42) * at(0, 0, 0, 90, 0, 0), {
			neon = true,
		})
	end
end

-- Chemin de terre avec ses cailloux.
function styles.terre(p: Piece)
	local earth: Look = { mat = M.Ground }
	p.strip(dark(p.color, 0.22), 0, p.width + 2.6, 0.27, earth)
	p.strip(p.color, 0, p.width, 0.38, earth)
	stones(p, 3, rgb(176, 172, 176))
end

-- Piste du canyon : deux ornières de chariot.
function styles.piste(p: Piece)
	local earth: Look = { mat = M.Sandstone }
	p.strip(dark(p.color, 0.22), 0, p.width + 2.6, 0.27, earth)
	p.strip(p.color, 0, p.width, 0.36, earth)
	for _, side in { -1, 1 } do
		p.strip(dark(p.color, 0.16), side * 2.7, 1.3, 0.41, earth)
	end
	stones(p, 2, dark(p.color, 0.12))
end

-- Forêt : tranches de rondins posées dans la terre, avec leurs cernes.
function styles.rondins(p: Piece)
	p.strip(dark(p.color, 0.42), 0, p.width + 1.6, 0.26, { mat = M.Ground })
	local bark, cut = rgb(122, 82, 54), rgb(226, 184, 128)
	local n = 4
	for i = 1, n do
		local d = p.from + (i - 0.5) / n * (p.to - p.from)
		local side = if (i + p.index) % 2 == 0 then -1 else 1
		local w = p.random:NextNumber(4.8, 5.8)
		local cf = p.on(d, side * p.random:NextNumber(2.5, 3), 0.24)
		p.k:cyl(bark, w, 0.3, cf, { mat = M.Wood })
		p.k:cyl(cut, w * 0.84, 0.3, cf * at(0, 0.05, 0), { mat = M.Wood })
		p.k:cyl(dark(cut, 0.14), w * 0.42, 0.3, cf * at(0, 0.09, 0), { mat = M.Wood })
	end
end

-- Ponton en planches (plage, marais).
function styles.ponton(p: Piece)
	local wood: Look = { mat = M.WoodPlanks }
	p.strip(dark(p.color, 0.5), 0, p.width - 1, 0.2, wood)
	local n = 6
	local long = (p.to - p.from) / n
	for i = 1, n do
		local tone = p.random:NextNumber(0, 0.2)
		p.k:box(
			if i % 2 == 0 then dark(p.color, tone) else light(p.color, tone * 0.6),
			p.width + p.random:NextNumber(0, 1.4),
			0.3,
			long - 0.5,
			p.on(p.from + (i - 0.5) * long, p.random:NextNumber(-0.3, 0.3), 0.26 + tone * 0.2)
				* CFrame.Angles(0, math.rad(p.random:NextNumber(-1.5, 1.5)), 0),
			wood
		)
	end
end

-- Neige tassée entre deux petits talus.
function styles.neige(p: Piece)
	p.strip(dark(p.color, 0.1), 0, p.width + 1.4, 0.27, { mat = M.Snow })
	p.strip(light(p.color, 0.3), 0, p.width - 2, 0.35, { mat = M.Snow })
	for _, side in { -1, 1 } do
		for i = 0, 1 do
			local d = p.from + (i + 0.5) / 2 * (p.to - p.from)
			p.k:oval(
				WHITE,
				p.random:NextNumber(2, 2.8),
				p.random:NextNumber(1, 1.6),
				p.random:NextNumber(10, 13),
				p.on(d, side * (p.width / 2 + 1), 0.1),
				{ mat = M.Snow }
			)
		end
	end
end

-- Ruban de glace lisse, rayé par les patins.
function styles.glace(p: Piece)
	p.strip(WHITE, 0, p.width + 2.4, 0.27, { mat = M.Snow })
	p.strip(rgb(150, 218, 250), 0, p.width - 0.6, 0.36, { mat = M.Ice })
	for i = 1, 2 do
		local d = p.from + (i - 0.5) / 2 * (p.to - p.from)
		p.k:box(
			WHITE,
			0.22,
			0.3,
			p.random:NextNumber(6, 10),
			p.on(d, p.random:NextNumber(-3.5, 3.5), 0.25)
				* CFrame.Angles(0, math.rad(p.random:NextNumber(-16, 16)), 0),
			{ smooth = true }
		)
	end
end

-- Pas japonais ronds à pois (champignons).
function styles.pois(p: Piece)
	p.strip(p.color, 0, p.width, 0.26, { mat = M.Grass })
	local caps = { rgb(236, 74, 84), rgb(104, 122, 244), rgb(255, 170, 60) }
	for i = 1, 3 do
		local d = p.from + (i - 0.5) / 3 * (p.to - p.from)
		local side = if (i + p.index) % 2 == 0 then -1 else 1
		local cf = p.on(d, side * p.random:NextNumber(1.2, 2.4), 0.24)
		local w = p.random:NextNumber(6, 7)
		p.k:cyl(caps[(i + p.index) % #caps + 1], w, 0.3, cf)
		p.k:cyl(WHITE, w * 0.3, 0.3, cf * at(w * 0.14, 0.05, w * 0.1))
		p.k:cyl(WHITE, w * 0.18, 0.3, cf * at(-w * 0.26, 0.05, -w * 0.16))
	end
end

-- Dalles posées sur de la lumière : elle passe entre les joints (cristaux, volcan).
local function glowing(glow: Color3): (Piece) -> ()
	return function(p: Piece)
		local stone: Look = { mat = M.Slate }
		p.strip(dark(p.color, 0.3), 0, p.width + 2.4, 0.2, stone)
		p.strip(glow, 0, p.width - 0.4, 0.28, { neon = true })
		slabs(p, 3, stone, { p.color, light(p.color, 0.08), dark(p.color, 0.1) })
	end
end
styles.cristaux = glowing(rgb(196, 120, 255))
styles.lave = glowing(rgb(255, 110, 30))
styles.braises = glowing(rgb(150, 52, 26))

-- Gaufre fourrée : biscuit, carrés de sucre rose et bords de crème.
function styles.gaufre(p: Piece)
	local biscuit = rgb(232, 176, 108)
	p.strip(biscuit, 0, p.width + 1, 0.26, { mat = M.SmoothPlastic })
	local n = 3
	local long = (p.to - p.from) / n
	for i = 1, n do
		for _, side in { -1, 1 } do
			p.k:box(
				if (i + p.index) % 2 == 0 then rgb(255, 176, 208) else p.color,
				p.width / 2 - 1,
				0.3,
				long - 1,
				p.on(p.from + (i - 0.5) * long, side * p.width / 4, 0.23)
			)
		end
	end
	for _, side in { -1, 1 } do
		p.strip(WHITE, side * (p.width / 2 + 0.6), 1.5, 0.44, { smooth = true })
	end
end

-- Sable nacré bordé de perles (récif).
function styles.perles(p: Piece)
	p.strip(dark(p.color, 0.12), 0, p.width + 2.2, 0.27, { mat = M.Sand })
	p.strip(p.color, 0, p.width, 0.37, { mat = M.Sand })
	local pearls = { rgb(255, 214, 228), WHITE, rgb(196, 236, 246) }
	edges(p, 4, function(cf, i)
		p.k:ball(
			pearls[i % 3 + 1],
			p.random:NextNumber(1, 1.6),
			cf * at(0, 0.4, 0),
			{ shine = 0.25 }
		)
	end)
end

-- Les six couleurs de l'arc-en-ciel, côte à côte.
function styles.arcenciel(p: Piece)
	p.strip(WHITE, 0, p.width + 2.2, 0.26)
	local colors = {
		rgb(255, 92, 96),
		rgb(255, 164, 72),
		rgb(255, 226, 92),
		rgb(116, 214, 112),
		rgb(92, 170, 255),
		rgb(180, 116, 246),
	}
	local lane = p.width / #colors
	for i, color in colors do
		p.strip(light(color, 0.12), -p.width / 2 + (i - 0.5) * lane, lane, 0.36 + (i % 2) * 0.03)
	end
end

-- Piste de la ville néon : bitume sombre, bords lumineux et pointillés.
function styles.neon(p: Piece)
	p.strip(rgb(44, 36, 66), 0, p.width + 1.6, 0.3, { mat = M.Asphalt })
	for side, color in { [-1] = rgb(0, 240, 225), [1] = rgb(255, 60, 200) } do
		p.strip(color, side * (p.width / 2 - 0.2), 0.6, 0.4, { neon = true })
	end
	for i = 0, 1 do
		local d = p.from + (i + 0.5) / 2 * (p.to - p.from)
		p.k:box(rgb(255, 230, 110), 0.5, 0.3, 5.5, p.on(d, 0, 0.23), { neon = true })
	end
end

-- Voie lactée : verre violet, bords brillants, étoiles et planètes incrustées.
function styles.galaxie(p: Piece)
	p.strip(rgb(58, 40, 112), 0, p.width + 1.6, 0.27, { smooth = true })
	p.strip(p.color, 0, p.width - 1.4, 0.36, { glass = true, alpha = 0.15 })
	for _, side in { -1, 1 } do
		p.strip(rgb(206, 156, 255), side * (p.width / 2 - 0.1), 0.45, 0.41, { neon = true })
	end
	local middle = p.on((p.from + p.to) / 2, p.random:NextNumber(-2.5, 2.5), 0.42)
	if p.index % 3 == 0 then
		p.k:star(rgb(255, 236, 160), 3.6, 0.1, middle * at(0, 0, 0, 90, 0, 0), { neon = true })
	else
		p.k:cyl(WHITE, 0.7, 0.12, middle, { neon = true })
	end
end

-- Tapis rouge à bords d'or sur du marbre (Jardin VIP).
function styles.tapis(p: Piece)
	p.strip(rgb(250, 244, 232), 0, p.width + 3, 0.24, { mat = M.Marble })
	p.strip(rgb(206, 44, 62), 0, p.width - 2, 0.34, { mat = M.Fabric })
	for _, side in { -1, 1 } do
		p.strip(GOLD, side * (p.width / 2 - 1.1), 0.8, 0.4, Sculpt.METAL)
	end
	if p.index % 2 == 0 then
		p.k:box(
			GOLD,
			2.4,
			0.3,
			2.4,
			p.on((p.from + p.to) / 2, 0, 0.24) * CFrame.Angles(0, math.rad(45), 0),
			Sculpt.METAL
		)
	end
end

local STYLE_OF: { [string]: string } = {
	ville = "dalles",
	anneau = "anneau",
	prairie = "terre",
	foret = "rondins",
	plage = "ponton",
	desert = "dalles",
	canyon = "piste",
	neige = "neige",
	glacier = "glace",
	marais = "ponton",
	champignons = "pois",
	cristaux = "cristaux",
	bonbons = "gaufre",
	ruines = "dalles",
	cendres = "braises",
	volcan = "lave",
	etoiles = "etoiles",
	jungle = "terre",
	recif = "perles",
	arcenciel = "arcenciel",
	neon = "neon",
	galaxie = "galaxie",
	vip = "tapis",
}

-- Dessine une route. center(d) = son milieu (au sol) après d studs ; lookAt(position) = le monde
-- dont elle prend la forme à cet endroit, et sa couleur.
function Roads.build(
	from: number,
	to: number,
	width: number,
	center: (distance: number) -> Vector3,
	lookAt: (position: Vector3) -> (string, Color3),
	random: Random,
	parent: Instance
)
	local kit = Sculpt.new(parent, CFrame.new(), 1, { shadows = false })
	local function on(distance: number, x: number, y: number): CFrame
		local here = center(distance)
		local before = center(math.max(from, distance - 1))
		local after = center(math.min(to, distance + 1))
		return CFrame.lookAt(here, here + (after - before)) * CFrame.new(x, y, 0)
	end
	local count = math.max(1, math.floor((to - from) / PIECE + 0.5))
	local long = (to - from) / count
	for index = 1, count do
		local a = from + (index - 1) * long
		local b = a + long
		local style, color = lookAt(center((a + b) / 2))
		-- Un morceau sur deux un poil plus haut : là où ils se recouvrent, rien ne clignote.
		local lift = (index % 2) * 0.015
		local function strip(tone: Color3, x: number, wide: number, top: number, look: Look?)
			local p1, p2 = on(a, x, 0).Position, on(b, x, 0).Position
			local thick = 0.3
			-- Le bout d'une bande ne dépasse jamais chez le voisin (début et fin de la route).
			local first = if index == 1 then 0 else OVERLAP / 2
			local last = if index == count then 0 else OVERLAP / 2
			local cf = CFrame.lookAt(p1, p2)
			local length = (p2 - p1).Magnitude
			kit:box(
				tone,
				wide,
				thick,
				length + first + last,
				cf * CFrame.new(0, top + lift - thick / 2, -length / 2 - (last - first) / 2),
				look
			)
		end
		styles[STYLE_OF[style] or "dalles"]({
			k = kit,
			from = a,
			to = b,
			index = index,
			width = width,
			color = color,
			random = random,
			on = on,
			strip = strip,
		})
	end
end

return Roads
