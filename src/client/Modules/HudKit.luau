--!strict
-- La « boîte à briques » du HUD (refait de zéro le 21/12, demande de Nephos : « qu'il soit
-- clean »). Tout ce qui reste affiché à l'écran est fait avec ces quelques briques : mêmes
-- couleurs, mêmes arrondis, mêmes tailles, mêmes espaces. Pour changer le style du HUD entier,
-- c'est ici.
--
--   - tile : bouton carré avec son icône, son nom DEDANS et sa pastille rouge ;
--   - card : fond sombre arrondi, pour les infos (pièces, objectif, monde...) ;
--   - text / icon : texte avec contour, icône dessinée en 3D (IconModels).

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local IconFlat = require(script.Parent:WaitForChild("IconFlat"))
local IconModels = require(script.Parent:WaitForChild("IconModels"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))

local HudKit = {}

-- Deux couleurs de boutons, une couleur d'accent, un fond sombre. C'est tout.
HudKit.Color = table.freeze({
	ink = Color3.fromRGB(45, 30, 70), -- contours
	card = Color3.fromRGB(38, 28, 62), -- fond des infos
	blue = Color3.fromRGB(74, 144, 240), -- boutons des menus (comme les fenêtres)
	purple = Color3.fromRGB(146, 104, 240), -- boutons des récompenses
	gold = Color3.fromRGB(255, 184, 46), -- accent : boutique, offre, objectif
	green = Color3.fromRGB(126, 236, 128), -- argent gagné
	red = Color3.fromRGB(255, 78, 88), -- pastilles
	soft = Color3.fromRGB(206, 198, 232), -- texte secondaire
	white = Color3.new(1, 1, 1),
})
HudKit.FONT = Enum.Font.FredokaOne

-- La grille : tout s'aligne dessus.
HudKit.TILE = 72 -- côté d'un bouton
HudKit.GAP = 12 -- espace entre deux éléments
HudKit.MARGIN = 16 -- espace avec le bord de l'écran

-- Téléphone ou tablette (mêmes règles que les fenêtres).
HudKit.touch = UserInputService.TouchEnabled

-- Taille du HUD sur cet écran (1 = écran de 1280 x 720).
function HudKit.scaleFor(max: number?): number
	local camera = Workspace.CurrentCamera
	if not camera then
		return 1
	end
	local size = camera.ViewportSize
	return math.clamp(
		math.min(size.X / 1280, size.Y / 720),
		if HudKit.touch then 0.7 else 0.5,
		max or 1
	)
end

-- Largeur de n boutons côte à côte.
function HudKit.span(count: number): number
	return count * HudKit.TILE + (count - 1) * HudKit.GAP
end

