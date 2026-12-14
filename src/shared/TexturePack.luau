--!strict
-- Pack de textures du jeu (demande de Nephos : « des textures plus smooth, TOUTES »).
--
-- Les matières de Roblox qui ont une image en relief (herbe, pavés, briques, bois, tissu,
-- roche, papier doré froissé, glace striée...) sont remplacées par des matières lisses :
-- tout le jeu a le même style cartoon propre.
--   - On garde seulement : plastique lisse, néon, verre et champ de force.
--   - La glace devient du verre (lisse et brillant).
--   - Le doré froissé (Foil) devient du plastique lisse qui reflète un peu (toujours doré).
--   - Tout le reste devient du plastique lisse.
--
-- Un seul réglage pour tout le jeu : ENABLED = false remet les textures d'origine.
-- Utilisé par le serveur (TextureSystem, BaseSystem, ChestSystem) et le client
-- (TextureController, pets).

local TexturePack = {}

TexturePack.ENABLED = true

local M = Enum.Material

-- Matières gardées telles quelles (déjà lisses ou effets spéciaux).
local KEEP: { [Enum.Material]: boolean } = {
	[M.SmoothPlastic] = true,
	[M.Neon] = true,
	[M.Glass] = true,
	[M.ForceField] = true,
}

-- Remplacements particuliers (sinon : plastique lisse).
local REPLACE: { [Enum.Material]: Enum.Material } = {
	[M.Glacier] = M.Glass, -- la glace reste brillante, sans les stries
	[M.Ice] = M.Glass,
}

-- Matières métalliques : en plastique lisse, elles gardent un peu de reflet.
local SHINY: { [Enum.Material]: boolean } = {
	[M.Foil] = true,
	[M.Metal] = true,
	[M.DiamondPlate] = true,
	[M.CorrodedMetal] = true,
}

-- La matière à utiliser à la place de `material` avec ce pack.
function TexturePack.material(material: Enum.Material): Enum.Material
	if not TexturePack.ENABLED or KEEP[material] then
		return material
	end
	return REPLACE[material] or M.SmoothPlastic
end

-- Applique le pack à une pièce.
function TexturePack.applyPart(part: BasePart)
	local current = part.Material
	local material = TexturePack.material(current)
	if material ~= current then
		part.Material = material
		if SHINY[current] and part.Reflectance < 0.2 then
			part.Reflectance = 0.2
		end
	end
end

-- Applique le pack à toutes les pièces sous `root`.
function TexturePack.apply(root: Instance)
	if not TexturePack.ENABLED then
		return
	end
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			TexturePack.applyPart(descendant)
		end
	end
end

-- Vrai si la pièce fait partie d'un personnage (avatar d'un joueur, accessoires, outils) :
-- on ne touche jamais aux avatars.
function TexturePack.inCharacter(part: BasePart): boolean
	local Players = game:GetService("Players")
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		if Players:GetPlayerFromCharacter(model) or model:FindFirstChildOfClass("Humanoid") then
			return true
		end
		local parent = model.Parent
		model = if parent then parent:FindFirstAncestorOfClass("Model") else nil
	end
	return false
end

-- Surveille tout ce qui arrive dans `root` (le Workspace) et le passe au pack. On attend la
-- fin de l'image en cours (task.defer) : le code qui vient de créer la pièce a parfois
-- changé sa matière juste après l'avoir posée, et on doit passer APRÈS lui.
function TexturePack.watch(root: Instance)
	if not TexturePack.ENABLED then
		return
	end
	local function check(descendant: Instance)
		if
			descendant:IsA("BasePart")
			and not descendant:IsA("Terrain") -- le terrain a ses propres matières
			and descendant.Parent
			and not TexturePack.inCharacter(descendant)
		then
			TexturePack.applyPart(descendant)
		end
	end
	root.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("BasePart") then
			task.defer(check, descendant)
		end
	end)
	for _, descendant in root:GetDescendants() do
		check(descendant)
	end
end

return TexturePack
