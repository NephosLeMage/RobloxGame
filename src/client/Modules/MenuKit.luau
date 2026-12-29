--!strict
-- La « boîte à briques » des fenêtres (21/12, demande de Nephos : « rends tous les menus dans
-- le HUD plus aesthetic »). Toutes les fenêtres sont faites avec ces briques : pour changer le
-- style de tous les menus d'un coup, c'est ici. Le HUD a la sienne (HudKit).
--
--   - window   : fenêtre violette, bandeau en dégradé (une couleur par menu) et grosse icône ;
--   - item     : ligne d'une liste (icône, nom, petit texte, bouton à droite) ;
--   - tile     : carte debout dans une grille (image, nom, petit texte, bouton en bas) ;
--   - section, chips, progress, empty : titres, chiffres clés, barres, fenêtre vide.
--
-- Règles : le fond est sombre et calme, la couleur vient du bandeau, des images et des
-- boutons. Les noms ont un contour, les petits textes n'en ont pas (plus faciles à lire).

local HudKit = require(script.Parent:WaitForChild("HudKit"))

local create = HudKit.create
local corner = HudKit.corner
local WHITE = Color3.new(1, 1, 1)

local MenuKit = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

MenuKit.Color = table.freeze({
	ink = HudKit.Color.ink, -- contours
	top = rgb(88, 74, 168), -- fond des fenêtres, en haut
	bottom = rgb(58, 46, 124), -- et en bas
	soft = rgb(222, 215, 246), -- petits textes
	white = WHITE,
	-- Boutons
	green = rgb(84, 212, 102), -- prendre, acheter, équiper
	blue = rgb(74, 156, 255), -- mettre un objet déjà acheté
	red = rgb(255, 88, 104), -- vendre, enlever, fermer
	on = rgb(38, 166, 160), -- déjà porté, déjà à toi (ni à prendre, ni impossible)
	gold = rgb(255, 196, 50), -- MAX, le meilleur choix
	pink = rgb(255, 112, 186),
	purple = rgb(158, 112, 250),
	off = rgb(126, 116, 172), -- impossible pour l'instant
	-- Textes en couleur
	goldText = rgb(255, 220, 96),
	greenText = rgb(142, 244, 140),
})

-- Une couleur (dégradé de gauche à droite) et une icône par menu.
export type Accent = { from: Color3, to: Color3, icon: string }
local function accent(icon: string, from: Color3, to: Color3): Accent
	return { from = from, to = to, icon = icon }
end
MenuKit.Accents = table.freeze({
	shop = accent("shop", rgb(255, 198, 58), rgb(255, 124, 58)),
	pets = accent("pets", rgb(255, 130, 172), rgb(228, 82, 196)),
	upgrades = accent("upgrades", rgb(126, 224, 104), rgb(34, 172, 132)),
	casino = accent("base", rgb(255, 162, 84), rgb(238, 88, 96)),
	index = accent("star", rgb(82, 216, 232), rgb(62, 128, 250)),
	quests = accent("quests", rgb(122, 160, 255), rgb(112, 92, 242)),
	battlepass = accent("trophy", rgb(212, 128, 255), rgb(126, 84, 246)),
	daily = accent("calendar", rgb(255, 146, 118), rgb(240, 74, 132)),
	gifts = accent("gift", rgb(255, 132, 214), rgb(174, 88, 250)),
	wheel = accent("wheel", rgb(255, 108, 184), rgb(255, 142, 78)),
	skins = accent("gem", rgb(130, 196, 255), rgb(138, 108, 250)),
	trails = accent("speed", rgb(92, 228, 204), rgb(48, 156, 240)),
	titles = accent("crown", rgb(255, 216, 88), rgb(242, 148, 40)),
	codes = accent("codes", rgb(108, 226, 172), rgb(28, 164, 172)),
	settings = accent("gear", rgb(158, 172, 220), rgb(100, 108, 176)),
	admin = accent("admin", rgb(255, 122, 122), rgb(206, 48, 84)),
	fuse = accent("boost", rgb(186, 128, 255), rgb(255, 106, 180)),
	temple = accent("crown", rgb(255, 208, 80), rgb(198, 118, 42)),
	rebirth = accent("rebirth", rgb(255, 176, 62), rgb(240, 70, 74)),
	donate = accent("gift", rgb(255, 144, 190), rgb(255, 92, 124)),
	more = accent("more", rgb(148, 162, 255), rgb(128, 98, 236)),
} :: { [string]: Accent })

