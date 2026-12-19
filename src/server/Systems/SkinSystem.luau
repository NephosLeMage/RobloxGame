--!strict
-- Boutique de skins de maison : achat avec des pièces, et choix du skin porté.
-- Les skins en Robux sont donnés par ShopSystem (Developer Products).
-- BaseSystem repeint la maison selon data.houseSkin.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Format = require(Shared:WaitForChild("Format"))

local DataSystem = require(script.Parent:WaitForChild("DataSystem"))

local SkinSystem = {}

local lastAction: { [Player]: number } = {}

local function onSkinAction(player: Player, action: any, skinId: any)
	if typeof(action) ~= "string" or typeof(skinId) ~= "string" then
		return
	end
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < 0.5 then
		return
	end
	lastAction[player] = now
	local skin = GameData.getHouseSkin(skinId)
	local data = DataSystem.get(player)
	if not skin or not data then
		return
	end
	local owned = table.find(data.skins, skin.id) ~= nil
	if player:GetAttribute("IsAdmin") == true then
		-- Les admins ont tous les skins gratuitement (Robux et admin compris).
		if not owned then
			table.insert(data.skins, skin.id)
		end
		data.houseSkin = skin.id
		DataSystem.replicate(player)
		return
	end
	if skin.adminOnly then
		return -- skin réservé aux admins
	end
	if action == "buy" then
		if owned or skin.product then
			return -- déjà à lui, ou skin Robux (acheté par RequestPurchase)
		end
		if data.coins < skin.price then
			Remotes.Notify:FireClient(player, `You need {Format.number(skin.price)} coins.`)
			Remotes.Offer:FireClient(player, "coins", skin.price - data.coins)
			return
		end
		data.coins -= skin.price
		table.insert(data.skins, skin.id)
		data.houseSkin = skin.id
		Remotes.Notify:FireClient(player, `New house skin: {skin.name}!`)
	elseif action == "equip" then
		if not owned then
			return
		end
		data.houseSkin = skin.id
	end
	DataSystem.replicate(player)
end

function SkinSystem.start()
	Remotes.SkinAction.OnServerEvent:Connect(onSkinAction)
	Players.PlayerRemoving:Connect(function(player)
		lastAction[player] = nil
	end)
end

return SkinSystem
