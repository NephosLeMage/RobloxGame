--!strict
-- Panneaux des coffres gratuits (Group Chest en ville, VIP Chest dans le Jardin VIP) : le
-- nom, ce qu'ils donnent, et chez CE joueur « READY! » ou le temps qu'il reste. Le serveur
-- (FreeChestSystem) pose l'heure de la prochaine ouverture dans l'attribut
-- « FreeChest_<id> » du joueur et vérifie tout à l'ouverture.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FreeChests = require(Shared:WaitForChild("FreeChests"))
local Format = require(Shared:WaitForChild("Format"))

local player = Players.LocalPlayer

local FreeChestController = {}

local DARK = Color3.fromRGB(45, 30, 70)
local GREEN = Color3.fromRGB(120, 255, 140)
local SOFT = Color3.fromRGB(220, 225, 245)

type Board = { name: TextLabel, gift: TextLabel, status: TextLabel }
local boards: { [BillboardGui]: Board } = {}

local function line(parent: Instance, order: number, height: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.95, height)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.LayoutOrder = order
	label.Text = ""
	label.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Color = DARK
	stroke.Thickness = 2
	stroke.Parent = label
	return label
end

local function setup(board: BillboardGui)
	local id = board:GetAttribute("ChestId")
	local info = typeof(id) == "string" and FreeChests.get(id) or nil
	if not info or boards[board] then
		return
	end
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(40, 42, 70)
	frame.BackgroundTransparency = 0.2
	frame.Parent = board
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = info.color
	stroke.Thickness = 3
	stroke.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame
	local name = line(frame, 1, 0.36, Color3.new(1, 1, 1))
	name.Text = info.name
	local gift = line(frame, 2, 0.24, SOFT)
	gift.Text = info.text
	local status = line(frame, 3, 0.3, GREEN)
	boards[board] = { name = name, gift = gift, status = status }
end

local function refresh(board: BillboardGui, entry: Board)
	local id = board:GetAttribute("ChestId")
	local info = typeof(id) == "string" and FreeChests.get(id) or nil
	if not info then
		return
	end
	if info.need == "group" and player:GetAttribute("InGroup") ~= true then
		entry.status.Text = "Join the group to open it!"
		entry.status.TextColor3 = SOFT
		return
	elseif info.need == "vip" and player:GetAttribute("Pass_vipWorld") ~= true then
		entry.status.Text = "VIP only"
		entry.status.TextColor3 = SOFT
		return
	end
	local readyAt = player:GetAttribute(`FreeChest_{info.id}`)
	local left = if typeof(readyAt) == "number" then readyAt - Workspace:GetServerTimeNow() else 0
	if left <= 0 then
		entry.status.Text = "READY! Open it"
		entry.status.TextColor3 = GREEN
	else
		entry.status.Text = `Next in {Format.duration(math.ceil(left))}`
		entry.status.TextColor3 = Color3.fromRGB(255, 215, 70)
	end
end

function FreeChestController.start()
	CollectionService:GetInstanceAddedSignal("FreeChestBoard"):Connect(function(board)
		if board:IsA("BillboardGui") then
			task.defer(setup, board)
		end
	end)
	CollectionService:GetInstanceRemovedSignal("FreeChestBoard"):Connect(function(board)
		if board:IsA("BillboardGui") then
			boards[board] = nil
		end
	end)
	for _, board in CollectionService:GetTagged("FreeChestBoard") do
		if board:IsA("BillboardGui") then
			setup(board)
		end
	end
	task.spawn(function()
		while true do
			for board, entry in boards do
				if board.Parent then
					refresh(board, entry)
				end
			end
			task.wait(1)
		end
	end)
end

return FreeChestController