-- Tailles : tout est un peu plus gros sur téléphone, où l'interface est réduite.
local touch = HudKit.touch
local T = if touch then 1.25 else 1
local function px(size: number): number
	return math.floor(size * T + 0.5)
end
MenuKit.px = px
MenuKit.NAME = px(24) -- hauteur d'une ligne de nom
MenuKit.NOTE = px(17) -- hauteur d'une ligne de petit texte
MenuKit.BUTTON = if touch then 52 else 42 -- hauteur d'un bouton
MenuKit.GAP = 10 -- espace entre deux cartes
MenuKit.ITEM = if touch then 96 else 76 -- hauteur d'une ligne

local OPAQUE = NumberSequence.new(0, 0)

-- Dégradé vertical (de la couleur claire en haut à la couleur foncée en bas).
local function shade(from: Color3, to: Color3, rotation: number?): UIGradient
	return create("UIGradient", {
		Color = ColorSequence.new(from, to),
		Transparency = OPAQUE,
		Rotation = rotation or 90,
	})
end

------------------------------------------------------------------------
-- Textes, icônes, boutons
------------------------------------------------------------------------

-- Texte avec contour sombre : titres, noms, nombres. Max = taille à ne pas dépasser.
-- Stroke = false : sans contour.
function MenuKit.label(props: { [string]: any }): TextLabel
	local base: { [string]: any } = {
		BackgroundTransparency = 1,
		TextColor3 = WHITE,
		Font = HudKit.FONT,
		TextScaled = true,
		TextWrapped = true,
	}
	local stroke, max = true, px(20)
	for key, value in props do
		if key == "Stroke" then
			stroke = value
		elseif key == "Max" then
			max = value
		else
			base[key] = value
		end
	end
	local text = create("TextLabel", base, { HudKit.limit(max) })
	if stroke then
		create("UIStroke", {
			Color = MenuKit.Color.ink,
			Thickness = if touch then 1.5 else 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
			Parent = text,
		})
	end
	return text
end

-- Petit texte d'explication : plus doux, sans contour.
function MenuKit.note(props: { [string]: any }): TextLabel
	local base: { [string]: any } = {
		TextColor3 = MenuKit.Color.soft,
		Stroke = false,
		Max = px(16),
	}
	for key, value in props do
		base[key] = value
	end
	return MenuKit.label(base)
end

-- Icône dessinée en 3D (IconModels).
MenuKit.icon = HudKit.icon
MenuKit.smallIcon = HudKit.smallIcon -- à plat, pour les petites tailles

-- Bouton en relief : bas plus foncé, contour, rebond. Icon = petite icône à gauche du texte
-- (les prix en pièces). Accroche-le par son milieu ou un bord : il grossit sous la souris.
function MenuKit.button(props: { [string]: any }): TextButton
	local base: { [string]: any } = {
		BackgroundColor3 = MenuKit.Color.green,
		TextColor3 = WHITE,
		Font = HudKit.FONT,
		TextScaled = true,
		AutoButtonColor = true,
	}
	local iconName: string? = nil
	local max = px(20)
	for key, value in props do
		if key == "Icon" then
			iconName = value
		elseif key == "Max" then
			max = value
		else
			base[key] = value
		end
	end
	local side = if iconName then px(30) else 8
	local b = create("TextButton", base, {
		corner(14),
		HudKit.border(3),
		HudKit.limit(max),
		create("UIStroke", {
			Color = MenuKit.Color.ink,
			Thickness = if touch then 1.5 else 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		}),
		create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, WHITE),
				ColorSequenceKeypoint.new(0.86, rgb(236, 232, 246)),
				ColorSequenceKeypoint.new(0.87, rgb(176, 168, 204)),
				ColorSequenceKeypoint.new(1, rgb(176, 168, 204)),
			}),
			Rotation = 90,
		}),
		create("UIPadding", {
			PaddingLeft = UDim.new(0, side),
			PaddingRight = UDim.new(0, 8),
			PaddingTop = UDim.new(0, 4),
			PaddingBottom = UDim.new(0, 7),
		}),
	})
	if iconName then
		MenuKit.smallIcon(iconName, {
			Name = "Icone",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 6 - side, 0.5, 0),
			Size = UDim2.fromOffset(px(24), px(24)),
			ZIndex = 2,
			Parent = b,
		})
	end
	HudKit.react(b)
	return b
