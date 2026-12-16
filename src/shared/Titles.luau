--!strict
-- Titres au-dessus de la tête (demande de Nephos du 16/12 : « des titres qu'on peut acheter
-- au-dessus de sa tête »). Le joueur en porte un seul. On les gagne avec son niveau, on les
-- achète avec des pièces, ou en Robux (Developer Products « title… », gardés pour toujours).

local Titles = {}

export type TitleInfo = {
	id: string,
	text: string,
	color: Color3,
	level: number?, -- titre gagné à ce niveau
	price: number?, -- titre acheté avec des pièces
	product: string?, -- titre acheté en Robux (clé dans Monetization.Products)
	rainbow: boolean?, -- couleurs qui défilent
}

local rgb = Color3.fromRGB

Titles.List = table.freeze({
	{ id = "newbie", text = "Newbie", color = rgb(200, 200, 210), level = 1 },
	{ id = "explorer", text = "Explorer", color = rgb(120, 220, 120), level = 10 },
	{ id = "hunter", text = "Chest Hunter", color = rgb(255, 190, 90), level = 25 },
	{ id = "tamer", text = "Pet Tamer", color = rgb(255, 140, 200), level = 50 },
	{ id = "legend", text = "Legend", color = rgb(255, 215, 60), level = 100 },
	{ id = "rich", text = "Rich", color = rgb(120, 230, 160), price = 100000 },
	{ id = "tycoon", text = "Tycoon", color = rgb(90, 200, 255), price = 50000000 },
	{ id = "billionaire", text = "Billionaire", color = rgb(255, 230, 120), price = 5e9 },
	{ id = "vip", text = "VIP", color = rgb(255, 205, 50), product = "titleVip" },
	{ id = "champion", text = "Champion", color = rgb(255, 90, 90), product = "titleChampion" },
	{
		id = "king",
		text = "Chest King",
		color = rgb(255, 120, 255),
		product = "titleKing",
		rainbow = true,
	},
} :: { TitleInfo })

Titles.DEFAULT = "newbie"

function Titles.get(id: string): TitleInfo?
	for _, title in Titles.List do
		if title.id == id then
			return title
		end
	end
	return nil
end

-- Le titre au produit Robux `productKey`, s'il y en a un.
function Titles.forProduct(productKey: string): TitleInfo?
	for _, title in Titles.List do
		if title.product == productKey then
			return title
		end
	end
	return nil
end

-- Le joueur a-t-il ce titre ? (niveau atteint, ou acheté : dans `owned`)
function Titles.has(title: TitleInfo, level: number, owned: { string }): boolean
	if title.level and level >= title.level then
		return true
	end
	return table.find(owned, title.id) ~= nil
end

return Titles
