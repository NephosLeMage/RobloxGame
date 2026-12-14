--!strict
-- Les coffres dans le monde : ils apparaissent dans les zones, le joueur les ramasse
-- (touche E), les porte au-dessus de sa tête, et les ramène à sa base (voir BaseSystem).
-- S'il meurt en route, le coffre est perdu (un autre réapparaît ailleurs).
-- On peut aussi voler le coffre posé sur l'établi d'un autre joueur (voir BaseSystem) :
-- si le propriétaire rattrape le voleur (il le touche), il récupère son coffre.
-- En portant un coffre, on marche un peu moins vite (sauf avec le pass "Porteur VIP").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local WorldSystem = require(script.Parent:WaitForChild("WorldSystem"))
local GateSystem = require(script.Parent:WaitForChild("GateSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))
local DataSystem = require(script.Parent:WaitForChild("DataSystem"))

local RESPAWN_DELAY = 8 -- secondes avant qu'un nouveau coffre réapparaisse
local PICKUP_RANGE = 15 -- distance max (vérifiée par le serveur)
local CATCH_RANGE = 7 -- distance pour rattraper un voleur

local ChestSystem = {}

type Carried = { chest: string, model: Model, stolenFrom: Player? }

local random = Random.new()
local carrying: { [Player]: Carried } = {}
local chestFolder: Folder

-- Fabrique le modèle 3D d'un coffre (utilisé aussi par BaseSystem sur l'établi).
-- Chaque monde a son propre coffre : forme du couvercle et décorations différentes.
local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(35, 25, 45)
local GOLD = Color3.fromRGB(255, 205, 60)
local rgb = Color3.fromRGB

-- Couvercle bombé (cylindre couché) ou plat, selon le coffre.
local ROUND_LIDS: { [string]: boolean } = {
	prairie = true,
	plage = true,
	marais = true,
	bonbons = true,
	etoiles = true,
	recif = true,
	arcenciel = true,
	celeste = true,
	legendaire = true,
}

-- Matière du corps et du couvercle de chaque coffre (bois par défaut) : le coffre a
-- une vraie texture au lieu d'être tout lisse.
local M = Enum.Material
local CHEST_MATERIALS: { [string]: Enum.Material } = {
	desert = M.Sandstone,
	canyon = M.Sandstone,
	neige = M.Ice,
	glacier = M.Glacier,
	cristaux = M.Glass,
	bonbons = M.SmoothPlastic,
	arcenciel = M.SmoothPlastic,
	ruines = M.Slate,
	cendres = M.Basalt,
	volcan = M.Basalt,
	etoiles = M.Foil,
	galaxie = M.Foil,
	neon = M.DiamondPlate,
	recif = M.Pebble,
	celeste = M.Marble,
	legendaire = M.Foil,
}

function ChestSystem.buildChestModel(chestId: string): Model
	local info = GameData.Chests[chestId]
	local model = Instance.new("Model")
	model.Name = info.name
	local color = info.color

	local body = Instance.new("Part")
	body.Name = "Corps"
	body.Size = Vector3.new(4, 2.6, 3)
	body.Color = color
	body.Material = Enum.Material.SmoothPlastic
	body.TopSurface = Enum.SurfaceType.Smooth
	body.BottomSurface = Enum.SurfaceType.Smooth
	body.Reflectance = 0.08
	body.Anchored = true
	body.Parent = model

	-- Ajoute une pièce placée par rapport au corps du coffre.
	local function add(props: { [string]: any }, offset: CFrame): BasePart
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Reflectance = 0.08
		for key, value in props do
			(p :: any)[key] = value
		end
		p.CFrame = body.CFrame * offset
		p.Parent = model
		return p
	end
	local function ball(diameter: number, c: Color3, offset: Vector3, neon: boolean?): BasePart
		return add({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * diameter,
			Color = c,
			Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		}, CFrame.new(offset))
	end
	-- Boule écrasée (ovale) grâce au maillage "Sphere".
	local function oval(size: Vector3, c: Color3, offset: CFrame): BasePart
		local p = add({ Size = size, Color = c }, offset)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end

	local lidColor = color:Lerp(DARK, 0.2)
	local lidTop = 2.3 -- hauteur du dessus du couvercle
	if ROUND_LIDS[chestId] then
		add({
			Name = "Couvercle",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(4.2, 3.1, 3.1),
			Color = lidColor,
		}, CFrame.new(0, 1.3, 0))
		lidTop = 2.85
	else
		add(
			{ Name = "Couvercle", Size = Vector3.new(4.3, 1, 3.3), Color = lidColor },
			CFrame.new(0, 1.8, 0)
		)
	end
	-- Bandes claires et cadenas, pour tous les coffres.
	local bandColor = color:Lerp(WHITE, 0.45)
	for _, x in { -1.4, 1.4 } do
		add(
			{ Name = "Bande", Size = Vector3.new(0.5, 2.7, 3.1), Color = bandColor },
			CFrame.new(x, 0, 0)
		)
	end
	local lockColor = GOLD
	local lockNeon = true

	if chestId == "prairie" then
		-- Bois : planches et coins en fer.
		for _, y in { -0.6, 0.4 } do
			add(
				{ Size = Vector3.new(4.02, 0.12, 3.02), Color = color:Lerp(DARK, 0.35) },
				CFrame.new(0, y, 0)
			)
		end
		for _, x in { -2, 2 } do
			for _, z in { -1.5, 1.5 } do
				add(
					{ Size = Vector3.new(0.4, 2.7, 0.4), Color = rgb(120, 120, 135) },
					CFrame.new(x, 0, z)
				)
			end
		end
	elseif chestId == "foret" then
		-- Mousse, feuilles et petit champignon sur le couvercle.
		for k, x in { -1.2, 0.2, 1.3 } do
			oval(
				Vector3.new(1.6, 0.7, 1.4),
				rgb(90, 190, 80),
				CFrame.new(x, lidTop - 0.1, (k % 2) * 0.6 - 0.3)
			)
		end
		for _, x in { -1.6, 1.6 } do
			add(
				{ Size = Vector3.new(0.9, 0.1, 0.5), Color = rgb(60, 160, 60) },
				CFrame.new(x, -0.6, -1.55) * CFrame.Angles(0, 0, math.rad(30))
			)
		end
		add(
			{ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 0.3, 0.3), Color = WHITE },
			CFrame.new(0.9, lidTop + 0.3, 0.6) * CFrame.Angles(0, 0, math.rad(90))
		)
		oval(Vector3.new(0.9, 0.5, 0.9), rgb(240, 70, 60), CFrame.new(0.9, lidTop + 0.6, 0.6))
	elseif chestId == "plage" then
		-- Coquillages, étoile de mer et corail.
		ball(0.7, rgb(255, 200, 210), Vector3.new(-1.3, lidTop - 0.1, 0.2))
		ball(0.55, rgb(255, 240, 200), Vector3.new(-0.6, lidTop - 0.05, -0.5))
		for k = 0, 4 do
			local a = math.rad(k * 72)
			add(
				{ Size = Vector3.new(0.25, 0.12, 0.6), Color = rgb(255, 140, 60) },
				CFrame.new(0.8, lidTop - 0.1, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 0.3)
			)
		end
		for k = -1, 1 do
			add(
				{ Size = Vector3.new(0.25, 1.2, 0.25), Color = rgb(255, 110, 130) },
				CFrame.new(1.5 + k * 0.2, lidTop + 0.4, -0.8)
					* CFrame.Angles(0, 0, math.rad(k * 25))
			)
		end
	elseif chestId == "desert" then
		-- Or brillant, scarabée bleu et petites pyramides aux coins.
		body.Reflectance = 0.3
		lockColor = rgb(60, 200, 255)
		for _, x in { -1.8, 1.8 } do
			for _, z in { -1.3, 1.3 } do
				add(
					{ Size = Vector3.new(0.6, 0.6, 0.6), Color = GOLD, Reflectance = 0.3 },
					CFrame.new(x, lidTop + 0.1, z) * CFrame.Angles(math.rad(45), math.rad(45), 0)
				)
			end
		end
		ball(0.7, rgb(60, 200, 255), Vector3.new(0, lidTop, 0), true)
	elseif chestId == "canyon" then
		-- Pierre : gros cailloux et fissures.
		lockNeon = false
		lockColor = rgb(200, 120, 60)
		for k, offset in
			{
				Vector3.new(-2, -1, -1.2),
				Vector3.new(2.1, -0.9, 0.9),
				Vector3.new(1.3, lidTop - 0.2, -0.7),
			}
		do
			add(
				{ Size = Vector3.one * (0.9 + k * 0.15), Color = color:Lerp(DARK, 0.2) },
				CFrame.new(offset) * CFrame.Angles(math.rad(20 * k), math.rad(35 * k), 0)
			)
		end
		add(
			{ Size = Vector3.new(0.1, 1.4, 0.05), Color = DARK },
			CFrame.new(-0.8, -0.3, -1.52) * CFrame.Angles(0, 0, math.rad(20))
		)
	elseif chestId == "neige" then
		-- Neige sur le dessus et glaçons qui pendent.
		oval(Vector3.new(4.6, 1, 3.6), WHITE, CFrame.new(0, lidTop + 0.05, 0))
		for k = -3, 3 do
			add({
				Size = Vector3.new(0.25, 0.5 + (k % 2) * 0.4, 0.25),
				Color = rgb(190, 235, 255),
				Transparency = 0.2,
			}, CFrame.new(k * 0.55, 1.1, -1.7))
		end
	elseif chestId == "glacier" then
		-- Coffre en glace transparente avec des éclats de cristal.
		body.Material = Enum.Material.Glass
		body.Transparency = 0.35
		for k, x in { -1.1, 0, 1.1 } do
			add(
				{
					Size = Vector3.new(0.5, 1.2 + k * 0.3, 0.5),
					Color = rgb(170, 240, 255),
					Material = Enum.Material.Neon,
					Transparency = 0.3,
				},
				CFrame.new(x, lidTop + 0.4, 0.3 * k - 0.6)
					* CFrame.Angles(0, math.rad(45), math.rad(15 - k * 10))
			)
		end
	elseif chestId == "marais" then
		-- Nénuphar, fleur rose et lianes.
		add({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.15, 2, 2),
			Color = rgb(80, 170, 70),
		}, CFrame.new(-0.6, lidTop, 0) * CFrame.Angles(0, 0, math.rad(90)))
		ball(0.6, rgb(255, 150, 200), Vector3.new(-0.6, lidTop + 0.25, 0))
		for _, x in { -1.8, 0.4, 1.7 } do
			add(
				{ Size = Vector3.new(0.2, 1.6, 0.15), Color = rgb(70, 150, 60) },
				CFrame.new(x, 0.3, -1.6)
			)
		end
	elseif chestId == "champignons" then
		-- Le couvercle est un gros chapeau de champignon à pois.
		oval(Vector3.new(5, 1.8, 4), rgb(240, 70, 80), CFrame.new(0, lidTop + 0.2, 0))
		for k = 0, 5 do
			local a = math.rad(k * 60)
			ball(0.55, WHITE, Vector3.new(math.cos(a) * 1.5, lidTop + 0.6, math.sin(a) * 1.1))
		end
		ball(0.6, WHITE, Vector3.new(0, lidTop + 1.05, 0))
	elseif chestId == "cristaux" then
		-- Cristaux violets qui sortent dans tous les sens.
		lockColor = rgb(255, 120, 250)
		for k, data in { { -1.4, 25 }, { -0.4, -10 }, { 0.7, 15 }, { 1.5, -30 } } do
			add(
				{
					Size = Vector3.new(0.6, 1.4 + (k % 2) * 0.6, 0.6),
					Color = rgb(190, 110, 255),
					Material = Enum.Material.Neon,
					Transparency = 0.15,
				},
				CFrame.new(data[1], lidTop + 0.5, (k % 2) * 0.6 - 0.3)
					* CFrame.Angles(0, math.rad(45), math.rad(data[2]))
			)
		end
	elseif chestId == "bonbons" then
		-- Paquet cadeau : ruban en croix et gros nœud.
		local ribbon = rgb(255, 255, 255)
		add({ Size = Vector3.new(0.6, 2.7, 3.12), Color = ribbon }, CFrame.new(0, 0, 0))
		add({ Size = Vector3.new(4.12, 2.7, 0.6), Color = ribbon }, CFrame.new(0, 0, 0))
		for _, side in { -1, 1 } do
			oval(
				Vector3.new(1.4, 0.9, 0.7),
				rgb(255, 90, 160),
				CFrame.new(side * 0.6, lidTop + 0.35, 0) * CFrame.Angles(0, 0, math.rad(side * -25))
			)
		end
		ball(0.6, rgb(255, 90, 160), Vector3.new(0, lidTop + 0.3, 0))
		lockColor = rgb(255, 90, 160)
	elseif chestId == "ruines" then
		-- Pierre ancienne avec des runes qui brillent.
		lockColor = rgb(90, 255, 200)
		for _, y in { -0.7, 0.2 } do
			add({
				Size = Vector3.new(0.5, 0.5, 0.05),
				Color = rgb(90, 255, 200),
				Material = Enum.Material.Neon,
			}, CFrame.new(-0.7, y, -1.52) * CFrame.Angles(0, 0, math.rad(45)))
			add({
				Size = Vector3.new(0.5, 0.5, 0.05),
				Color = rgb(90, 255, 200),
				Material = Enum.Material.Neon,
			}, CFrame.new(0.7, y, -1.52) * CFrame.Angles(0, 0, math.rad(45)))
		end
		add(
			{ Size = Vector3.new(0.2, 2.4, 0.15), Color = rgb(80, 150, 70) },
			CFrame.new(1.8, 0.4, -1.58) * CFrame.Angles(0, 0, math.rad(10))
		)
	elseif chestId == "cendres" then
		-- Obsidienne avec des fissures de lave.
		lockColor = rgb(255, 120, 30)
		for k = -1, 1 do
			add({
				Size = Vector3.new(0.12, 1.6, 0.05),
				Color = rgb(255, 120, 30),
				Material = Enum.Material.Neon,
			}, CFrame.new(k * 0.9, -0.2, -1.53) * CFrame.Angles(0, 0, math.rad(k * 25 + 10)))
		end
		add({
			Size = Vector3.new(3, 0.12, 0.05),
			Color = rgb(255, 120, 30),
			Material = Enum.Material.Neon,
		}, CFrame.new(0, lidTop - 0.3, -1.68) * CFrame.Angles(0, 0, math.rad(6)))
	elseif chestId == "volcan" then
		-- Coffre de dragon : écailles, cornes et œil de dragon.
		lockColor = rgb(255, 230, 60)
		for _, side in { -1, 1 } do
			add(
				{ Size = Vector3.new(0.5, 1.4, 0.5), Color = rgb(255, 235, 200) },
				CFrame.new(side * 1.5, lidTop + 0.5, 0.5)
					* CFrame.Angles(0, 0, math.rad(side * -25))
			)
		end
		for k = -1, 1 do
			add(
				{ Size = Vector3.new(0.6, 0.6, 0.6), Color = color:Lerp(DARK, 0.35) },
				CFrame.new(k * 0.9, lidTop, -0.4) * CFrame.Angles(math.rad(45), 0, 0)
			)
		end
	elseif chestId == "etoiles" then
		-- Bleu nuit étoilé avec une grande étoile sur le dessus.
		for k = 0, 5 do
			ball(
				0.25,
				rgb(255, 240, 150),
				Vector3.new(-1.6 + k * 0.65, -0.5 + (k % 2) * 0.7, -1.52),
				true
			)
		end
		for k = 0, 1 do
			add(
				{ Size = Vector3.new(1, 1, 0.3), Color = GOLD, Material = Enum.Material.Neon },
				CFrame.new(0, lidTop + 0.6, 0) * CFrame.Angles(0, 0, math.rad(k * 45))
			)
		end
	elseif chestId == "jungle" then
		-- Lianes et grandes feuilles.
		for _, x in { -1.7, -0.3, 1.2 } do
			add(
				{ Size = Vector3.new(0.2, 2.4, 0.15), Color = rgb(60, 160, 60) },
				CFrame.new(x, 0.2, -1.6)
			)
			add(
				{ Size = Vector3.new(0.7, 0.1, 0.4), Color = rgb(80, 200, 80) },
				CFrame.new(x + 0.3, -0.6, -1.65) * CFrame.Angles(0, 0, math.rad(25))
			)
		end
		for _, side in { -1, 1 } do
			add(
				{ Size = Vector3.new(1.6, 0.12, 0.9), Color = rgb(70, 190, 70) },
				CFrame.new(side * 1, lidTop + 0.05, 0)
					* CFrame.Angles(0, math.rad(side * 30), math.rad(side * 10))
			)
		end
	elseif chestId == "recif" then
		-- Coffre nacré : perle sur le dessus et coquillage devant.
		body.Reflectance = 0.25
		ball(1, WHITE, Vector3.new(0, lidTop + 0.3, 0), true)
		for k = -2, 2 do
			add(
				{ Size = Vector3.new(0.18, 0.9, 0.1), Color = rgb(255, 170, 190) },
				CFrame.new(0, -0.4, -1.55)
					* CFrame.Angles(0, 0, math.rad(k * 22))
					* CFrame.new(0, 0.4, 0)
			)
		end
		lockColor = rgb(255, 170, 190)
	elseif chestId == "arcenciel" then
		-- Bandes arc-en-ciel tout autour.
		local rainbow = {
			rgb(255, 90, 90),
			rgb(255, 180, 60),
			rgb(255, 235, 80),
			rgb(110, 220, 110),
			rgb(90, 170, 255),
		}
		for k, c in rainbow do
			add(
				{ Size = Vector3.new(4.04, 0.45, 3.04), Color = c },
				CFrame.new(0, -1.1 + (k - 1) * 0.5, 0)
			)
		end
		ball(0.8, rgb(255, 255, 255), Vector3.new(0, lidTop + 0.2, 0))
	elseif chestId == "neon" then
		-- Arêtes lumineuses.
		local glow = rgb(0, 255, 220)
		for _, x in { -2, 2 } do
			for _, z in { -1.5, 1.5 } do
				add({
					Size = Vector3.new(0.15, 2.7, 0.15),
					Color = glow,
					Material = Enum.Material.Neon,
				}, CFrame.new(x, 0, z))
			end
		end
		for _, z in { -1.5, 1.5 } do
			add({
				Size = Vector3.new(4.1, 0.15, 0.15),
				Color = rgb(255, 60, 200),
				Material = Enum.Material.Neon,
			}, CFrame.new(0, 1.3, z))
		end
		lockColor = glow
	elseif chestId == "galaxie" then
		-- Anneau cosmique et petites étoiles.
		add(
			{
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.15, 5.6, 5.6),
				Color = rgb(190, 120, 255),
				Material = Enum.Material.Neon,
				Transparency = 0.3,
			},
			CFrame.new(0, 0.5, 0)
				* CFrame.Angles(0, 0, math.rad(90))
				* CFrame.Angles(math.rad(15), 0, 0)
		)
		for k = 0, 4 do
			ball(0.22, WHITE, Vector3.new(-1.6 + k * 0.8, 0.3 - (k % 2) * 0.8, -1.52), true)
		end
		lockColor = rgb(190, 120, 255)
	elseif chestId == "celeste" then
		-- Coffre du ciel : petites ailes et auréole.
		for _, side in { -1, 1 } do
			for k = 0, 2 do
				oval(
					Vector3.new(1.4 - k * 0.3, 0.5, 0.6),
					WHITE,
					CFrame.new(side * (2.5 + k * 0.3), 0.6 - k * 0.45, 0.3)
						* CFrame.Angles(0, 0, math.rad(side * 20))
				)
			end
		end
		add({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.2, 2.2, 2.2),
			Color = GOLD,
			Material = Enum.Material.Neon,
			Transparency = 0.2,
		}, CFrame.new(0, lidTop + 0.8, 0) * CFrame.Angles(0, 0, math.rad(90)))
	elseif chestId == "legendaire" then
		-- Or et couronne de gemmes.
		body.Reflectance = 0.3
		add(
			{ Size = Vector3.new(2.2, 0.4, 1.6), Color = GOLD, Reflectance = 0.3 },
			CFrame.new(0, lidTop + 0.1, 0)
		)
		for k = -1, 1 do
			add(
				{ Size = Vector3.new(0.5, 0.8, 0.5), Color = GOLD, Reflectance = 0.3 },
				CFrame.new(k * 0.75, lidTop + 0.6, 0) * CFrame.Angles(0, math.rad(45), 0)
			)
		end
		ball(0.45, rgb(255, 60, 90), Vector3.new(0, lidTop + 0.2, -0.85), true)
	end

	add({
		Name = "Cadenas",
		Size = Vector3.new(0.9, 1.1, 0.4),
		Color = lockColor,
		Material = if lockNeon then Enum.Material.Neon else Enum.Material.SmoothPlastic,
	}, CFrame.new(0, 0.9, -1.6))

	local material = CHEST_MATERIALS[chestId] or M.WoodPlanks
	for _, child in model:GetChildren() do
		if
			child:IsA("BasePart")
			and (child.Name == "Corps" or child.Name == "Couvercle")
			and child.Material == M.SmoothPlastic
		then
			child.Material = material
		end
	end

	model.PrimaryPart = body
	return model
