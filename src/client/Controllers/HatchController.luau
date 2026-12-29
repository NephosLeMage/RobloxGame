--!strict
-- Animation d'éclosion des œufs. Redessinée le 23/12 (« refais tout le jeu comme ça ») :
--   1. l'œuf tombe et rebondit ;
--   2. trois secousses, et à chacune une fissure de plus ; la dernière laisse passer la lumière
--      de la rareté (on devine si c'est un bon pet) ;
--   3. la coquille éclate en morceaux, le pet saute dehors, avec son nom et une étiquette de la
--      couleur de sa rareté. Des rayons de lumière tournent derrière les pets rares.
-- Jusqu'à 3 œufs : une rangée. Avec le pass Ten Hatch : deux rangées de 5.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))
local EggLooks = require(Shared:WaitForChild("EggLooks"))

local PetFollowController = require(script.Parent:WaitForChild("PetFollowController"))
local HudController = require(script.Parent:WaitForChild("HudController"))
local HudKit = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("HudKit"))
local Sfx = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Sfx"))

local player = Players.LocalPlayer
local create = HudKit.create

local WHITE = Color3.new(1, 1, 1)
local DARK = HudKit.Color.ink

-- Les moments de l'animation, en secondes.
local DROP = 0.22 -- l'œuf tombe
local SHAKES = { 0.24, 0.48, 0.72 } -- début de chaque secousse (et de sa fissure)
-- Chaque fissure : son milieu, sa hauteur et sa largeur.
local CRACKS = {
	Vector3.new(0.35, 0.75, 0.95),
	Vector3.new(-0.3, 0.42, 1.25),
	Vector3.new(0, -0.1, 2.3),
}
local OPEN = 1 -- la coquille éclate
local TOTAL = 2.7 -- on a le temps de voir son pet (le serveur attend 2,2 s entre deux œufs)

-- L'œuf : demi-largeur et demi-hauteur.
local A, B = 1.3, 1.7

local HatchController = {}

local screen: ScreenGui
-- Range l'éclosion en cours (nil : aucune).
local finish: (() -> ())? = nil

local function addPart(parent: Instance, props: { [string]: any }, sphere: boolean?): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.Material = Enum.Material.SmoothPlastic
	for key, value in props do
		(part :: any)[key] = value
	end
	if sphere then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end
	part.Parent = parent
	return part
end

-- Le même œuf que celui posé dans le monde (shared/EggLooks), avec un reflet blanc.
local function makeEgg(eggId: string, color: Color3): Model
	local model = Instance.new("Model")
	local shell = addPart(
		model,
		{ Size = Vector3.new(A * 2, B * 2, A * 2), Color = color, Reflectance = 0.18 },
		true
	)
	EggLooks.decorate(eggId, color, CFrame.new(), A, model)
	-- La caméra regarde depuis -Z.
	addPart(model, {
		Size = Vector3.new(0.35, 0.65, 0.2),
		Position = Vector3.new(-0.6, 0.8, -0.95),
		Color = WHITE,
		Material = Enum.Material.Neon,
		Transparency = 0.15,
	}, true)
	model.PrimaryPart = shell
	return model
end

-- Une fissure en zigzag sur le devant de l'œuf, à la hauteur y, autour de `middle`.
local function addCrack(egg: Model, middle: number, y: number, width: number, color: Color3)
	local steps = 5
	local last: Vector3? = nil
	for i = 0, steps do
		local x = middle + (i / steps - 0.5) * width
		local up = y + (if i % 2 == 0 then -0.13 else 0.13)
		-- Juste devant la coquille (un peu plus gros qu'elle : le ventre de l'œuf dépasse).
		local depth = 1 - (x / (A * 1.12)) ^ 2 - (up / (B * 1.08)) ^ 2
		local point = Vector3.new(x, up, -A * 1.1 * math.sqrt(math.max(depth, 0.02)))
		if last then
			local from = last :: Vector3
			addPart(egg, {
				Size = Vector3.new(0.075, 0.075, (point - from).Magnitude + 0.06),
				CFrame = CFrame.lookAt((from + point) / 2, point),
				Color = color,
				Material = Enum.Material.Neon,
			})
		end
		last = point
	end
end

-- Les morceaux de coquille qui volent : position, vitesse et rotation de chacun.
type Shard = { part: Part, from: CFrame, speed: Vector3, spin: Vector3 }

