--!strict
-- Grande bannière en haut de l'écran quand un joueur du serveur obtient un pet
-- Légendaire ou Secret (le serveur envoie le message à tout le monde).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Settings = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Settings"))
local HudController = require(script.Parent:WaitForChild("HudController"))
local UIController = require(script.Parent:WaitForChild("UIController"))
local HudKit = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("HudKit"))
local Toast = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("Toast"))

local AnnounceController = {}

local SHOW_TIME = 5 -- secondes à l'écran
-- Hauteur de la bannière : sous la barre des mondes et les petits messages du HUD (Toast).
-- Même échelle que le HUD (HudKit.screen) : ils ne se touchent sur aucun écran.
local SHOW_UNDER = 70 -- sous le haut du HUD (HudKit.underTop) : la place d'un message
-- Fenêtre ouverte sur PC : juste au-dessus d'elle, pour ne pas cacher son titre.
local WINDOW_Y = 72
local HATCH_WAIT = 3 -- attente maximum, pour ne pas dire le nom du pet avant l'ouverture

local banner: TextLabel
local scale: UIScale
local queue: { { text: string, color: Color3 } } = {}
local showing = false
local onScreen = false -- la bannière est descendue (elle n'est pas en train de partir)
local windowOpen = false
local hatching = false

local function build()
	local screen, uiScale = HudKit.screen("Annonces", 21, 1.2) -- devant l'éclosion (20)
	scale = uiScale
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	banner = Instance.new("TextLabel")
	banner.Name = "Banniere"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, -80)
	-- Plus étroite (test du 15/12 : elle touchait les boutons sur les côtés).
	banner.Size = UDim2.fromOffset(510, 52)
	banner.BackgroundColor3 = Color3.fromRGB(38, 28, 62) -- comme les cartes du HUD
	banner.BackgroundTransparency = 0.08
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
	stroke.Thickness = 3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = banner
	local textStroke = Instance.new("UIStroke")
	textStroke.Thickness = 2
	textStroke.Color = Color3.fromRGB(30, 20, 40)
	textStroke.Parent = banner
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 14)
	padding.PaddingRight = UDim.new(0, 14)
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.Parent = banner
end

-- Descend la bannière à sa place, ou la déplace quand une fenêtre s'ouvre ou se ferme. Sur
-- téléphone, une fenêtre prend toute la hauteur : la bannière se cache.
local function place(info: TweenInfo)
	banner.Visible = not (HudKit.touch and windowOpen)
	TweenService:Create(banner, info, {
		Position = UDim2.new(
			0.5,
			0,
			0,
			if windowOpen
				then WINDOW_Y
				elseif hatching then HudKit.topBarY(scale.Scale)
				else HudKit.underTop(scale.Scale) + SHOW_UNDER
		),
	}):Play()
end

local function showNext()
	if showing or #queue == 0 then
		return
	end
	showing = true
	-- Téléphone : pas la place pour une annonce avec une offre ou une fenêtre, elle attend.
	while HudKit.touch and (windowOpen or Toast.isOfferOpen()) do
		task.wait(1)
	end
	-- « Nephos hatched a SECRET... » arrivait pendant que l'œuf tremblait encore. (Avec Auto
	-- Hatch, les œufs s'enchaînent : on n'attend pas plus de 3 secondes.)
	local waited = 0
	while hatching and waited < HATCH_WAIT do
		waited += task.wait(0.2)
	end
	local item = table.remove(queue, 1) :: { text: string, color: Color3 }
	banner.Text = item.text
	local stroke = banner:FindFirstChild("Contour") :: UIStroke
	stroke.Color = item.color
	banner.Position = UDim2.new(0.5, 0, 0, -80)
	onScreen = true
	place(TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out))
	task.delay(SHOW_TIME, function()
		onScreen = false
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
	HudController.onHatching(function(value: boolean)
		hatching = value
		if onScreen then
			place(TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
		end
	end)
	UIController.onPanelChanged(function(name: string?)
		windowOpen = name ~= nil
		if onScreen then
			place(TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
		end
	end)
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
