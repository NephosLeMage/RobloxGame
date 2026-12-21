--!strict
-- Affiche les pets équipés de chaque joueur qui le suivent en flottant.
-- C'est purement visuel, donc fait côté client (le serveur indique seulement la liste
-- des pets équipés dans l'attribut "EquippedPets" du joueur).
-- Les pets sont des têtes carrées cartoon faites avec des Parts (aucune image).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData"))
local Icons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Icons"))
local TexturePack = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TexturePack"))
local Settings = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Settings"))

local PetFollowController = {}

-- step : patte qui bouge en marchant ; orbit : décor qui tourne autour du pet (vitesse)
type PetPart = { part: BasePart, offset: CFrame, step: number?, orbit: number? }
type PetVisual = {
	model: Model,
	root: BasePart,
	parts: { PetPart },
	yaw: number, -- direction où regarde le pet (lissée)
	last: Vector3, -- position à l'image précédente (pour savoir s'il avance)
	feet: number, -- distance entre le centre de la tête et le bas des pattes
	width: number, -- largeur à garder libre (pour ne pas coller les pets entre eux)
}

local visuals: { [Player]: { PetVisual } } = {}
local folder: Folder

-- Taille de la tête selon la rareté.
local SIZES = { 1.6, 1.75, 1.95, 2.15, 2.4, 2.7, 2.6 } -- 7 = Dominus (œufs Robux)
local DARK = Color3.fromRGB(35, 25, 45)
local WHITE = Color3.new(1, 1, 1)

-- Petit nombre stable tiré du nom du pet : choisit la forme des oreilles.
local function variantOf(petId: string): number
	local sum = 0
	for i = 1, #petId do
		sum += string.byte(petId, i)
	end
	return sum % 4
end

