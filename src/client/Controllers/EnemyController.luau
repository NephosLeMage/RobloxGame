--!strict
-- Les ennemis des mondes (EnemySystem, demande de Nephos du 20/12) : chaque joueur a le sien,
-- qui ne poursuit que lui. Ici, on cache les ennemis des AUTRES joueurs : on ne voit que le
-- sien. Le serveur décide de tout le reste (déplacement, coups, coffre qui tombe).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer

local EnemyController = {}

local function isMine(model: Instance): boolean
	return model:GetAttribute("OwnerId") == player.UserId
end

local function hide(item: Instance)
	if item:IsA("BasePart") then
		item.LocalTransparencyModifier = 1
	elseif item:IsA("BillboardGui") or item:IsA("SurfaceGui") then
		item.Enabled = false
	elseif item:IsA("ParticleEmitter") then
		item.Enabled = false
		-- Les étoiles envoyées d'un coup (Emit) passent quand même : on les rend invisibles.
		item.Transparency = NumberSequence.new(1)
	elseif item:IsA("Light") then
		item.Enabled = false
	elseif item:IsA("Highlight") then
		item.Enabled = false
	end
end

local function onEnemy(model: Instance)
	if isMine(model) then
		return
	end
	for _, item in model:GetDescendants() do
		hide(item)
	end
	-- Les pièces qui arrivent après (StreamingEnabled) sont cachées aussi.
	model.DescendantAdded:Connect(hide)
end

function EnemyController.start()
	CollectionService:GetInstanceAddedSignal("Enemy"):Connect(onEnemy)
	for _, model in CollectionService:GetTagged("Enemy") do
		onEnemy(model)
	end
end

return EnemyController
