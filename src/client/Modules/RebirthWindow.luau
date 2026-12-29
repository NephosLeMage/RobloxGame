--!strict
-- La fenêtre « Rebirth » : ce qu'il faut pour renaître, ce qu'on gagne pour toujours, ce qu'on
-- garde et ce qui repart à zéro. UIController l'ouvre et la redessine ; le serveur vérifie tout
-- (RebirthSystem). Les chiffres viennent de shared/Rebirths.luau.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared:WaitForChild("Format"))
local GameData = require(Shared:WaitForChild("GameData"))
local Rebirths = require(Shared:WaitForChild("Rebirths"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local MenuKit = require(script.Parent:WaitForChild("MenuKit"))

local C = MenuKit.Color
local A = MenuKit.Accents.rebirth
local px = MenuKit.px
local WHITE = Color3.new(1, 1, 1)

local CONFIRM_TIME = 5 -- secondes pour appuyer sur « Sure? »

local RebirthWindow = {}

export type Info = {
	count: number, -- Rebirths déjà faits
	best: number, -- meilleur monde ouvert
	coins: number,
	width: number, -- largeur de la liste
	refresh: () -> (), -- redessine la fenêtre
}

local confirmUntil = 0 -- le 2e appui compte jusqu'à cette heure

-- La grande carte du haut : le prochain Rebirth, la barre et le bouton.
local function hero(list: Instance, info: Info)
	local ready = Rebirths.isReady(info.count, info.best, info.coins)
	local done = info.count >= Rebirths.MAX
	local world = Rebirths.worldNeeded(info.count)
	local price = Rebirths.price(info.count)
	local worldInfo = GameData.getRoadWorld(world)
	local worldOpen = info.best >= world

	local side = px(92)
	local bar = px(22)
	local card = MenuKit.card({
		Size = UDim2.new(1, 0, 0, side + bar + 36),
		LayoutOrder = 0,
		Parent = list,
	}, if ready then A.from else nil)
	MenuKit.slot({
		Name = "Case",
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.fromOffset(side, side),
		Parent = card,
	}, A.from, "rebirth")
	local left = side + 28
	local textWidth = UDim2.new(0.7, -left - 8, 0, 0)
	MenuKit.label({
		Text = if done then "All Rebirths done!" else `Rebirth {info.count + 1}`,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(left, 14),
		Size = textWidth + UDim2.fromOffset(0, px(36)),
		Max = px(30),
		Parent = card,
	})
	MenuKit.note({
		Text = if done
			then "You are a legend."
			elseif ready then "You are ready! Start again, stronger forever."
			elseif not worldOpen then `Open world {world} first: {if worldInfo
				then worldInfo.name
				else "?"}.`
			else `You need {Format.number(price)} coins.`,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(left, 16 + px(36)),
		Size = textWidth + UDim2.fromOffset(0, MenuKit.NOTE * 2 + 4),
		Parent = card,
	})
	-- La barre : les mondes d'abord, puis les pièces quand il faut aussi payer.
	local ratio, text = info.best / world, `World {math.min(info.best, world)}/{world}`
	if done then
		ratio, text = 1, `{info.count}/{Rebirths.MAX}`
	elseif worldOpen and price > 0 then
		ratio = info.coins / price
		text = `{Format.number(math.min(info.coins, price))}/{Format.number(price)}`
	end
	MenuKit.progress({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -12),
		Size = UDim2.new(1, -24, 0, bar),
		Parent = card,
	}, ratio, A.from, A.to, text)
	if done then
		return
	end

	local confirming = ready and os.clock() < confirmUntil
	local action = MenuKit.action(card, {
		Text = if confirming then "Sure?" elseif ready then "Rebirth!" else "Not yet",
		BackgroundColor3 = if confirming then C.red elseif ready then C.gold else C.off,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 12 + (side - px(56)) / 2),
		Size = UDim2.new(0.27, 0, 0, px(56)),
		Max = px(24),
	})
	action.Activated:Connect(function()
		if not ready then
			return
		end
		if os.clock() < confirmUntil then
			confirmUntil = 0
			Remotes.Rebirth:FireServer()
			return
		end
		confirmUntil = os.clock() + CONFIRM_TIME
		local mine = confirmUntil
		info.refresh()
		task.delay(CONFIRM_TIME, function()
			if confirmUntil == mine then
				confirmUntil = 0
				info.refresh()
			end
		end)
	end)