-- Forme de la tête (et du corps) de chaque pet : pour que les pets ne soient pas tous des
-- cubes de couleurs différentes. Choisie à partir du nom, donc toujours la même.
local HEAD_SHAPES = { "cube", "ball", "egg", "bun" }
local function shapeOf(petId: string): string
	local sum = 0
	for i = 1, #petId do
		sum += string.byte(petId, i) * i
	end
	return HEAD_SHAPES[sum % #HEAD_SHAPES + 1]
end

-- Chaque pet a ses propres signes distinctifs (oreilles, chapeau, motifs...),
-- pour qu'aucun pet ne ressemble à un autre.
local PET_LOOKS: { [string]: { string } } = {
	-- Pets Célestes (16/12) : les plus beaux du jeu.
	aubeceleste = { "halo", "wings", "sunRays", "sparkle" },
	lunaire = { "crownBig", "wings", "orbitRing", "sparkle" },
	solaire = { "fireMane", "wings", "halo", "sparkle" },
	cosmos = { "dragonHorns", "wings", "nebulaSpots", "orbitRing", "sparkle" },
	chiotpass = { "roundEars", "star" },
	lionroyal = { "mane", "star", "sparkle" },
	-- Les 20 Légendaires ajoutés le 15/12 (un par monde).
	bourdonor = { "antennae", "stripes", "wings" },
	cerfaurore = { "smallHorns", "leafCrown", "spots" },
	dauphinou = { "topFin", "sideFins", "bubbles" },
	scarabor = { "shell", "antennae", "sparkle" },
	bisonroc = { "tusks", "fluff", "rockChunks" },
	yetiou = { "fluff", "snowflake", "roundEars" },
	pinglace = { "beak", "iceBody", "icicles" },
	salamousse = { "spikeRow", "sprout", "spots" }, -- sans frogEyes : visage vide (test 15/12)
	fongelin = { "mushroomCap", "glowCap", "sleepy" },
	geodragon = { "dragonHorns", "crystals", "wings" },
	licorbon = { "unicornHorn", "lollipop", "mane" },
	pharaochat = { "nemes", "catEars", "foreheadGem" },
	phenixcendre = { "fireMane", "wings", "smokePuff" },
	golemagma = { "lavaCracks", "rockChunks", "volcanoTop" },
	cometeon = { "cometTail", "star", "sparkle" },
	jaguarou = { "spots", "whiskers", "roundEars" },
	hippocampo = { "topFin", "snout", "bubbles" },
	prismouton = { "fluff", "rainbowHalo", "smallHorns" },
	cyberchat = { "visor", "catEars", "glitch" },
	nebulion = { "mane", "nebulaSpots", "orbitRing" },
	-- Prairie
	gloupi = { "slime", "drip" },
	brindille = { "leafEars", "sprout" },
	pompon = { "roundEars", "pompomTail", "tuft" },
	-- Forêt
	feuillu = { "leafCrown", "spots" },
	noisette = { "catEars", "acorn", "bigTail" },
	hibou = { "owlTufts", "eyeRings", "beak" },
	-- Plage
	crabou = { "eyeStalks", "claws" },
	coquillou = { "shell", "roundEars" },
	dauphy = { "topFin", "sideFins" },
	-- Désert
	scarabee = { "antennae", "stripes" },
	cactou = { "cactusDots", "flowerTop" },
	mirage = { "wings", "sparkle" },
	-- Canyon
	rocaille = { "rockChunks", "sleepy" },
	lezardo = { "spikeRow", "spots" },
	pharaon = { "nemes" },
	-- Neige
	flocon = { "snowflake", "roundEars" },
	pingou = { "faceMask", "beak" },
	yetou = { "fluff", "smallHorns" },
	-- Glacier
	glacon = { "iceBody", "icicles" },
	morsou = { "tusks", "whiskers" },
	aurore = { "wings", "rainbowHalo" },
	-- Marais
	grenouz = { "frogEyes", "spots" },
	libellou = { "wings", "antennae" },
	crocodou = { "snoutTeeth", "spikeRow" },
	-- Champignons
	spora = { "mushroomCap", "spots" },
	morille = { "tallCap" },
	lumicelle = { "glowCap" },
	-- Cristaux
	gemmy = { "foreheadGem", "catEars" },
	prisma = { "crystals" },
	cristallo = { "crystalCrown", "sparkle" },
	-- Bonbons
	sucrette = { "lollipop", "stripes" },
	guimauvo = { "toasted", "roundEars" },
	chocoloup = { "wolfEars", "snout", "drip" },
	-- Ruines
	totemi = { "totemStripes", "feather" },
	golemou = { "runes", "rockChunks" },
	sphinxou = { "nemes", "catEars" },
	-- Cendres
	braisou = { "flame" },
	fumeron = { "smokePuff", "sleepy" },
	magmo = { "lavaCracks" },
	-- Volcan
	dracou = { "dragonHorns", "wings" },
	pyros = { "fireMane" },
	volcanou = { "volcanoTop" },
	-- Étoiles
	cometou = { "cometTail", "star" },
	nebula = { "nebulaSpots", "antennae" },
	solaria = { "sunRays" },
	-- Jungle
	bananou = { "roundEars", "banana" },
	toucana = { "bigBeak", "tuft" },
	jagzy = { "catEars", "spots", "bigTail" },
	-- Récif
	bulle = { "sideFins", "bubbles" },
	octo = { "tentacles" },
	neptuno = { "trident", "topFin" },
	-- Arc-en-ciel
	nuagette = { "cloudPuffs", "rainbowHalo" },
	prismo = { "crystals", "stripes" },
	licorna = { "unicornHorn", "mane" },
	-- Ville néon
	glitchy = { "glitch", "antennae" },
	bytebot = { "visor", "antennae" },
	laserfox = { "wolfEars", "visor", "bigTail" },
	-- Trou noir
	orbit = { "orbitRing" },
	quasar = { "sunRays", "nebulaSpots" },
	singularis = { "orbitRing", "halo", "sparkle" },
	titan = { "crownBig", "orbitRing", "nebulaSpots" },
	-- Jardin céleste et starter pack
	nuageon = { "cloudPuffs" },
	angelo = { "halo", "wings" },
	astralis = { "nebulaSpots", "halo", "star" },
	etoilou = { "star", "sparkle" },
	-- Secrets du début
	roicanyon = { "dragonHorns", "crownBig" },
	fantome = { "iceBody", "crystals" },
	empereur = { "nebulaSpots", "crownBig", "halo" },
	-- Pets exclusifs des coffres (un par monde, et un dans le coffre du Jardin céleste).
	trefloup = { "wolfEars", "leafCrown", "sparkle" },
	moussou = { "leafEars", "spots", "sprout" },
	coquelapin = { "shell", "roundEars" },
	renarddune = { "wolfEars", "bigTail", "sunRays" },
	fauconmesa = { "bigBeak", "feather", "owlTufts" },
	givrelapin = { "roundEars", "snowflake", "fluff" },
	phoqueglace = { "whiskers", "icicles", "sideFins" },
	tritonmarais = { "frogEyes", "spikeRow", "slime" },
	sporechap = { "glowCap", "sleepy" },
	chauvegeode = { "catEars", "crystals", "wings" },
	oursgomme = { "roundEars", "lollipop", "drip" },
	hiboureliq = { "owlTufts", "beak", "runes" },
	chatbraise = { "catEars", "whiskers", "smokePuff" },
	wyrmmagma = { "dragonHorns", "lavaCracks", "flame" },
	renardcomete = { "wolfEars", "cometTail", "star" },
	singeliane = { "roundEars", "banana", "leafCrown" },
	raiecorail = { "sideFins", "tentacles", "bubbles" },
	poneyprisme = { "unicornHorn", "mane", "rainbowHalo" },
	lynxneon = { "catEars", "visor", "glitch" },
	baleinebuleuse = { "topFin", "nebulaSpots", "orbitRing" },
	agneauhalo = { "fluff", "halo", "wings" },
	-- Pets de la roue Robux (Lucky Wheel).
	chatchance = { "catEars", "whiskers", "foreheadGem", "sparkle" },
	dragonjackpot = { "dragonHorns", "wings", "crownBig", "sparkle" },
}

-- Les pets sont des têtes carrées cartoon (aucune image) : gros yeux brillants, joues roses,
-- oreilles, et des décorations selon la rareté (cornes, couronne, aura...).
local function makePet(petId: string, outline: boolean, tier: number?): PetVisual
	local info = GameData.Pets[petId]
	local order = GameData.Rarities[info.rarity].order
	local s = SIZES[order] or 1.6
	local model = Instance.new("Model")
	model.Name = info.name
	local parts: { PetPart } = {}

	local function add(props: { [string]: any }, offset: CFrame): BasePart
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Reflectance = 0.08
		for key, value in props do
			(p :: any)[key] = value
		end
		p.Parent = model
		table.insert(parts, { part = p, offset = offset })
		return p
	end
	-- Rond plat collé sur la face avant (yeux, joues...). La face avant est -Z.
	local function disc(
		diameter: number,
		color: Color3,
		x: number,
		y: number,
		depth: number,
		neon: boolean?
	): BasePart
		return add({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.08, diameter, diameter),
			Color = color,
			Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		}, CFrame.new(x, y, -s / 2 - depth) * CFrame.Angles(0, math.rad(90), 0))
	end

	local isSecret = info.rarity == "Secret" or info.rarity == "Celestial"
	-- Les formes spéciales (chien, télé...) gardent la tête carrée.
	local shape = if info.style then "cube" else shapeOf(petId)
	local head: BasePart
	if shape == "ball" then
		head = add(
			{ Shape = Enum.PartType.Ball, Size = Vector3.one * s * 1.08, Color = info.color },
			CFrame.new()
		)
	elseif shape == "egg" or shape == "bun" then
		-- Ovale (en hauteur) ou petit pain (large et aplati), grâce au maillage "Sphere".
		head = add({
			Size = if shape == "egg"
				then Vector3.new(s, s * 1.2, s)
				else Vector3.new(s * 1.3, s * 0.85, s),
			Color = info.color,
		}, CFrame.new())
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = head
	else
		head = add({ Size = Vector3.one * s, Color = info.color }, CFrame.new())
	end
	-- Bords arrondis : une plaque un peu plus claire sur le dessus (têtes carrées).
	if shape == "cube" and not (info.style == "levy" and Icons.levyFace ~= 0) then
		add(
			{ Size = Vector3.new(s * 0.9, s * 0.08, s * 0.9), Color = info.color:Lerp(WHITE, 0.2) },
			CFrame.new(0, s / 2, 0)
		)
	end

	-- Forme spéciale (chien, télé, masque...) : certaines ont leur propre visage.
	local style = info.style
	local ownFace = style == "tv"
		or style == "cyclops"
		or style == "mask"
		or style == "ghost"
		or style == "levy"
		or style == "dominus"
	local look = PET_LOOKS[petId]
	local hasLook = function(name: string): boolean
		return look ~= nil and table.find(look, name) ~= nil
	end
	ownFace = ownFace or hasLook("frogEyes")
	local noMouth = ownFace
		or style == "dog"
		or style == "chicken"
		or hasLook("snout")
		or hasLook("snoutTeeth")

	-- Les yeux.
	for _, side in (if ownFace then {} else { -1, 1 }) :: { number } do
		local x = side * s * 0.22
		if isSecret then
			-- Yeux lumineux en colère.
			add({
				Size = Vector3.new(s * 0.3, s * 0.12, 0.1),
				Color = Color3.fromRGB(255, 60, 60),
				Material = Enum.Material.Neon,
			}, CFrame.new(x, s * 0.08, -s / 2 - 0.03) * CFrame.Angles(0, 0, math.rad(side * -18)))
		else
			disc(s * 0.36, WHITE, x, s * 0.08, 0.02)
			disc(s * 0.24, DARK, x, s * 0.05, 0.05)
			disc(s * 0.1, WHITE, x - s * 0.045, s * 0.12, 0.08)
			disc(s * 0.05, WHITE, x + s * 0.05, -s * 0.01, 0.08)
			-- Joues roses.
			local cheek =
				disc(s * 0.16, Color3.fromRGB(255, 130, 160), side * s * 0.33, -s * 0.12, 0.02)
			cheek.Transparency = 0.15
		end
	end
	-- Museau clair derrière la bouche (un pet sur deux), pour varier les visages.
	if not noMouth and not isSecret and (#petId % 2 == 0) then
		disc(s * 0.42, info.color:Lerp(WHITE, 0.55), 0, -s * 0.17, 0.005)
	end
	-- La bouche : un petit sourire en U (demande de Nephos du 15/12 : « pets plus beaux »).
	if not noMouth then
		add(
			{ Size = Vector3.new(s * 0.1, s * 0.05, 0.08), Color = DARK },
			CFrame.new(0, -s * 0.19, -s / 2 - 0.02)
		)
		for _, side in { -1, 1 } do
			add(
				{ Size = Vector3.new(s * 0.09, s * 0.05, 0.08), Color = DARK },
				CFrame.new(side * s * 0.075, -s * 0.165, -s / 2 - 0.02)
					* CFrame.Angles(0, 0, math.rad(side * 35))
			)
		end
		-- Petite langue rose un pet sur trois.
		if #petId % 3 == 0 then
			add({
				Size = Vector3.new(s * 0.07, s * 0.06, 0.06),
				Color = Color3.fromRGB(255, 120, 140),
			}, CFrame.new(0, -s * 0.225, -s / 2 - 0.02))
		end
	end
	-- Reflet brillant en haut de la tête (effet cartoon).
	if shape ~= "cube" then
		local shine = add(
			{
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(s * 0.22, s * 0.12, s * 0.22),
				Color = WHITE,
				Transparency = 0.35,
			},
			CFrame.new(
				-s * 0.22,
				s * (if shape == "egg" then 0.46 elseif shape == "bun" then 0.3 else 0.42),
				-s * 0.3
			)
		)
		shine.CastShadow = false
	end

	-- Les oreilles (forme selon le pet).
	local variant = variantOf(petId)
	local earColor = info.color:Lerp(DARK, 0.15)
	for _, side in (if style or look then {} else { -1, 1 }) :: { number } do
		if isSecret then
			-- Piques sombres.
			add(
				{ Size = Vector3.one * s * 0.32, Color = DARK },
				CFrame.new(side * s * 0.3, s * 0.5, 0) * CFrame.Angles(0, 0, math.rad(45))
			)
			add(
				{ Size = Vector3.one * s * 0.22, Color = DARK },
				CFrame.new(side * s * 0.05, s * 0.55, 0) * CFrame.Angles(0, 0, math.rad(45))
			)
		elseif variant == 0 then
			-- Oreilles de chat (cubes tournés, à moitié dans la tête), intérieur rose.
			add(
				{ Size = Vector3.new(s * 0.3, s * 0.3, s * 0.15), Color = earColor },
				CFrame.new(side * s * 0.3, s * 0.5, 0) * CFrame.Angles(0, 0, math.rad(45))
			)
			add({
				Size = Vector3.new(s * 0.17, s * 0.17, 0.05),
				Color = Color3.fromRGB(255, 160, 185),
			}, CFrame.new(side * s * 0.3, s * 0.52, -s * 0.09) * CFrame.Angles(
				0,
				0,
				math.rad(45)
			))
		elseif variant == 1 then
			add(
				{ Shape = Enum.PartType.Ball, Size = Vector3.one * s * 0.38, Color = earColor },
				CFrame.new(side * s * 0.42, s * 0.45, 0)
			)
		elseif variant == 2 then
			-- Grandes oreilles de lapin, intérieur rose.
			add(
				{ Size = Vector3.new(s * 0.18, s * 0.6, s * 0.12), Color = earColor },
				CFrame.new(side * s * 0.22, s * 0.75, 0) * CFrame.Angles(0, 0, math.rad(side * -10))
			)
			add(
				{
					Size = Vector3.new(s * 0.09, s * 0.42, 0.05),
					Color = Color3.fromRGB(255, 160, 185),
				},
				CFrame.new(side * s * 0.22, s * 0.75, -s * 0.07)
					* CFrame.Angles(0, 0, math.rad(side * -10))
			)
		else
			-- Antenne avec une boule.
			if side == 1 then
				add(
					{ Size = Vector3.new(0.08, s * 0.4, 0.08), Color = DARK },
					CFrame.new(0, s * 0.7, 0)
				)
				add({
					Shape = Enum.PartType.Ball,
					Size = Vector3.one * s * 0.2,
					Color = Color3.fromRGB(255, 220, 80),
					Material = Enum.Material.Neon,
				}, CFrame.new(0, s * 0.92, 0))
			end
		end
	end

	-- Décorations selon la rareté (ou selon la forme spéciale).
	-- Couronne dorée (pets Légendaires, et le chien roi).
	local function crown()
		local gold = Color3.fromRGB(255, 205, 50)
		add(
			{ Size = Vector3.new(s * 0.6, s * 0.12, s * 0.6), Color = gold, Reflectance = 0.3 },
			CFrame.new(0, s * 0.58, 0)
		)
		for i = 0, 3 do
			local angle = i * math.pi / 2
			add(
				{ Size = Vector3.one * s * 0.14, Color = gold, Reflectance = 0.3 },
				CFrame.new(math.cos(angle) * s * 0.25, s * 0.7, math.sin(angle) * s * 0.25)
					* CFrame.Angles(0, angle, math.rad(45))
			)
		end
		add({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * s * 0.12,
			Color = Color3.fromRGB(255, 60, 90),
			Material = Enum.Material.Neon,
		}, CFrame.new(0, s * 0.6, -s * 0.31))
	end

	-- Les formes spéciales (idées de Nephos, dessinées à notre façon avec des Parts).
	local function ball(diameter: number, color: Color3, offset: CFrame, neon: boolean?): BasePart
		return add({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * diameter,
			Color = color,
			Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		}, offset)
	end
	local front = -s / 2
	local function decorate(kind: string)
		if kind == "dog" then
			-- Chien roi : oreilles tombantes, museau, truffe et couronne.
			for _, side in { -1, 1 } do
				add(
					{
						Size = Vector3.new(s * 0.16, s * 0.55, s * 0.36),
						Color = info.color:Lerp(DARK, 0.35),
					},
					CFrame.new(side * s * 0.56, s * 0.12, 0)
						* CFrame.Angles(0, 0, math.rad(side * 12))
				)
			end
			add({
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(s * 0.25, s * 0.4, s * 0.4),
				Color = info.color:Lerp(WHITE, 0.55),
			}, CFrame.new(0, -s * 0.18, front - s * 0.1) * CFrame.Angles(0, math.rad(90), 0))
			ball(s * 0.16, DARK, CFrame.new(0, -s * 0.1, front - s * 0.22))
			add({
				Size = Vector3.new(s * 0.12, s * 0.14, 0.05),
				Color = Color3.fromRGB(255, 110, 140),
			}, CFrame.new(0, -s * 0.36, front - s * 0.18))
			crown()
		elseif kind == "chicken" then
			-- Poule en chocolat géante : crête rouge, bec, barbillon, ailes et nappage.
			local red = Color3.fromRGB(230, 40, 50)
			for i = -1, 1 do
				ball(
					s * (0.3 - math.abs(i) * 0.06),
					red,
					CFrame.new(0, s * 0.58 + (1 - math.abs(i)) * s * 0.06, i * s * 0.17)
				)
			end
			add(
				{ Size = Vector3.one * s * 0.22, Color = Color3.fromRGB(255, 165, 30) },
				CFrame.new(0, -s * 0.12, front - s * 0.02) * CFrame.Angles(math.rad(45), 0, 0)
			)
			ball(s * 0.16, red, CFrame.new(0, -s * 0.3, front - s * 0.04))
			for _, side in { -1, 1 } do
				add(
					{
						Size = Vector3.new(s * 0.12, s * 0.45, s * 0.6),
						Color = info.color:Lerp(DARK, 0.25),
					},
					CFrame.new(side * s * 0.54, -s * 0.05, s * 0.05)
						* CFrame.Angles(math.rad(-15), 0, math.rad(side * -15))
				)
			end
			-- Coulures de chocolat plus clair sur le dessus.
			local drip = info.color:Lerp(WHITE, 0.25)
			add(
				{ Size = Vector3.new(s * 1.02, s * 0.1, s * 1.02), Color = drip },
				CFrame.new(0, s * 0.45, 0)
			)
			for _, x in { -0.3, 0.05, 0.32 } do
				add({
					Size = Vector3.new(s * 0.12, s * (0.2 + math.abs(x) * 0.4), 0.06),
					Color = drip,
				}, CFrame.new(x * s, s * (0.35 - math.abs(x) * 0.2), front - 0.03))
			end
		elseif kind == "basket" then
			-- Panier de printemps : tressage, anse, œufs colorés et oreilles de lapin.
			local weave = info.color:Lerp(Color3.fromRGB(150, 90, 40), 0.55)
			for _, y in { -0.38, -0.25, 0.3, 0.42 } do
				add(
					{ Size = Vector3.new(s * 1.03, s * 0.05, s * 1.03), Color = weave },
					CFrame.new(0, y * s, 0)
				)
			end
			for i = 0, 6 do
				local a = math.rad(i * 30)
				add(
					{ Size = Vector3.new(s * 0.12, s * 0.12, s * 0.12), Color = weave },
					CFrame.new(math.cos(a) * s * 0.42, s * 0.55 + math.sin(a) * s * 0.42, 0)
				)
			end
			local colors = {
				Color3.fromRGB(255, 120, 180),
				Color3.fromRGB(120, 210, 255),
				Color3.fromRGB(255, 230, 90),
			}
			for i, color in colors do
				ball(s * 0.26, color, CFrame.new((i - 2) * s * 0.26, s * 0.55, (i % 2) * s * 0.1))
			end
			for _, side in { -1, 1 } do
				add(
					{ Size = Vector3.new(s * 0.16, s * 0.5, s * 0.1), Color = WHITE },
					CFrame.new(side * s * 0.38, s * 0.62, s * 0.3)
						* CFrame.Angles(0, 0, math.rad(side * -20))
				)
			end
		elseif kind == "ghost" then
			-- Seigneur fantôme : corps transparent, yeux lumineux, bas ondulé.
			for _, item in parts do
				-- Pas de Neon ici : avec le Bloom, le corps devenait tout blanc.
				item.part.Transparency = 0.5
				item.part.Material = Enum.Material.Glass
			end
			local glow = Color3.fromRGB(40, 255, 200)
			for _, side in { -1, 1 } do
				add({
					Size = Vector3.new(s * 0.22, s * 0.3, 0.08),
					Color = glow,
					Material = Enum.Material.Neon,
				}, CFrame.new(side * s * 0.2, s * 0.08, front - 0.03))
			end
			add(
				{ Size = Vector3.new(s * 0.36, s * 0.16, 0.08), Color = DARK },
				CFrame.new(0, -s * 0.2, front - 0.03)
			)
			for i = -1, 2 do
				local b = ball(s * 0.36, info.color, CFrame.new((i - 0.5) * s * 0.3, -s * 0.55, 0))
				b.Transparency = 0.5
				b.Material = Enum.Material.Glass
			end
			ball(s * 0.18, glow, CFrame.new(0, s * 0.7, 0), true)
		elseif kind == "dominus" then
			-- Dominus (œufs Robux, 21/12) : capuche-casque sombre de la couleur du pet, visage
			-- noir avec deux yeux lumineux, trois pointes sur le dessus et deux ailerons.
			-- Dessiné à notre façon avec des Parts.
			local color = info.color
			local dark = color:Lerp(DARK, 0.55)
			local glow = color:Lerp(WHITE, 0.45)
			local special = petId == "dominusdore" or petId == "dominusrobux"
			-- Capuche : un peu plus grande que la tête, ouverte devant.
			local hood = add({
				Size = Vector3.new(s * 1.12, s * 1.1, s * 0.9),
				Color = color,
				Reflectance = if special then 0.35 else 0.15,
			}, CFrame.new(0, s * 0.04, s * 0.1))
			if special then
				hood.Material = Enum.Material.Metal
			end
			-- Visage noir dans la capuche.
			add(
				{ Size = Vector3.new(s * 0.82, s * 0.78, 0.1), Color = Color3.fromRGB(15, 10, 20) },
				CFrame.new(0, -s * 0.02, front - 0.04)
			)
			-- Bord de la capuche (plus foncé) autour du visage.
			add(
				{ Size = Vector3.new(s * 1.12, s * 0.14, s * 0.12), Color = dark },
				CFrame.new(0, s * 0.45, front - 0.02)
			)
			for _, side in { -1, 1 } do
				add(
					{ Size = Vector3.new(s * 0.14, s * 0.92, s * 0.12), Color = dark },
					CFrame.new(side * s * 0.49, -s * 0.02, front - 0.02)
				)
				-- Yeux lumineux en fente.
				add(
					{
						Size = Vector3.new(s * 0.22, s * 0.09, 0.06),
						Color = glow,
						Material = Enum.Material.Neon,
					},
					CFrame.new(side * s * 0.17, s * 0.06, front - 0.1)
						* CFrame.Angles(0, 0, math.rad(side * -12))
				)
				-- Ailerons sur les côtés.
				add(
					{
						Size = Vector3.new(s * 0.1, s * 0.6, s * 0.5),
						Color = dark,
					},
					CFrame.new(side * s * 0.62, s * 0.3, s * 0.15)
						* CFrame.Angles(0, 0, math.rad(side * -25))
				)
				add(
					{
						Size = Vector3.new(s * 0.05, s * 0.4, s * 0.06),
						Color = glow,
						Material = Enum.Material.Neon,
					},
					CFrame.new(side * s * 0.67, s * 0.36, -s * 0.05)
						* CFrame.Angles(0, 0, math.rad(side * -25))
				)
			end
			-- Trois pointes sur le dessus (celle du milieu plus haute), bout lumineux.
			for i = -1, 1 do
				local h = if i == 0 then 0.55 else 0.38
				add(
					{ Size = Vector3.new(s * 0.16, s * h, s * 0.16), Color = dark },
					CFrame.new(i * s * 0.3, s * (0.55 + h / 2), s * 0.1)
						* CFrame.Angles(0, 0, math.rad(i * -15))
				)
				ball(s * 0.14, glow, CFrame.new(i * s * 0.36, s * (0.58 + h), s * 0.1), true)
			end
			-- Gemme au front.
			add({
				Size = Vector3.one * s * 0.16,
				Color = glow,
				Material = Enum.Material.Neon,
			}, CFrame.new(0, s * 0.33, front - 0.08) * CFrame.Angles(0, 0, math.rad(45)))
			-- Aura : tous les Dominus fument un peu ; les deux plus rares ont une aura de
			-- flammes et des anneaux qui tournent.
			local smoke = Instance.new("ParticleEmitter")
			smoke.Color = ColorSequence.new(glow, color)
			smoke.LightEmission = 0.6
			smoke.Rate = if special then 18 else 8
			smoke.Lifetime = NumberRange.new(0.8, 1.4)
			smoke.Speed = NumberRange.new(0.5, 1.2)
			smoke.SpreadAngle = Vector2.new(25, 25)
			smoke.EmissionDirection = Enum.NormalId.Top
			smoke.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, s * 0.25),
				NumberSequenceKeypoint.new(1, 0),
			})
			smoke.Transparency = NumberSequence.new(0.3, 1)
			smoke.Parent = hood
			if special then
				-- Deux anneaux de petits cubes lumineux qui tournent (un disque plein coupait
				-- le visage, contrôle du 21/12).
				for k = 1, 2 do
					local radius = s * (0.95 + k * 0.2)
					local tilt = CFrame.Angles(math.rad(k * 30 - 45), 0, 0)
					for i = 0, 9 do
						local a = i / 10 * math.pi * 2
						add(
							{
								Size = Vector3.one * s * 0.1,
								Color = glow,
								Material = Enum.Material.Neon,
							},
							tilt
								* CFrame.new(math.cos(a) * radius, 0, math.sin(a) * radius)
								* CFrame.Angles(math.rad(45), 0, math.rad(45))
						)
						parts[#parts].orbit = if k == 1 then 1.2 else -1.6
					end
				end
				local light = Instance.new("PointLight")
				light.Color = glow
				light.Range = 9
				light.Brightness = 1.2
				light.Parent = hood
			end
		elseif kind == "mask" then
			-- Masque de démon (feu, glace ou néant selon la couleur) : cornes, yeux et crocs.
			local element = info.color
			add(
				{ Size = Vector3.new(s * 0.92, s * 0.92, 0.12), Color = element:Lerp(DARK, 0.6) },
				CFrame.new(0, 0, front - 0.06)
			)
			for _, side in { -1, 1 } do
				add(
					{
						Size = Vector3.new(s * 0.32, s * 0.1, 0.06),
						Color = element:Lerp(WHITE, 0.4),
						Material = Enum.Material.Neon,
					},
					CFrame.new(side * s * 0.2, s * 0.1, front - 0.14)
						* CFrame.Angles(0, 0, math.rad(side * -20))
				)
				add(
					{ Size = Vector3.new(s * 0.1, s * 0.14, 0.06), Color = WHITE },
					CFrame.new(side * s * 0.12, -s * 0.24, front - 0.14)
						* CFrame.Angles(0, 0, math.rad(45))
				)
				-- Cornes courbes en deux morceaux.
				add(
					{ Size = Vector3.new(s * 0.16, s * 0.4, s * 0.16), Color = element },
					CFrame.new(side * s * 0.4, s * 0.62, 0)
						* CFrame.Angles(0, 0, math.rad(side * -25))
				)
				add(
					{
						Size = Vector3.new(s * 0.1, s * 0.3, s * 0.1),
						Color = element:Lerp(WHITE, 0.3),
						Material = Enum.Material.Neon,
					},
					CFrame.new(side * s * 0.38, s * 0.92, 0)
						* CFrame.Angles(0, 0, math.rad(side * 25))
				)
			end
			local flames = Instance.new("ParticleEmitter")
			flames.Color = ColorSequence.new(element:Lerp(WHITE, 0.3), element)
			flames.Texture = "rbxasset://textures/particles/fire_main.dds"
			flames.LightEmission = 0.5
			flames.LightInfluence = 0
			flames.Brightness = 3
			flames.SpreadAngle = Vector2.new(12, 12)
			flames.Rate = 30
			flames.Lifetime = NumberRange.new(0.4, 0.8)
			flames.Speed = NumberRange.new(1, 2)
			flames.EmissionDirection = Enum.NormalId.Top
			flames.Size = NumberSequence.new(1.6, 0.4)
			flames.Transparency = NumberSequence.new(0.2, 1)
			-- Les flammes partent du dessus de la tête (entre les cornes), pas devant le visage.
			local top = Instance.new("Attachment")
			top.Position = Vector3.new(0, head.Size.Y / 2, 0)
			top.Parent = head
			flames.Parent = top
		elseif kind == "heart" then
			-- Cœur de cristal : un gros cœur brillant sur la tête.
			local pink = Color3.fromRGB(255, 80, 170)
			local y = s * 0.85
			for _, side in { -1, 1 } do
				ball(s * 0.42, pink, CFrame.new(side * s * 0.15, y, 0), true)
			end
			add({
				Size = Vector3.one * s * 0.42,
				Color = pink,
				Material = Enum.Material.Neon,
			}, CFrame.new(0, y - s * 0.16, 0) * CFrame.Angles(0, 0, math.rad(45)))
			ball(s * 0.12, WHITE, CFrame.new(-s * 0.15, y + s * 0.08, -s * 0.18), true)
			head.Reflectance = 0.25
		elseif kind == "tv" then
			-- Vieille télé : écran avec barres de couleur, petit visage et antenne en V.
			add(
				{ Size = Vector3.new(s * 0.82, s * 0.66, 0.08), Color = DARK },
				CFrame.new(-s * 0.04, s * 0.04, front - 0.03)
			)
			local bars = {
				Color3.fromRGB(255, 255, 255),
				Color3.fromRGB(255, 230, 60),
				Color3.fromRGB(60, 230, 255),
				Color3.fromRGB(80, 230, 90),
				Color3.fromRGB(255, 70, 200),
				Color3.fromRGB(255, 60, 60),
			}
			for i, color in bars do
				local bar = add({
					Size = Vector3.new(s * 0.12, s * 0.56, 0.04),
					Color = color,
					Material = Enum.Material.Neon,
				}, CFrame.new(-s * 0.04 + (i - 3.5) * s * 0.125, s * 0.04, front - 0.08))
				bar.Transparency = 0.35
			end
			for _, side in { -1, 1 } do
				add(
					{ Size = Vector3.new(s * 0.1, s * 0.14, 0.04), Color = DARK },
					CFrame.new(side * s * 0.16 - s * 0.04, s * 0.12, front - 0.11)
				)
				add(
					{ Size = Vector3.new(0.08, s * 0.55, 0.08), Color = DARK },
					CFrame.new(side * s * 0.16, s * 0.72, 0)
						* CFrame.Angles(0, 0, math.rad(side * -30))
				)
				ball(
					s * 0.12,
					Color3.fromRGB(255, 60, 60),
					CFrame.new(side * s * 0.3, s * 0.96, 0),
					true
				)
			end
			add(
				{ Size = Vector3.new(s * 0.22, s * 0.05, 0.04), Color = DARK },
				CFrame.new(-s * 0.04, -s * 0.08, front - 0.11)
			)
			-- Boutons sur le côté droit.
			for i = 0, 1 do
				ball(
					s * 0.12,
					Color3.fromRGB(255, 200, 60),
					CFrame.new(s * 0.42, s * (0.15 - i * 0.25), front - 0.02)
				)
			end
		elseif kind == "levy" and Icons.levyFace ~= 0 then
			-- Avec l'image envoyée sur Roblox : un simple cube avec l'image sur chaque face.
			for _, face in Enum.NormalId:GetEnumItems() do
				local decal = Instance.new("Decal")
				decal.Texture = `rbxassetid://{Icons.levyFace}`
				decal.Face = face
				decal.Parent = head
			end
			head.Color = Color3.new(1, 1, 1)
		elseif kind == "levy" then
			-- Pet troll : cheveux noirs, lunettes, gros yeux ronds, moustache et barbichette.
			local hair = Color3.fromRGB(30, 25, 25)
			add(
				{ Size = Vector3.new(s * 1.04, s * 0.2, s * 1.04), Color = hair },
				CFrame.new(0, s * 0.45, 0)
			)
			add(
				{ Size = Vector3.new(s * 1.04, s * 0.35, s * 0.25), Color = hair },
				CFrame.new(0, s * 0.35, s * 0.4)
			)
			for _, side in { -1, 1 } do
				add(
					{ Size = Vector3.new(s * 0.06, s * 0.3, s * 1.04), Color = hair },
					CFrame.new(side * s * 0.5, s * 0.3, 0)
				)
				-- Gros yeux ronds écarquillés.
				disc(s * 0.3, WHITE, side * s * 0.2, s * 0.1, 0.02)
				disc(s * 0.1, DARK, side * s * 0.2, s * 0.1, 0.05)
				-- Monture de lunettes (carré gris autour de chaque œil).
				local frame = Color3.fromRGB(150, 150, 160)
				for _, dy in { -0.17, 0.17 } do
					add(
						{ Size = Vector3.new(s * 0.38, s * 0.03, 0.04), Color = frame },
						CFrame.new(side * s * 0.2, s * (0.1 + dy), front - 0.07)
					)
				end
				for _, dx in { -0.19, 0.19 } do
					add(
						{ Size = Vector3.new(s * 0.03, s * 0.37, 0.04), Color = frame },
						CFrame.new(side * s * 0.2 + dx * s, s * 0.1, front - 0.07)
					)
				end
				-- Petites oreilles.
				add({
					Size = Vector3.new(s * 0.08, s * 0.2, s * 0.15),
					Color = info.color:Lerp(DARK, 0.1),
				}, CFrame.new(side * s * 0.53, s * 0.05, 0))
			end
			add({
				Size = Vector3.new(s * 0.12, s * 0.03, 0.04),
				Color = Color3.fromRGB(150, 150, 160),
			}, CFrame.new(0, s * 0.12, front - 0.07))
			-- Moustache et barbichette.
			add(
				{ Size = Vector3.new(s * 0.36, s * 0.07, 0.05), Color = hair },
				CFrame.new(0, -s * 0.18, front - 0.03)
			)
			add(
				{ Size = Vector3.new(s * 0.26, s * 0.2, 0.06), Color = hair },
				CFrame.new(0, -s * 0.38, front - 0.03)
			)
			-- Capuche du sweat rouge derrière la tête.
			add({
				Size = Vector3.new(s * 0.9, s * 0.5, s * 0.2),
				Color = Color3.fromRGB(190, 20, 30),
			}, CFrame.new(0, -s * 0.35, s * 0.55))
		elseif kind == "cyclops" then
			-- Robot à un œil : gros œil rouge cerclé, boulons et antenne.
			disc(s * 0.66, Color3.fromRGB(90, 95, 110), 0, s * 0.06, 0.02)
			disc(s * 0.54, WHITE, 0, s * 0.06, 0.05)
			disc(s * 0.32, Color3.fromRGB(255, 40, 40), 0, s * 0.06, 0.08, true)
			disc(s * 0.12, DARK, 0, s * 0.06, 0.11)
			disc(s * 0.08, WHITE, -s * 0.08, s * 0.14, 0.14)
			add(
				{ Size = Vector3.new(s * 0.4, s * 0.08, 0.06), Color = DARK },
				CFrame.new(0, -s * 0.33, front - 0.03)
			)
			for _, side in { -1, 1 } do
				add({
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(s * 0.16, s * 0.24, s * 0.24),
					Color = Color3.fromRGB(90, 95, 110),
				}, CFrame.new(side * s * 0.55, 0, 0))
				for _, y in { -0.35, 0.35 } do
					ball(
						s * 0.1,
						Color3.fromRGB(255, 200, 60),
						CFrame.new(side * s * 0.36, y * s, front - 0.02)
					)
				end
			end
			add(
				{ Size = Vector3.new(0.08, s * 0.35, 0.08), Color = DARK },
				CFrame.new(0, s * 0.68, 0)
			)
			ball(s * 0.18, Color3.fromRGB(255, 40, 40), CFrame.new(0, s * 0.88, 0), true)
		end
	end

	-- Les signes distinctifs de chaque pet (voir PET_LOOKS).
	local light = info.color:Lerp(WHITE, 0.45)
	local dark = info.color:Lerp(DARK, 0.35)
	-- Matière de la peau du pet (fourrure, pierre, métal...) : textures intégrées à Roblox.
	local skin: Enum.Material? = nil
	local SKINS: { [string]: Enum.Material } = {
		fluff = Enum.Material.Fabric,
		tuft = Enum.Material.Fabric,
		pompomTail = Enum.Material.Fabric,
		bigTail = Enum.Material.Fabric,
		mane = Enum.Material.Fabric,
		wolfEars = Enum.Material.Fabric,
		catEars = Enum.Material.Fabric,
		roundEars = Enum.Material.Fabric,
		cloudPuffs = Enum.Material.Fabric,
		rockChunks = Enum.Material.Slate,
		runes = Enum.Material.Slate,
		totemStripes = Enum.Material.Wood,
		tallCap = Enum.Material.Wood,
		visor = Enum.Material.Metal,
		glitch = Enum.Material.Metal,
		lavaCracks = Enum.Material.Basalt,
		volcanoTop = Enum.Material.Basalt,
		shell = Enum.Material.Marble,
		foreheadGem = Enum.Material.Marble,
		nemes = Enum.Material.Sandstone,
		spikeRow = Enum.Material.Pebble,
		snoutTeeth = Enum.Material.Pebble,
		cactusDots = Enum.Material.Grass,
		leafCrown = Enum.Material.LeafyGrass,
	}
	local function feature(name: string)
		local top = s / 2
		skin = skin or SKINS[name]
		if name == "slime" then
			head.Transparency = 0.15
			head.Reflectance = 0.25
		elseif name == "drip" then
			for _, x in { -0.3, 0.1, 0.35 } do
				add({
					Size = Vector3.new(s * 0.14, s * (0.25 + math.abs(x) * 0.3), 0.06),
					Color = light,
				}, CFrame.new(x * s, top - s * 0.12, front - 0.03))
			end
			add(
				{ Size = Vector3.new(s * 1.02, s * 0.1, s * 1.02), Color = light },
				CFrame.new(0, top - 0.02, 0)
			)
		elseif name == "leafEars" or name == "leafCrown" then
			local count = if name == "leafCrown" then 5 else 2
			for k = 1, count do
				local x = if count == 2 then (k - 1.5) * s * 0.7 else (k - 3) * s * 0.2
				local lean = if count == 2 then (k - 1.5) * -60 else (k - 3) * -15
				add(
					{
						Size = Vector3.new(s * 0.22, s * 0.45, s * 0.08),
						Color = Color3.fromRGB(90, 200, 80),
					},
					CFrame.new(x, top + s * 0.18, 0)
						* CFrame.Angles(0, 0, math.rad(lean))
						* CFrame.Angles(0, math.rad(45), 0)
				)
			end
		elseif name == "sprout" then
			add(
				{ Size = Vector3.new(0.08, s * 0.3, 0.08), Color = Color3.fromRGB(80, 170, 60) },
				CFrame.new(0, top + s * 0.15, 0)
			)
			for _, side in { -1, 1 } do
				ball(
					s * 0.18,
					Color3.fromRGB(110, 220, 90),
					CFrame.new(side * s * 0.09, top + s * 0.3, 0)
				)
			end
		elseif name == "roundEars" then
			for _, side in { -1, 1 } do
				ball(s * 0.36, dark, CFrame.new(side * s * 0.4, top, 0))
				disc(s * 0.2, light, side * s * 0.4, top, -s * 0.33)
			end
		elseif name == "catEars" or name == "wolfEars" then
			local h = if name == "wolfEars" then 0.45 else 0.3
			for _, side in { -1, 1 } do
				add(
					{ Size = Vector3.new(s * 0.28, s * h, s * 0.14), Color = dark },
					CFrame.new(side * s * 0.3, top + s * h * 0.3, 0)
						* CFrame.Angles(0, 0, math.rad(side * -15))
				)
				add(
					{
						Size = Vector3.new(s * 0.14, s * h * 0.6, 0.05),
						Color = Color3.fromRGB(255, 160, 180),
					},
					CFrame.new(side * s * 0.3, top + s * h * 0.3, -s * 0.08)
						* CFrame.Angles(0, 0, math.rad(side * -15))
				)
			end
		elseif name == "pompomTail" or name == "bigTail" then
			local d = if name == "bigTail" then 0.6 else 0.45
			ball(s * d, light, CFrame.new(0, -s * 0.35, s * 0.6))
		elseif name == "tuft" or name == "fluff" then
			for k = -1, 1 do
				ball(
					s * (if name == "fluff" then 0.4 else 0.25),
					light,
					CFrame.new(k * s * 0.18, top + s * 0.05, -s * 0.1 + math.abs(k) * 0.1)
				)
			end
		elseif name == "acorn" then
			ball(s * 0.32, Color3.fromRGB(190, 130, 60), CFrame.new(s * 0.15, top + s * 0.2, 0))
			add({
				Size = Vector3.new(s * 0.36, s * 0.1, s * 0.36),
				Color = Color3.fromRGB(110, 70, 40),
			}, CFrame.new(s * 0.15, top + s * 0.33, 0))
		elseif name == "owlTufts" then
			for _, side in { -1, 1 } do
				add(
					{ Size = Vector3.new(s * 0.14, s * 0.4, s * 0.14), Color = dark },
					CFrame.new(side * s * 0.38, top + s * 0.1, 0)
						* CFrame.Angles(0, 0, math.rad(side * -30))
				)
			end
		elseif name == "eyeRings" then
			for _, side in { -1, 1 } do
				disc(s * 0.46, light, side * s * 0.22, s * 0.08, 0.005)
			end
		elseif name == "beak" then
			add(
				{ Size = Vector3.one * s * 0.18, Color = Color3.fromRGB(255, 170, 40) },
				CFrame.new(0, -s * 0.12, front - 0.02) * CFrame.Angles(math.rad(45), 0, 0)
			)
		elseif name == "eyeStalks" then
			for _, side in { -1, 1 } do
				add(
					{ Size = Vector3.new(0.1, s * 0.35, 0.1), Color = dark },
					CFrame.new(side * s * 0.22, top + s * 0.15, -s * 0.2)
				)
				ball(s * 0.2, WHITE, CFrame.new(side * s * 0.22, top + s * 0.35, -s * 0.2))
				ball(s * 0.1, DARK, CFrame.new(side * s * 0.22, top + s * 0.36, -s * 0.29))
			end
		elseif name == "claws" then
			for _, side in { -1, 1 } do
				ball(s * 0.4, info.color, CFrame.new(side * s * 0.7, -s * 0.1, -s * 0.15))
				add(
					{ Size = Vector3.new(s * 0.08, s * 0.25, s * 0.3), Color = DARK },
					CFrame.new(side * s * 0.7, s * 0.05, -s * 0.3)
				)
			end
		elseif name == "shell" then
			ball(s * 0.9, Color3.fromRGB(255, 210, 160), CFrame.new(0, s * 0.05, s * 0.45))
			for k = -1, 1 do
				add(
					{
						Size = Vector3.new(0.08, s * 0.8, s * 0.1),
						Color = Color3.fromRGB(230, 160, 120),
					},
					CFrame.new(k * s * 0.2, s * 0.05, s * 0.88)
						* CFrame.Angles(0, 0, math.rad(k * 20))
				)
			end
		elseif name == "topFin" then
			add(
				{ Size = Vector3.new(s * 0.1, s * 0.4, s * 0.45), Color = dark },
				CFrame.new(0, top + s * 0.12, s * 0.1) * CFrame.Angles(math.rad(-25), 0, 0)
			)
		elseif name == "sideFins" then
			for _, side in { -1, 1 } do
				add(
					{ Size = Vector3.new(s * 0.35, s * 0.08, s * 0.25), Color = dark },
					CFrame.new(side * s * 0.62, -s * 0.2, 0)
						* CFrame.Angles(0, 0, math.rad(side * -25))
				)
			end
		elseif name == "antennae" then
			for _, side in { -1, 1 } do
				add(
					{ Size = Vector3.new(0.07, s * 0.45, 0.07), Color = DARK },
					CFrame.new(side * s * 0.18, top + s * 0.2, 0)
						* CFrame.Angles(0, 0, math.rad(side * -20))
				)
				ball(s * 0.14, light, CFrame.new(side * s * 0.27, top + s * 0.43, 0), true)
			end
		elseif name == "stripes" then
			for _, y in { 0.38, -0.05, -0.4 } do
				add(
					{ Size = Vector3.new(s * 1.02, s * 0.08, s * 1.02), Color = dark },
					CFrame.new(0, y * s, 0)
				)
			end
		elseif name == "spots" or name == "cactusDots" or name == "nebulaSpots" then
			local spots = { { 0.35, 0.3 }, { -0.38, -0.3 }, { 0.3, -0.35 } }
			for _, spot in spots do
				for _, sideFace in { -1, 1 } do
					local c = if name == "nebulaSpots"
						then Color3.fromRGB(255, 240, 150)
						elseif name == "cactusDots" then Color3.fromRGB(255, 250, 220)
						else dark
					add({
						Shape = Enum.PartType.Cylinder,
						Size = Vector3.new(0.06, s * 0.16, s * 0.16),
						Color = c,
						Material = if name == "nebulaSpots"
							then Enum.Material.Neon
							else Enum.Material.SmoothPlastic,
					}, CFrame.new(sideFace * s / 2, spot[1] * s, spot[2] * s))
				end
			end
		elseif name == "flowerTop" then
			for k = 0, 4 do
				local a = math.rad(k * 72)
				ball(
					s * 0.18,
					Color3.fromRGB(255, 120, 180),
					CFrame.new(math.cos(a) * s * 0.12, top + s * 0.06, math.sin(a) * s * 0.12)
				)
			end
			ball(s * 0.14, Color3.fromRGB(255, 230, 80), CFrame.new(0, top + s * 0.1, 0))
		elseif name == "wings" then
			for _, side in { -1, 1 } do
				for k = 0, 1 do
					add(
						{
							Size = Vector3.new(s * (0.6 - k * 0.15), s * 0.3, 0.08),
							Color = WHITE,
							Transparency = 0.15,
						},
						CFrame.new(side * s * (0.7 + k * 0.1), s * (0.1 - k * 0.2), s * 0.3)
							* CFrame.Angles(0, math.rad(side * 25), math.rad(side * (25 - k * 30)))
					)
				end
			end
		elseif name == "sparkle" then
			local sparkle = Instance.new("ParticleEmitter")
			sparkle.Color = ColorSequence.new(light)
			sparkle.LightEmission = 1
			sparkle.Rate = 6
			sparkle.Lifetime = NumberRange.new(0.5, 1)
			sparkle.Speed = NumberRange.new(0.5, 1)
			sparkle.SpreadAngle = Vector2.new(180, 180)
			sparkle.Size = NumberSequence.new(0.25, 0)
			sparkle.Parent = head
		elseif name == "rockChunks" then
			for k, offset in { { -0.5, 0.45, -0.1 }, { 0.45, 0.5, 0.2 }, { 0.1, 0.55, -0.3 } } do
				add(
					{ Size = Vector3.one * s * (0.22 + k * 0.03), Color = dark },
					CFrame.new(offset[1] * s, offset[2] * s, offset[3] * s)
						* CFrame.Angles(math.rad(30 * k), math.rad(40 * k), 0)
				)
			end
		elseif name == "sleepy" then
			for _, side in { -1, 1 } do
				add(
					{ Size = Vector3.new(s * 0.38, s * 0.12, 0.04), Color = info.color },
					CFrame.new(side * s * 0.22, s * 0.2, front - 0.11)
				)
			end
		elseif name == "spikeRow" then
			for k = 0, 3 do
				add(
					{ Size = Vector3.one * s * 0.2, Color = dark },
					CFrame.new(0, top + s * 0.02, -s * 0.3 + k * s * 0.22)
						* CFrame.Angles(0, 0, math.rad(45))
				)
			end
		elseif name == "nemes" then
			local blue = Color3.fromRGB(50, 90, 200)
			add({
				Size = Vector3.new(s * 1.08, s * 0.3, s * 1.08),
				Color = Color3.fromRGB(255, 205, 60),
			}, CFrame.new(0, top - s * 0.05, 0))
			for _, side in { -1, 1 } do
				for k = 0, 2 do
					add({
						Size = Vector3.new(s * 0.1, s * 0.75, s * 0.32),
						Color = if k % 2 == 0 then blue else Color3.fromRGB(255, 205, 60),
					}, CFrame.new(side * s * 0.55, -s * 0.05, -s * 0.25 + k * s * 0.08))
				end
			end
			ball(
				s * 0.14,
				Color3.fromRGB(60, 200, 255),
				CFrame.new(0, top - s * 0.05, front - 0.05),
				true
			)
		elseif name == "snowflake" then
			for k = 0, 2 do
				add({
					Size = Vector3.new(s * 0.06, s * 0.5, s * 0.06),
					Color = Color3.fromRGB(200, 240, 255),
					Material = Enum.Material.Neon,
				}, CFrame.new(0, top + s * 0.3, 0) * CFrame.Angles(0, 0, math.rad(k * 60)))
			end
		elseif name == "faceMask" then
			add(
				{ Size = Vector3.new(s * 0.8, s * 0.75, 0.04), Color = WHITE },
				CFrame.new(0, -s * 0.05, front - 0.01)
			)
		elseif name == "smallHorns" then
			for _, side in { -1, 1 } do
				add(
					{
						Size = Vector3.new(s * 0.12, s * 0.3, s * 0.12),
						Color = Color3.fromRGB(150, 170, 200),
					},
					CFrame.new(side * s * 0.38, top + s * 0.1, 0)
						* CFrame.Angles(0, 0, math.rad(side * -35))
				)
			end
		elseif name == "iceBody" then
			head.Material = Enum.Material.Glass
			head.Transparency = 0.3
		elseif name == "icicles" then
			for k = -2, 2 do
				add({
					Size = Vector3.new(s * 0.1, s * (0.18 + (k % 2) * 0.12), s * 0.1),
					Color = Color3.fromRGB(200, 240, 255),
				}, CFrame.new(k * s * 0.2, -top - s * 0.08, front + s * 0.08))
			end
		elseif name == "tusks" then
			for _, side in { -1, 1 } do
				add(
					{ Size = Vector3.new(s * 0.08, s * 0.35, s * 0.08), Color = WHITE },
					CFrame.new(side * s * 0.1, -s * 0.38, front - 0.06)
				)
			end
		elseif name == "whiskers" then
			for _, side in { -1, 1 } do
				for k = -1, 1 do
					add(
						{ Size = Vector3.new(s * 0.35, 0.04, 0.04), Color = DARK },
						CFrame.new(side * s * 0.4, -s * 0.15 + k * s * 0.06, front - 0.04)
							* CFrame.Angles(0, 0, math.rad(k * side * 10))
					)
				end
			end
		elseif name == "rainbowHalo" or name == "halo" then
			local c = if name == "rainbowHalo"
				then Color3.fromRGB(150, 255, 220)
				else Color3.fromRGB(255, 230, 100)
			add({
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.08, s * 0.8, s * 0.8),
				Color = c,
				Material = Enum.Material.Neon,
				Transparency = 0.2,
			}, CFrame.new(0, top + s * 0.35, 0) * CFrame.Angles(0, 0, math.rad(90)))
		elseif name == "frogEyes" then
			for _, side in { -1, 1 } do
				ball(s * 0.36, info.color, CFrame.new(side * s * 0.25, top + s * 0.05, -s * 0.15))
				ball(s * 0.26, WHITE, CFrame.new(side * s * 0.25, top + s * 0.08, -s * 0.25))
				ball(s * 0.13, DARK, CFrame.new(side * s * 0.25, top + s * 0.08, -s * 0.36))
			end
		elseif name == "snoutTeeth" or name == "snout" then
			add({
				Size = Vector3.new(s * 0.6, s * 0.3, s * 0.35),
				Color = if name == "snout" then light else dark,
			}, CFrame.new(0, -s * 0.22, front - s * 0.15))
			ball(s * 0.12, DARK, CFrame.new(0, -s * 0.1, front - s * 0.32))
			if name == "snoutTeeth" then
				for k = -1, 1 do
					add(
						{ Size = Vector3.new(s * 0.08, s * 0.1, s * 0.05), Color = WHITE },
						CFrame.new(k * s * 0.18, -s * 0.4, front - s * 0.3)
							* CFrame.Angles(0, 0, math.rad(45))
					)
				end
			end
		elseif name == "mushroomCap" or name == "glowCap" then
			local glow = name == "glowCap"
			local cap = add({
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(s * 0.35, s * 1.4, s * 1.4),
				Color = if glow then Color3.fromRGB(120, 255, 220) else Color3.fromRGB(240, 70, 80),
				Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic,
			}, CFrame.new(0, top + s * 0.12, 0) * CFrame.Angles(0, 0, math.rad(90)))
			if glow then
				cap.Transparency = 0.25
			else
				for k = 0, 3 do
					local a = math.rad(k * 90 + 45)
					ball(
						s * 0.2,
						WHITE,
						CFrame.new(math.cos(a) * s * 0.45, top + s * 0.28, math.sin(a) * s * 0.45)
					)
				end
			end
		elseif name == "tallCap" then
			for k = 0, 3 do
				add(
					{
						Size = Vector3.new(s * (0.9 - k * 0.2), s * 0.22, s * (0.9 - k * 0.2)),
						Color = if k % 2 == 0
							then Color3.fromRGB(170, 120, 70)
							else Color3.fromRGB(130, 85, 50),
					},
					CFrame.new(0, top + s * (0.1 + k * 0.2), 0)
						* CFrame.Angles(0, math.rad(k * 20), 0)
				)
			end
		elseif name == "foreheadGem" then
			add({
				Size = Vector3.one * s * 0.2,
				Color = Color3.fromRGB(255, 80, 200),
				Material = Enum.Material.Neon,
			}, CFrame.new(0, s * 0.33, front - 0.04) * CFrame.Angles(0, 0, math.rad(45)))
		elseif name == "crystals" or name == "crystalCrown" then
			local n = if name == "crystalCrown" then 5 else 3
			for k = 1, n do
				local x = (k - (n + 1) / 2) * s * 0.22
				add(
					{
						Size = Vector3.new(s * 0.16, s * (0.35 + (k % 2) * 0.2), s * 0.16),
						Color = light,
						Material = Enum.Material.Neon,
						Transparency = 0.2,
					},
					CFrame.new(x, top + s * 0.18, 0)
						* CFrame.Angles(0, math.rad(45), math.rad(x * -40))
				)
			end
		elseif name == "lollipop" then
			add(
				{ Size = Vector3.new(0.08, s * 0.5, 0.08), Color = WHITE },
				CFrame.new(0, top + s * 0.25, 0)
			)
			add({
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(s * 0.1, s * 0.45, s * 0.45),
				Color = Color3.fromRGB(255, 90, 160),
			}, CFrame.new(0, top + s * 0.6, 0) * CFrame.Angles(0, math.rad(90), 0))
		elseif name == "toasted" then
			add({
				Size = Vector3.new(s * 1.02, s * 0.15, s * 1.02),
				Color = Color3.fromRGB(210, 150, 80),
			}, CFrame.new(0, top - s * 0.05, 0))
		elseif name == "totemStripes" then
			for k, y in { 0.3, 0 } do
				add({
					Size = Vector3.new(s * 1.03, s * 0.06, s * 1.03),
					Color = if k == 1
						then Color3.fromRGB(240, 60, 60)
						else Color3.fromRGB(60, 150, 240),
				}, CFrame.new(0, y * s - s * 0.42, 0))
			end
		elseif name == "feather" then
			add({
				Size = Vector3.new(s * 0.12, s * 0.55, s * 0.05),
				Color = Color3.fromRGB(240, 70, 70),
			}, CFrame.new(s * 0.3, top + s * 0.25, s * 0.2) * CFrame.Angles(0, 0, math.rad(-20)))
		elseif name == "runes" then
			for _, x in { -0.3, 0.3 } do
				add({
					Size = Vector3.new(s * 0.12, s * 0.12, 0.04),
					Color = Color3.fromRGB(90, 255, 200),
					Material = Enum.Material.Neon,
				}, CFrame.new(x * s, s * 0.35, front - 0.03) * CFrame.Angles(0, 0, math.rad(45)))
			end
		elseif name == "flame" or name == "fireMane" then
			local fire = Instance.new("ParticleEmitter")
			fire.Texture = "rbxasset://textures/particles/fire_main.dds"
			fire.Color =
				ColorSequence.new(Color3.fromRGB(255, 220, 80), Color3.fromRGB(255, 80, 20))
			fire.LightEmission = 0.5
			fire.LightInfluence = 0
			fire.Rate = if name == "fireMane" then 30 else 18
			fire.Lifetime = NumberRange.new(0.4, 0.7)
			fire.Speed = NumberRange.new(1.5, 2.5)
			fire.SpreadAngle = Vector2.new(if name == "fireMane" then 40 else 10, 10)
			fire.Size = NumberSequence.new(s * 0.6, 0.2)
			fire.Transparency = NumberSequence.new(0.1, 1)
			local spot = Instance.new("Attachment")
			spot.Position = Vector3.new(0, top, 0)
			spot.Parent = head
			fire.Parent = spot
		elseif name == "smokePuff" then
			for k = 0, 2 do
				ball(
					s * (0.3 + k * 0.08),
					Color3.fromRGB(150, 145, 150),
					CFrame.new((k - 1) * s * 0.2, top + s * (0.1 + k * 0.12), 0)
				)
			end
		elseif name == "lavaCracks" then
			for k = -1, 1 do
				add(
					{
						Size = Vector3.new(s * 0.05, s * 0.5, 0.04),
						Color = Color3.fromRGB(255, 120, 30),
						Material = Enum.Material.Neon,
					},
					CFrame.new(k * s * 0.35, -s * 0.15, front - 0.03)
						* CFrame.Angles(0, 0, math.rad(k * 25 + 10))
				)
			end
			add({
				Size = Vector3.new(s * 1.02, s * 0.06, s * 1.02),
				Color = Color3.fromRGB(255, 120, 30),
				Material = Enum.Material.Neon,
			}, CFrame.new(0, -s * 0.45, 0))
		elseif name == "dragonHorns" then
			for _, side in { -1, 1 } do
				add(
					{
						Size = Vector3.new(s * 0.14, s * 0.4, s * 0.14),
						Color = Color3.fromRGB(255, 235, 200),
					},
					CFrame.new(side * s * 0.3, top + s * 0.12, s * 0.15)
						* CFrame.Angles(math.rad(-30), 0, math.rad(side * -20))
				)
			end
		elseif name == "volcanoTop" then
			add(
				{ Size = Vector3.new(s * 0.6, s * 0.3, s * 0.6), Color = dark },
				CFrame.new(0, top + s * 0.12, 0)
			)
			ball(s * 0.35, Color3.fromRGB(255, 120, 30), CFrame.new(0, top + s * 0.25, 0), true)
		elseif name == "cometTail" then
			for k = 1, 3 do
				local b = ball(
					s * (0.45 - k * 0.1),
					light,
					CFrame.new(0, s * 0.1, s * (0.4 + k * 0.3)),
					true
				)
				b.Transparency = 0.2 + k * 0.2
			end
		elseif name == "star" then
			for k = 0, 1 do
				add({
					Size = Vector3.new(s * 0.35, s * 0.35, s * 0.1),
					Color = Color3.fromRGB(255, 225, 80),
					Material = Enum.Material.Neon,
				}, CFrame.new(0, top + s * 0.3, 0) * CFrame.Angles(0, 0, math.rad(k * 45)))
			end
		elseif name == "sunRays" then
			for k = 0, 7 do
				local a = math.rad(k * 45)
				add(
					{
						Size = Vector3.new(s * 0.12, s * 0.3, 0.08),
						Color = Color3.fromRGB(255, 200, 40),
						Material = Enum.Material.Neon,
					},
					CFrame.new(math.sin(a) * s * 0.7, math.cos(a) * s * 0.7, s * 0.1)
						* CFrame.Angles(0, 0, -a)
				)
			end
		elseif name == "cloudPuffs" then
			for _, offset in
				{ { -0.45, 0.3 }, { 0.45, 0.25 }, { 0, 0.5 }, { -0.5, -0.2 }, { 0.5, -0.25 } }
			do
				ball(s * 0.5, WHITE, CFrame.new(offset[1] * s, offset[2] * s, s * 0.1))
			end
		elseif name == "banana" then
			add({
				Size = Vector3.new(s * 0.15, s * 0.5, s * 0.15),
				Color = Color3.fromRGB(255, 225, 60),
			}, CFrame.new(s * 0.2, top + s * 0.15, 0) * CFrame.Angles(0, 0, math.rad(-30)))
			add({
				Size = Vector3.new(s * 0.15, s * 0.5, s * 0.15),
				Color = Color3.fromRGB(255, 225, 60),
			}, CFrame.new(s * 0.32, top + s * 0.4, 0) * CFrame.Angles(0, 0, math.rad(15)))
		elseif name == "bigBeak" then
			add({
				Size = Vector3.new(s * 0.5, s * 0.3, s * 0.45),
				Color = Color3.fromRGB(255, 150, 30),
			}, CFrame.new(0, -s * 0.1, front - s * 0.2))
			add({
				Size = Vector3.new(s * 0.5, s * 0.1, s * 0.45),
				Color = Color3.fromRGB(255, 220, 60),
			}, CFrame.new(0, s * 0.05, front - s * 0.2))
		elseif name == "bubbles" then
			for k = 1, 3 do
				local b = ball(
					s * (0.12 + k * 0.05),
					Color3.fromRGB(220, 250, 255),
					CFrame.new(s * 0.3, top + s * k * 0.22, 0)
				)
				b.Transparency = 0.4
			end
		elseif name == "tentacles" then
			for k = 0, 5 do
				local a = math.rad(k * 60)
				add(
					{ Size = Vector3.new(s * 0.16, s * 0.4, s * 0.16), Color = dark },
					CFrame.new(math.cos(a) * s * 0.35, -top - s * 0.1, math.sin(a) * s * 0.35)
						* CFrame.Angles(math.sin(a) * 0.4, 0, -math.cos(a) * 0.4)
				)
			end
		elseif name == "trident" then
			add(
				{ Size = Vector3.new(0.08, s * 0.8, 0.08), Color = Color3.fromRGB(255, 205, 60) },
				CFrame.new(s * 0.65, s * 0.1, 0)
			)
			for k = -1, 1 do
				add({
					Size = Vector3.new(0.08, s * 0.25, 0.08),
					Color = Color3.fromRGB(255, 205, 60),
				}, CFrame.new(s * 0.65 + k * s * 0.1, s * 0.55, 0))
			end
		elseif name == "unicornHorn" then
			for k = 0, 2 do
				add(
					{
						Size = Vector3.one * s * (0.2 - k * 0.05),
						Color = Color3.fromRGB(255, 220, 90),
					},
					CFrame.new(0, top + s * (0.1 + k * 0.15), -s * 0.25)
						* CFrame.Angles(0, math.rad(k * 30), 0)
				)
			end
		elseif name == "mane" then
			local colors = {
				Color3.fromRGB(255, 120, 180),
				Color3.fromRGB(150, 200, 255),
				Color3.fromRGB(200, 150, 255),
			}
			for k, c in colors do
				ball(s * 0.3, c, CFrame.new(0, top - s * 0.05, -s * 0.1 + k * s * 0.22))
			end
		elseif name == "glitch" then
			for k, c in { Color3.fromRGB(255, 60, 200), Color3.fromRGB(0, 255, 220) } do
				add({
					Size = Vector3.new(s * 0.3, s * 0.08, 0.04),
					Color = c,
					Material = Enum.Material.Neon,
				}, CFrame.new((k - 1.5) * s * 0.5, s * (0.35 - k * 0.5), front - 0.03))
			end
		elseif name == "visor" then
			add({
				Size = Vector3.new(s * 0.85, s * 0.22, 0.08),
				Color = Color3.fromRGB(0, 255, 220),
				Material = Enum.Material.Neon,
				Transparency = 0.2,
			}, CFrame.new(0, s * 0.08, front - 0.1))
		elseif name == "orbitRing" then
			add(
				{
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(0.06, s * 1.7, s * 1.7),
					Color = Color3.fromRGB(190, 130, 255),
					Material = Enum.Material.Neon,
					Transparency = 0.3,
				},
				CFrame.new(0, 0, 0)
					* CFrame.Angles(0, 0, math.rad(90))
					* CFrame.Angles(math.rad(20), 0, 0)
			)
		elseif name == "crownBig" then
			crown()
		end
	end

	if style then
		decorate(style)
	elseif look then
		for _, name in look do
			feature(name)
		end
	elseif order == 3 then
		-- Épique : petites cornes claires.
		for _, side in { -1, 1 } do
			add(
				{
					Size = Vector3.new(s * 0.1, s * 0.25, s * 0.1),
					Color = Color3.fromRGB(255, 245, 220),
				},
				CFrame.new(side * s * 0.12, s * 0.6, -s * 0.2)
					* CFrame.Angles(0, 0, math.rad(side * -20))
			)
		end
	elseif order == 4 then
		crown()
	end

	-- Aura qui brille pour les pets rares.
	if order >= 3 then
		local color = if isSecret
			then info.color:Lerp(Color3.fromRGB(255, 60, 200), 0.5)
			else GameData.Rarities[info.rarity].color
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Color = ColorSequence.new(color)
		sparkle.LightEmission = 1
		sparkle.Rate = if order >= 4 then 12 else 5
		sparkle.Lifetime = NumberRange.new(0.6, 1.2)
		sparkle.Speed = NumberRange.new(0.5, 1.5)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, if isSecret then 0.6 else 0.3),
			NumberSequenceKeypoint.new(1, 0),
		})
		sparkle.Parent = head
		if order >= 4 then
			local glow = Instance.new("PointLight")
			glow.Color = color
			glow.Range = 5
			glow.Brightness = 0.6
			glow.Parent = head
		end
	end

	local bodyIndex: number? = nil
	-- Petit corps avec ventre clair, 4 pattes et une queue (sauf le fantôme qui flotte).
	local plainCube = style == "levy" and Icons.levyFace ~= 0
	if style ~= "ghost" and not plainCube then
		local bodyColor = if style == "levy"
			then Color3.fromRGB(190, 20, 30) -- sweat rouge
			else info.color:Lerp(DARK, 0.12)
		local metal = style == "tv" or style == "cyclops"
		local footColor = if style == "chicken"
			then Color3.fromRGB(255, 165, 30)
			elseif metal then Color3.fromRGB(90, 95, 110)
			else info.color:Lerp(DARK, 0.3)
		bodyIndex = #parts + 1
		if shape == "cube" then
			add(
				{ Size = Vector3.new(s * 0.78, s * 0.5, s * 0.7), Color = bodyColor },
				CFrame.new(0, -s * 0.68, s * 0.05)
			)
		else
			-- Corps tout rond pour les têtes rondes.
			local body = add({
				Size = Vector3.new(s * (if shape == "bun" then 0.95 else 0.8), s * 0.6, s * 0.75),
				Color = bodyColor,
			}, CFrame.new(0, -s * 0.68, s * 0.05))
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = body
		end
		disc(s * 0.42, info.color:Lerp(WHITE, 0.45), 0, -s * 0.7, -s * 0.19)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				add({
					Shape = Enum.PartType.Ball,
					Size = Vector3.one * s * 0.3,
					Color = footColor,
				}, CFrame.new(x * s * 0.26, -s * 0.95, z * s * 0.2 + s * 0.05))
				-- Les pattes en diagonale bougent ensemble, comme un vrai trot.
				parts[#parts].step = if x == z then 0 else math.pi
			end
		end
		add({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * s * 0.28,
			Color = info.color:Lerp(WHITE, 0.3),
		}, CFrame.new(0, -s * 0.55, s * 0.45))
	end

	-- Texture de la peau (tête + corps) selon le pet.
	local skinMaterial = skin
	if not skinMaterial and (style == "tv" or style == "cyclops") then
		skinMaterial = Enum.Material.Metal
	elseif not skinMaterial and style == "basket" then
		skinMaterial = Enum.Material.Wood
	end
	if skinMaterial then
		head.Material = skinMaterial
		local bodyEntry = parts[bodyIndex or 0]
		if bodyEntry then
			bodyEntry.part.Material = skinMaterial
		end
	end

	-- Pets fusionnés (10 pets identiques = 1 pet du niveau au-dessus). La teinte vient de
	-- GameData.PetTiers : 1 Golden (doré), 2 Shiny (nacré, étincelles arc-en-ciel),
	-- 3 God-like (blanc doré, orbes de lumière qui tournent autour),
	-- 4 Best Friend (rose, cœur néon qui tourne au-dessus de la tête),
	-- 5 Soulbound (violet, anneau de 8 cubes néon violets et bleus qui tourne, étincelles
	-- arc-en-ciel),
	-- 6 Midas Cursed (Temple de Midas, 19/12 : or brillant, couronne dorée qui tourne au-dessus
	-- de la tête, fumée noire et étincelles dorées).
	-- Les yeux (noir et blanc) et les parties néon gardent leur couleur. Matière lisse.
	local tierInfo = if tier and tier > 0 then GameData.PetTiers[tier] else nil
	if tier and tierInfo then
		local tint = tierInfo.color
		local strength = ({ 0.85, 0.7, 0.75, 0.6, 0.55, 0.9 })[tier] or 0.7
		for _, entry in parts do
			local p = entry.part
			if p.Material ~= Enum.Material.Neon and p.Color ~= DARK and p.Color ~= WHITE then
				p.Color = p.Color:Lerp(tint, strength)
				p.Material = Enum.Material.SmoothPlastic
				p.Reflectance = if tier == 6 then 0.3 else 0.05
			end
		end
		local glow = Instance.new("PointLight")
		glow.Color = tint
		-- Lumière douce (test du 16/12 : 12 pets Soulbound blanchissaient tout le sol).
		glow.Range = 3 + tier
		glow.Brightness = 0.4 + tier * 0.08
		glow.Parent = head
		local shine = Instance.new("ParticleEmitter")
		shine.Color = if tier == 2 or tier == 5
			then ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 200)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 230, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 255, 140)),
			})
			else ColorSequence.new(WHITE, tint)
		shine.LightEmission = 1
		shine.Rate = ({ 10, 14, 18, 18, 20, 24 })[tier] or 10
		shine.Lifetime = NumberRange.new(0.5, 1)
		shine.Speed = NumberRange.new(1, 2)
		shine.SpreadAngle = Vector2.new(180, 180)
		shine.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, if tier >= 3 then 0.6 else 0.45),
			NumberSequenceKeypoint.new(1, 0),
		})
		shine.Parent = head

		if tier == 3 then
			-- God-like : 6 orbes de lumière qui tournent autour de la tête.
			for i = 0, 5 do
				local angle = i * math.pi / 3
				add({
					Shape = Enum.PartType.Ball,
					Size = Vector3.one * s * 0.16,
					Color = Color3.fromRGB(255, 245, 205),
					Material = Enum.Material.Neon,
				}, CFrame.new(math.cos(angle) * s * 0.78, s * 0.05, math.sin(angle) * s * 0.78))
				parts[#parts].orbit = 1.8
			end
		elseif tier == 4 then
			-- Best Friend : un cœur néon rose (un carré tourné et deux ronds) qui tourne
			-- au-dessus de la tête.
			local a = s * 0.32
			local depth = s * 0.12
			local y = s * 1.22
			local pink = Color3.fromRGB(255, 90, 170)
			add(
				{ Size = Vector3.new(a, a, depth), Color = pink, Material = Enum.Material.Neon },
				CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(45))
			)
			parts[#parts].orbit = 2
			for _, side in { -1, 1 } do
				add(
					{
						Shape = Enum.PartType.Cylinder,
						Size = Vector3.new(depth, a, a),
						Color = pink,
						Material = Enum.Material.Neon,
					},
					CFrame.new(side * a * 0.354, y + a * 0.354, 0)
						* CFrame.Angles(0, math.rad(90), 0)
				)
				parts[#parts].orbit = 2
			end
		elseif tier == 6 then
			-- Midas Cursed : couronne dorée (anneau de 6 pointes) qui tourne au-dessus de la
			-- tête, et fumée noire (la malédiction).
			local goldColor = Color3.fromRGB(255, 200, 40)
			for i = 0, 5 do
				local angle = i * math.pi / 3
				add({
					Size = Vector3.new(s * 0.14, s * 0.3, s * 0.14),
					Color = goldColor,
					Material = Enum.Material.Neon,
				}, CFrame.new(math.cos(angle) * s * 0.4, s * 1.15, math.sin(angle) * s * 0.4))
				parts[#parts].orbit = 1.2
			end
			local smoke = Instance.new("ParticleEmitter")
			smoke.Color = ColorSequence.new(Color3.fromRGB(20, 10, 25), Color3.fromRGB(70, 40, 10))
			smoke.Rate = 8
			smoke.Lifetime = NumberRange.new(0.8, 1.4)
			smoke.Speed = NumberRange.new(0.4, 1)
			smoke.SpreadAngle = Vector2.new(180, 180)
			smoke.Transparency = NumberSequence.new(0.3, 1)
			smoke.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, s * 0.3),
				NumberSequenceKeypoint.new(1, s * 0.6),
			})
			smoke.Parent = head
		elseif tier == 5 then
			-- Soulbound : anneau de 8 cubes néon (violet et bleu) qui tourne autour du pet.
			for i = 0, 7 do
				local angle = i * math.pi / 4
				add(
					{
						Size = Vector3.one * s * 0.15,
						Color = if i % 2 == 0
							then Color3.fromRGB(170, 120, 255)
							else Color3.fromRGB(110, 220, 255),
						Material = Enum.Material.Neon,
					},
					CFrame.new(math.cos(angle) * s * 0.95, s * 0.35, math.sin(angle) * s * 0.95)
						* CFrame.Angles(math.rad(45), math.rad(45), 0)
				)
				parts[#parts].orbit = 1.4
			end
		end
	end

	-- Pets plus beaux (16/12, « inspire-toi des jeux populaires ») : sans fusion, les pets rares
	-- brillent selon leur rareté. Épique : quelques étincelles. Légendaire et Exclusif : plus
	-- d'étincelles et une lumière. Secret : en plus, 3 étoiles qui tournent autour de la tête.
	if not tierInfo and order >= 3 then
		local rarityColor = GameData.Rarities[info.rarity].color
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Color = ColorSequence.new(WHITE, rarityColor)
		sparkle.LightEmission = 1
		sparkle.Rate = if order >= 5 then 14 elseif order >= 4 then 8 else 3
		sparkle.Lifetime = NumberRange.new(0.6, 1.1)
		sparkle.Speed = NumberRange.new(0.6, 1.4)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35),
			NumberSequenceKeypoint.new(1, 0),
		})
		sparkle.Parent = head
		if order >= 4 then
			local rarityLight = Instance.new("PointLight")
			rarityLight.Color = rarityColor
			rarityLight.Range = 5
			rarityLight.Brightness = 0.5
			rarityLight.Parent = head
		end
		if order >= 5 then
			for i = 0, 2 do
				local angle = i * math.pi * 2 / 3
				add(
					{
						Size = Vector3.new(s * 0.18, s * 0.18, s * 0.06),
						Color = rarityColor,
						Material = Enum.Material.Neon,
					},
					CFrame.new(math.cos(angle) * s * 0.85, s * 0.55, math.sin(angle) * s * 0.85)
						* CFrame.Angles(0, 0, math.rad(45))
				)
				parts[#parts].orbit = 1.4
			end
		end
	end

	-- Plus d'effets plus le pet est rare (demande de Nephos du 21/12).
	-- Légendaire et mieux : une traînée de la couleur de la rareté quand il bouge.
	-- Secret et mieux : un anneau lumineux qui tourne sous ses pieds.
	-- Celestial et Dominus : des éclats qui montent autour de lui.
	if order >= 4 then
		local rarityColor = GameData.Rarities[info.rarity].color
		local top = Instance.new("Attachment")
		top.Position = Vector3.new(0, s * 0.3, s * 0.3)
		top.Parent = head
		local bottom = Instance.new("Attachment")
		bottom.Position = Vector3.new(0, -s * 0.3, s * 0.3)
		bottom.Parent = head
		local trail = Instance.new("Trail")
		trail.Attachment0 = top
		trail.Attachment1 = bottom
		trail.Color = ColorSequence.new(rarityColor:Lerp(WHITE, 0.4), rarityColor)
		trail.Transparency = NumberSequence.new(0.3, 1)
		trail.LightEmission = 0.7
		trail.Lifetime = if order >= 6 then 0.6 else 0.35
		trail.MinLength = 0.05
		trail.FaceCamera = true
		trail.Parent = head
	end
	if order >= 5 then
		local rarityColor = GameData.Rarities[info.rarity].color
		add({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.05, s * 1.6, s * 1.6),
			Color = rarityColor,
			Material = Enum.Material.Neon,
			Transparency = 0.55,
		}, CFrame.new(0, -s * 0.95, 0) * CFrame.Angles(0, 0, math.rad(90)))
		for i = 0, 3 do
			local angle = i * math.pi / 2
			add(
				{
					Size = Vector3.new(s * 0.12, s * 0.12, s * 0.12),
					Color = rarityColor:Lerp(WHITE, 0.4),
					Material = Enum.Material.Neon,
				},
				CFrame.new(math.cos(angle) * s * 0.8, -s * 0.9, math.sin(angle) * s * 0.8)
					* CFrame.Angles(math.rad(45), 0, math.rad(45))
			)
			parts[#parts].orbit = -1
		end
	end
	if order >= 6 then
		local rarityColor = GameData.Rarities[info.rarity].color
		local rise = Instance.new("ParticleEmitter")
		rise.Color = ColorSequence.new(WHITE, rarityColor)
		rise.LightEmission = 1
		rise.Rate = if order >= 7 then 10 else 6
		rise.Lifetime = NumberRange.new(1, 1.6)
		rise.Speed = NumberRange.new(1.5, 2.5)
		rise.EmissionDirection = Enum.NormalId.Top
		rise.SpreadAngle = Vector2.new(15, 15)
		rise.Shape = Enum.ParticleEmitterShape.Cylinder
		rise.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		rise.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(1, 0),
		})
		rise.Parent = head
	end

	-- Contour noir cartoon pour ses propres pets (les "Highlight" sont limités en nombre).
	if outline then
		local highlight = Instance.new("Highlight")
		highlight.FillTransparency = 1
		highlight.OutlineColor = DARK
		highlight.OutlineTransparency = 0
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = model
	end

	-- Pack de textures lisses : comme le reste du jeu, pas de matière à texture.
	TexturePack.apply(model, true) -- pets lisses (pas de picots sur les visages)

	model.PrimaryPart = head
	model.Parent = folder
	return {
		model = model,
		root = head,
		parts = parts,
		yaw = 0,
		last = Vector3.new(0, 1e6, 0),
		-- Le fantôme flotte un peu plus haut ; les autres marchent sur le sol.
		feet = if style == "ghost" then s * 0.7 - 1 elseif plainCube then s * 0.5 else s * 1.1,
		width = s * 1.45,
	}