function HudKit.create(className: string, props: { [string]: any }, children: { Instance }?): any
	local instance = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			(instance :: any)[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	if props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end
local create = HudKit.create

function HudKit.corner(radius: number): UICorner
	return create("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function HudKit.border(thickness: number?, color: Color3?): UIStroke
	return create("UIStroke", {
		Name = "Contour",
		Color = color or HudKit.Color.ink,
		-- Un peu plus fin sur téléphone, où tout est plus petit.
		Thickness = (thickness or 3) * (if HudKit.touch then 0.75 else 1),
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

-- Taille maximale des textes : sur un grand écran le HUD est agrandi, mais Roblox garde ces
-- tailles en pixels (test dans Studio du 21/12 : textes trop petits dans de gros boutons).
-- (Pas de table à clés faibles : Luau y oublie les objets Roblox au bout de quelques minutes,
-- et les textes ne changeaient plus de taille. On retire chaque texte quand il est détruit.)
local textLimits: { [UITextSizeConstraint]: { max: number, smallest: number } } = {}

local function limitText(limit: UITextSizeConstraint)
	local info = textLimits[limit]
	local scale = math.max(info.smallest, HudKit.scaleFor(1.2))
	limit.MaxTextSize = math.max(1, math.floor(info.max * scale + 0.5))
end

local function limitFor(max: number, smallest: number?): UITextSizeConstraint
	local limit = create("UITextSizeConstraint", {})
	textLimits[limit] = { max = max, smallest = smallest or 1 }
	limit.Destroying:Connect(function()
		textLimits[limit] = nil
	end)
	limitText(limit)
	return limit
end

-- Pour les fenêtres (MenuKit) : la limite rapetisse aussi sur les petits écrans, et les
-- textes gardent entre eux les mêmes proportions que sur PC.
function HudKit.limit(max: number): UITextSizeConstraint
	return limitFor(max, 0)
end

-- Texte blanc à contour sombre. Max = taille de texte à ne pas dépasser.
function HudKit.text(props: { [string]: any }): TextLabel
	local base: { [string]: any } = {
		BackgroundTransparency = 1,
		TextColor3 = HudKit.Color.white,
		Font = HudKit.FONT,
		TextScaled = true,
	}
	local max = 20
	for key, value in props do
		if key == "Max" then
			max = value
		else
			base[key] = value
		end
	end
	return create("TextLabel", base, {
		create("UIStroke", {
			Color = HudKit.Color.ink,
			Thickness = if HudKit.touch then 1.5 else 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		}),
		limitFor(max),
	})
end

-- Un ViewportFrame (image en 3D) ne se redessine à coup sûr que si sa caméra change : un pet qui
-- danse ou une roue qui tourne peut rester figé. On bouge la caméra d'un cheveu. (L'angle de vue
-- de la caméra doit être un nombre entier.)
function HudKit.redraw(viewport: ViewportFrame)
	local camera = viewport.CurrentCamera
	if camera then
		local view = math.floor(camera.FieldOfView + 0.001)
		camera.FieldOfView = if camera.FieldOfView > view + 0.005 then view else view + 0.01
	end
end

-- Les images 3D toujours affichées sont redessinées à tour de rôle, 4 toutes les 0,15 s : si
-- Roblox en vide une de la mémoire, elle revient toute seule (24/12, Nephos : « des fois les
-- images partent du HUD »).
-- Une image dans une fenêtre fermée ne compte pas : elle sera redessinée quand la fenêtre
-- s'ouvrira (avant, plus de 300 images attendaient leur tour, et une image du HUD ne revenait
-- qu'au bout de 10 secondes).
local kept: { [ViewportFrame]: true } = {}
local keeping = false

local function onScreen(viewport: ViewportFrame): boolean
	local object: Instance? = viewport
	while object do
		if object:IsA("GuiObject") then
			if not object.Visible then
				return false
			end
			if object:IsA("ScrollingFrame") then
				-- Plus haut ou plus bas dans la liste : elle ne se voit pas.
				local top, listTop = viewport.AbsolutePosition.Y, object.AbsolutePosition.Y
				if
					top + viewport.AbsoluteSize.Y < listTop
					or top > listTop + object.AbsoluteSize.Y
				then
					return false
				end
			end
		elseif object:IsA("ScreenGui") then
			return object.Enabled
		end
		object = object.Parent
	end
	return false
end

function HudKit.keepDrawn(viewport: ViewportFrame)
	kept[viewport] = true
	viewport.Destroying:Connect(function()
		kept[viewport] = nil
	end)
	if keeping then
		return
	end
	keeping = true
	task.spawn(function()
		while true do
			local round = table.clone(kept)
			local count = 0
			for one in round do
				if kept[one] and onScreen(one) then
					HudKit.redraw(one)
					count += 1
					if count % 4 == 0 then
						task.wait(0.15)
					end
				end
			end
			task.wait(0.5)
		end
	end)
end

-- Icône dessinée en 3D (voir IconModels). Nom inconnu ou vide = rien ne s'affiche.
function HudKit.icon(name: string, props: { [string]: any }): ViewportFrame
	local icon = IconModels.create(name)
	HudKit.keepDrawn(icon)
	for key, value in props do
		if key ~= "Parent" then
			(icon :: any)[key] = value
		end
	end
	icon.Parent = props.Parent
	return icon
end

-- Change le dessin d'une icône.
HudKit.setIcon = IconModels.show

-- Petite icône (moins de 30 pixels environ) : dessin à plat, aux bords bien nets (IconFlat).
-- Un nom qui n'a pas de dessin à plat garde son image 3D.
function HudKit.smallIcon(name: string, props: { [string]: any }): GuiObject
	if not IconFlat.has(name) then
		return HudKit.icon(name, props)
	end
	local icon = IconFlat.create(name)
	for key, value in props do
		if key ~= "Parent" then
			(icon :: any)[key] = value
		end
	end
	icon.Parent = props.Parent
	return icon
end

HudKit.setSmallIcon = IconFlat.show

-- Fond sombre arrondi, un peu transparent. `outline` : même contour que les boutons (23/12 :
-- sans lui, la carte des pièces paraissait plus petite que les boutons juste en dessous).
function HudKit.card(props: { [string]: any }, radius: number?, outline: number?): Frame
	local base: { [string]: any } = {
		BackgroundColor3 = HudKit.Color.card,
		BackgroundTransparency = 0.18,
	}
	for key, value in props do
		base[key] = value
	end
	local card = create("Frame", base, { HudKit.corner(radius or 18) })
	if outline then
		HudKit.border(outline).Parent = card
	end
	return card
end

-- Le « pop » quand on appuie ou quand quelque chose de nouveau apparaît.
function HudKit.pop(target: GuiObject, from: number?)
	local scale = target:FindFirstChildOfClass("UIScale") or create("UIScale", { Parent = target })
	scale.Scale = from or 0.88
	TweenService:Create(
		scale,
		TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	):Play()
end

-- Fait réagir un bouton : il grossit un peu sous la souris et rebondit au clic.
-- (Le bouton doit être centré dans sa case : AnchorPoint 0.5, sinon il grossit de travers.)
function HudKit.react(target: GuiButton)
	local function hover(size: number)
		local scale = target:FindFirstChildOfClass("UIScale")
			or create("UIScale", { Parent = target })
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = size })
			:Play()
	end
	target.MouseEnter:Connect(function()
		hover(1.06)
	end)
	target.MouseLeave:Connect(function()
		hover(1)
	end)
	target.Activated:Connect(function()
		HudKit.pop(target)
		Sfx.play("click")
	end)
end

-- Bouton carré du HUD.
export type Tile = {
	cell: Frame, -- la case (à placer dans une grille ou une liste)
	button: TextButton,
	setBadge: (count: number, text: string?) -> (), -- 0 = pas de pastille
}

function HudKit.tile(
	info: {
		icon: string?, -- nom dans IconModels
		text: string,
		color: Color3?,
		size: number?,
		order: number?,
		parent: Instance,
		onClick: (() -> ())?,
	}
): Tile
	local size = info.size or HudKit.TILE
	local cell = create("Frame", {
		Name = info.text,
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		LayoutOrder = info.order or 0,
		Parent = info.parent,
	})
	local button = create("TextButton", {
		Text = "",
		AutoButtonColor = true,
		BackgroundColor3 = info.color or HudKit.Color.blue,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Parent = cell,
	}, {
		HudKit.corner(math.floor(size * 0.24)),
		HudKit.border(),
		create("UIGradient", {
			-- Le bas du bouton est plus foncé ; sur le doré, on tire vers l'orange (un gris le
			-- rendait marron).
			Color = ColorSequence.new(
				HudKit.Color.white,
				if info.color == HudKit.Color.gold
					then Color3.fromRGB(255, 200, 150)
					else Color3.fromRGB(208, 204, 226)
			),
			Rotation = 90,
		}),
	})
	HudKit.icon(info.icon or "", {
		Name = "Icone",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.05),
		Size = UDim2.fromScale(0.66, 0.66),
		Parent = button,
	})
	HudKit.text({
		Name = "Nom",
		Text = info.text,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.96),
		Size = UDim2.fromScale(0.92, 0.27),
		Max = math.floor(size * 0.215),
		ZIndex = 2,
		Parent = button,
	})
	local badge = HudKit.text({
		Name = "Pastille",
		Text = "",
		Visible = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -6, 0, 6),
		Size = UDim2.fromOffset(24, 24),
		BackgroundTransparency = 0,
		BackgroundColor3 = HudKit.Color.red,
		Max = 16,
		ZIndex = 5,
		Parent = cell,
	})
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = badge })
	HudKit.border(2.5).Parent = badge
	HudKit.react(button)
	if info.onClick then
		button.Activated:Connect(info.onClick)
	end
	return {
		cell = cell,
		button = button,
		setBadge = function(count: number, text: string?)
			local shown = count > 0
			if shown and not badge.Visible then
				HudKit.pop(badge, 0.3)
			end
			badge.Visible = shown
			badge.Text = text or (if count > 99 then "99" else tostring(count))
		end,
	}