end

-- Interrupteur ON / OFF.
function MenuKit.switch(on: boolean, props: { [string]: any }): TextButton
	local height = px(34)
	local base: { [string]: any } = {
		Text = "",
		AutoButtonColor = true,
		BackgroundColor3 = if on then MenuKit.Color.green else MenuKit.Color.off,
		Size = UDim2.fromOffset(height * 2, height),
	}
	for key, value in props do
		base[key] = value
	end
	local b = create("TextButton", base, { corner(height), HudKit.border(3) })
	create("Frame", {
		Name = "Rond",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(if on then 0.75 else 0.25, 0, 0.5, 0),
		Size = UDim2.fromOffset(height - 8, height - 8),
		BackgroundColor3 = WHITE,
		ZIndex = 2,
		Parent = b,
	}, { corner(height), shade(WHITE, rgb(214, 208, 232)) })
	MenuKit.label({
		Text = if on then "ON" else "OFF",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(if on then 0.28 else 0.72, 0, 0.5, 0),
		Size = UDim2.new(0.4, 0, 0.5, 0),
		Max = px(14),
		ZIndex = 2,
		Parent = b,
	})
	HudKit.react(b)
	return b
end

------------------------------------------------------------------------
-- Cartes
------------------------------------------------------------------------

-- Fond « verre » d'une carte : un voile blanc très léger, bord clair. glow = bord de cette
-- couleur et fond plus clair (cadeau prêt, objet porté, choix actuel...).
function MenuKit.card(props: { [string]: any }, glow: Color3?, radius: number?): Frame
	local base: { [string]: any } = {
		BackgroundColor3 = WHITE,
		BackgroundTransparency = if glow then 0.76 else 0.88,
	}
	for key, value in props do
		base[key] = value
	end
	return create("Frame", base, {
		corner(radius or 16),
		create("UIStroke", {
			Name = "Bord",
			Color = if glow then glow:Lerp(WHITE, 0.2) else WHITE,
			Transparency = if glow then 0 else 0.8,
			Thickness = if glow then 3 else 1.5,
		}),
	})
end

-- Case colorée derrière une icône ou une image de pet.
function MenuKit.slot(props: { [string]: any }, color: Color3, iconName: string?): Frame
	local base: { [string]: any } = { BackgroundColor3 = color }
	for key, value in props do
		base[key] = value
	end
	local slot = create("Frame", base, {
		corner(14),
		create("UIStroke", { Color = WHITE, Transparency = 0.55, Thickness = 2 }),
		create("UIGradient", {
			Color = ColorSequence.new(WHITE, rgb(190, 180, 220)),
			Transparency = NumberSequence.new(0.05, 0.4),
			Rotation = 90,
		}),
	})
	if iconName and iconName ~= "" then
		MenuKit.icon(iconName, {
			Name = "Icone",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.8, 0.8),
			ZIndex = 2,
			Parent = slot,
		})
	end
	return slot
end

export type ItemInfo = {
	name: string,
	note: string?,
	icon: string?, -- icône de la case de gauche ("" = case vide, à remplir ; nil = pas de case)
	color: Color3?, -- couleur de la case
	nameColor: Color3?,
	height: number?,
	button: number?, -- part de la largeur gardée pour le bouton (0 = pas de bouton)
	glow: Color3?, -- carte colorée (prête, choisie...)
}
export type Item = {
	card: Frame,
	slot: Frame?,
	name: TextLabel,
	left: number, -- où commence le texte (pour ajouter une barre de progression dessous)
}