end

local function clearPets(player: Player)
	local list = visuals[player]
	if list then
		for _, visual in list do
			visual.model:Destroy()
		end
	end
	visuals[player] = nil
end

-- Étiquette au-dessus du pet (demande de Nephos du 16/12) : son rang de fusion (Golden,
-- God-like...), son nom et sa rareté, en couleurs. Visible de près seulement (35 studs).
-- own = pets du joueur local : étiquette plus petite (test du 20/12 : les noms passaient sur
-- les boutons du HUD, la caméra étant tout près de ses propres pets).
local function addTag(visual: PetVisual, petId: string, tier: number?, own: boolean?)
	local info = GameData.Pets[petId]
	local order = GameData.Rarities[info.rarity].order
	local s = SIZES[order] or 1.6
	local tierInfo = if tier and tier > 0 then GameData.PetTiers[tier] else nil
	local gui = Instance.new("BillboardGui")
	gui.Name = "EtiquettePet"
	local k = if own then 0.85 else 1.1 -- noms un peu plus grands (contrôle du 20/12)
	gui.Size = UDim2.fromScale(4.2 * k, (if tierInfo then 1.5 else 1.05) * k) -- en studs
	-- Les Dominus ont des pointes : étiquette plus haute (contrôle du 21/12).
	local extra = if info.style == "dominus" then s * 0.6 else 0
	gui.StudsOffset = Vector3.new(0, s * 0.75 + extra + (if tierInfo then 1 else 0.75), 0)
	gui.MaxDistance = if own then 25 else 35
	gui.LightInfluence = 0
	gui.Parent = visual.root
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = gui
	local function line(text: string, color: Color3, height: number, order: number)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(1, 0, height, 0)
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = color
		label.TextStrokeTransparency = 0.2
		label.Text = text
		label.LayoutOrder = order
		label.Parent = gui
	end
	if tierInfo and info.rarity == info.name then
		-- « Levy / Levy » : la rareté redisait le nom (capture du 21/12).
		line(tierInfo.name, tierInfo.color, 0.4, 1)
		line(info.name, GameData.Rarities[info.rarity].color, 0.5, 2)
	elseif tierInfo then
		line(tierInfo.name, tierInfo.color, 0.3, 1)
		line(info.name, WHITE, 0.38, 2)
		line(info.rarity, GameData.Rarities[info.rarity].color, 0.3, 3)
	elseif info.rarity == info.name then
		line(info.name, GameData.Rarities[info.rarity].color, 0.7, 2)
	else
		line(info.name, WHITE, 0.55, 2)
		line(info.rarity, GameData.Rarities[info.rarity].color, 0.43, 3)
	end