end

-- Hauteur (pour un écran de HudKit.screen) qui place un message tout en haut, au milieu de la
-- barre de Roblox : la seule bande libre quand des pets sortent de leurs œufs.
function HudKit.topBarY(scale: number): number
	local inset = GuiService:GetGuiInset()
	return (6 - inset.Y) / math.max(scale, 0.01)
end

-- Vrai si un bloc de cette largeur (en pixels), centré, tient dans la barre de Roblox sans
-- toucher ses boutons (menu, chat, micro à gauche).
function HudKit.fitsTopBar(width: number): boolean
	local camera = Workspace.CurrentCamera
	if not camera then
		return false
	end
	local free = GuiService.TopbarInset
	local middle = camera.ViewportSize.X / 2
	return free.Height >= 30
		and free.Min.X + 46 <= middle - width / 2 -- 46 : un bouton de plus (HD Admin)
		and free.Max.X >= middle + width / 2
end

-- La barre des mondes et ses pastilles (HudController) : largeur et hauteur.
HudKit.TOP_WIDTH = if HudKit.touch then 420 else 460
HudKit.TOP_HEIGHT = if HudKit.touch then 105 else 113

-- Hauteur (pour un écran de HudKit.screen) où commence la place libre sous la barre des mondes.
function HudKit.underTop(scale: number): number
	local start = if HudKit.fitsTopBar(HudKit.TOP_WIDTH * scale)
		then HudKit.topBarY(scale)
		else HudKit.GAP
	return start + HudKit.TOP_HEIGHT + 10
end

-- Écran du HUD, dessiné pour 1280 x 720 : réduit sur les petits écrans (jamais trop petit
-- pour le doigt sur téléphone) et un peu agrandi sur les grands (`max`).
function HudKit.screen(name: string, order: number, max: number?): (ScreenGui, UIScale)
	local screen = create("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		DisplayOrder = order,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	local scale = create("UIScale", { Parent = screen })
	local function update()
		scale.Scale = HudKit.scaleFor(max)
		for limit in textLimits do
			limitText(limit)
		end
	end
	update()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	end
	return screen, scale
end

return HudKit
