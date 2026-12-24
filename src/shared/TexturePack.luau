--!strict
-- Pack de textures du jeu : style « Stud pack V1 » (pack gratuit du Creator Store, demandes
-- de Nephos du 15/12 et du 16/12 : « toutes les textures à 100 % »).
--
-- Chaque pièce devient du plastique avec une des textures du pack (MaterialVariant déclarées
-- dans MaterialService par default.project.json) :
--   - Studs (picots) : herbe, feuillage, et tout ce qui était en plastique ;
--   - StudsSmall (petits picots) : neige, formes rondes et petites pièces ; Universal : terre, roche, sable, marbre... ; Inlet : bois, tuiles ;
--   - StudsBig et UniversalBig : les mêmes en plus grand, pour les sols et les falaises ;
--   - Glue (presque lisse) : tissu, cuir, caoutchouc ; Weld : métaux (avec un peu de reflet).
-- On garde seulement : néon, verre et champ de force. La glace devient du verre.
-- Les pets restent lisses (pour leurs visages), et les nuages aussi (attribut « Lisse »).
--
-- Un seul réglage pour tout le jeu : ENABLED = false remet les textures d'origine.
-- Utilisé par le serveur (TextureSystem, BaseSystem, ChestSystem) et le client
-- (TextureController, pets).

local MaterialService = game:GetService("MaterialService")

local TexturePack = {}

TexturePack.ENABLED = true

-- Grands motifs pour les grandes surfaces (24/12, « améliorer les textures en général ») : sur
-- un sol ou une falaise, des milliers de petits picots faisaient un grain qui scintille de
-- loin. Deux fois plus grands, on les lit bien et la surface est plus calme.
type Big = { name: string, from: string, studs: number }
local BIGS: { Big } = {
	{ name = "StudsBig", from = "Studs", studs = 2 },
	{ name = "UniversalBig", from = "Universal", studs = 4 },
}
local BIG_FROM = 12 -- largeur (studs) à partir de laquelle on prend le grand motif

-- Crée les grands motifs s'ils manquent (ils sont aussi dans default.project.json, mais une
-- place Studio plus ancienne ne les a pas) : une copie du motif normal, étirée. wait = temps
-- laissé au serveur pour les envoyer (côté joueur).
function TexturePack.prepare(wait: number?)
	for _, big in BIGS do
		local found = if wait
			then MaterialService:WaitForChild(big.name, wait)
			else MaterialService:FindFirstChild(big.name)
		local source = MaterialService:FindFirstChild(big.from)
		if not found and source and source:IsA("MaterialVariant") then
			local copy = source:Clone()
			copy.Name = big.name
			copy.StudsPerTile = big.studs
			copy.Parent = MaterialService
		end
	end
end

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

-- Style « Stud pack V1 » (pack gratuit du Creator Store, demande de Nephos du 15/12) : les
-- matières naturelles deviennent du plastique avec une des textures du pack (MaterialVariant
-- créées dans MaterialService par default.project.json) :
--   Studs = herbe et feuillage à picots, Universal = terre et roche, Inlet = bois.
local VARIANTS: { [Enum.Material]: string } = {
	[M.Grass] = "Studs",
	[M.LeafyGrass] = "Studs",
	[M.Ground] = "Universal",
	[M.Mud] = "Universal",
	[M.Sand] = "Universal",
	[M.Sandstone] = "Universal",
	[M.Snow] = "StudsSmall",
	[M.Slate] = "Universal",
	[M.Rock] = "Universal",
	[M.Basalt] = "Universal",
	[M.Pebble] = "Universal",
	[M.Cobblestone] = "Universal",
	[M.Brick] = "Universal",
	[M.Concrete] = "Universal",
	[M.Granite] = "Universal",
	[M.Limestone] = "Universal",
	[M.CrackedLava] = "Universal",
	[M.Asphalt] = "Universal",
	[M.Wood] = "Inlet",
	[M.WoodPlanks] = "Inlet",
	[M.RoofShingles] = "Inlet",
	[M.Fabric] = "Glue",
	-- Ajouts du 16/12 (« toutes les textures à 100 % ») : plus aucune matière sans le pack.
	[M.Marble] = "Universal",
	[M.Pavement] = "Universal",
	[M.Plaster] = "Universal",
	[M.Salt] = "Universal",
	[M.Cardboard] = "Universal",
	[M.ClayRoofTiles] = "Inlet",
	[M.CeramicTiles] = "Inlet",
	[M.Carpet] = "Glue",
	[M.Leather] = "Glue",
	[M.Rubber] = "Glue",
	-- Métaux : soudures du pack, avec un peu de reflet (voir applyPart). Jusqu'au 21/12 ils
	-- avaient la même image que le bois ; comparés côte à côte dans Studio, Weld se lit le mieux.
	[M.Foil] = "Weld",
	[M.Metal] = "Weld",
	[M.DiamondPlate] = "Weld",
	[M.CorrodedMetal] = "Weld",
}
TexturePack.VARIANTS = VARIANTS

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