-- Une ligne : case colorée, nom, petit texte. Le bouton s'ajoute avec MenuKit.action.
function MenuKit.item(list: Instance, order: number, info: ItemInfo): Item
	local height = info.height or MenuKit.ITEM
	local card = MenuKit.card({
		Size = UDim2.new(1, 0, 0, height),
		LayoutOrder = order,
		Parent = list,
	}, info.glow)
	local slot: Frame? = nil
	local left = 16
	local side = MenuKit.ITEM - 20
	if info.icon then
		slot = MenuKit.slot({
			Name = "Case",
			Size = UDim2.fromOffset(side, side),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 10, 0.5, 0),
			Parent = card,
		}, info.color or MenuKit.Color.purple, info.icon)
		left = side + 24
	end
	local room = UDim2.new(1 - (info.button or 0.27), -left - 14, 0, MenuKit.NAME)
	local note = info.note
	local name = MenuKit.label({
		Name = "Nom",
		Text = info.name,
		TextColor3 = info.nameColor or WHITE,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = room,
		Position = if note
			then UDim2.fromOffset(left, 10)
			else UDim2.new(0, left, 0.5, -MenuKit.NAME / 2),
		Parent = card,
	})
	if note then
		MenuKit.note({
			Name = "Texte",
			Text = note,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Size = UDim2.new(
				room.X.Scale,
				room.X.Offset,
				0,
				MenuKit.ITEM - MenuKit.NAME - 10 - 2 - 6
			),
			Position = UDim2.fromOffset(left, 10 + MenuKit.NAME + 2),
			Parent = card,
		})
	end
	return { card = card, slot = slot, name = name, left = left }
end

-- Le bouton à droite d'une ligne.
function MenuKit.action(card: Frame, props: { [string]: any }): TextButton
	local base: { [string]: any } = {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.new(0.25, 0, 0, MenuKit.BUTTON),
		Parent = card,
	}
	for key, value in props do
		base[key] = value
	end
	return MenuKit.button(base)
end