end

-- Pose un coffre ramassable par terre. onTaken est appelé quand quelqu'un le prend.
-- canTake permet de refuser (ex. monde pas débloqué).
local function makePickup(
	chestId: string,
	cframe: CFrame,
	canTake: (Player) -> boolean,
	onTaken: () -> ()
): Model
	local model = ChestSystem.buildChestModel(chestId)
	model:PivotTo(cframe)
	model:SetAttribute("Chest", chestId)

	local body = model.PrimaryPart :: BasePart
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick up"
	prompt.ObjectText = GameData.Chests[chestId].name
	prompt.HoldDuration = 0.4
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
	light.Range = 14
	light.Brightness = 2
	light.Parent = body

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(160, 36)
	billboard.StudsOffset = Vector3.new(0, 4.5, 0)
	billboard.MaxDistance = 120
	billboard.Parent = body
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = GameData.Chests[chestId].name
	label.Parent = billboard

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
		taken = true
		model:Destroy()
		ChestSystem.giveCarried(player, chestId)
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
local function pickChestSpot(world: GameData.WorldInfo, placed: { [Model]: Vector3 }): Vector3
	local best: Vector3? = nil
	local bestGap = -1
	for _ = 1, 12 do
		local candidate = WorldSystem.randomOffRoad(world, 20, random, 5)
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
	return best or WorldSystem.randomOffRoad(world, 20, random, 5)
