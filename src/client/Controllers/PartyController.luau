--!strict
-- Les fêtes que tout le serveur voit : un anneau de feu et des feux d'artifice autour d'un
-- joueur qui fait un Rebirth, et des feux d'artifice sur la ville au Nouvel An (shared/NewYear).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local NewYear = require(Shared:WaitForChild("NewYear"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Settings = require(Shared:WaitForChild("Settings"))

local Modules = script.Parent.Parent:WaitForChild("Modules")
local Fireworks = require(Modules:WaitForChild("Fireworks"))
local Toast = require(Modules:WaitForChild("Toast"))

local SEE = 400 -- plus loin, on ne dessine pas la fête
local FIRE = {
	Color3.fromRGB(255, 90, 50),
	Color3.fromRGB(255, 160, 50),
	Color3.fromRGB(255, 224, 110),
}

local player = Players.LocalPlayer
local random = Random.new()

local PartyController = {}

local function rootOf(who: Player): BasePart?
	local character = who.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Un anneau de lumière qui s'ouvre au sol.
local function ring(center: Vector3, color: Color3, wait: number)
	task.wait(wait)
	local disc = Instance.new("Part")
	disc.Name = "Anneau"
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.3, 2, 2)
	disc.CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.pi / 2)
	disc.Color = color
	disc.Material = Enum.Material.Neon
	disc.Transparency = 0.25
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.CanTouch = false
	disc.CastShadow = false
	disc.Parent = Workspace
	local tween = TweenService:Create(
		disc,
		TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.3, 34, 34), Transparency = 1 }
	)
	tween:Play()
	tween.Completed:Wait()
	disc:Destroy()
end

local function onReborn(who: Player)
	-- Le joueur vient d'être ramené à sa base : on laisse son personnage arriver.
	task.wait(0.3)
	local root = rootOf(who)
	local camera = Workspace.CurrentCamera
	if not root or not camera then
		return
	end
	local center = root.Position
	if (camera.CFrame.Position - center).Magnitude > SEE then
		return
	end
	for index, color in FIRE do
		-- Chaque anneau un peu plus haut : ils se croisent sans clignoter.
		local y = -2.8 + index * 0.12
		task.spawn(ring, center + Vector3.new(0, y, 0), color, (index - 1) * 0.22)
	end
	for index = 1, 6 do
		local angle = index / 6 * math.pi * 2
		local side = Vector3.new(math.cos(angle), 0, math.sin(angle)) * 14
		local up = Vector3.new(0, random:NextNumber(30, 42), 0)
		local color = FIRE[index % #FIRE + 1]
		task.spawn(Fireworks.launch, center + side, center + side * 1.4 + up, color, 0.5)
		task.wait(0.25)
	end
end

-- Une fusée au hasard au-dessus de la ville.
local function townRocket()
	local angle = random:NextNumber(0, math.pi * 2)
	local radius = random:NextNumber(40, 130)
	local from = Vector3.new(math.cos(angle) * radius, 4, math.sin(angle) * radius)
	local to = from + Vector3.new(random:NextNumber(-12, 12), random:NextNumber(70, 105), 0)
	local color = Fireworks.COLORS[random:NextInteger(1, #Fireworks.COLORS)]
	task.spawn(Fireworks.launch, from, to, color, 1)
end

local function newYear()
	local told = false
	local lastHour = math.floor(Workspace:GetServerTimeNow() / 3600)
	while true do
		task.wait(random:NextNumber(3, 6))
		if not NewYear.isOn() then
			continue
		end
		if not told then
			told = true
			Toast.show(`Happy New Year! Use the code {NewYear.CODE} in More, then Codes.`)
		end
		local hour = math.floor(Workspace:GetServerTimeNow() / 3600)
		local bouquet = hour ~= lastHour -- il est minuit quelque part dans le monde !
		lastHour = hour
		local root = rootOf(player)
		local world = if root then GameData.getZoneAt(root.Position) else nil
		if world and world.index == 0 and Settings.get(player, "weather") then
			for _ = 1, if bouquet then 16 else random:NextInteger(1, 2) do
				townRocket()
				task.wait(0.3)
			end
		end
	end
end

function PartyController.start()
	Remotes.Reborn.OnClientEvent:Connect(function(who: Player)
		if typeof(who) == "Instance" and who:IsA("Player") then
			onReborn(who)
		end
	end)
	-- Le message du Nouvel An attend que le joueur soit bien arrivé.
	task.wait(12)
	newYear()
end

return PartyController