-- Une grille de cartes (columns par rangée), avec la bonne hauteur.
function MenuKit.grid(
	list: Instance,
	order: number,
	count: number,
	columns: number,
	height: number
): Frame
	local gap = MenuKit.GAP
	local rows = math.max(1, math.ceil(count / columns))
	return create("Frame", {
		Name = "Grille",
		Size = UDim2.new(1, 0, 0, rows * height + (rows - 1) * gap),
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Parent = list,
	}, {
		create("UIGridLayout", {
			-- Arrondi vers le bas, et un pixel de moins : Roblox arrondit les largeurs, et sinon la
			-- dernière carte passe à la ligne (test du 21/12 : Index sur grand téléphone et iPad).
			CellSize = UDim2.new(
				1 / columns,
				-math.ceil(gap * (columns - 1) / columns) - 1,
				0,
				height
			),
			CellPadding = UDim2.fromOffset(gap, gap),
			FillDirectionMaxCells = columns,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
end

export type TileInfo = {
	name: string,
	color: Color3, -- couleur de la lumière derrière l'image
	note: string?,
	icon: string?,
	nameColor: Color3?,
	picture: number?, -- hauteur de l'image
	badge: string?, -- petit texte en haut à droite (« x3 », « New »...)
	badgeColor: Color3?,
	glow: Color3?,
}
export type Tile = { card: Frame, picture: Frame }

-- Hauteur d'une carte debout, selon la hauteur de l'image et le nombre de lignes de texte.
function MenuKit.tileHeight(picture: number, lines: number, button: boolean?): number
	return 10
		+ picture
		+ 6
		+ MenuKit.NAME
		+ lines * MenuKit.NOTE
		+ (if button == false then 10 else 8 + MenuKit.BUTTON + 12)
end

-- Petit rond ou petite étiquette dans un coin.
function MenuKit.badge(card: Frame, text: string, color: Color3): TextLabel
	local badge = MenuKit.label({
		Name = "Etiquette",
		Text = text,
		BackgroundTransparency = 0,
		BackgroundColor3 = color,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromOffset(math.max(px(30), px(14 + 9 * #text)), px(24)),
		Max = px(15),
		ZIndex = 6,
		Parent = card,
	})
	corner(9).Parent = badge
	HudKit.border(2.5).Parent = badge
	return badge
end

-- Une carte debout : image dans un halo de couleur, nom, petit texte. Le bouton du bas
-- s'ajoute avec MenuKit.tileAction. Les images de pets se mettent dans `picture`.
function MenuKit.tile(grid: Instance, order: number, info: TileInfo): Tile
	local card = MenuKit.card({ LayoutOrder = order, Parent = grid }, info.glow)
	local height = info.picture or px(76)
	create("Frame", {
		Name = "Halo",
		BackgroundColor3 = info.color,
		Size = UDim2.new(1, 0, 0, height + 34),
		Parent = card,
	}, {
		corner(16),
		create("UIGradient", {
			Color = ColorSequence.new(WHITE, WHITE),
			Transparency = NumberSequence.new(0.3, 1),
			Rotation = 90,
		}),
	})
	local picture = create("Frame", {
		Name = "Image",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(height, height),
		ZIndex = 2,
		Parent = card,
	})
	if info.icon then
		MenuKit.icon(info.icon, {
			Name = "Icone",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.88, 0.88),
			Parent = picture,
		})
	end
	MenuKit.label({
		Name = "Nom",
		Text = info.name,
		TextColor3 = info.nameColor or WHITE,
		Size = UDim2.new(1, -16, 0, MenuKit.NAME),
		Position = UDim2.fromOffset(8, 10 + height + 6),
		ZIndex = 2,
		Parent = card,
	})
	local note = info.note
	if note then
		MenuKit.note({
			Name = "Texte",
			Text = note,
			TextYAlignment = Enum.TextYAlignment.Top,
			Size = UDim2.new(
				1,
				-16,
				1,
				-(10 + height + 6 + MenuKit.NAME + 8 + MenuKit.BUTTON + 12)
			),
			Position = UDim2.fromOffset(8, 10 + height + 6 + MenuKit.NAME),
			ZIndex = 2,
			Parent = card,
		})
	end
	if info.badge then
		MenuKit.badge(card, info.badge, info.badgeColor or MenuKit.Color.purple)
	end
	return { card = card, picture = picture }
end

function MenuKit.tileAction(card: Frame, props: { [string]: any }): TextButton
	local base: { [string]: any } = {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(1, -20, 0, MenuKit.BUTTON),
		ZIndex = 3,
		Parent = card,
	}
	for key, value in props do
		base[key] = value
	end
	return MenuKit.button(base)
end

------------------------------------------------------------------------
-- Titres, chiffres clés, barres, fenêtre vide
------------------------------------------------------------------------

-- Titre d'une partie, avec un petit trait de couleur. detail = texte à droite (« 3/12 »).
function MenuKit.section(
	list: Instance,
	order: number,
	text: string,
	color: Color3,
	detail: string?
): Frame
	local holder = create("Frame", {
		Name = "Titre",
		Size = UDim2.new(1, 0, 0, px(34)),
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Parent = list,
	})
	create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 2, 0.5, 0),
		Size = UDim2.fromOffset(7, px(22)),
		BackgroundColor3 = color,
		Parent = holder,
	}, { corner(4) })
	MenuKit.label({
		Text = text,
		TextXAlignment = Enum.TextXAlignment.Left,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 18, 0.5, 0),
		Size = UDim2.new(if detail then 0.75 else 1, -18, 0, px(26)),
		Max = px(22),
		Parent = holder,
	})
	if detail then
		MenuKit.label({
			Text = detail,
			TextColor3 = color:Lerp(WHITE, 0.35),
			TextXAlignment = Enum.TextXAlignment.Right,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -4, 0.5, 0),
			Size = UDim2.new(0.25, -4, 0, px(22)),
			Max = px(18),
			Parent = holder,
		})
	end
	return holder
end

-- Phrase seule dans une liste.
function MenuKit.line(list: Instance, order: number, text: string, lines: number?): TextLabel
	return MenuKit.note({
		Text = text,
		Size = UDim2.new(1, -8, 0, MenuKit.NOTE * (lines or 1) + 6),
		LayoutOrder = order,
		Parent = list,
	})
end

-- Chiffres clés en haut d'une fenêtre : des pastilles « icône + texte » côte à côte.
function MenuKit.chips(
	list: Instance,
	order: number,
	chips: { { icon: string, text: string, color: Color3? } }
): { TextLabel }
	local holder = create("Frame", {
		Name = "Chiffres",
		Size = UDim2.new(1, 0, 0, px(38)),
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Parent = list,
	})
	local texts = {}
	for index, chip in chips do
		local pill = MenuKit.card({
			Position = UDim2.new((index - 1) / #chips, if index > 1 then 4 else 0, 0, 0),
			Size = UDim2.new(1 / #chips, if #chips > 1 then -6 else 0, 1, 0),
			Parent = holder,
		}, nil, 14)
		MenuKit.smallIcon(chip.icon, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 8, 0.5, 0),
			Size = UDim2.fromOffset(px(26), px(26)),
			Parent = pill,
		})
		texts[index] = MenuKit.label({
			Text = chip.text,
			TextColor3 = chip.color or WHITE,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, px(26) + 14, 0.5, 0),
			Size = UDim2.new(1, -px(26) - 22, 0.8, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			Max = px(17),
			Parent = pill,
		})
	end
	return texts
end

-- Barre de progression (ratio de 0 à 1), avec un texte au milieu si on veut.
function MenuKit.progress(
	props: { [string]: any },
	ratio: number,
	from: Color3,
	to: Color3,
	text: string?
): Frame
	local base: { [string]: any } = {
		Name = "Barre",
		BackgroundColor3 = rgb(34, 24, 66),
		BackgroundTransparency = 0.25,
	}
	for key, value in props do
		base[key] = value
	end
	local bar = create("Frame", base, { corner(20) })
	ratio = math.clamp(ratio, 0, 1)
	if ratio > 0 then
		create("Frame", {
			Name = "Plein",
			BackgroundColor3 = WHITE,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 2, 0.5, 0),
			Size = UDim2.new(math.max(ratio, 0.04), -4, 1, -4),
			Parent = bar,
		}, { corner(20), shade(from, to, 0) })
	end
	if text then
		MenuKit.label({
			Text = text,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -12, 1, -2),
			Max = px(14),
			ZIndex = 3,
			Parent = bar,
		})
	end
	return bar
