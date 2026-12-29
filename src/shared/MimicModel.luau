--!strict
-- Dessin du Giant Mimic : un coffre vivant, avec des dents, une langue et de petits pieds.
-- Deux modèles : la caisse (body) et le couvercle (lid), qui tourne sur sa charnière pour ouvrir
-- et fermer la bouche. Dessiné autour de (0, 0, 0), pieds au sol, face vers -Z.
-- Sert au vrai Mimic (client/MimicController) et à la petite tête du classement de la ville.

local Sculpt = require(script.Parent:WaitForChild("Sculpt"))

type Kit = Sculpt.Kit
local at, light, dark = Sculpt.at, Sculpt.light, Sculpt.dark
local GOLD, INK, WHITE, METAL, WOOD =
	Sculpt.GOLD, Sculpt.INK, Sculpt.WHITE, Sculpt.METAL, Sculpt.WOOD
local rgb = Color3.fromRGB

local WOOD_COLOR = rgb(118, 62, 150)
local LID_COLOR = rgb(150, 78, 190)
local MOUTH = rgb(112, 18, 52)
local TONGUE = rgb(255, 105, 140)
local TOOTH = rgb(255, 250, 235)
local SMOOTH: Sculpt.Look = { smooth = true, shadow = false }

local MimicModel = {}

