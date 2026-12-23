--!strict
-- Dangers des mondes de lave : les mares et coulées de lave (tag "Lava") brûlent les
-- joueurs, et chaque volcan (tag "Volcano") crache des boules de lave qui retombent autour.
-- Tout se passe sur le serveur : le client ne peut pas éviter les dégâts en trichant.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))

local LAVA_DAMAGE = 20 -- dégâts par brûlure
local BURN_COOLDOWN = 0.8 -- secondes entre deux brûlures
local BALL_DAMAGE = math.huge -- une boule du volcan tue (demande de Nephos)
local DEADLY_DAMAGE = math.huge -- lave du volcan (attribut "Deadly") : mort directe
local BALL_INTERVAL = 2.5 -- secondes entre deux boules par volcan
local PLAYER_RANGE = 260 -- le volcan ne tire que si un joueur est assez près
local FEET_MARGIN = 1.5 -- tolérance (en studs) au-dessus de la lave pour les pieds

local HazardSystem = {}

-- Clés "faibles" : l'entrée disparaît toute seule quand l'ancien personnage est détruit.
local lastBurn: { [Humanoid]: number } = setmetatable({}, { __mode = "k" }) :: any
local random = Random.new()

-- Toutes les pièces de lave, pour vérifier régulièrement si quelqu'un a les pieds dedans
-- (l'événement Touched ne se déclenche qu'au premier contact : immobile, on ne brûlait plus).
local lavaParts: { Instance } = {}
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include

local function burn(hit: BasePart, damage: number)
	local character = hit.Parent
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	if
		not character
		or not character:IsA("Model")
		or not Players:GetPlayerFromCharacter(character)
	then
		return
	end
	local now = os.clock()
	if lastBurn[humanoid] and now - lastBurn[humanoid] < BURN_COOLDOWN then
		return
	end
	lastBurn[humanoid] = now
	humanoid:TakeDamage(damage)
	-- Petit saut de douleur, pour sortir de la lave.
	local root = (character :: Model):FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.AssemblyLinearVelocity += Vector3.new(0, 40, 0)
	end
	-- Petite flamme sur le joueur.
	local fire = Instance.new("Fire")
	fire.Size = 3
	fire.Heat = 6
	fire.Parent = root or hit
	Debris:AddItem(fire, 1)
end

local function watchLava(part: Instance)
	if part:IsA("BasePart") then
		part.CanTouch = true
		part.CanQuery = true
		part.Touched:Connect(function(hit)
			burn(hit, if part:GetAttribute("Deadly") then DEADLY_DAMAGE else LAVA_DAMAGE)
		end)
		table.insert(lavaParts, part)
		overlap.FilterDescendantsInstances = lavaParts
	end
end

local function unwatchLava(part: Instance)
	local index = table.find(lavaParts, part)
	if index then
		table.remove(lavaParts, index)
		overlap.FilterDescendantsInstances = lavaParts
	end
end

-- Vrai si le point (les pieds) est vraiment dans la pièce de lave, avec sa vraie forme :
-- disque pour les mares (cylindres couchés), rectangle penché pour les coulées.
local function feetInLava(part: BasePart, feet: Vector3): boolean
	local localPos = part.CFrame:PointToObjectSpace(feet)
	local half = part.Size / 2
	if part:IsA("Part") and part.Shape == Enum.PartType.Ball then
		-- Dôme de lave du volcan.
		return localPos.Magnitude <= half.X + FEET_MARGIN
	end
	if part:IsA("Part") and part.Shape == Enum.PartType.Cylinder then
		-- L'axe du cylindre est son X local (ici vertical, car la mare est couchée).
		local radius = math.min(half.Y, half.Z)
		return math.abs(localPos.X) <= half.X + FEET_MARGIN
			and Vector2.new(localPos.Y, localPos.Z).Magnitude <= radius
	end
	return math.abs(localPos.X) <= half.X
		and math.abs(localPos.Y) <= half.Y + FEET_MARGIN
		and math.abs(localPos.Z) <= half.Z
