--!strict
-- Affiche "YOUR BASE" au-dessus de la base du joueur, visible de très loin
-- (même à travers les arbres), pour retrouver son chemin avec un coffre.
-- Cache aussi les invites des établis des autres joueurs.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

local BaseMarkerController = {}

local marker: BillboardGui? = nil

-- Sur sa propre base : on dépose ses coffres. Les établis des autres ne font rien (plus de
-- vol dans la ville depuis le 16/12). Les invites des établis portent l'étiquette
-- "BenchPrompt" (BaseSystem) : pas besoin de fouiller les milliers de pièces des 10 bases.
local function refreshPrompts(bases: Instance)
	for _, prompt in CollectionService:GetTagged("BenchPrompt") do
		if prompt:IsA("ProximityPrompt") then
			local base = prompt:FindFirstAncestorWhichIsA("Model")
			while base and base.Parent ~= bases do
				base = base:FindFirstAncestorWhichIsA("Model")
			end
			local mine = base ~= nil and base:GetAttribute("OwnerUserId") == player.UserId
			-- "Active" = false : établi pas encore débloqué (décidé par le serveur).
			prompt.Enabled = mine and prompt:GetAttribute("Active") ~= false
		end
	end
end

local function refresh()
	local bases = Workspace:FindFirstChild("Bases")
	if not bases then
		return
	end
	refreshPrompts(bases)
	for _, base in bases:GetChildren() do
		if base:IsA("Model") and base:GetAttribute("OwnerUserId") == player.UserId then
			local floor = base.PrimaryPart
			local current = marker
			if floor and (not current or current.Adornee ~= floor) then
				if current then
					current:Destroy()
				end
				local billboard = Instance.new("BillboardGui")
				billboard.Name = "MarqueurBase"
				billboard.Adornee = floor
				billboard.AlwaysOnTop = true
				billboard.Size = UDim2.fromOffset(140, 40)
				billboard.StudsOffset = Vector3.new(0, 18, 0)
				billboard.MaxDistance = math.huge
				local label = Instance.new("TextLabel")
				label.Size = UDim2.fromScale(1, 1)
				label.BackgroundColor3 = Color3.fromRGB(70, 190, 100)
				label.BackgroundTransparency = 0.2
				label.TextColor3 = Color3.new(1, 1, 1)
				label.Font = Enum.Font.FredokaOne
				label.TextScaled = true
				label.Text = "YOUR BASE"
				label.Parent = billboard
				local round = Instance.new("UICorner")
				round.CornerRadius = UDim.new(0, 10)
				round.Parent = label
				billboard.Parent = player:WaitForChild("PlayerGui")
				marker = billboard
			end
			return
		end
	end
end

function BaseMarkerController.start()
	-- La base est attribuée par le serveur juste après l'arrivée : on vérifie régulièrement.
	while true do
		refresh()
		task.wait(0.5)
	end
end

return BaseMarkerController