local function makeShards(parent: Instance, color: Color3, count: number): { Shard }
	local random = Random.new()
	local shards: { Shard } = {}
	for i = 1, count do
		local angle = i / count * 2 * math.pi + random:NextNumber(-0.2, 0.2)
		local out = Vector3.new(math.cos(angle), math.sin(angle), random:NextNumber(-0.5, 0.2))
		local size = random:NextNumber(0.55, 0.95)
		local part = addPart(parent, {
			Shape = Enum.PartType.Wedge,
			Size = Vector3.new(0.16, size, size * 0.8),
			Color = if i % 3 == 0 then color:Lerp(WHITE, 0.45) else color,
		})
		table.insert(shards, {
			part = part,
			from = CFrame.new(out.X * A * 0.7, out.Y * B * 0.7, -0.5)
				* CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), 0),
			speed = out * random:NextNumber(5, 8) + Vector3.new(0, 2.5, 0),
			spin = Vector3.new(random:NextNumber(-9, 9), random:NextNumber(-9, 9), 0),
		})
	end
	return shards
end

-- Rayons de lumière qui tournent derrière un pet rare.
local function addRays(cell: Frame, color: Color3, small: boolean)
	local count = if small then 5 else 8
	local center = create("Frame", {
		Name = "Rayons",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.37),
		-- À dix, les rayons ne débordent pas sur la rangée d'au-dessus.
		Size = UDim2.fromScale(1, if small then 0.72 else 0.92),
		BackgroundTransparency = 1,
		ZIndex = 1, -- au-dessus du fond noir, sous le pet (2)
		Parent = cell,
	}, {
		create("UIAspectRatioConstraint", {
			AspectRatio = 1,
			DominantAxis = Enum.DominantAxis.Height,
		}),
	})
	for i = 1, count do
		create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1.1, if i % 2 == 0 then 0.07 else 0.12),
			Rotation = i / count * 180,
			BackgroundColor3 = if i % 2 == 0 then color:Lerp(WHITE, 0.5) else color,
			BorderSizePixel = 0,
			Parent = center,
		}, {
			create("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.35, 0.55),
					NumberSequenceKeypoint.new(0.5, 0.2),
					NumberSequenceKeypoint.new(0.65, 0.55),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		})
	end
	HudKit.pop(center, 0.2)
	TweenService:Create(center, TweenInfo.new(6, Enum.EasingStyle.Linear), { Rotation = 180 })
		:Play()
end

-- Le nom du pet et l'étiquette de sa rareté.
local function addLabels(cell: Frame, pet: GameData.PetInfo, small: boolean)
	local info = GameData.Rarities[pet.rarity]
	local name = HudKit.text({
		Name = "Nom",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.74),
		Size = UDim2.fromScale(1, 0.12),
		Text = pet.name,
		Max = if small then 26 else 42,
		ZIndex = 3,
		Parent = cell,
	})
	local pill = create("Frame", {
		Name = "Rarete",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.875),
		Size = UDim2.fromScale(if small then 0.86 else 0.74, 0.105),
		BackgroundColor3 = info.color:Lerp(DARK, 0.35),
		ZIndex = 3,
		Parent = cell,
	}, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		create("UISizeConstraint", { MaxSize = Vector2.new(340, 60) }),
		HudKit.border(2.5, info.color),
	})
	HudKit.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.88, 0.74),
		-- À dix, les cases sont étroites : pas la place pour le mot « luck ».
		Text = if small then `{pet.rarity} +{pet.luck}%` else `{pet.rarity}  +{pet.luck}% luck`,
		Max = if small then 16 else 24,
		Parent = pill,
	})
	HudKit.pop(name, 0.3)
	HudKit.pop(pill, 0.3)
end