end

local function rebuildPets(player: Player)
	clearPets(player)
	local value = player:GetAttribute("EquippedPets")
	if typeof(value) ~= "string" or value == "" then
		return
	end
	-- Réglage « Other players' pets » : on peut cacher les pets des autres (moins de lag).
	if player ~= Players.LocalPlayer and not Settings.get(Players.LocalPlayer, "otherPets") then
		return
	end
	local list = {}
	local entries = string.split(value, ",")
	-- Beaucoup de pets (capture de Nephos du 21/12, 20 pets) : les étiquettes se couvraient.
	-- Au-delà de 8, seuls les 8 premiers gardent leur étiquette.
	local tagged = 0
	for _, entry in entries do
		-- "id" ou "id:niveau" (pets fusionnés : Golden, Shiny, God-like, Best Friend).
		local pieces = string.split(entry, ":")
		local petId = pieces[1]
		local tier = tonumber(pieces[2])
		if GameData.Pets[petId] then
			local visual = makePet(petId, player == Players.LocalPlayer, tier)
			if tagged < 8 then
				tagged += 1
				addTag(visual, petId, tier, player == Players.LocalPlayer)
			end
			table.insert(list, visual)
		end
	end
	visuals[player] = list
end

local function watchPlayer(player: Player)
	player:GetAttributeChangedSignal("EquippedPets"):Connect(function()
		rebuildPets(player)
	end)
	rebuildPets(player)