end

-- Les 3 bonus : avant et après le prochain Rebirth.
local function bonuses(list: Instance, info: Info)
	local now = info.count
	local after = math.min(now + 1, Rebirths.MAX)
	local cards = {
		{
			icon = "coins",
			name = "Coins",
			before = `x{Format.multiplier(Rebirths.coinMultiplier(now))}`,
			after = `x{Format.multiplier(Rebirths.coinMultiplier(after))}`,
		},
		{
			icon = "luck",
			name = "Luck",
			before = `+{Rebirths.luck(now)}%`,
			after = `+{Rebirths.luck(after)}%`,
		},
		{
			icon = "speed",
			name = "Speed",
			before = `+{Rebirths.speed(now)}`,
			after = `+{Rebirths.speed(after)}`,
		},
	}
	local picture = px(54)
	local height = 12 + picture + 4 + MenuKit.NAME + px(28) + 10
	local grid = MenuKit.grid(list, 2, #cards, #cards, height)
	for index, entry in cards do
		local card = MenuKit.card({ LayoutOrder = index, Parent = grid })
		MenuKit.icon(entry.icon, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 12),
			Size = UDim2.fromOffset(picture, picture),
			Parent = card,
		})
		MenuKit.label({
			Text = entry.name,
			Position = UDim2.fromOffset(6, 16 + picture),
			Size = UDim2.new(1, -12, 0, MenuKit.NAME),
			Parent = card,
		})
		MenuKit.label({
			Text = if now == after then entry.after else `{entry.before} > {entry.after}`,
			TextColor3 = C.greenText,
			Position = UDim2.fromOffset(6, 16 + picture + MenuKit.NAME),
			Size = UDim2.new(1, -12, 0, px(28)),
			Max = px(22),
			Parent = card,
		})
	end
end

-- Une carte avec un titre et une ligne « icône + texte » par objet.
local function column(
	grid: Instance,
	order: number,
	title: string,
	color: Color3,
	rows: { { icon: string, text: string } }
)
	local card = MenuKit.card({ LayoutOrder = order, Parent = grid }, color)
	MenuKit.label({
		Text = title,
		TextColor3 = color:Lerp(WHITE, 0.35),
		Position = UDim2.fromOffset(10, 8),
		Size = UDim2.new(1, -20, 0, px(28)),
		Max = px(22),
		Parent = card,
	})
	local line = px(32)
	for index, row in rows do
		local y = 8 + px(28) + 6 + (index - 1) * line
		MenuKit.smallIcon(row.icon, {
			Position = UDim2.fromOffset(12, y + px(3)),
			Size = UDim2.fromOffset(px(26), px(26)),
			Parent = card,
		})
		MenuKit.label({
			Text = row.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(12 + px(26) + 10, y),
			Size = UDim2.new(1, -(12 + px(26) + 18), 0, line),
			Max = px(17),
			Stroke = false,
			Parent = card,
		})
	end
end

function RebirthWindow.render(list: Instance, info: Info)
	hero(list, info)
	MenuKit.section(list, 1, "Your bonuses, forever", A.from, `{info.count} done`)
	bonuses(list, info)
	MenuKit.section(list, 3, "What happens?", A.to)
	local keep = {
		{ icon = "pets", text = "Pets and Pet Index" },
		{ icon = "star", text = "Level and titles" },
		{ icon = "base", text = "Base, decos and skins" },
		{ icon = "inventory", text = "Pet Slots and Bag" },
		{ icon = "gem", text = "All Robux items" },
	}
	local lose = {
		{ icon = "coins", text = "Your coins" },
		{ icon = "lock", text = "Your open worlds" },
		{ icon = "upgrades", text = "Your other upgrades" },
		{ icon = "chest", text = "Chests on workbenches" },
		{ icon = "coinBag", text = "Pets sell for less" },
	}
	local height = 8 + px(28) + 6 + #keep * px(32) + 10
	local grid = MenuKit.grid(list, 4, 2, 2, height)
	column(grid, 1, "You keep", C.greenText, keep)
	column(grid, 2, "You restart", Color3.fromRGB(255, 120, 120), lose)
end

return RebirthWindow