-- Une case d'animation (un œuf) dans le cadre central.
local function playOne(
	parent: Frame,
	index: number,
	total: number,
	eggId: string,
	eggColor: Color3,
	petId: string
)
	local pet = GameData.Pets[petId]
	if not pet then
		return
	end
	local small = total > 3
	local room = parent.Size
	local columns = if small then 5 else total
	if room.X.Offset < room.Y.Offset * 0.8 then
		columns = if small then 2 else 1 -- téléphone tenu debout
	end
	local rows = math.ceil(total / columns)
	-- Écran haut (iPad, téléphone debout) : la case ne s'étire pas, sinon le nom et les rayons
	-- s'éloignent du pet.
	local width, height = room.X.Offset / columns, room.Y.Offset / rows
	local column = (index - 1) % columns + 1
	local row = math.floor((index - 1) / columns) + 1
	local cell = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale((column - 0.5) / columns, (row - 0.5) / rows),
		Size = UDim2.new(0.94 / columns, 0, 0, math.min(height * 0.96, width * 1.25)),
		BackgroundTransparency = 1,
		Parent = parent,
	}) :: Frame
	-- Un peu plus loin et plus haut que l'œuf : son chapeau (sucette, couronne...) tient dans
	-- l'image, même quand il tremble.
	local camera = create("Camera", {
		CFrame = CFrame.lookAt(Vector3.new(0, 1.1, -9.4), Vector3.new(0, 0.45, 0)),
		FieldOfView = 40,
	}) :: Camera
	local viewport = create("ViewportFrame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(1, 0.74),
		BackgroundTransparency = 1,
		ZIndex = 2,
		-- Couleurs franches : avec une lumière ambiante à 200, les œufs paraissaient délavés.
		Ambient = Color3.fromRGB(140, 140, 150),
		LightColor = WHITE,
		LightDirection = Vector3.new(-0.4, -1, 0.6),
		CurrentCamera = camera,
		Parent = cell,
	}, { create("UIAspectRatioConstraint", { AspectRatio = 1 }) }) :: ViewportFrame
	camera.Parent = viewport

	-- Les œufs d'une même éclosion s'ouvrent presque ensemble : un petit décalage les anime.
	task.wait((index - 1) * (if small then 0.03 else 0.06))
	if not cell.Parent then
		return
	end

	-- 1 et 2 : l'œuf tombe, puis trois secousses de plus en plus fortes.
	local rarity = GameData.Rarities[pet.rarity]
	local egg = makeEgg(eggId, eggColor)
	egg.Parent = viewport
	local start = os.clock()
	local cracks = 0
	while cell.Parent and os.clock() - start < OPEN do
		local t = os.clock() - start
		local fall = math.min(1, t / DROP)
		-- Il s'écrase un peu en touchant le sol : on le fait seulement descendre et rebondir.
		local y = (1 - fall) ^ 2 * 5
			+ math.sin(math.clamp((t - DROP) / 0.14, 0, 1) * math.pi) * 0.25
		local tilt = 0
		for number, from in SHAKES do
			local s = (t - from) / 0.2
			if s >= 0 and s <= 1 then
				tilt = math.sin(s * math.pi * 3) * math.rad(5 + 6 * number) * (1 - s * 0.5)
			end
			if s >= 0 and cracks < number then
				cracks = number
				local crackColor = if number == #SHAKES then rarity.color else DARK
				egg:PivotTo(CFrame.new())
				addCrack(egg, CRACKS[number].X, CRACKS[number].Y, CRACKS[number].Z, crackColor)
			end
		end
		-- L'œuf bascule autour de sa base, comme un culbuto.
		egg:PivotTo(CFrame.new(0, y - B, 0) * CFrame.Angles(0, 0, tilt) * CFrame.new(0, B, 0))
		HudKit.redraw(viewport)
		RunService.RenderStepped:Wait()
	end
	egg:Destroy()
	if not cell.Parent then
		return
	end

	-- 3 : la coquille éclate et le pet apparaît.
	if rarity.order >= 3 then
		addRays(cell, rarity.color, small)
	end
	local shards = makeShards(viewport, eggColor, if small then 6 else 10)
	local model = PetFollowController.buildPreview(petId)
	local center = Vector3.zero
	if model then
		model:PivotTo(CFrame.new())
		-- Caméra cadrée sur la taille du pet (le Dominus, grand avec ses pointes, était coupé).
		-- On ramène le pet à la taille de l'œuf, pour que les morceaux de coquille aillent avec.
		local box, size = model:GetBoundingBox()
		local radius = math.max(size.Magnitude / 2, 0.5)
		local distance = radius / math.tan(math.rad(camera.FieldOfView / 2)) * 1.05
		center = box.Position
		camera.CFrame = CFrame.lookAt(center + Vector3.new(0, radius * 0.25, -distance), center)
		for _, shard in shards do
			local k = radius / 2.6
			shard.part.Size *= k
			shard.from = CFrame.new(center + shard.from.Position * k) * shard.from.Rotation
			shard.speed *= k
		end
		model.Parent = viewport
	end
	addLabels(cell, pet, small)
	local born = os.clock()
	while cell.Parent do
		local t = os.clock() - born
		if model then
			-- Il grandit en dépassant un peu, fait un saut, puis se balance : on voit toujours
			-- son visage.
			local grow = math.min(1, t / 0.3)
			local size = 1 + 2.2 * (grow - 1) ^ 3 + 1.2 * (grow - 1) ^ 2
			local jump = math.sin(math.clamp(t / 0.45, 0, 1) * math.pi) * 0.4
			model:ScaleTo(math.max(0.05, size))
			model:PivotTo(
				CFrame.new(0, jump, 0) * CFrame.Angles(0, math.sin(t * 2.4) * math.rad(25), 0)
			)
			HudKit.redraw(viewport)
		end
		if t < 0.75 then
			for _, shard in shards do
				shard.part.CFrame = CFrame.new(shard.speed * t + Vector3.new(0, -9 * t * t, 0))
					* shard.from
					* CFrame.Angles(shard.spin.X * t, shard.spin.Y * t, 0)
				shard.part.Transparency = math.clamp((t - 0.45) / 0.3, 0, 1)
			end
		elseif #shards > 0 then
			for _, shard in shards do
				shard.part:Destroy()
			end
			table.clear(shards)
		end
		RunService.RenderStepped:Wait()
	end