end

-- Toutes les pièces des pets sont bougées en une seule fois par image (BulkMoveTo) : avec
-- 10 joueurs et beaucoup de pets, c'est bien plus léger que pièce par pièce.
local movedParts: { BasePart } = {}
local movedFrames: { CFrame } = {}

-- Pets loin de la caméra : mis à jour 5 fois par seconde seulement.
local FAR_DISTANCE = 180
local FAR_STEP = 0.2
local lastFar: { [Player]: number } = {}

local function update(frameTime: number)
	local t = os.clock()
	local camera = Workspace.CurrentCamera
	table.clear(movedParts)
	table.clear(movedFrames)
	for player, list in visuals do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local dt = frameTime
		if
			root
			and camera
			and (root.Position - camera.CFrame.Position).Magnitude > FAR_DISTANCE
		then
			local since = t - (lastFar[player] or 0)
			if since < FAR_STEP then
				continue
			end
			lastFar[player] = t
			dt = math.min(since, 1)
		end
		if root then
			-- Mêmes vitesses à 30, 60 ou 144 images par seconde.
			local turn = 1 - math.exp(-dt * 10) -- vitesse à laquelle le pet se tourne
			local follow = 1 - math.exp(-dt * 10) -- et à laquelle il suit le joueur
			local look = root.CFrame.LookVector
			-- Hauteur du sol sous le joueur (par rapport au centre de son HumanoidRootPart).
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local ground = -(root.Size.Y / 2 + (if humanoid then humanoid.HipHeight else 2))
			-- Place prise sur chaque côté et chaque rangée (test du 16/12 : avec beaucoup de
			-- pets, les gros se chevauchaient). 4 pets par côté et par rangée au plus.
			local used: { [string]: number } = {}
			for index, visual in list do
				-- Les pets se placent sur les côtés du joueur (gauche, droite, gauche...),
				-- jamais entre la caméra et le personnage.
				local side = if index % 2 == 1 then 1 else -1
				local rank = math.ceil(index / 2)
				local row = (rank - 1) // 4
				local key = `{side}:{row}`
				local start = used[key] or 2
				used[key] = start + visual.width + 0.5
				local x = start + visual.width / 2
				local target = root.CFrame
					* CFrame.new(side * x, ground + visual.feet + 0.05, 0.8 + x * 0.25 + row * 4)
				local current = visual.last
				-- Après un portail, le pet se téléporte aussi au lieu de traverser la carte.
				local alpha = if (current - target.Position).Magnitude > 100 then 1 else follow
				local nextPosition = current:Lerp(target.Position, alpha)
				local move = nextPosition - current
				local flat = Vector3.new(move.X, 0, move.Z)
				local speed = if dt > 0 then flat.Magnitude / dt else 0
				local moving = speed > 2 and alpha < 1
				visual.last = nextPosition

				-- Il regarde là où il marche ; à l'arrêt, dans la même direction que le joueur.
				local dir = if moving then flat.Unit else Vector3.new(look.X, 0, look.Z)
				if dir.Magnitude > 0.01 then
					-- Face avant du pet = -Z, donc angle de -dir.
					local wanted = math.atan2(-dir.X, -dir.Z)
					local diff = (wanted - visual.yaw + math.pi) % (2 * math.pi) - math.pi
					visual.yaw += diff * turn
				end
				-- En marchant : petits bonds et pattes qui trottent. À l'arrêt : il flotte doucement.
				local hop = if moving
					then math.abs(math.sin(t * 12 + index)) * 0.5
					else math.sin(t * 3 + index) * 0.15
				local tilt = if moving then math.rad(-8) else 0
				local cframe = CFrame.new(nextPosition + Vector3.new(0, hop, 0))
					* CFrame.Angles(0, visual.yaw, 0)
					* CFrame.Angles(tilt, 0, 0)
				for _, entry in visual.parts do
					local offset = entry.offset
					if entry.step and moving then
						offset = CFrame.new(0, math.max(0, math.sin(t * 14 + entry.step)) * 0.25, 0)
							* offset
					end
					if entry.orbit then
						offset = CFrame.Angles(0, t * entry.orbit, 0) * offset
					end
					table.insert(movedParts, entry.part)
					table.insert(movedFrames, cframe * offset)
				end
			end
		end
	end
	if #movedParts > 0 then
		Workspace:BulkMoveTo(movedParts, movedFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Modèle d'un pet pour un aperçu (ex. animation d'éclosion dans un ViewportFrame).
-- Le pet est centré sur l'origine et regarde vers -Z.
function PetFollowController.buildPreview(petId: string, tier: number?): Model?
	if not GameData.Pets[petId] then
		return nil
	end
	local visual = makePet(petId, false, tier)
	visual.model.Parent = nil
	for _, entry in visual.parts do
		entry.part.CFrame = entry.offset
	end
	return visual.model
end

function PetFollowController.start()
	folder = Instance.new("Folder")
	folder.Name = "PetsVisuels"
	folder.Parent = Workspace

	Players.PlayerAdded:Connect(watchPlayer)
	Players.PlayerRemoving:Connect(function(player)
		clearPets(player)
		lastFar[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.LocalPlayer:GetAttributeChangedSignal("Setting_otherPets"):Connect(function()
		for _, other in Players:GetPlayers() do
			if other ~= Players.LocalPlayer then
				rebuildPets(other)
			end
		end
	end)
	RunService.RenderStepped:Connect(update)
end

return PetFollowController