end

-- Fenêtre sans contenu : une grande icône, une phrase, et quoi faire.
function MenuKit.empty(
	list: Instance,
	order: number,
	iconName: string,
	color: Color3,
	title: string,
	note: string
)
	local holder = create("Frame", {
		Name = "Vide",
		Size = UDim2.new(1, 0, 0, px(208)),
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Parent = list,
	})
	local disc = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 12),
		Size = UDim2.fromOffset(px(112), px(112)),
		BackgroundColor3 = color,
		Parent = holder,
	}, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		create("UIStroke", { Color = WHITE, Transparency = 0.7, Thickness = 3 }),
		create("UIGradient", {
			Color = ColorSequence.new(WHITE, WHITE),
			Transparency = NumberSequence.new(0.25, 0.75),
			Rotation = 90,
		}),
	})
	MenuKit.icon(iconName, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.68, 0.68),
		Parent = disc,
	})
	MenuKit.label({
		Text = title,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, px(112) + 20),
		Size = UDim2.new(1, -20, 0, px(28)),
		Max = px(24),
		Parent = holder,
	})
	MenuKit.note({
		Text = note,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, px(112) + 20 + px(28)),
		Size = UDim2.new(0.86, 0, 0, MenuKit.NOTE * 2),
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = holder,
	})
end

------------------------------------------------------------------------
-- La fenêtre
------------------------------------------------------------------------

-- Fond d'une fenêtre ou d'une carte de gain : ombre, dégradé violet, contour, bord clair.
function MenuKit.surface(parent: Instance, radius: number, tint: Color3?)
	create("Frame", {
		Name = "Ombre",
		Position = UDim2.fromOffset(0, 9),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = rgb(20, 12, 40),
		BackgroundTransparency = 0.6,
		Parent = parent,
	}, { corner(radius) })
	-- Un peu de la couleur du menu dans le fond : chaque fenêtre a son ambiance.
	local top, bottom = MenuKit.Color.top, MenuKit.Color.bottom
	if tint then
		top = top:Lerp(tint, 0.16)
		bottom = bottom:Lerp(tint, 0.06)
	end
	local body = create("Frame", {
		Name = "Fond",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE,
		ZIndex = 2,
		Parent = parent,
	}, { corner(radius), HudKit.border(4), shade(top, bottom) })
	create("Frame", {
		Name = "Lueur",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -8, 1, -8),
		BackgroundTransparency = 1,
		Parent = body,
	}, {
		corner(radius - 4),
		create("UIStroke", { Color = WHITE, Transparency = 0.82, Thickness = 2 }),
	})
