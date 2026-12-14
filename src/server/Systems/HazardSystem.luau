--!strict
-- Dangers des mondes de lave : les mares et coulées de lave (tag "Lava") brûlent les
-- joueurs, et chaque volcan (tag "Volcano") crache des boules de lave qui retombent autour.
-- Tout se passe sur le serveur : le client ne peut pas éviter les dégâts en trichant.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local LAVA_DAMAGE = 20 -- dégâts par brûlure
local BURN_COOLDOWN = 0.8 -- secondes entre deux brûlures
local BALL_DAMAGE = 35 -- dégâts d'une boule de lave
local BALL_INTERVAL = 2.5 -- secondes entre deux boules par volcan
local PLAYER_RANGE = 260 -- le volcan ne tire que si un joueur est assez près

local HazardSystem = {}

local lastBurn: { [Humanoid]: number } = {}
local random = Random.new()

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
		part.Touched:Connect(function(hit)
			burn(hit, LAVA_DAMAGE)
		end)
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
	local fire = Instance.new("Fire")
	fire.Size = 6
	fire.Parent = ball
	ball.Parent = Workspace
	ball:SetNetworkOwner(nil)
	local done = false
	ball.Touched:Connect(function(hit)
		if done or hit:IsDescendantOf(crater.Parent :: Instance) then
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
	for _, crater in CollectionService:GetTagged("Volcano") do
		watchVolcano(crater)
	end
	CollectionService:GetInstanceAddedSignal("Volcano"):Connect(watchVolcano)
	Players.PlayerRemoving:Connect(function(player)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			lastBurn[humanoid] = nil
		end
	end)
end

return HazardSystem