-- Charnière du couvercle (en haut, à l'arrière de la caisse), avant l'échelle.
MimicModel.HINGE = Vector3.new(0, 2.75, 1.35)
MimicModel.HEIGHT = 5 -- hauteur bouche ouverte, avant l'échelle

export type Built = { model: Model, body: Model, lid: Model, scale: number }

-- Une dent : un petit triangle. down = vers le bas.
local function tooth(
	k: Kit,
	x: number,
	y: number,
	z: number,
	h: number,
	down: boolean,
	turn: number?
)
	k:tri(TOOTH, h * 0.8, h, 0.3, at(x, y, z, 0, turn or 0, if down then 180 else 0), SMOOTH)
end

local function drawBody(k: Kit)
	-- Pieds.
	for _, x in { -1.35, 1.35 } do
		for _, z in { -0.85, 0.85 } do
			k:oval(dark(WOOD_COLOR, 0.3), 1.15, 0.75, 1.3, at(x, 0.34, z - 0.12))
			for _, toe in { -0.3, 0, 0.3 } do
				k:oval(TOOTH, 0.22, 0.24, 0.3, at(x + toe, 0.2, z - 0.72), SMOOTH)
			end
		end
	end
	-- Caisse en planches, bandes et coins dorés.
	k:box(WOOD_COLOR, 4.2, 2, 2.9, at(0, 1.65, 0), { mat = WOOD.mat, shadow = true })
	for _, y in { 1.25, 1.95 } do
		k:box(dark(WOOD_COLOR, 0.45), 4.29, 0.09, 2.98, at(0, y, 0))
	end
	k:box(GOLD, 4.44, 0.34, 3.14, at(0, 0.72, 0), METAL)
	k:box(GOLD, 4.44, 0.24, 3.14, at(0, 2.56, 0), METAL)
	for _, x in { -1.95, 1.95 } do
		for _, z in { -1.32, 1.32 } do
			k:box(light(GOLD, 0.2), 0.5, 1.8, 0.5, at(x, 1.64, z), METAL)
		end
	end
	for _, x in { -1.1, 1.1 } do
		k:box(GOLD, 0.46, 1.66, 3.06, at(x, 1.62, 0), METAL)
		for _, y in { 1.1, 2.15 } do
			k:ball(light(GOLD, 0.55), 0.24, at(x, y, -1.55), METAL)
		end
	end
	-- Bouche : le fond sombre, le trésor avalé et la langue qui pend.
	k:box(MOUTH, 3.9, 0.2, 2.6, at(0, 2.64, 0.02), SMOOTH)
	k:coins(1.05, 9, 0.62, at(0.2, 2.72, 0.35))
	k:gem(rgb(90, 230, 255), 0.5, at(-1.1, 3, 0.5, 0, 20, 0))
	k:gem(rgb(255, 90, 130), 0.42, at(1.35, 2.95, 0.1, 0, 50, 0))
	k:oval(TONGUE, 1.5, 0.42, 2, at(0, 2.86, -0.85), SMOOTH)
	k:oval(TONGUE, 1.42, 1.5, 0.42, at(0, 2.26, -1.76, -8), SMOOTH)
	k:box(dark(TONGUE, 0.25), 0.12, 1.1, 0.1, at(0, 2.3, -1.98, -8), SMOOTH)
	-- Dents du bas.
	for _, x in { -1.75, -1.12, 1.12, 1.75 } do
		tooth(k, x, 2.66, -1.36, if math.abs(x) > 1.5 then 0.85 else 0.62, false)
	end
	for _, side in { -1, 1 } do
		for _, z in { -0.6, 0.1, 0.8 } do
			tooth(k, side * 1.96, 2.66, z, 0.55, false, 90)
		end
	end
end

-- Couvercle, dessiné depuis sa charnière : il va vers -Z et -Y y est la bouche.
local function drawLid(k: Kit)
	local middle = -1.4 -- milieu du couvercle, devant la charnière
	-- Planches en arc, une claire et une foncée, et deux bandes dorées par-dessus.
	for i = -3, 3 do
		local tilt = i * 25.7
		k:box(
			if i % 2 == 0 then LID_COLOR else dark(LID_COLOR, 0.14),
			4.2,
			0.34,
			0.72,
			at(0, 0.2, middle, tilt, 0, 0) * at(0, 1.3, 0),
			{ mat = WOOD.mat, shadow = i == 0 }
		)
		for _, x in { -1.1, 1.1 } do
			k:box(GOLD, 0.5, 0.34, 0.76, at(x, 0.2, middle, tilt, 0, 0) * at(0, 1.37, 0), METAL)
		end
	end
	-- Les deux bouts, sous l'arc.
	for _, side in { -1, 1 } do
		for _, step in { { 0.5, 2.62 }, { 0.98, 2.1 }, { 1.36, 1.2 } } do
			k:box(
				dark(LID_COLOR, 0.25),
				0.2,
				step[1],
				step[2],
				at(side * (1.92 + step[1] * 0.04), 0.2 + step[1] / 2, middle)
			)
		end
	end
	k:box(GOLD, 4.5, 0.32, 3.1, at(0, 0.18, middle), METAL)
	-- Palais.
	k:box(MOUTH, 4, 0.36, 2.66, at(0, -0.06, middle), SMOOTH)
	k:box(dark(MOUTH, 0.35), 3.2, 0.1, 1.9, at(0, -0.23, middle), SMOOTH)
	-- Dents du haut.
	for _, x in { -1.7, -1.02, -0.34, 0.34, 1.02, 1.7 } do
		tooth(k, x, 0.06, middle - 1.42, if math.abs(x) > 1.5 then 1 else 0.7, true)
	end
	for _, side in { -1, 1 } do
		for _, z in { -0.9, -0.1, 0.7 } do
			tooth(k, side * 2.08, 0.06, middle + z, 0.6, true, 90)
		end
	end
	-- Yeux furieux, sur le devant du couvercle.
	k:group(at(0, 1.05, middle - 1.28, 14), function()
		k:eyes(0.88, 1.15, at(0, 0, 0), rgb(255, 214, 40), true)
	end)
	-- Le cadenas lui fait un nez.
	k:box(light(GOLD, 0.15), 0.66, 0.5, 0.36, at(0, 0.62, middle - 1.56), METAL)
	k:disc(light(GOLD, 0.15), 0.66, 0.3, at(0, 0.36, middle - 1.56), METAL)
	k:disc(INK, 0.2, 0.42, at(0, 0.58, middle - 1.57))
	k:box(INK, 0.1, 0.26, 0.42, at(0, 0.42, middle - 1.57))
	-- Cornes.
	for _, side in { -1, 1 } do
		k:tube(
			{ WHITE, TOOTH },
			{ 0.36, 0.3, 0.22, 0.12 },
			1.5,
			70,
			at(side * 1.55, 1.35, middle + 0.2, 0, -side * 90, side * -34),
			SMOOTH
		)
	end
	-- Petite couronne : c'est le roi des coffres.
	k:group(at(0, 1.72, middle, -4), function()
		k:ring({ GOLD }, 0.62, 0.16, 0.34, 10, at(0, 0.12, 0), METAL)
		Sculpt.around(5, 0.66, 0.24, function(cf, i)
			k:tri(GOLD, 0.4, 0.5, 0.14, cf, METAL)
			k:ball(
				if i % 2 == 0 then rgb(255, 80, 120) else rgb(80, 220, 255),
				0.2,
				cf * at(0, 0.54, 0),
				Sculpt.NEON
			)
		end)
	end)
end

-- Sa tête en plus simple (une quarantaine de pièces), posée sur son classement en ville.
-- cf = le bas de la tête, au milieu.
function MimicModel.head(k: Kit, cf: CFrame)
	k:group(cf, function()
		k:box(MOUTH, 5.2, 1.7, 2.6, at(0, 1.2, 0.1), SMOOTH)
		k:box(WOOD_COLOR, 5.6, 1, 3, at(0, 0.3, 0))
		k:box(GOLD, 5.9, 0.34, 3.3, at(0, 0.8, 0), METAL)
		k:oval(TONGUE, 1.9, 1.7, 0.5, at(0, 0.55, -1.75, -8), SMOOTH)
		k:cyl(LID_COLOR, 3, 5.6, at(0, 3, 0, 0, 0, 90))
		k:box(LID_COLOR, 5.52, 1.1, 3.04, at(0, 2.5, 0))
		k:box(GOLD, 5.9, 0.36, 3.3, at(0, 1.95, 0), METAL)
		for _, x in { -1.6, 1.6 } do
			k:cyl(GOLD, 3.24, 0.6, at(x, 3, 0, 0, 0, 90), METAL)
		end
		for _, x in { -2.3, -1.4, -0.47, 0.47, 1.4, 2.3 } do
			tooth(k, x, 1.8, -1.42, if math.abs(x) > 2 then 1.1 else 0.8, true)
		end
		for _, x in { -2.3, -1.5, 1.5, 2.3 } do
			tooth(k, x, 0.95, -1.4, 0.7, false)
		end
		k:group(at(0, 3.5, -1.42, 10), function()
			k:eyes(1.05, 1.3, at(0, 0, 0), rgb(255, 214, 40), true)
		end)
	end)
end

-- Pose les deux modèles. pivot = au sol, face vers -Z ; open = ouverture en degrés.
function MimicModel.pose(built: Built, pivot: CFrame, open: number)
	built.body:PivotTo(pivot)
	built.lid:PivotTo(
		pivot * CFrame.new(MimicModel.HINGE * built.scale) * CFrame.Angles(math.rad(open), 0, 0)
	)
end

function MimicModel.build(scale: number, parent: Instance?): Built
	local model = Sculpt.model("Mimic", nil)
	local body = Sculpt.model("Caisse", model)
	local lid = Sculpt.model("Couvercle", model)
	drawBody(Sculpt.new(body, CFrame.new(), scale, {}))
	drawLid(Sculpt.new(lid, CFrame.new(), scale, {}))
	body.WorldPivot = CFrame.new()
	lid.WorldPivot = CFrame.new()
	local built: Built = { model = model, body = body, lid = lid, scale = scale }
	MimicModel.pose(built, CFrame.new(), 26)
	if parent then
		model.Parent = parent
	end
	return built
end

return table.freeze(MimicModel)
