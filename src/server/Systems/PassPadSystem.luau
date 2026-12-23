--!strict
-- L'allée des Game Pass (liste de Nephos du 15/12 : « des endroits avec des gamepass, des
-- plaques ») : une plaque par pass, des deux côtés de la route du Jardin VIP, sous une arche
-- « GAME PASSES ». Marcher sur une plaque propose le pass (une seule fois par passage : il
-- faut ressortir de la plaque pour qu'elle le propose encore).
-- Au-dessus de chaque plaque : l'icône, le nom et le prix (le client écrit « OWNED » pour les
-- pass qu'on a déjà, voir TownController).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monetization = require(Shared:WaitForChild("Monetization"))
local Icons = require(Shared:WaitForChild("Icons"))
local Sculpt = require(Shared:WaitForChild("Sculpt"))

local PassSystem = require(script.Parent:WaitForChild("PassSystem"))
local ShopSystem = require(script.Parent:WaitForChild("ShopSystem"))
local Build = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Build"))

local PAD_X = 16 -- distance des plaques au milieu de la route
-- Première rangée HORS de la dalle de la place : à -64, les deux premières plaques étaient
-- à moitié enfoncées dans la dalle (sol à 0,83, Nephos 21/12). 2 plaques par rangée.
local FIRST_Z = -71
local STEP_Z = 7.4 -- la dernière rangée (-108) s'arrête avant le chemin circulaire (rayon 120)
local PAD_SIZE = 6
local CHECK_INTERVAL = 0.25

local PassPadSystem = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local PASS_COLORS: { [string]: Color3 } = {
	starter = rgb(255, 190, 70),
	coins2x = rgb(255, 215, 60),
	slots = rgb(120, 200, 255),
	fastCrack = rgb(255, 140, 60),
	carrier = rgb(170, 120, 255),
	offline = rgb(90, 200, 255),
	superOffline = rgb(60, 120, 255),
	vipWorld = rgb(255, 110, 200),
	tripleHatch = rgb(130, 220, 110),
	tenHatch = rgb(60, 200, 90),
	autoHatch = rgb(255, 170, 210),
}

type Pad = { key: string, center: Vector3 }

local pads: { Pad } = {}
local standingOn: { [Player]: string } = {}

local DARK = rgb(45, 30, 70)

local function text(props: { [string]: any }, parent: Instance): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	for key, value in props do
		(l :: any)[key] = value
	end
	local stroke = Instance.new("UIStroke")
	stroke.Color = DARK
	stroke.Thickness = 2
	stroke.Parent = l
	l.Parent = parent
	return l
end

local function buildPad(pass: Monetization.PassInfo, center: Vector3, parent: Instance)
	local color = PASS_COLORS[pass.key] or rgb(90, 200, 120)
	local model = Instance.new("Model")
	model.Name = `Plaque_{pass.key}`
	local white = Color3.new(1, 1, 1)
	local function disc(
		y: number,
		height: number,
		diameter: number,
		partColor: Color3,
		neon: boolean
	): Part
		local p = Build.part({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(height, diameter, diameter),
			CFrame = CFrame.new(center + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = partColor,
			CanCollide = false,
		}, model)
		if neon then
			p.Material = Enum.Material.Neon
		else
			Build.gloss(p)
		end
		return p
	end
	-- Capture de Nephos du 21/12 : le bouton en néon presque blanc faisait une grosse tache
	-- blanche (bloom). Le néon garde la couleur du pass, et le bouton du milieu n'est plus
	-- en néon : seulement un fin cercle lumineux autour.
	disc(0.15, 0.3, PAD_SIZE + 0.9, color, true) -- anneau lumineux
	local base = disc(0.3, 0.6, PAD_SIZE, color:Lerp(DARK, 0.25), false)
	disc(0.4, 0.62, PAD_SIZE - 1.4, color, true) -- fin cercle lumineux
	disc(0.45, 0.62, PAD_SIZE - 2, color:Lerp(white, 0.15), false) -- gros bouton au milieu
	-- Quatre bornes dorées avec une boule de la couleur du pass, et une étoile sur le bouton.
	local k = Sculpt.new(model, CFrame.new(center), 1, { shadows = false })
	Sculpt.around(4, PAD_SIZE / 2 + 0.2, 0.7, function(cf)
		k:cyl(Sculpt.GOLD, 0.8, 1, cf, Sculpt.METAL)
		k:ball(color:Lerp(white, 0.3), 0.74, cf * CFrame.new(0, 0.7, 0), Sculpt.NEON)
	end, 45)
	k:star(color:Lerp(white, 0.55), 2.8, 0.16, Sculpt.at(0, 0.82, 0, 90, 0, 0))
	Build.particles(base, color:Lerp(white, 0.5), {
		Rate = 5,
		EmissionDirection = Enum.NormalId.Right,
		Speed = NumberRange.new(1.5, 3),
		Lifetime = NumberRange.new(1, 1.6),
	})
	base.Name = "Plaque"
	base:SetAttribute("PassKey", pass.key)
	base:SetAttribute("PriceText", `R$ {pass.price}`)
	CollectionService:AddTag(base, "PassPad")

	-- Carte flottante : icône, nom et prix.
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Carte"
	billboard.Size = UDim2.fromScale(6.5, 4.6)
	billboard.StudsOffset = Vector3.new(0, 4.6, 0)
	billboard.MaxDistance = 90
	billboard.LightInfluence = 0
	billboard.Parent = base
	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = color
	card.Parent = billboard
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.15, 0)
	corner.Parent = card
	local cardStroke = Instance.new("UIStroke")
	cardStroke.Color = DARK
	cardStroke.Thickness = 3
	cardStroke.Parent = card
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(white, rgb(200, 200, 200))
	gradient.Rotation = 90
	gradient.Parent = card
	local iconId = Icons[pass.icon]
	if typeof(iconId) == "number" and iconId ~= 0 then
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Image = `rbxassetid://{iconId}`
		image.ScaleType = Enum.ScaleType.Fit
		image.Position = UDim2.fromScale(0.3, 0.04)
		image.Size = UDim2.fromScale(0.4, 0.42)
		image.Parent = card
	else
		text({
			Text = string.upper(string.sub(pass.name, 1, 1)), -- pas d'image : l'initiale
			Position = UDim2.fromScale(0.3, 0.04),
			Size = UDim2.fromScale(0.4, 0.42),
		}, card)
	end
	text({
		Name = "Nom",
		Text = pass.name,
		Position = UDim2.fromScale(0.05, 0.46),
		Size = UDim2.fromScale(0.9, 0.26),
	}, card)
	text({
		Name = "Prix",
		Text = `R$ {pass.price}`,
		TextColor3 = rgb(255, 240, 140),
		Position = UDim2.fromScale(0.1, 0.72),
		Size = UDim2.fromScale(0.8, 0.24),
	}, card)
	model.Parent = parent
	table.insert(pads, { key = pass.key, center = center })
end

local function buildAvenue()
	local folder = Instance.new("Folder")
	folder.Name = "AlleeGamePass"
	-- Arche à l'entrée de l'allée, côté place.
	Build.arch(
		CFrame.lookAt(Vector3.new(0, 0, FIRST_Z + 8), Vector3.new(0, 0, 0)),
		22,
		rgb(255, 110, 200),
		rgb(255, 215, 60),
		folder,
		"GAME PASSES"
	)
	local index = 0
	for _, pass in Monetization.GamePasses do
		-- Le Premium Pass se vend dans la fenêtre du battle pass.
		if pass.key ~= "battlePass" then
			index += 1
			local side = if index % 2 == 1 then -1 else 1
			local z = FIRST_Z - math.floor((index - 1) / 2) * STEP_Z
			buildPad(pass, Vector3.new(side * PAD_X, 0, z), folder)
		end
	end
	folder.Parent = Workspace
end

-- Sur quelle plaque est le joueur (ou nil).
local function padUnder(position: Vector3): string?
	for _, pad in pads do
		local offset = position - pad.center
		if
			Vector2.new(offset.X, offset.Z).Magnitude < PAD_SIZE / 2 + 0.3
			and offset.Y > -1
			and offset.Y < 7
		then
			return pad.key
		end
	end
	return nil
end

function PassPadSystem.start()
	buildAvenue()
	task.spawn(function()
		while true do
			task.wait(CHECK_INTERVAL)
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				local key = if root and root:IsA("BasePart") then padUnder(root.Position) else nil
				if key ~= standingOn[player] then
					standingOn[player] = key
					if key and not PassSystem.owns(player, key) then
						ShopSystem.promptPass(player, key)
					end
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		standingOn[player] = nil
	end)
end

return PassPadSystem