end

export type Window = {
	panel: Frame,
	list: ScrollingFrame,
	hint: TextLabel,
	accent: Accent,
}

local HEADER = if touch then 70 else 62

function MenuKit.window(name: string, title: string, parent: Instance, onClose: () -> ()): Window
	local style: Accent = MenuKit.Accents[name] or MenuKit.Accents.more
	local panel = create("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = parent,
	}, {
		create("UISizeConstraint", {
			MinSize = Vector2.new(320, 260),
			MaxSize = Vector2.new(720, 560),
		}),
	})
	MenuKit.surface(panel, 26, style.to)

	-- Bandeau du haut : dégradé du menu, reflet, titre, phrase et croix.
	local header = create("Frame", {
		Name = "Entete",
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.new(1, -24, 0, HEADER),
		BackgroundColor3 = WHITE,
		ZIndex = 4,
		Parent = panel,
	}, { corner(18), HudKit.border(3), shade(style.from, style.to, 12) })
	create("Frame", {
		Name = "Reflet",
		Position = UDim2.fromOffset(6, 5),
		Size = UDim2.new(1, -12, 0.36, 0),
		BackgroundColor3 = WHITE,
		Parent = header,
	}, {
		corner(12),
		create("UIGradient", {
			Color = ColorSequence.new(WHITE, WHITE),
			Transparency = NumberSequence.new(0.68, 0.94),
			Rotation = 90,
		}),
	})
	local left = HEADER + 24
	local close = HEADER - 16
	MenuKit.label({
		Name = "Titre",
		Text = title,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(left, 6),
		Size = UDim2.new(1, -left - close - 20, 0, px(30)),
		Max = px(29),
		ZIndex = 2,
		Parent = header,
	})
	local hint = MenuKit.label({
		Name = "Phrase",
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(left, 6 + px(30)),
		Size = UDim2.new(1, -left - close - 20, 0, HEADER - px(30) - 11),
		Max = px(16),
		ZIndex = 2,
		Parent = header,
	})
	local cross = MenuKit.button({
		Name = "Fermer",
		Text = "X",
		BackgroundColor3 = MenuKit.Color.red,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(close, close),
		Max = px(24),
		ZIndex = 3,
		Parent = header,
	})
	cross.Activated:Connect(function()
		onClose()
	end)

	-- Grosse icône du menu, qui dépasse du bandeau.
	local medal = create("Frame", {
		Name = "Icone",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(12 + HEADER / 2 + 6, 12 + HEADER / 2 - 4),
		Size = UDim2.fromOffset(HEADER + 8, HEADER + 8),
		BackgroundColor3 = WHITE,
		Rotation = -7,
		ZIndex = 5,
		Parent = panel,
	}, {
		corner(22),
		HudKit.border(4),
		shade(style.from:Lerp(WHITE, 0.45), style.to:Lerp(WHITE, 0.12)),
	})
	MenuKit.icon(style.icon, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.82, 0.82),
		Parent = medal,
	})

	local list = create("ScrollingFrame", {
		Name = "Liste",
		Position = UDim2.fromOffset(12, 12 + HEADER + 10),
		Size = UDim2.new(1, -20, 1, -(12 + HEADER + 10 + 12)),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 7,
		ScrollBarImageColor3 = style.from,
		ScrollBarImageTransparency = 0.15,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ZIndex = 3,
		Parent = panel,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, MenuKit.GAP),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		-- De la place pour les contours et la barre de défilement.
		create("UIPadding", {
			PaddingLeft = UDim.new(0, 4),
			PaddingRight = UDim.new(0, 14),
			PaddingTop = UDim.new(0, 4),
			PaddingBottom = UDim.new(0, 12),
		}),
	})
	return { panel = panel, list = list, hint = hint, accent = style }
end

return MenuKit