-- Tout le reste du jeu (bâtiments, arches, socles, décos...) prend aussi les picots
-- du pack (Nephos, 15/12 : « applique-le à tout »). Sauf le néon, le verre, le champ de force,
-- les métaux (dorés, brillants) et les pets (gardés lisses pour leurs visages).
local DEFAULT_VARIANT = "Studs"

-- Un picot fait 1 stud de large (0,5 pour StudsSmall). Sur une pièce trop étroite on n'en voit
-- qu'un bout, comme une tache (contrôle du 21/12 : 6 000 petites pièces, tiges de fleurs, bords
-- de coffres...). On choisit donc la texture selon la taille de la plus grande face.
local SMALL_STUDS_BELOW = 1.5 -- moins large : petits picots
local SMOOTH_BELOW = 0.5 -- encore moins large : lisse

-- Boules, cylindres et ovales (pièce avec un SpecialMesh en sphère).
local function isRound(part: BasePart): boolean
	if not part:IsA("Part") then
		return false
	end
	if part.Shape == Enum.PartType.Ball or part.Shape == Enum.PartType.Cylinder then
		return true
	end
	local mesh = part:FindFirstChildOfClass("SpecialMesh")
	return mesh ~= nil and mesh.MeshType == Enum.MeshType.Sphere
end

-- Largeur de la plus grande face : la dimension du milieu.
local function faceWidth(part: BasePart): number
	local size = part.Size
	return math.max(math.min(size.X, size.Y), math.min(math.max(size.X, size.Y), size.Z))
end

-- Le grand motif pour les grandes pièces, sinon le motif normal.
local function bigger(part: BasePart, variant: string): string
	if faceWidth(part) >= BIG_FROM and not isRound(part) then
		for _, big in BIGS do
			if big.from == variant and MaterialService:FindFirstChild(big.name) then
				return big.name
			end
		end
	end
	return variant
end

-- Les picots qui vont à cette pièce (nil = trop petite, elle reste lisse).
local function studsFor(part: BasePart): string?
	local width = faceWidth(part)
	if width < SMOOTH_BELOW then
		return nil
	end
	-- Les gros picots s'étirent sur une surface ronde (passe du 16/12) : on prend les petits.
	-- Sauf sur les très grosses boules (collines), où les petits font du grain.
	if width < SMALL_STUDS_BELOW or (isRound(part) and width < BIG_FROM) then
		return "StudsSmall"
	end
	return "Studs"
end

-- Met une pièce au style du pack : plastique + texture du pack. Les picots suivent la taille
-- de la pièce (petits, ou aucun sur une pièce très étroite).
function TexturePack.stud(part: BasePart, variant: string)
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if variant == "Studs" or variant == "StudsSmall" then
		local fitted = studsFor(part)
		if not fitted then
			part.Material = Enum.Material.SmoothPlastic
			return
		elseif fitted == "StudsSmall" then
			variant = fitted
		end
	end
	part.Material = Enum.Material.Plastic
	part.MaterialVariant = bigger(part, variant)
end

-- Applique le pack à une pièce. smooth = true : garder lisse (pets).
function TexturePack.applyPart(part: BasePart, smooth: boolean?)
	-- Pièce déjà au style du pack, ou gardée lisse exprès (nuages) : on n'y touche pas.
	if part.MaterialVariant ~= "" or part:GetAttribute("Lisse") == true then
		return
	end
	if not TexturePack.ENABLED then
		return
	end
	local current = part.Material
	local variant = VARIANTS[current]
	-- Pets : lisses, sauf les matières naturelles (rares sur un pet).
	if smooth and (current == M.SmoothPlastic or current == M.Plastic or SHINY[current]) then
		variant = nil
	elseif not variant and (current == M.SmoothPlastic or current == M.Plastic) then
		variant = if part.Transparency < 0.9 then DEFAULT_VARIANT else nil
	end
	if variant == "Studs" then
		variant = studsFor(part)
	end
	if variant then
		TexturePack.stud(part, variant)
		if SHINY[current] and part.Reflectance < 0.2 then
			part.Reflectance = 0.2
		end
		return
	end
	local material = TexturePack.material(current)
	if material ~= current then
		part.Material = material
		if SHINY[current] and part.Reflectance < 0.2 then
			part.Reflectance = 0.2
		end
	end
end

-- Applique le pack à toutes les pièces sous `root`.
function TexturePack.apply(root: Instance, smooth: boolean?)
	if not TexturePack.ENABLED then
		return
	end
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			TexturePack.applyPart(descendant, smooth)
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
			-- Test du 20/12 : un aperçu de pet est posé puis retiré tout de suite (il n'est
			-- plus dans root quand on passe), et les modèles dans un ViewportFrame (panneaux
			-- des œufs) sont des images : on n'y touche pas, ils restent lisses.
			and descendant:IsDescendantOf(root)
			and not descendant:FindFirstAncestorWhichIsA("ViewportFrame")
			and not TexturePack.inCharacter(descendant)
		then
			-- Les pets qui suivent les joueurs restent lisses.
			TexturePack.applyPart(descendant, descendant:FindFirstAncestor("PetsVisuels") ~= nil)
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
