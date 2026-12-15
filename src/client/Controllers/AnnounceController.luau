--!strict
-- Grande bannière en haut de l'écran quand un joueur du serveur obtient un pet
-- Légendaire ou Secret (le serveur envoie le message à tout le monde).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Settings = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Settings"))

local AnnounceController = {}

local SHOW_TIME = 5 -- secondes à l'écran
-- Hauteur de la bannière : sous la barre des mondes, la barre de niveau et le Boost
-- (test du 15/12 : en haut, elle cachait la barre des mondes). Le HUD est plus petit sur tel.
local SHOW_Y = if UserInputService.TouchEnabled then 108 else 215

local banner: TextLabel
local queue: { { text: string, color: Color3 } } = {}
local showing = false

local function build()
	local screen = Instance.new("ScreenGui")
	screen.Name = "Annonces"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 20
	screen.IgnoreGuiInset = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	banner = Instance.new("TextLabel")
	banner.Name = "Banniere"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, -80)
	-- Plus étroite (test du 15/12 : elle touchait les boutons sur les côtés).
	banner.Size = if UserInputService.TouchEnabled
		then UDim2.new(0.45, 0, 0, 40)
		else UDim2.new(0.45, 0, 0, 54)
	banner.BackgroundColor3 = Color3.fromRGB(40, 25, 60)
	banner.BackgroundTransparency = 0.1
	banner.Font = Enum.Font.FredokaOne
	banner.TextScaled = true
	banner.TextColor3 = Color3.new(1, 1, 1)
	banner.Visible = false
	banner.Parent = screen
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = banner
	local stroke = Instance.new("UIStroke")
	stroke.Name = "Contour"
	stroke.Thickness = 4
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = banner
	local textStroke = Instance.new("UIStroke")
	textStroke.Thickness = 2.5
	textStroke.Color = Color3.fromRGB(30, 20, 40)
	textStroke.Parent = banner
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 14)
	padding.PaddingRight = UDim.new(0, 14)
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.Parent = banner
end

local function showNext()
	if showing or #queue == 0 then
		return
	end
	showing = true
	local item = table.remove(queue, 1) :: { text: string, color: Color3 }
	banner.Text = item.text
	local stroke = banner:FindFirstChild("Contour") :: UIStroke
	stroke.Color = item.color
	banner.Visible = true
	banner.Position = UDim2.new(0.5, 0, 0, -80)
	TweenService:Create(
		banner,
		TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = UDim2.new(0.5, 0, 0, SHOW_Y) }
	):Play()
	task.delay(SHOW_TIME, function()
		local out = TweenService:Create(
			banner,
			TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.new(0.5, 0, 0, -80) }
		)
		out:Play()
		out.Completed:Wait()
		banner.Visible = false
		showing = false
		showNext()
	end)
end

function AnnounceController.start()
	build()
	Remotes.Announce.OnClientEvent:Connect(function(text: any, color: any)
		if typeof(text) ~= "string" then
			return
		end
		-- Réglage « Server announcements » coupé.
		if not Settings.get(Players.LocalPlayer, "announcements") then
			return
		end
		table.insert(queue, {
			text = text,
			color = if typeof(color) == "Color3" then color else Color3.fromRGB(255, 200, 60),
		})
		-- Pas plus de 3 annonces en attente.
		while #queue > 3 do
			table.remove(queue, 1)
		end
		showNext()
	end)
end

return AnnounceController