end

-- Toutes les BURN_COOLDOWN secondes : brûle les joueurs qui ont les pieds dans la lave.
local function burnLoop()
	while true do
		task.wait(BURN_COOLDOWN)
		if #lavaParts == 0 then
			continue
		end
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if root and humanoid and humanoid.Health > 0 then
				local feet = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
				local nearby =
					Workspace:GetPartBoundsInBox(CFrame.new(feet), Vector3.new(3, 4, 3), overlap)
				for _, lava in nearby do
					if feetInLava(lava, feet) then
						burn(
							root,
							if lava:GetAttribute("Deadly") then DEADLY_DAMAGE else LAVA_DAMAGE
						)
						break
					end
				end
			end
		end
	end
end

local function playerNear(position: Vector3): boolean
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and (root.Position - position).Magnitude < PLAYER_RANGE then
			return true
		end
	end
	return false
end

-- Une boule de lave lancée depuis le cratère, qui disparaît en touchant le sol.
local function launchBall(crater: BasePart)
	local ball = Instance.new("Part")
	ball.Name = "BouleDeLave"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * 4
	ball.Material = Enum.Material.Neon
	ball.Color = Color3.fromRGB(255, 110, 30)
	ball.CanCollide = false
	ball.CastShadow = false
	ball.Position = crater.Position + Vector3.new(0, 4, 0)
	local angle = random:NextNumber(0, math.pi * 2)
	local speed = random:NextNumber(35, 60)
	ball.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * speed, 90, math.sin(angle) * speed)
	-- Des croûtes de roche noire collées dessus, et une traînée de flammes.
	local kit = Sculpt.new(ball, ball.CFrame, 1, { weld = ball, shadows = false })
	for _, turn in { { 0, 0 }, { 80, 70 }, { 150, 200 }, { 60, 250 }, { 100, 150 } } do
		kit:oval(
			Color3.fromRGB(64, 48, 52),
			2.5,
			0.8,
			2,
			Sculpt.at(0, 0, 0, turn[1], turn[2], 0) * CFrame.new(0, 1.8, 0),
			{ mat = Enum.Material.Slate }
		)
	end
	local fire = Instance.new("Fire")
	fire.Size = 6
	fire.Parent = ball
	ball.Parent = Workspace
	ball:SetNetworkOwner(nil)
	local done = false
	ball.Touched:Connect(function(hit)
		-- Les murs invisibles du bord du monde ne comptent pas (test du 23/12 : une boule sur
		-- trois explosait en l'air, sans rien autour).
		if done or hit.Name == "MurInvisible" or hit:IsDescendantOf(crater.Parent :: Instance) then
			return
		end
		if hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid") then
			burn(hit, BALL_DAMAGE)
		end
		-- Elle explose en touchant quelque chose de solide (le sol, un joueur).
		if hit.CanCollide or (hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid")) then
			done = true
			ball.Anchored = true
			ball.Transparency = 0.5
			Debris:AddItem(ball, 0.3)
		end
	end)
	Debris:AddItem(ball, 8)
end

local function watchVolcano(crater: Instance)
	if not crater:IsA("BasePart") then
		return
	end
	task.spawn(function()
		while crater.Parent do
			task.wait(BALL_INTERVAL + random:NextNumber(-0.5, 0.5))
			if playerNear(crater.Position) then
				launchBall(crater)
			end
		end
	end)
end

function HazardSystem.start()
	for _, part in CollectionService:GetTagged("Lava") do
		watchLava(part)
	end
	CollectionService:GetInstanceAddedSignal("Lava"):Connect(watchLava)
	CollectionService:GetInstanceRemovedSignal("Lava"):Connect(unwatchLava)
	task.spawn(burnLoop)
	for _, crater in CollectionService:GetTagged("Volcano") do
		watchVolcano(crater)
	end
	CollectionService:GetInstanceAddedSignal("Volcano"):Connect(watchVolcano)
end

return HazardSystem
