--!strict
-- Les coffres dans le monde : ils apparaissent dans les zones, le joueur les ramasse
-- (touche E), les porte au-dessus de sa tête, et les ramène à sa base (voir BaseSystem).
-- S'il meurt en route, le coffre est perdu (un autre réapparaît ailleurs).
-- On peut aussi voler le coffre posé sur l'établi d'un autre joueur (voir BaseSystem) :
-- si le propriétaire rattrape le voleur (il le touche), il récupère son coffre.
-- En portant un coffre, on marche un peu moins vite (sauf avec le pass "Porteur VIP").

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local TexturePack = require(Shared:WaitForChild("TexturePack"))

local WorldSystem = require(script.Parent:WaitForChild("WorldSystem"))
local GateSystem = require(script.Parent:WaitForChild("GateSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))
local DataSystem = require(script.Parent:WaitForChild("DataSystem"))
local PassSystem = require(script.Parent:WaitForChild("PassSystem"))

local RESPAWN_DELAY = 8 -- secondes avant qu'un nouveau coffre réapparaisse
local PICKUP_RANGE = 15 -- distance max (vérifiée par le serveur)
local CATCH_RANGE = 7 -- distance pour rattraper un voleur
local CARRY_MAX_SIZE = 5.5 -- taille max (en studs) d'un coffre porté : un énorme coffre cacherait la vue
local CHEST_BASE_SIZE = 4.4 -- plus grande dimension (en studs) d'un coffre de rareté x1

local ChestSystem = {}

type Carried = { chest: string, model: Model, stolenFrom: Player?, size: number? }

local random = Random.new()
local carrying: { [Player]: Carried } = {}
local chestFolder: Folder

-- Fabrique le modèle 3D d'un coffre (utilisé aussi par BaseSystem sur l'établi).
-- Chaque monde a un coffre de FORME unique (souche, coquillage, tonneau, œuf de dragon...),
-- toujours avec un cadenas devant (côté -Z) pour qu'on voie que c'est un coffre.
-- Taille : chaque forme est d'abord ramenée à la même taille (sa plus grande dimension vaut
-- CHEST_BASE_SIZE), puis grossie selon la rareté (champ scale de GameData.Chests : plus le
-- monde est loin, plus le coffre est gros). maxSize limite la taille réelle en studs
-- (sur l'établi ou au-dessus de la tête).
-- Le pivot du modèle est EN BAS du coffre : model:PivotTo(cframe) pose le coffre sur cframe.
-- L'attribut "TopOffset" donne la hauteur du haut du coffre au-dessus du centre du corps.
local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(35, 25, 45)
local GOLD = Color3.fromRGB(255, 205, 60)
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local SMOOTH = Enum.Material.SmoothPlastic
local CYLINDER = Enum.PartType.Cylinder
local VERTICAL = CFrame.Angles(0, 0, math.rad(90)) -- un cylindre couché devient debout
local FACING = CFrame.Angles(0, math.rad(90), 0) -- un cylindre couché regarde vers l'avant

-- Outils donnés à chaque forme de coffre pour poser ses pièces (le coffre est construit
-- autour de l'origine, devant = -Z, puis déplacé).
type Kit = {
	body: (props: { [string]: any }, cframe: CFrame, oval: boolean?) -> BasePart,
	add: (props: { [string]: any }, cframe: CFrame) -> BasePart,
	ball: (diameter: number, color: Color3, position: Vector3, neon: boolean?) -> BasePart,
	oval: (size: Vector3, color: Color3, cframe: CFrame) -> BasePart,
	cyl: (
		height: number,
		diameter: number,
		color: Color3,
		position: Vector3,
		neon: boolean?
	) -> BasePart,
	lock: (position: Vector3, color: Color3?, neon: boolean?) -> (),
}

local SHAPES: { [string]: (kit: Kit, color: Color3) -> () } = {}

-- Cristaux pointus posés en bouquet (glacier, géode). tiltX / tiltZ en degrés.
type Crystal = { at: Vector3, size: Vector3, tiltZ: number, tiltX: number }
local function crystals(k: Kit, list: { Crystal }, color: Color3, transparency: number)
	for _, crystal in list do
		k.add(
			{ Size = crystal.size, Color = color, Material = NEON, Transparency = transparency },
			CFrame.new(crystal.at)
				* CFrame.Angles(math.rad(crystal.tiltX), math.rad(45), math.rad(crystal.tiltZ))
		)
	end
end
local function crystal(at: Vector3, size: Vector3, tiltZ: number, tiltX: number): Crystal
	return { at = at, size = size, tiltZ = tiltZ, tiltX = tiltX }
end

-- Coffre classique (prairie) : en bois, couvercle bombé, bandes claires et coins en fer.
SHAPES.prairie = function(k: Kit, c: Color3)
	k.body({ Size = Vector3.new(4, 2.6, 3), Color = c }, CFrame.new())
	k.add({
		Name = "Couvercle",
		Shape = CYLINDER,
		Size = Vector3.new(4.2, 3.1, 3.1),
		Color = c:Lerp(DARK, 0.2),
	}, CFrame.new(0, 1.3, 0))
	local band = c:Lerp(WHITE, 0.45)
	for _, x in { -1.4, 1.4 } do
		k.add({ Size = Vector3.new(0.5, 2.7, 3.1), Color = band }, CFrame.new(x, 0, 0))
		k.add(
			{ Shape = CYLINDER, Size = Vector3.new(0.5, 3.2, 3.2), Color = band },
			CFrame.new(x, 1.3, 0)
		)
	end
	for _, y in { -0.6, 0.4 } do
		k.add(
			{ Size = Vector3.new(4.02, 0.12, 3.02), Color = c:Lerp(DARK, 0.35) },
			CFrame.new(0, y, 0)
		)
	end
	for _, x in { -2, 2 } do
		for _, z in { -1.5, 1.5 } do
			k.add(
				{ Size = Vector3.new(0.4, 2.7, 0.4), Color = rgb(120, 120, 135) },
				CFrame.new(x, 0, z)
			)
		end
	end
	k.lock(Vector3.new(0, 0.6, -1.8))
end

-- Forêt : une souche d'arbre avec des cernes, de la mousse, des racines et un champignon.
SHAPES.foret = function(k: Kit, _c: Color3)
	local bark = rgb(115, 78, 45)
	k.body({ Shape = CYLINDER, Size = Vector3.new(2.8, 3.6, 3.6), Color = bark }, VERTICAL)
	k.cyl(0.3, 3.4, rgb(225, 185, 125), Vector3.new(0, 1.4, 0)).Name = "Couvercle"
	k.cyl(0.32, 2.3, rgb(195, 150, 95), Vector3.new(0, 1.4, 0))
	k.cyl(0.34, 1.1, rgb(225, 185, 125), Vector3.new(0, 1.4, 0))
	for i = 0, 7 do
		local a = (i + 0.5) / 8 * math.pi * 2
		k.add(
			{ Size = Vector3.new(0.35, 2.6, 0.3), Color = bark:Lerp(DARK, 0.3) },
			CFrame.Angles(0, a, 0) * CFrame.new(0, -0.1, 1.75)
		)
	end
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2
		k.add(
			{ Size = Vector3.new(0.7, 0.6, 1.4), Color = bark },
			CFrame.Angles(0, a, 0) * CFrame.new(0, -1.15, 1.9) * CFrame.Angles(math.rad(25), 0, 0)
		)
	end
	for _, a in { 20, 150, 260 } do
		k.oval(
			Vector3.new(1.4, 0.5, 1),
			rgb(90, 190, 80),
			CFrame.Angles(0, math.rad(a), 0) * CFrame.new(0, 1.55, 1.3)
		)
	end
	k.cyl(0.6, 0.3, WHITE, Vector3.new(0.7, 1.85, 0.5))
	k.oval(Vector3.new(0.9, 0.5, 0.9), rgb(240, 70, 60), CFrame.new(0.7, 2.2, 0.5))
	k.lock(Vector3.new(0, 0.2, -2.05))
end

-- Plage : un grand coquillage entrouvert avec une perle dedans et du corail.
SHAPES.plage = function(k: Kit, c: Color3)
	k.body({ Size = Vector3.new(4.4, 1.4, 3.6), Color = c }, CFrame.new(0, -0.6, 0), true)
	k.oval(Vector3.new(3.9, 0.4, 3.1), rgb(255, 225, 215), CFrame.new(0, -0.1, 0))
	k.oval(
		Vector3.new(4.4, 1.4, 3.6),
		c:Lerp(WHITE, 0.12),
		CFrame.new(0, -0.45, 1.5) * CFrame.Angles(math.rad(35), 0, 0) * CFrame.new(0, 0.35, -1.6)
	).Name =
		"Couvercle"
	k.ball(1.3, rgb(255, 250, 245), Vector3.new(0, 0.45, -0.2)).Reflectance = 0.3
	for i = 0, 6 do
		local a = math.rad(15 + i * 25)
		k.ball(
			0.5,
			c:Lerp(WHITE, 0.35),
			Vector3.new(math.cos(a) * 2.05, -0.15, -math.sin(a) * 1.65)
		)
	end
	for _, x in { -1.3, 1.1 } do
		local lean = if x > 0 then -20 else 20
		k.add(
			{ Size = Vector3.new(0.25, 1.3, 0.25), Color = rgb(255, 90, 120) },
			CFrame.new(x, 1.8, 1) * CFrame.Angles(0, 0, math.rad(lean))
		)
		k.ball(0.45, rgb(255, 120, 150), Vector3.new(x - math.sin(math.rad(lean)) * 0.65, 2.4, 1))
	end
	k.lock(Vector3.new(0, -0.45, -1.95), rgb(255, 140, 170))
end

-- Désert : boîte en or avec un couvercle en pyramide à étages et des signes bleus.
SHAPES.desert = function(k: Kit, c: Color3)
	local blue = rgb(60, 200, 255)
	k.body({
		Size = Vector3.new(3.6, 2.2, 3.6),
		Color = c,
		Reflectance = 0.3,
		Material = Enum.Material.Foil,
	}, CFrame.new())
	k.add({ Size = Vector3.new(4, 0.35, 4), Color = rgb(225, 185, 110) }, CFrame.new(0, -1.25, 0))
	local steps = { { 3.9, 1.35 }, { 2.8, 1.85 }, { 1.7, 2.35 } }
	for i, step in steps do
		k.add({
			Name = if i == 1 then "Couvercle" else "Etage",
			Size = Vector3.new(step[1], 0.5, step[1]),
			Color = if i % 2 == 1 then c:Lerp(DARK, 0.12) else c,
			Reflectance = 0.3,
		}, CFrame.new(0, step[2], 0))
	end
	k.ball(0.8, blue, Vector3.new(0, 2.95, 0), true)
	for _, side in { -1, 1 } do
		k.add(
			{ Size = Vector3.new(0.1, 0.9, 0.5), Color = blue, Material = NEON },
			CFrame.new(side * 1.82, 0, 0.6)
		)
		k.add(
			{ Size = Vector3.new(0.1, 0.5, 0.9), Color = blue, Material = NEON },
			CFrame.new(side * 1.82, 0, -0.6)
		)
	end
	k.lock(Vector3.new(0, 0.1, -2.05), blue)
end

-- Canyon : un rocher avec une porte gravée et un couvercle en dalle de pierre.
SHAPES.canyon = function(k: Kit, c: Color3)
	local dark = c:Lerp(DARK, 0.25)
	local light = c:Lerp(WHITE, 0.15)
	k.body({ Size = Vector3.new(3.8, 2.6, 3.2), Color = c }, CFrame.new())
	for _, rock in
		{
			{
				at = Vector3.new(-1.6, -0.6, 0.9),
				size = Vector3.new(1.8, 1.8, 1.8),
				tilt = 20,
				color = dark,
			},
			{
				at = Vector3.new(1.7, -0.5, 0.3),
				size = Vector3.new(1.6, 2, 1.6),
				tilt = -30,
				color = light,
			},
			{
				at = Vector3.new(1.3, 0.4, 1.2),
				size = Vector3.new(1.5, 1.4, 1.5),
				tilt = 45,
				color = dark,
			},
			{
				at = Vector3.new(-1.5, 0.6, -0.4),
				size = Vector3.new(1.3, 1.2, 1.3),
				tilt = -15,
				color = light,
			},
		}
	do
		local t = math.rad(rock.tilt)
		k.add(
			{ Size = rock.size, Color = rock.color },
			CFrame.new(rock.at) * CFrame.Angles(t, t * 1.5, t * 0.5)
		)
	end
	k.add(
		{ Name = "Couvercle", Size = Vector3.new(4.3, 0.7, 3.6), Color = dark },
		CFrame.new(0, 1.6, 0) * CFrame.Angles(0, math.rad(8), math.rad(4))
	)
	k.add(
		{ Size = Vector3.new(2.2, 0.5, 2), Color = c },
		CFrame.new(-0.4, 2.15, 0.2) * CFrame.Angles(0, math.rad(-20), math.rad(-6))
	)
	k.add({ Size = Vector3.new(1.8, 1.6, 0.1), Color = DARK }, CFrame.new(0, -0.2, -1.62))
	k.lock(Vector3.new(0, 0, -1.9), rgb(200, 120, 60), false)
end

-- Neige : un igloo en rangées de blocs de neige, avec un tunnel d'entrée.
SHAPES.neige = function(k: Kit, c: Color3)
	local snow = rgb(245, 250, 255)
	local blue = snow:Lerp(c, 0.3)
	k.body(
		{ Shape = CYLINDER, Size = Vector3.new(0.9, 4.2, 4.2), Color = snow },
		CFrame.new(0, -0.85, 0) * VERTICAL
	)
	k.cyl(0.85, 3.7, blue, Vector3.new(0, 0, 0))
	k.cyl(0.8, 3, snow, Vector3.new(0, 0.8, 0)).Name = "Couvercle"
	k.cyl(0.6, 2, blue, Vector3.new(0, 1.5, 0))
	k.ball(1.5, snow, Vector3.new(0, 1.85, 0))
	k.add(
		{ Shape = CYLINDER, Size = Vector3.new(1.4, 1.8, 1.8), Color = snow },
		CFrame.new(0, -0.4, -2) * FACING
	)
	k.add(
		{ Shape = CYLINDER, Size = Vector3.new(0.1, 1.2, 1.2), Color = rgb(40, 60, 110) },
		CFrame.new(0, -0.4, -2.72) * FACING
	)
	k.add(
		{ Size = Vector3.new(0.6, 1.2, 0.6), Color = c, Material = NEON, Transparency = 0.2 },
		CFrame.new(0, 2.9, 0) * CFrame.Angles(0, math.rad(45), 0)
	)
	k.lock(Vector3.new(0, -0.45, -2.95))
end

-- Glacier : un bloc de glace d'où sortent de grands cristaux lumineux.
SHAPES.glacier = function(k: Kit, c: Color3)
	local shine = rgb(170, 240, 255)
	k.body({
		Size = Vector3.new(3.4, 2.4, 3.4),
		Color = c,
		Material = Enum.Material.Ice,
		Transparency = 0.1,
	}, CFrame.new())
	k.add({
		Name = "Couvercle",
		Size = Vector3.new(3.7, 0.5, 3.7),
		Color = c:Lerp(WHITE, 0.4),
		Material = Enum.Material.Ice,
	}, CFrame.new(0, 1.35, 0))
	crystals(k, {
		crystal(Vector3.new(0, 2.6, 0.2), Vector3.new(1, 2.6, 1), 0, 0),
		crystal(Vector3.new(-1.1, 2.1, 0.6), Vector3.new(0.7, 1.8, 0.7), 25, 0),
		crystal(Vector3.new(1, 2, -0.4), Vector3.new(0.7, 1.6, 0.7), -25, 10),
		crystal(Vector3.new(0.6, 2, 1.1), Vector3.new(0.6, 1.4, 0.6), -10, -25),
		crystal(Vector3.new(-1.9, 0.2, -0.8), Vector3.new(0.6, 1.4, 0.6), 50, 0),
		crystal(Vector3.new(1.9, -0.2, 0.9), Vector3.new(0.6, 1.2, 0.6), -55, 0),
	}, shine, 0.25)
	k.lock(Vector3.new(0, 0.1, -1.95), shine)
end

-- Marais : un vieux tonneau cerclé de fer, avec un nénuphar, une fleur, des lianes et des algues.
SHAPES.marais = function(k: Kit, _c: Color3)
	local wood = rgb(120, 90, 55)
	local metal = rgb(70, 75, 80)
	k.body({ Shape = CYLINDER, Size = Vector3.new(2.9, 3, 3), Color = wood }, VERTICAL)
	k.cyl(1.6, 3.3, wood, Vector3.new(0, 0, 0))
	for _, hoop in { { -1.1, 3.1 }, { 0, 3.42 }, { 1.1, 3.1 } } do
		k.cyl(0.25, hoop[2], metal, Vector3.new(0, hoop[1], 0))
	end
	k.cyl(0.2, 2.7, wood:Lerp(WHITE, 0.25), Vector3.new(0, 1.5, 0)).Name = "Couvercle"
	k.cyl(0.12, 1.8, rgb(80, 170, 70), Vector3.new(-0.3, 1.65, 0.2))
	k.ball(0.55, rgb(255, 150, 200), Vector3.new(-0.3, 1.85, 0.2))
	for _, x in { -0.8, 0.8 } do
		k.add(
			{ Size = Vector3.new(0.2, 1.8, 0.12), Color = rgb(70, 150, 60) },
			CFrame.new(x, 0.4, -1.5)
		)
	end
	k.oval(Vector3.new(1.2, 0.5, 0.6), rgb(90, 150, 70), CFrame.new(0.9, -1.2, -1.3))
	k.lock(Vector3.new(0, 0.55, -1.95))
end

-- Champignons : un gros champignon à pois, avec une petite porte ronde dans le pied.
SHAPES.champignons = function(k: Kit, c: Color3)
	local stem = rgb(245, 232, 205)
	k.body({ Shape = CYLINDER, Size = Vector3.new(2.4, 2.6, 2.6), Color = stem }, VERTICAL)
	k.oval(Vector3.new(3.2, 0.6, 3.2), stem:Lerp(c, 0.25), CFrame.new(0, 1, 0))
	k.oval(Vector3.new(4.8, 2.2, 4.8), c, CFrame.new(0, 1.6, 0)).Name = "Couvercle"
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		k.ball(0.6, WHITE, Vector3.new(math.cos(a) * 1.6, 2.38, math.sin(a) * 1.6))
	end
	k.ball(0.7, WHITE, Vector3.new(0, 2.6, 0))
	k.add(
		{ Shape = CYLINDER, Size = Vector3.new(0.12, 1.4, 1.4), Color = rgb(150, 95, 55) },
		CFrame.new(0, -0.45, -1.3) * FACING
	)
	for i = -1, 1 do
		k.add(
			{ Size = Vector3.new(0.15, 0.6, 0.15), Color = rgb(90, 190, 80) },
			CFrame.new(1.2 + i * 0.2, -1, -0.9) * CFrame.Angles(0, 0, math.rad(i * 20))
		)
	end
	k.lock(Vector3.new(0, -0.45, -1.55))
end

-- Cristaux : une géode (roche sombre) d'où jaillissent des cristaux violets.
SHAPES.cristaux = function(k: Kit, c: Color3)
	k.body({ Size = Vector3.new(3.6, 2.6, 3.4), Color = rgb(80, 70, 90) }, CFrame.new(), true)
	crystals(k, {
		crystal(Vector3.new(0, 1.5, 0), Vector3.new(0.9, 2.4, 0.9), 0, 0),
		crystal(Vector3.new(-0.8, 1.2, 0.4), Vector3.new(0.7, 1.8, 0.7), 25, 10),
		crystal(Vector3.new(0.8, 1.1, -0.3), Vector3.new(0.7, 1.7, 0.7), -25, -10),
		crystal(Vector3.new(0.3, 1.1, 0.9), Vector3.new(0.6, 1.5, 0.6), -10, 30),
		crystal(Vector3.new(-0.5, 1, -0.8), Vector3.new(0.6, 1.4, 0.6), 15, -30),
		crystal(Vector3.new(1.3, 0.6, 0.8), Vector3.new(0.5, 1.2, 0.5), -45, 20),
		crystal(Vector3.new(-1.4, 0.5, -0.2), Vector3.new(0.5, 1.1, 0.5), 50, 0),
	}, c, 0.1)
	k.lock(Vector3.new(0, -0.2, -1.9), rgb(255, 120, 250))
end

-- Bonbons : un cupcake géant (papier rayé, crème en trois étages, cerise et vermicelles).
SHAPES.bonbons = function(k: Kit, c: Color3)
	local cream = rgb(255, 235, 245)
	k.body(
		{ Shape = CYLINDER, Size = Vector3.new(2, 3.2, 3.2), Color = c },
		CFrame.new(0, -0.3, 0) * VERTICAL
	)
	for i = 0, 7 do
		local a = (i + 0.5) / 8 * math.pi * 2
		k.add(
			{ Size = Vector3.new(0.3, 2.02, 0.12), Color = WHITE },
			CFrame.Angles(0, a, 0) * CFrame.new(0, -0.3, 1.58)
		)
	end
	k.oval(Vector3.new(3.8, 1.6, 3.8), cream, CFrame.new(0, 0.9, 0)).Name = "Couvercle"
	k.oval(Vector3.new(2.7, 1.3, 2.7), cream:Lerp(c, 0.25), CFrame.new(0, 1.6, 0))
	k.oval(Vector3.new(1.5, 1, 1.5), cream, CFrame.new(0, 2.2, 0))
	k.ball(0.8, rgb(230, 30, 60), Vector3.new(0, 2.85, 0))
	k.add(
		{ Size = Vector3.new(0.1, 0.6, 0.1), Color = rgb(80, 140, 60) },
		CFrame.new(0.15, 3.35, 0) * CFrame.Angles(0, 0, math.rad(-20))
	)
	for i, color in
		{
			rgb(255, 90, 90),
			rgb(90, 200, 255),
			rgb(255, 220, 60),
			rgb(120, 230, 120),
			rgb(200, 120, 255),
			rgb(255, 150, 60),
		}
	do
		local a = i / 6 * math.pi * 2
		k.add(
			{ Size = Vector3.new(0.12, 0.12, 0.4), Color = color, Material = NEON },
			CFrame.new(math.cos(a) * 1.55, 1.36, math.sin(a) * 1.55) * CFrame.Angles(0, a * 2, 0)
		)
	end
	k.lock(Vector3.new(0, -0.35, -1.85), rgb(255, 90, 160))
end

-- Ruines : une jarre antique avec des anses et des runes qui brillent.
SHAPES.ruines = function(k: Kit, c: Color3)
	local dark = c:Lerp(DARK, 0.2)
	local rune = rgb(90, 255, 200)
	k.body({ Size = Vector3.new(3.2, 3, 3.2), Color = c }, CFrame.new(0, -0.1, 0), true)
	k.cyl(0.4, 1.8, dark, Vector3.new(0, -1.5, 0))
	k.cyl(0.9, 1.5, c, Vector3.new(0, 1.65, 0))
	k.cyl(0.3, 2, dark, Vector3.new(0, 2.15, 0)).Name = "Couvercle"
	k.ball(0.5, dark, Vector3.new(0, 2.45, 0))
	for _, side in { -1, 1 } do
		k.add(
			{ Size = Vector3.new(0.3, 1.2, 0.35), Color = dark },
			CFrame.new(side * 1.55, 1.25, 0)
		)
		k.add({ Size = Vector3.new(1, 0.3, 0.35), Color = dark }, CFrame.new(side * 1.2, 1.9, 0))
		k.add(
			{ Size = Vector3.new(0.45, 0.3, 0.35), Color = dark },
			CFrame.new(side * 1.45, 0.65, 0)
		)
	end
	for _, angle in { -45, 45, 135, -135 } do
		k.add(
			{ Size = Vector3.new(0.45, 0.45, 0.08), Color = rune, Material = NEON },
			CFrame.Angles(0, math.rad(angle), 0)
				* CFrame.new(0, 0.1, -1.6)
				* CFrame.Angles(0, 0, math.rad(45))
		)
	end
	k.add(
		{ Size = Vector3.new(0.18, 2.2, 0.12), Color = rgb(80, 150, 70) },
		CFrame.new(0.9, 0.2, -1.3)
	)
	k.lock(Vector3.new(0, 0.1, -1.85), rune)
end

-- Cendres : un chaudron en fonte rempli de lave qui bouillonne.
SHAPES.cendres = function(k: Kit, c: Color3)
	local iron = rgb(45, 40, 48)
	local lava = c
	k.body({ Size = Vector3.new(3.8, 3, 3.8), Color = iron }, CFrame.new(), true)
	k.cyl(0.35, 3.2, iron:Lerp(WHITE, 0.08), Vector3.new(0, 0.95, 0))
	k.oval(Vector3.new(2.9, 0.9, 2.9), lava, CFrame.new(0, 1.1, 0)).Name = "Couvercle"
	for _, bubble in { { -0.6, 0.3, 0.7 }, { 0.7, -0.4, 0.5 }, { 0.2, 0.8, 0.45 } } do
		k.ball(bubble[3], rgb(255, 170, 60), Vector3.new(bubble[1], 1.45, bubble[2]), true)
	end
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2 + math.pi / 6
		k.add(
			{ Size = Vector3.new(0.5, 0.7, 0.5), Color = iron },
			CFrame.new(math.cos(a) * 1.2, -1.45, math.sin(a) * 1.2)
		)
	end
	for _, side in { -1, 1 } do
		k.add(
			{ Shape = CYLINDER, Size = Vector3.new(0.25, 0.9, 0.9), Color = iron:Lerp(WHITE, 0.15) },
			CFrame.new(side * 1.95, 0.6, 0)
		)
	end
	k.add(
		{ Size = Vector3.new(0.4, 1, 0.15), Color = lava, Material = NEON },
		CFrame.new(0.9, 0.65, -1.5) * CFrame.Angles(math.rad(-25), 0, 0)
	)
	k.lock(Vector3.new(0, 0, -2.1), lava)
end

-- Volcan : un œuf de dragon dans un nid, avec des écailles, des cornes et une fissure qui brille.
SHAPES.volcan = function(k: Kit, c: Color3)
	local scaleColor = c:Lerp(WHITE, 0.2)
	local bone = rgb(255, 235, 200)
	k.body({ Size = Vector3.new(3, 3.8, 3), Color = c }, CFrame.new(0, 0.5, 0), true)
	-- Position sur la surface de l'œuf (devant si front, derrière sinon).
	local function eggZ(x: number, y: number, front: boolean): number
		local inside = 1 - (x / 1.5) ^ 2 - ((y - 0.5) / 1.9) ^ 2
		local z = 1.5 * math.sqrt(math.max(0, inside))
		return if front then -z else z
	end
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		k.add(
			{ Size = Vector3.new(0.5, 0.5, 2), Color = rgb(120, 80, 45) },
			CFrame.Angles(0, a, 0)
				* CFrame.new(1.25, -1.2, 0)
				* CFrame.Angles(0, math.rad(15), math.rad(10))
		)
	end
	for _, spot in { { -0.65, 0.2 }, { 0.65, 0.2 }, { -0.7, 1.4 }, { 0.7, 1.4 }, { 0, 2 } } do
		for _, front in { true, false } do
			k.oval(
				Vector3.new(0.8, 0.6, 0.25),
				scaleColor,
				CFrame.new(spot[1], spot[2], eggZ(spot[1], spot[2], front))
			)
		end
	end
	for _, y in { -0.1, 0.7, 1.5 } do
		k.add(
			{ Size = Vector3.new(0.45, 0.45, 0.45), Color = bone },
			CFrame.new(0, y, eggZ(0, y, false) + 0.1) * CFrame.Angles(math.rad(45), 0, 0)
		)
	end
	for _, side in { -1, 1 } do
		k.add(
			{ Size = Vector3.new(0.45, 1.3, 0.45), Color = bone },
			CFrame.new(side * 0.7, 2.45, 0) * CFrame.Angles(0, 0, math.rad(side * -25))
		)
	end
	for _, segment in { { 0.1, 1.1, 25 }, { -0.1, 0.65, -30 } } do
		k.add(
			{ Size = Vector3.new(0.15, 0.6, 0.12), Color = rgb(255, 220, 60), Material = NEON },
			CFrame.new(
				segment[1] + 0.35,
				segment[2],
				eggZ(segment[1] + 0.35, segment[2], true) - 0.02
			) * CFrame.Angles(0, 0, math.rad(segment[3]))
		)
	end
	k.lock(Vector3.new(0, -0.45, eggZ(0, -0.45, true) - 0.2))
end

-- Étoiles : une lanterne en verre avec une étoile qui brille dedans.
SHAPES.etoiles = function(k: Kit, c: Color3)
	k.body({
		Size = Vector3.new(2.8, 2.8, 2.8),
		Color = c:Lerp(WHITE, 0.3),
		Material = Enum.Material.Glass,
		Transparency = 0.55,
	}, CFrame.new())
	k.add(
		{ Size = Vector3.new(3.4, 0.35, 3.4), Color = GOLD, Reflectance = 0.25 },
		CFrame.new(0, -1.55, 0)
	)
	k.add(
		{ Name = "Couvercle", Size = Vector3.new(3.4, 0.35, 3.4), Color = GOLD, Reflectance = 0.25 },
		CFrame.new(0, 1.55, 0)
	)
	k.add({ Size = Vector3.new(2.4, 0.4, 2.4), Color = c }, CFrame.new(0, 1.9, 0))
	k.add({ Size = Vector3.new(1.4, 0.4, 1.4), Color = c }, CFrame.new(0, 2.3, 0))
	for _, x in { -0.4, 0.4 } do
		k.add({ Size = Vector3.new(0.15, 0.6, 0.15), Color = GOLD }, CFrame.new(x, 2.75, 0))
	end
	k.add({ Size = Vector3.new(0.95, 0.15, 0.15), Color = GOLD }, CFrame.new(0, 3.05, 0))
	for _, x in { -1.45, 1.45 } do
		for _, z in { -1.45, 1.45 } do
			k.add(
				{ Size = Vector3.new(0.3, 3, 0.3), Color = GOLD, Reflectance = 0.25 },
				CFrame.new(x, 0, z)
			)
		end
	end
	k.ball(1.2, rgb(255, 240, 150), Vector3.zero, true)
	for i = 0, 3 do
		k.add(
			{ Size = Vector3.new(2.2, 0.3, 0.3), Color = rgb(255, 230, 120), Material = NEON },
			CFrame.Angles(0, 0, math.rad(i * 45))
		)
	end
	k.lock(Vector3.new(0, -0.6, -1.7))
end

-- Jungle : un totem tiki en bois avec un visage sculpté et une couronne de feuilles.
SHAPES.jungle = function(k: Kit, c: Color3)
	local dark = c:Lerp(DARK, 0.35)
	k.body({ Size = Vector3.new(3, 3.6, 3), Color = c }, CFrame.new(0, 0.5, 0))
	k.add(
		{ Name = "Couvercle", Size = Vector3.new(3.3, 0.45, 3.3), Color = dark },
		CFrame.new(0, 2.5, 0)
	)
	for _, side in { -1, 1 } do
		k.add(
			{ Size = Vector3.new(0.8, 0.55, 0.12), Color = DARK },
			CFrame.new(side * 0.7, 1.4, -1.53)
		)
		k.add(
			{ Size = Vector3.new(0.35, 0.3, 0.14), Color = rgb(255, 220, 80), Material = NEON },
			CFrame.new(side * 0.7, 1.4, -1.55)
		)
		k.add(
			{ Size = Vector3.new(1, 0.22, 0.2), Color = dark },
			CFrame.new(side * 0.7, 1.85, -1.55) * CFrame.Angles(0, 0, math.rad(side * -12))
		)
	end
	k.add({ Size = Vector3.new(0.4, 0.8, 0.3), Color = dark }, CFrame.new(0, 0.95, -1.6))
	k.add({ Size = Vector3.new(1.9, 0.65, 0.12), Color = DARK }, CFrame.new(0, 0.25, -1.53))
	for _, x in { -0.5, 0.5 } do
		k.add({ Size = Vector3.new(0.3, 0.3, 0.14), Color = WHITE }, CFrame.new(x, 0.42, -1.55))
	end
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		k.add(
			{ Size = Vector3.new(0.7, 0.12, 1.8), Color = rgb(70, 190, 70) },
			CFrame.Angles(0, a, 0) * CFrame.new(0, 2.9, 0.9) * CFrame.Angles(math.rad(-30), 0, 0)
		)
	end
	for _, x in { -1.2, 1.2 } do
		k.add(
			{ Size = Vector3.new(0.2, 3.2, 0.12), Color = rgb(60, 160, 60) },
			CFrame.new(x, 0.5, -1.56)
		)
	end
	k.lock(Vector3.new(0, -0.6, -1.75))
end

-- Récif : une grosse perle posée dans une coupe en or, avec des coquillages et une étoile de mer.
SHAPES.recif = function(k: Kit, c: Color3)
	k.body(
		{ Shape = Enum.PartType.Ball, Size = Vector3.one * 2.9, Color = c, Reflectance = 0.35 },
		CFrame.new(0, 0.5, 0)
	)
	k.cyl(0.9, 3, GOLD, Vector3.new(0, -0.75, 0)).Name = "Couvercle"
	k.cyl(0.35, 2, GOLD:Lerp(DARK, 0.15), Vector3.new(0, -1.37, 0))
	for i = 0, 3 do
		local a = (i + 0.5) / 4 * math.pi * 2
		k.add(
			{ Size = Vector3.new(0.3, 1.4, 0.3), Color = GOLD, Reflectance = 0.25 },
			CFrame.Angles(0, a, 0) * CFrame.new(0, 0.2, 1.5) * CFrame.Angles(math.rad(-12), 0, 0)
		)
	end
	k.oval(Vector3.new(0.8, 0.4, 0.7), rgb(255, 170, 190), CFrame.new(1.4, -1.2, -0.8))
	k.oval(Vector3.new(0.6, 0.35, 0.6), rgb(255, 230, 200), CFrame.new(-1.3, -1.25, 0.9))
	for i = 0, 4 do
		k.add(
			{ Size = Vector3.new(0.22, 0.12, 0.55), Color = rgb(255, 140, 60) },
			CFrame.new(-1.2, -1.35, -1)
				* CFrame.Angles(0, math.rad(i * 72), 0)
				* CFrame.new(0, 0, 0.25)
		)
	end
	k.lock(Vector3.new(0, -0.75, -1.75), rgb(255, 170, 190), false)
end

-- Arc-en-ciel : un nuage moelleux d'où sort un arc-en-ciel.
SHAPES.arcenciel = function(k: Kit, _c: Color3)
	local cloud = rgb(250, 250, 255)
	k.body({ Size = Vector3.new(4.4, 2.2, 3), Color = cloud }, CFrame.new(0, -0.2, 0), true)
	for _, puff in
		{
			{ -1.6, 0.4, 0, 1.6 },
			{ 1.6, 0.4, 0, 1.6 },
			{ -2, -0.3, 0.5, 1.3 },
			{ 2, -0.3, -0.5, 1.3 },
		}
	do
		k.ball(puff[4], cloud, Vector3.new(puff[1], puff[2], puff[3]))
	end
	-- Disques de plus en plus petits et de plus en plus épais : chaque couleur dépasse
	-- du disque d'avant, devant comme derrière. Le bas est caché dans le nuage.
	local colors = {
		rgb(255, 80, 80),
		rgb(255, 160, 50),
		rgb(255, 230, 70),
		rgb(90, 210, 100),
		rgb(80, 160, 255),
		rgb(170, 110, 255),
		cloud,
	}
	for i, color in colors do
		local diameter = 4 - (i - 1) * 0.5
		k.add({
			Name = if i == 1 then "Couvercle" else "ArcEnCiel",
			Shape = CYLINDER,
			Size = Vector3.new(0.2 + (i - 1) * 0.12, diameter, diameter),
			Color = color,
		}, CFrame.new(0, 0.7, 0) * FACING)
	end
	k.lock(Vector3.new(0, -0.35, -1.7))
end

-- Néon : une boîte hexagonale sombre avec des arêtes lumineuses et une gemme en haut.
SHAPES.neon = function(k: Kit, c: Color3)
	local side = 1.9
	local flat = side * math.sqrt(3) -- distance entre deux côtés opposés
	local cyan = rgb(0, 255, 220)
	local pink = rgb(255, 60, 200)
	-- Un hexagone = trois rectangles tournés de 60°.
	k.body({ Size = Vector3.new(side, 2.6, flat), Color = c }, CFrame.new())
	for _, angle in { 60, 120 } do
		k.add(
			{ Size = Vector3.new(side, 2.6, flat), Color = c },
			CFrame.Angles(0, math.rad(angle), 0)
		)
	end
	for i, angle in { 0, 60, 120 } do
		k.add({
			Name = if i == 1 then "Couvercle" else "CouvercleBord",
			Size = Vector3.new(side * 1.06, 0.4, flat * 1.06),
			Color = rgb(80, 40, 120),
		}, CFrame.new(0, 1.5, 0) * CFrame.Angles(0, math.rad(angle), 0))
	end
	for i = 0, 5 do
		local a = math.rad(i * 60)
		k.add(
			{ Size = Vector3.new(side * 1.06 + 0.1, 0.15, 0.15), Color = cyan, Material = NEON },
			CFrame.Angles(0, a, 0) * CFrame.new(0, 1.72, -flat * 0.53)
		)
		k.add(
			{ Size = Vector3.new(side + 0.1, 0.15, 0.15), Color = pink, Material = NEON },
			CFrame.Angles(0, a, 0) * CFrame.new(0, -1.3, -flat / 2)
		)
		k.add(
			{ Size = Vector3.new(0.15, 2.6, 0.15), Color = cyan, Material = NEON },
			CFrame.Angles(0, a + math.rad(30), 0) * CFrame.new(0, 0, -side)
		)
	end
	k.add(
		{ Size = Vector3.new(0.8, 0.8, 0.8), Color = cyan, Material = NEON },
		CFrame.new(0, 2.25, 0) * CFrame.Angles(math.rad(45), math.rad(45), 0)
	)
	k.lock(Vector3.new(0, 0, -1.9), cyan)
end

-- Galaxie : une planète à anneau, avec des bandes de couleur et deux petites lunes.
SHAPES.galaxie = function(k: Kit, c: Color3)
	local center = Vector3.new(0, 0.6, 0)
	k.body(
		{ Shape = Enum.PartType.Ball, Size = Vector3.one * 3.2, Color = c, Reflectance = 0.15 },
		CFrame.new(center)
	)
	for _, band in
		{ { y = 0.6, color = rgb(150, 100, 230) }, { y = -0.5, color = rgb(230, 120, 255) } }
	do
		local radius = math.sqrt(1.6 ^ 2 - band.y ^ 2)
		k.cyl(0.3, radius * 2 + 0.06, band.color, center + Vector3.new(0, band.y, 0))
	end
	local ring = CFrame.new(center) * CFrame.Angles(math.rad(15), 0, math.rad(10))
	k.add({
		Name = "Couvercle",
		Shape = CYLINDER,
		Size = Vector3.new(0.12, 5.6, 5.6),
		Color = rgb(190, 120, 255),
		Material = NEON,
		Transparency = 0.3,
	}, ring * VERTICAL)
	for _, angle in { 40, 220 } do
		k.ball(
			0.45,
			WHITE,
			(ring * CFrame.Angles(0, math.rad(angle), 0) * CFrame.new(2.5, 0, 0)).Position,
			true
		)
	end
	k.cyl(0.3, 1.8, rgb(60, 45, 90), Vector3.new(0, -1.25, 0))
	k.cyl(0.4, 0.7, rgb(60, 45, 90), Vector3.new(0, -0.95, 0))
	k.lock(Vector3.new(0, 0.1, -1.75), rgb(190, 120, 255))
end

-- Ciel (zone VIP) : coffre blanc et or avec des ailes, une auréole et des nuages dessous.
SHAPES.celeste = function(k: Kit, c: Color3)
	k.body({ Size = Vector3.new(4, 2.6, 3), Color = c }, CFrame.new())
	k.add(
		{ Name = "Couvercle", Shape = CYLINDER, Size = Vector3.new(4.2, 3.1, 3.1), Color = WHITE },
		CFrame.new(0, 1.3, 0)
	)
	for _, x in { -1.4, 1.4 } do
		k.add(
			{ Size = Vector3.new(0.5, 2.7, 3.1), Color = GOLD, Reflectance = 0.25 },
			CFrame.new(x, 0, 0)
		)
		k.add({
			Shape = CYLINDER,
			Size = Vector3.new(0.5, 3.2, 3.2),
			Color = GOLD,
			Reflectance = 0.25,
		}, CFrame.new(x, 1.3, 0))
	end
	for _, side in { -1, 1 } do
		for i = 0, 2 do
			k.oval(
				Vector3.new(1.6 - i * 0.3, 0.55, 0.7),
				WHITE,
				CFrame.new(side * (2.6 + i * 0.35), 0.8 - i * 0.5, 0.3)
					* CFrame.Angles(0, 0, math.rad(side * 20))
			)
		end
	end
	k.add({
		Shape = CYLINDER,
		Size = Vector3.new(0.2, 2.2, 2.2),
		Color = GOLD,
		Material = NEON,
		Transparency = 0.2,
	}, CFrame.new(0, 3.7, 0) * VERTICAL)
	for _, puff in { { -1.4, -0.9 }, { 1.4, -0.9 }, { -1.4, 0.9 }, { 1.4, 0.9 }, { 0, 0 } } do
		k.ball(1.4, WHITE, Vector3.new(puff[1], -1.4, puff[2]))
	end
	k.lock(Vector3.new(0, 0.6, -1.8))
end

-- Légendaire (acheté en Robux) : coffre en or avec des gemmes et une couronne.
SHAPES.legendaire = function(k: Kit, c: Color3)
	local gems = { rgb(255, 60, 90), rgb(60, 160, 255), rgb(80, 230, 120) }
	k.body({
		Size = Vector3.new(4, 2.6, 3),
		Color = c,
		Reflectance = 0.3,
		Material = Enum.Material.Foil,
	}, CFrame.new())
	k.add({
		Name = "Couvercle",
		Shape = CYLINDER,
		Size = Vector3.new(4.2, 3.1, 3.1),
		Color = GOLD,
		Reflectance = 0.3,
		Material = Enum.Material.Foil,
	}, CFrame.new(0, 1.3, 0))
	for _, x in { -1.4, 1.4 } do
		k.add(
			{ Size = Vector3.new(0.5, 2.7, 3.1), Color = c:Lerp(DARK, 0.25) },
			CFrame.new(x, 0, 0)
		)
		for i, gem in gems do
			k.ball(0.35, gem, Vector3.new(x, -0.9 + i * 0.55, -1.58), true)
		end
	end
	k.cyl(0.4, 2, GOLD, Vector3.new(0, 2.95, 0))
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		local tip = Vector3.new(math.cos(a) * 0.85, 3.5, math.sin(a) * 0.85)
		k.add(
			{ Size = Vector3.new(0.35, 0.8, 0.35), Color = GOLD, Reflectance = 0.3 },
			CFrame.new(tip) * CFrame.Angles(0, a, 0)
		)
		k.ball(0.3, gems[i % 3 + 1], tip + Vector3.new(0, 0.5, 0), true)
	end
	k.lock(Vector3.new(0, 0.6, -1.8), rgb(255, 60, 90))
end

-- Mythique (rare, sur un monde au hasard) : coffre violet foncé avec des runes qui brillent,
-- des coins dorés, une étoile au-dessus et des éclats de cristal qui l'entourent.
SHAPES.mythique = function(k: Kit, c: Color3)
	local deep = c:Lerp(DARK, 0.55)
	local glow = rgb(120, 255, 240)
	k.body({ Size = Vector3.new(4, 2.6, 3), Color = deep }, CFrame.new())
	k.add({
		Name = "Couvercle",
		Size = Vector3.new(4.1, 1.1, 3.1),
		Color = c,
	}, CFrame.new(0, 1.85, 0))
	k.add({ Size = Vector3.new(3.2, 0.5, 2.4), Color = c:Lerp(WHITE, 0.2) }, CFrame.new(0, 2.6, 0))
	-- Coins dorés.
	for _, x in { -1.85, 1.85 } do
		for _, z in { -1.35, 1.35 } do
			k.add({ Size = Vector3.new(0.5, 3.8, 0.5), Color = GOLD }, CFrame.new(x, 0.55, z))
		end
	end
	-- Runes lumineuses sur les côtés.
	for _, x in { -0.9, 0, 0.9 } do
		k.add(
			{ Size = Vector3.new(0.18, 0.9, 0.06), Color = glow, Material = NEON },
			CFrame.new(x, -0.4, -1.52) * CFrame.Angles(0, 0, math.rad(x * 25))
		)
	end
	for _, z in { -0.6, 0.6 } do
		for _, x in { -2.02, 2.02 } do
			k.add(
				{ Size = Vector3.new(0.06, 0.8, 0.18), Color = glow, Material = NEON },
				CFrame.new(x, -0.2, z)
			)
		end
	end
	-- Étoile au-dessus : deux losanges croisés.
	for _, angle in { 0, 90 } do
		k.add(
			{ Size = Vector3.new(0.9, 0.9, 0.25), Color = GOLD, Material = NEON },
			CFrame.new(0, 3.6, 0) * CFrame.Angles(0, math.rad(angle), math.rad(45))
		)
	end
	-- Éclats de cristal autour.
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + math.pi / 4
		k.add({
			Size = Vector3.new(0.45, 1.3, 0.45),
			Color = glow,
			Material = NEON,
			Transparency = 0.2,
		}, CFrame.new(math.cos(a) * 2.6, 0.4, math.sin(a) * 2.1) * CFrame.Angles(0.3, a, 0.4))
	end
	k.lock(Vector3.new(0, 0.9, -1.8), glow)
end

-- Coffre Blunder (réservé aux admins, demande du 20/12) : une boîte en damier noir et blanc,
-- le rond rouge « ?? » des échecs (l'erreur grave) sur le devant, et un pion sur le couvercle.
SHAPES.blunder = function(k: Kit, c: Color3)
	local black = rgb(30, 28, 36)
	local white = rgb(240, 236, 225)
	k.body({ Size = Vector3.new(4, 2.4, 3), Color = black }, CFrame.new())
	k.add({
		Name = "Couvercle",
		Size = Vector3.new(4.1, 0.9, 3.1),
		Color = black,
	}, CFrame.new(0, 1.65, 0))
	-- Damier sur le couvercle (4 x 3 cases).
	for ix = 0, 3 do
		for iz = 0, 2 do
			k.add({
				Size = Vector3.new(0.98, 0.08, 0.98),
				Color = if (ix + iz) % 2 == 0 then white else black,
			}, CFrame.new(-1.5 + ix, 2.14, -1 + iz))
		end
	end
	-- Bandes rouges sur les côtés.
	for _, x in { -2.02, 2.02 } do
		k.add({ Size = Vector3.new(0.08, 0.5, 3), Color = c }, CFrame.new(x, 0.6, 0))
	end
	-- Un pion blanc sur le couvercle.
	k.cyl(0.3, 1.3, white, Vector3.new(0, 2.33, 0))
	k.cyl(0.8, 0.6, white, Vector3.new(0, 2.85, 0))
	k.ball(0.9, white, Vector3.new(0, 3.45, 0))
	-- Rond rouge « ?? » sur le devant (fait en pièces, aucune image).
	k.add(
		{ Shape = CYLINDER, Size = Vector3.new(0.12, 1.9, 1.9), Color = c },
		CFrame.new(0, -0.1, -1.56) * FACING
	)
	local function questionMark(x: number)
		local function bar(px: number, py: number, sx: number, sy: number)
			k.add(
				{ Size = Vector3.new(sx, sy, 0.08), Color = WHITE, Material = NEON },
				CFrame.new(x + px, -0.1 + py, -1.64)
			)
		end
		bar(0, 0.5, 0.42, 0.12) -- haut
		bar(-0.17, 0.42, 0.1, 0.14) -- crochet à gauche
		bar(0.17, 0.33, 0.12, 0.32) -- côté droit
		bar(0.05, 0.16, 0.3, 0.12) -- milieu
		bar(0, 0, 0.12, 0.22) -- tige
		bar(0, -0.33, 0.14, 0.14) -- point
	end
	questionMark(-0.33)
	questionMark(0.33)
end

-- Crée une pièce du coffre (jamais solide : on ne se cogne pas aux coffres).
local function newChestPart(props: { [string]: any }, cframe: CFrame, parent: Instance): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.Material = SMOOTH
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Reflectance = 0.08
	if props.Shape then
		p.Shape = props.Shape -- avant la taille (une boule garde une taille ronde)
	end
	for key, value in props do
		if key ~= "Shape" then
			(p :: any)[key] = value
		end
	end
	p.CFrame = cframe
	p.Parent = parent
	return p
end

-- Boîte englobante (alignée sur les axes du monde) de toutes les pièces d'un modèle.
local function bounds(model: Model): (Vector3, Vector3)
	local low = Vector3.one * math.huge
	local high = -low
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			local cframe, half = descendant.CFrame, descendant.Size / 2
			local right, up, back = cframe.XVector, cframe.YVector, cframe.ZVector
			local extent = Vector3.new(
				math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(back.X) * half.Z,
				math.abs(right.Y) * half.X + math.abs(up.Y) * half.Y + math.abs(back.Y) * half.Z,
				math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(back.Z) * half.Z
			)
			low = low:Min(cframe.Position - extent)
			high = high:Max(cframe.Position + extent)
		end
	end
	return low, high
end

-- sizeScale : taille du coffre (GameData.ChestSizes), 1 = normale.
function ChestSystem.buildChestModel(chestId: string, maxSize: number?, sizeScale: number?): Model
	local info = GameData.Chests[chestId]
	local model = Instance.new("Model")
	model.Name = info.name
	local body: BasePart? = nil

	local function add(props: { [string]: any }, cframe: CFrame): BasePart
		return newChestPart(props, cframe, model)
	end
	local function sphereMesh(p: BasePart)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	local kit: Kit = {
		body = function(props: { [string]: any }, cframe: CFrame, oval: boolean?): BasePart
			local p = add(props, cframe)
			p.Name = "Corps"
			p.CastShadow = true
			if oval then
				sphereMesh(p)
			end
			body = p
			return p
		end,
		add = add,
		ball = function(
			diameter: number,
			color: Color3,
			position: Vector3,
			neon: boolean?
		): BasePart
			return add({
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * diameter,
				Color = color,
				Material = if neon then NEON else SMOOTH,
			}, CFrame.new(position))
		end,
		oval = function(size: Vector3, color: Color3, cframe: CFrame): BasePart
			local p = add({ Size = size, Color = color }, cframe)
			sphereMesh(p)
			return p
		end,
		cyl = function(
			height: number,
			diameter: number,
			color: Color3,
			position: Vector3,
			neon: boolean?
		): BasePart
			return add({
				Shape = CYLINDER,
				Size = Vector3.new(height, diameter, diameter),
				Color = color,
				Material = if neon then NEON else SMOOTH,
			}, CFrame.new(position) * VERTICAL)
		end,
		lock = function(position: Vector3, color: Color3?, neon: boolean?)
			local lockColor = color or GOLD
			add({
				Name = "Cadenas",
				Size = Vector3.new(0.9, 0.8, 0.35),
				Color = lockColor,
				Material = if neon == false then SMOOTH else NEON,
			}, CFrame.new(position))
			local shackle = lockColor:Lerp(DARK, 0.25)
			for _, x in { -0.28, 0.28 } do
				add(
					{ Name = "Anse", Size = Vector3.new(0.14, 0.45, 0.14), Color = shackle },
					CFrame.new(position + Vector3.new(x, 0.6, 0))
				)
			end
			add(
				{ Name = "Anse", Size = Vector3.new(0.7, 0.14, 0.14), Color = shackle },
				CFrame.new(position + Vector3.new(0, 0.8, 0))
			)
			add(
				{ Name = "Serrure", Size = Vector3.new(0.16, 0.3, 0.05), Color = DARK },
				CFrame.new(position + Vector3.new(0, -0.05, -0.19))
			)
		end,
	}
	local shape = SHAPES[chestId] or (info.shape and SHAPES[info.shape]) or SHAPES.prairie
	shape(kit, info.color)
	-- Coffre Blunder : invisible pour ceux qui ne sont pas admins (demande du 21/12 : « rien
	-- des items admin », AdminController).
	if info.adminOnly then
		CollectionService:AddTag(model, "AdminOnly")
	end
	local primary = body
		or newChestPart(
			{ Name = "Corps", Size = Vector3.one, Transparency = 1 },
			CFrame.new(),
			model
		)
	model.PrimaryPart = primary

	-- Taille réelle voulue : la même pour toutes les formes, fois la rareté, sans dépasser
	-- maxSize. On agrandit (ou rétrécit) toutes les pièces autour de l'origine.
	local low, high = bounds(model)
	local span = high - low
	local largest = math.max(span.X, span.Y, span.Z)
	local wanted =
		math.min(CHEST_BASE_SIZE * (info.scale or 1) * (sizeScale or 1), maxSize or math.huge)
	local scale = if largest > 0 then wanted / largest else 1
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			local cframe = descendant.CFrame
			descendant.Size *= scale
			descendant.CFrame = cframe.Rotation + cframe.Position * scale
		end
	end

	-- Le pivot va tout en bas du coffre (pour le poser par terre ou sur l'établi).
	primary.PivotOffset = primary.CFrame:ToObjectSpace(CFrame.new(0, low.Y * scale, 0))
	model:SetAttribute("TopOffset", high.Y * scale - primary.Position.Y)

	-- Textures lisses (le coffre porté au-dessus de la tête n'est pas vu par TextureSystem).
	TexturePack.apply(model)
	return model
end

-- Hauteur du haut d'un coffre au-dessus du centre de son corps (pour placer un panneau).
local function topOffset(model: Model): number
	local value = model:GetAttribute("TopOffset")
	return if typeof(value) == "number" then value else 3
end

-- Le joueur a-t-il le niveau pour ce coffre (coffres Mythiques) ? tell = lui dire sinon.
function ChestSystem.levelOk(player: Player, chestId: string, tell: boolean?): boolean
	local info = GameData.Chests[chestId]
	local needed = info and info.minLevel
	if not needed then
		return true
	end
	local data = DataSystem.get(player)
	if data and data.level >= needed then
		return true
	end
	if tell then
		Remotes.Notify:FireClient(
			player,
			`You need level {needed} to crack this {info.name}! Level up by playing.`
		)
	end
	return false
end

-- Pose un coffre ramassable par terre. onTaken est appelé quand quelqu'un le prend.
-- canTake permet de refuser (ex. monde pas débloqué).
local function makePickup(
	chestId: string,
	cframe: CFrame,
	canTake: (Player) -> boolean,
	onTaken: () -> (),
	size: number?
): Model
	local sizeInfo = GameData.getChestSize(size)
	local displayName = GameData.chestDisplayName(chestId, size)
	local model = ChestSystem.buildChestModel(chestId, nil, sizeInfo.scale)
	model:PivotTo(cframe)
	model:SetAttribute("Chest", chestId)

	local body = model.PrimaryPart :: BasePart
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick up"
	prompt.ObjectText = displayName
	-- Plus il est gros, plus il est long à soulever.
	prompt.HoldDuration = 0.4 * sizeInfo.weight
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = body

	-- Étincelles et lumière de la couleur du coffre, pour le repérer de loin.
	Build.particles(
		body,
		GameData.Chests[chestId].color,
		{ Rate = 3, Speed = NumberRange.new(0.5, 2) }
	)
	local light = Instance.new("PointLight")
	light.Color = GameData.Chests[chestId].color
	light.Range = 14 * (GameData.Chests[chestId].scale or 1)
	light.Brightness = 2
	light.Parent = body

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(160, 36)
	billboard.StudsOffset = Vector3.new(0, topOffset(model) + 1.5, 0)
	-- 60 studs (contrôle du 20/12 : de loin, les noms s'empilaient en un pâté illisible).
	billboard.MaxDistance = 60
	billboard.Parent = body
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = displayName
	label.Parent = billboard
	-- Gros coffres : le mot « Big » ou « Huge » en couleur, et la récompense.
	if sizeInfo.name ~= "" then
		label.Text = `{displayName}  x{sizeInfo.reward}`
		label.TextColor3 = sizeInfo.color
		billboard.Size = UDim2.fromOffset(220, 36)
	end

	local taken = false
	prompt.Triggered:Connect(function(player: Player)
		if taken then
			return
		end
		if carrying[player] then
			Remotes.Notify:FireClient(
				player,
				"You are already carrying a chest! Bring it back to your base."
			)
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 then
			return
		end
		if (root.Position - body.Position).Magnitude > PICKUP_RANGE or not canTake(player) then
			return
		end
		-- Coffre Blunder : seuls les admins peuvent l'avoir (même tombé par terre).
		local info = GameData.Chests[chestId]
		if info and info.adminOnly and player:GetAttribute("IsAdmin") ~= true then
			Remotes.Notify:FireClient(player, "Only admins can take this chest!")
			return
		end
		if not ChestSystem.levelOk(player, chestId, true) then
			return
		end
		taken = true
		model:Destroy()
		ChestSystem.giveCarried(player, chestId, nil, size)
		onTaken()
	end)

	model.Parent = chestFolder
	return model
end

-- Coffres posés dans chaque monde, pour les étaler (pas de paquet de coffres au même endroit).
local CHEST_SPACING = 45
local placedChests: { [string]: { [Model]: Vector3 } } = {}

-- Une place pour un coffre : pas sur la route, ni dans un arbre, un monument ou l'eau,
-- et à au moins CHEST_SPACING des autres coffres du monde (sinon la place la plus éloignée).
local function pickChestSpot(
	world: GameData.WorldInfo,
	placed: { [Model]: Vector3 },
	radius: number
): Vector3
	local best: Vector3? = nil
	local bestGap = -1
	for _ = 1, 12 do
		local candidate = WorldSystem.randomOffRoad(world, 20, random, math.max(5, radius))
		local gap = math.huge
		for _, other in placed do
			gap = math.min(gap, (other - candidate).Magnitude)
		end
		if gap >= CHEST_SPACING then
			return candidate
		end
		if gap > bestGap then
			best, bestGap = candidate, gap
		end
	end
	return best or WorldSystem.randomOffRoad(world, 20, random, math.max(5, radius))
end

local function spawnChest(world: GameData.WorldInfo, zone: GameData.ZoneInfo)
	local placed = placedChests[world.id]
	if not placed then
		placed = {}
		placedChests[world.id] = placed
	end
	local size = GameData.rollChestSize(random)
	local position = pickChestSpot(
		world,
		placed,
		3 * (GameData.Chests[zone.chest].scale or 1) * GameData.getChestSize(size).scale
	)
	local model: Model? = nil
	model = makePickup(
		zone.chest,
		CFrame.new(position) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0),
		function(player)
			return GateSystem.canEnter(player, world)
		end,
		function()
			if model then
				(placed :: any)[model] = nil -- ce coffre n'est plus là
			end
			task.delay(RESPAWN_DELAY, spawnChest, world, zone)
		end,
		size
	)
	if model then
		placed[model] = position
	end
end

------------------------------------------------------------------------
-- Coffre Mythique : un seul à la fois, sur un monde au hasard
------------------------------------------------------------------------
-- Demande de Nephos du 15/12 : « beaucoup plus rare plus il y a de joueurs ». Toutes les
-- 30 s, une chance qu'il apparaisse : en moyenne toutes les 10 min seul, toutes les 28 min
-- à 2, 1 h 30 à 5 et plus de 5 h à 10 (10 min x joueurs^1,5).
-- Le monde est tiré au hasard parmi ceux qu'au moins un joueur du serveur a ouverts (un
-- coffre dans un monde où personne ne peut aller ne servirait à rien). Il disparaît au bout
-- de 5 minutes si personne ne le prend.
local MYTHIC_CHECK = 30
local MYTHIC_MEAN_SOLO = 10 * 60
local MYTHIC_LIFETIME = 5 * 60
local mythicModel: Model? = nil

local function reachableWorlds(): { number }
	local open: { [number]: boolean } = {}
	for _, player in Players:GetPlayers() do
		for k = 1, #GameData.Worlds do
			local world = GameData.Worlds[k]
			if world.index >= 1 and not world.vip and GateSystem.canEnter(player, world) then
				open[world.index] = true
			end
		end
	end
	local list = {}
	for index in open do
		table.insert(list, index)
	end
	return list
end

-- Fait apparaître le coffre Mythique (k = monde voulu, sinon au hasard). Renvoie le monde.
function ChestSystem.spawnMythic(k: number?): GameData.WorldInfo?
	if mythicModel and mythicModel.Parent then
		mythicModel:Destroy()
	end
	local index = k
	if not index then
		local choices = reachableWorlds()
		if #choices == 0 then
			return nil
		end
		index = choices[random:NextInteger(1, #choices)]
	end
	local world: GameData.WorldInfo? = nil
	for _, candidate in GameData.Worlds do
		if candidate.index == index then
			world = candidate
		end
	end
	if not world or not index then
		return nil
	end
	local chest = GameData.getMythicChest(index)
	local placed = placedChests[world.id] or {}
	local position = pickChestSpot(world, placed, 7)
	local target = world
	local model = makePickup(
		chest.id,
		CFrame.new(position) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0),
		function(player)
			return GateSystem.canEnter(player, target)
		end,
		function()
			mythicModel = nil
			for _, player in Players:GetPlayers() do
				Remotes.Notify:FireClient(player, "Someone grabbed the Mythic Chest!")
			end
		end
	)
	-- Colonne de lumière pour le repérer de très loin, et nom visible à travers les murs.
	local beam = Instance.new("Part")
	beam.Name = "Colonne"
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.CastShadow = false
	beam.Material = NEON
	beam.Color = chest.color
	beam.Transparency = 0.55
	beam.Size = Vector3.new(2, 180, 2)
	beam.CFrame = CFrame.new(position + Vector3.new(0, 90, 0))
	beam.Parent = model
	local billboard = model:FindFirstChildWhichIsA("BillboardGui", true)
	if billboard then
		billboard.MaxDistance = 600
		billboard.AlwaysOnTop = true
		billboard.MaxDistance = 400 -- le coffre Mythique se voit de loin
		local text = billboard:FindFirstChildOfClass("TextLabel")
		if text then
			text.Text = `Mythic Chest x{GameData.MYTHIC_INCOME} (level {chest.minLevel}+)`
			text.TextColor3 = Color3.fromRGB(220, 190, 255)
		end
	end
	mythicModel = model
	Remotes.Announce:FireAllClients(
		`A MYTHIC CHEST appeared in World {index} ({world.name})! The best chest: x{GameData.MYTHIC_INCOME} coins. Level {chest.minLevel}+ to crack it.`,
		chest.color
	)
	task.delay(MYTHIC_LIFETIME, function()
		if mythicModel == model and model.Parent then
			model:Destroy()
			mythicModel = nil
			Remotes.Announce:FireAllClients("The Mythic Chest vanished...", chest.color)
		end
	end)
	return world
end

local function mythicLoop()
	while true do
		task.wait(MYTHIC_CHECK)
		local players = #Players:GetPlayers()
		local current = mythicModel
		local present = current ~= nil and current.Parent ~= nil
		if players > 0 and not present then
			local chance = MYTHIC_CHECK / (MYTHIC_MEAN_SOLO * players ^ 1.5)
			if random:NextNumber() < chance then
				ChestSystem.spawnMythic()
			end
		end
	end
end

local function clearCarried(player: Player)
	local carried = carrying[player]
	if carried then
		carried.model:Destroy()
		carrying[player] = nil
	end
	player:SetAttribute("Carrying", nil)
	player:SetAttribute("CarrySpeed", nil)
	player:SetAttribute("CarrySize", nil)
	DataSystem.applyWalkSpeed(player)
end

-- Place un coffre au-dessus de la tête du joueur.
-- stolenFrom : le joueur à qui il a été volé (il peut le reprendre en touchant le voleur).
function ChestSystem.giveCarried(
	player: Player,
	chestId: string,
	stolenFrom: Player?,
	size: number?
)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not root then
		return
	end
	local sizeInfo = GameData.getChestSize(size)
	local model = ChestSystem.buildChestModel(
		chestId,
		CARRY_MAX_SIZE, -- même un Huge reste à 5,5 studs : sinon il cache la vue devant
		sizeInfo.scale
	)
	model.Name = "CoffrePorté"
	model:PivotTo(root.CFrame * CFrame.new(0, 3.7, 0)) -- le bas du coffre juste au-dessus de la tête
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = descendant
			weld.Parent = descendant
		end
	end
	model.Parent = character
	carrying[player] = { chest = chestId, model = model, stolenFrom = stolenFrom, size = size }
	-- Poids : ralenti selon le monde du coffre et sa taille (sauf pass Porteur VIP).
	local data = DataSystem.get(player)
	local strength = if data then DataSystem.getUpgradeLevel(data, "strength") else 0
	local factor = GameData.getCarrySpeedFactor(chestId, size, strength)
	player:SetAttribute("CarrySpeed", factor)
	player:SetAttribute("Carrying", GameData.chestDisplayName(chestId, size))
	DataSystem.applyWalkSpeed(player)
	if not stolenFrom and factor < 0.7 and not PassSystem.owns(player, "carrier") then
		Remotes.Notify:FireClient(
			player,
			"This chest is heavy! Strong Arms upgrades help you run faster."
		)
	end
	Remotes.Notify:FireClient(
		player,
		if stolenFrom
			then "Chest stolen! Run to your base before you get caught!"
			else "Chest picked up! Bring it back to your base to crack its code."
	)
end

-- Appelé par BaseSystem : remet un coffre volé sur l'établi de son propriétaire.
-- Renvoie false si ce n'est pas possible (l'établi est occupé).
ChestSystem.returnToBase = nil :: ((owner: Player, chestId: string, size: number?) -> boolean)?

-- Le propriétaire rattrape le voleur : il reprend son coffre.
local function checkThieves()
	for thief, carried in carrying do
		local owner = carried.stolenFrom
		if owner then
			local thiefRoot = thief.Character
				and thief.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local ownerCharacter = owner.Character
			local ownerRoot = ownerCharacter
				and ownerCharacter:FindFirstChild("HumanoidRootPart") :: BasePart?
			if
				thiefRoot
				and ownerRoot
				and (thiefRoot.Position - ownerRoot.Position).Magnitude < CATCH_RANGE
				and not carrying[owner]
			then
				local chestId, size = ChestSystem.takeCarried(thief)
				if chestId then
					ChestSystem.giveCarried(owner, chestId, nil, size)
					Remotes.Notify:FireClient(
						thief,
						`{owner.DisplayName} caught you and took their chest back!`
					)
					Remotes.Notify:FireClient(
						owner,
						"You got your chest back! Put it on your workbench."
					)
				end
			end
		end
	end
end

-- Renvoie le coffre porté (et l'enlève de la tête du joueur), ou nil.
-- Renvoie aussi sa taille (GameData.ChestSizes).
function ChestSystem.takeCarried(player: Player): (string?, number?)
	local carried = carrying[player]
	if not carried then
		return nil, nil
	end
	clearCarried(player)
	return carried.chest, carried.size
end

-- Le coffre porté, sans l'enlever : (id, taille, volé ?), ou nil.
function ChestSystem.getCarried(player: Player): (string?, number?, boolean)
	local carried = carrying[player]
	if not carried then
		return nil, nil, false
	end
	return carried.chest, carried.size, carried.stolenFrom ~= nil
end

function ChestSystem.isCarrying(player: Player): boolean
	return carrying[player] ~= nil
end

-- Le joueur lâche son coffre (frappé 3 fois en PvP). Un coffre volé retourne chez son
-- propriétaire ; sinon il tombe par terre et n'importe qui peut le ramasser (30 s).
function ChestSystem.dropCarried(player: Player)
	local carried = carrying[player]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not carried or not root then
		return
	end
	clearCarried(player)
	local owner = carried.stolenFrom
	local giveBack = ChestSystem.returnToBase
	if owner and owner.Parent and giveBack and giveBack(owner, carried.chest, carried.size) then
		Remotes.Notify:FireClient(player, "You dropped the chest! It went back to its owner.")
		return
	end
	Remotes.Notify:FireClient(player, "You dropped your chest! Grab it again quick!")
	local behind = root.Position + root.CFrame.LookVector * -4
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { chestFolder, character :: Instance }
	local hit = Workspace:Raycast(behind + Vector3.new(0, 3, 0), Vector3.new(0, -20, 0), params)
	local position = if hit then hit.Position else behind - Vector3.new(0, 3, 0)
	local pickup = makePickup(carried.chest, CFrame.new(position), function()
		return true
	end, function() end, carried.size)
	task.delay(30, function()
		if pickup.Parent then
			pickup:Destroy()
		end
	end)
end

-- Le coffre porté est pris par l'ennemi du joueur (EnemySystem, 20/12). Il disparaît ; un
-- coffre volé retourne chez son propriétaire. Renvoie true si un coffre a été pris.
function ChestSystem.loseCarried(player: Player): boolean
	local carried = carrying[player]
	if not carried then
		return false
	end
	clearCarried(player)
	local owner = carried.stolenFrom
	local giveBack = ChestSystem.returnToBase
	if owner and owner.Parent and giveBack then
		giveBack(owner, carried.chest, carried.size)
	end
	return true
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Connect(function()
				local carried = carrying[player]
				if carried then
					clearCarried(player)
					Remotes.Notify:FireClient(player, "Oh no, you lost your chest!")
					-- Un coffre volé retourne chez son propriétaire.
					local owner = carried.stolenFrom
					local giveBack = ChestSystem.returnToBase
					if owner and owner.Parent and giveBack then
						giveBack(owner, carried.chest, carried.size)
					end
				end
			end)
		end
	end)
	player.CharacterRemoving:Connect(function()
		clearCarried(player)
	end)
end

function ChestSystem.start()
	chestFolder = Instance.new("Folder")
	chestFolder.Name = "Coffres"
	chestFolder.Parent = Workspace

	for _, world in GameData.Worlds do
		for _, zone in world.zones do
			for _ = 1, zone.chestCount do
				spawnChest(world, zone)
			end
		end
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		local carried = carrying[player]
		clearCarried(player)
		-- Le voleur part du jeu : le coffre retourne chez son propriétaire.
		local owner = carried and carried.stolenFrom
		local giveBack = ChestSystem.returnToBase
		if carried and owner and owner.Parent and giveBack then
			giveBack(owner, carried.chest, carried.size)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(0.2)
			checkThieves()
		end
	end)
	task.spawn(mythicLoop)
end

return ChestSystem
