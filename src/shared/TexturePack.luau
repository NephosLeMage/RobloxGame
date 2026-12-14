--!strict
-- Pack de textures du jeu (demande de Nephos : « des textures plus smooth, TOUTES »).
--
-- Les matières de Roblox qui ont une image en relief (herbe, pavés, briques, bois,
-- tissu, roche...) sont remplacées par du plastique lisse : tout le jeu a le même style
-- cartoon propre. On garde seulement les matières déjà lisses ou spéciales : plastique
-- lisse, néon, verre, glace, métal doré (Foil) et champ de force.
--
-- Un seul réglage pour tout le jeu : ENABLED = false remet les textures d'origine.
-- Utilisé par le serveur (TextureSystem, BaseSystem) et le client (pets).

local TexturePack = {}

TexturePack.ENABLED = true

local M = Enum.Material

-- Matières gardées telles quelles.
local KEEP: { [Enum.Material]: boolean } = {
	[M.SmoothPlastic] = true,
	[M.Neon] = true,
	[M.Glass] = true,
	[M.Ice] = true,
	[M.Foil] = true,
	[M.ForceField] = true,
}

-- Remplacements particuliers (sinon : plastique lisse).
local REPLACE: { [Enum.Material]: Enum.Material } = {
	[M.Glacier] = M.Ice, -- la glace reste brillante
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
	local material = TexturePack.material(part.Material)
	if material ~= part.Material then
		part.Material = material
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

return TexturePack
