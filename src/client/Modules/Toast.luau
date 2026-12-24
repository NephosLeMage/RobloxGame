--!strict
-- Les petits messages du jeu (« You need 5K coins », « Safe zone »...). Un seul à la fois, au
-- même endroit : en haut sous la barre des mondes, ou en bas quand une fenêtre ou une offre
-- est ouverte (sinon l'un cacherait l'autre).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local HudKit = require(script.Parent:WaitForChild("HudKit"))

local SHOW_TIME = 3 -- secondes à l'écran
local BACKGROUND = 0.08 -- transparence du fond
local WIDTH = 470
local ONE_LINE = 42 -- lettres qui tiennent sur une ligne

local BOTTOM = UDim2.new(0.5, 0, 1, -24)

local Toast = {}

local holder: Frame? = nil
local scale: UIScale
local message: TextLabel
local token = 0
local windowOpen = false
local offerOpen = false
local hatching = false

local function place(target: Frame)
	-- Pendant l'éclosion, toujours en haut : en bas, il y a le bouton Auto Hatch.
	local low = (windowOpen or offerOpen) and not hatching
	target.AnchorPoint = Vector2.new(0.5, if low then 1 else 0)
	target.Position = if low
		then BOTTOM
		elseif hatching then UDim2.new(0.5, 0, 0, HudKit.topBarY(scale.Scale)) -- au-dessus des pets
		else UDim2.new(0.5, 0, 0, HudKit.underTop(scale.Scale)) -- sous la barre des mondes
end

local function build(): Frame
	-- Au-dessus des fenêtres et de l'éclosion (20) : un message se voit toujours.
	local screen, uiScale = HudKit.screen("Messages", 22, 1.2)
	scale = uiScale
	local frame = HudKit.card({
		Size = UDim2.fromOffset(WIDTH, 40),
		Visible = false,
		Parent = screen,
	}, 20)
	message = HudKit.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -36, 1, -12),
		Text = "",
		Max = 20,
		Parent = frame,
	})
	place(frame)
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	holder = frame
	return frame
end

-- Fond, texte et contour du texte : tous à la même transparence (0 = visible).
local function fade(frame: Frame, hidden: boolean, info: TweenInfo)
	local value = if hidden then 1 else 0
	TweenService:Create(frame, info, { BackgroundTransparency = if hidden then 1 else BACKGROUND })
		:Play()
	TweenService:Create(message, info, { TextTransparency = value }):Play()
	local stroke = message:FindFirstChildOfClass("UIStroke")
	if stroke then
		TweenService:Create(stroke, info, { Transparency = value }):Play()
	end
end

-- Montre un message (couleur du texte : blanc par défaut).
function Toast.show(text: string, color: Color3?)
	local frame = holder or build()
	place(frame) -- la taille de l'écran a pu changer

	token += 1
	local mine = token
	message.Text = text
	-- Un long message tient sur deux lignes : la carte grandit, le texte reste lisible.
	frame.Size = UDim2.fromOffset(WIDTH, if #text > ONE_LINE then 64 else 40)
	message.TextColor3 = color or HudKit.Color.white
	frame.Visible = true
	fade(frame, false, TweenInfo.new(0.08))
	HudKit.pop(frame, 0.8)
	task.delay(SHOW_TIME, function()
		if mine ~= token then
			return
		end
		fade(frame, true, TweenInfo.new(0.3))
		task.wait(0.35)
		if mine == token then
			frame.Visible = false
		end
	end)
end

function Toast.setWindowOpen(open: boolean)
	windowOpen = open
	if holder then
		place(holder)
	end
end

function Toast.setOfferOpen(open: boolean)
	offerOpen = open
	if holder then
		place(holder)
	end
end

function Toast.setHatching(value: boolean)
	hatching = value
	if holder then
		place(holder)
	end
end

function Toast.isOfferOpen(): boolean
	return offerOpen
end

return Toast