end

local function play(reward: Types.Reward)
	local egg = reward.egg and GameData.getEgg(reward.egg)
	local pets = reward.pets or (if reward.pet then { reward.pet } else {})
	if not egg or #pets == 0 then
		return
	end
	-- Avec Auto Hatch, l'œuf suivant peut arriver un peu avant la fin : il remplace le premier
	-- (avant, son animation était sautée une fois sur deux).
	if finish then
		finish()
	end
	-- Il ne reste que l'œuf à l'écran : HUD, barre d'objets et boutons « Hatch » se cachent.
	HudController.setHatching(true)
	-- Avec Auto Hatch, le bas de l'écran reste libre pour le bouton qui l'éteint.
	local space = HudController.autoHatchSpace()
	local high = (if HudKit.touch then 0.88 else 0.78) + (if space > 0 then 0.08 else 0)
	local camera = Workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local frame = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -space / 2),
		Size = UDim2.fromOffset(
			math.min(view.X * 0.86, 1300),
			math.min(view.Y * high - space, 760)
		),
		BackgroundTransparency = 1,
		Parent = screen,
	}) :: Frame

	-- Fond sombre derrière les œufs.
	local shade = create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(18, 12, 34),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 0,
		Parent = screen,
	}) :: Frame
	TweenService:Create(shade, TweenInfo.new(0.2), { BackgroundTransparency = 0.32 }):Play()

	-- Le meilleur pet du lot donne sa couleur à l'éclair.
	local best = GameData.Rarities[GameData.Pets[pets[1]].rarity]
	for index, petId in pets do
		local info = GameData.Pets[petId]
		local rarity = info and GameData.Rarities[info.rarity]
		if rarity and rarity.order > best.order then
			best = rarity
		end
		task.spawn(playOne, frame, index, #pets, egg.id, egg.color, petId)
	end
	-- Une fissure à chaque secousse, de plus en plus aiguë, puis la coquille saute. Une seule fois
	-- pour tous les œufs du lot.
	for number, from in SHAKES do
		task.delay(from, function()
			if frame.Parent then
				Sfx.play("eggCrack", 0.9 + number * 0.1)
			end
		end)
	end
	-- Éclair au moment où l'œuf s'ouvre (jamais blanc plein écran : il faisait mal aux yeux
	-- avec Auto Hatch).
	task.delay(OPEN, function()
		if not frame.Parent then
			return
		end
		Sfx.play("eggPop")
		if best.order >= 4 then
			Sfx.play("rare")
		end
		local flash = create("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = best.color:Lerp(WHITE, 0.7),
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			ZIndex = 1,
			Parent = screen,
		}) :: Frame
		TweenService:Create(flash, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		task.delay(0.45, function()
			flash:Destroy()
		end)
	end)
	local function clean()
		if finish ~= clean then
			return
		end
		finish = nil
		frame:Destroy()
		TweenService:Create(shade, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
		task.delay(0.2, function()
			shade:Destroy()
		end)
		HudController.setHatching(false)
	end
	finish = clean
	task.delay(TOTAL, clean)
end

function HatchController.start()
	screen = create("ScreenGui", {
		Name = "Eclosion",
		ResetOnSpawn = false,
		DisplayOrder = 20,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	}) :: ScreenGui
	Remotes.RewardGiven.OnClientEvent:Connect(function(reward: Types.Reward)
		if reward.egg then
			play(reward)
		end
	end)
end

return HatchController