end

local function spawnChest(world: GameData.WorldInfo, zone: GameData.ZoneInfo)
	local placed = placedChests[world.id]
	if not placed then
		placed = {}
		placedChests[world.id] = placed
	end
	local position = pickChestSpot(world, placed)
	local model: Model? = nil
	model = makePickup(
		zone.chest,
		CFrame.new(position + Vector3.new(0, 1.3, 0))
			* CFrame.Angles(0, random:NextNumber(0, 6.28), 0),
		function(player)
			return GateSystem.canEnter(player, world)
		end,
		function()
			if model then
				(placed :: any)[model] = nil -- ce coffre n'est plus là
			end
			task.delay(RESPAWN_DELAY, spawnChest, world, zone)
		end
	)
	if model then
		placed[model] = position
	end
end

local function clearCarried(player: Player)
	local carried = carrying[player]
	if carried then
		carried.model:Destroy()
		carrying[player] = nil
	end
	player:SetAttribute("Carrying", nil)
	DataSystem.applyWalkSpeed(player)
end

-- Place un coffre au-dessus de la tête du joueur.
-- stolenFrom : le joueur à qui il a été volé (il peut le reprendre en touchant le voleur).
function ChestSystem.giveCarried(player: Player, chestId: string, stolenFrom: Player?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not root then
		return
	end
	local model = ChestSystem.buildChestModel(chestId)
	model.Name = "CoffrePorté"
	model:PivotTo(root.CFrame * CFrame.new(0, 5, 0))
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
	carrying[player] = { chest = chestId, model = model, stolenFrom = stolenFrom }
	player:SetAttribute("Carrying", GameData.Chests[chestId].name)
	DataSystem.applyWalkSpeed(player) -- un peu ralenti en portant (sauf pass Porteur VIP)
	Remotes.Notify:FireClient(
		player,
		if stolenFrom
			then "Chest stolen! Run to your base before you get caught!"
			else "Chest picked up! Bring it back to your base to crack its code."
	)
end

-- Appelé par BaseSystem : remet un coffre volé sur l'établi de son propriétaire.
-- Renvoie false si ce n'est pas possible (l'établi est occupé).
ChestSystem.returnToBase = nil :: ((owner: Player, chestId: string) -> boolean)?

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
				local chestId = ChestSystem.takeCarried(thief)
				if chestId then
					ChestSystem.giveCarried(owner, chestId)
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
function ChestSystem.takeCarried(player: Player): string?
	local carried = carrying[player]
	if not carried then
		return nil
	end
	clearCarried(player)
	return carried.chest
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
	if owner and owner.Parent and giveBack and giveBack(owner, carried.chest) then
		Remotes.Notify:FireClient(player, "You dropped the chest! It went back to its owner.")
		return
	end
	Remotes.Notify:FireClient(player, "You dropped your chest! Grab it again quick!")
	local position = root.Position - Vector3.new(0, 1.7, 0) + root.CFrame.LookVector * -4
	local pickup = makePickup(carried.chest, CFrame.new(position), function()
		return true
	end, function() end)
	task.delay(30, function()
		if pickup.Parent then
			pickup:Destroy()
		end
	end)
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
						giveBack(owner, carried.chest)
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
			giveBack(owner, carried.chest)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(0.2)
			checkThieves()
		end
	end)
end

return ChestSystem
