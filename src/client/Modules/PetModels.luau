--!strict
-- Construit un pet prêt à poser dans le jeu : son dessin (PetsWorlds... et PetsSpecial), la
-- couleur et les décors de son niveau de fusion, puis les effets de sa rareté.
-- PetFollowController s'en sert pour les pets qui suivent les joueurs et pour les aperçus.
--
-- Pour ajouter un pet : le déclarer dans shared/GameData, puis dessiner Pets.<id> dans un des
-- fichiers de dessins. Un pet sans dessin a quand même un modèle simple (voir plainPet).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData"))
local TexturePack = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TexturePack"))
local PetKit = require(script.Parent:WaitForChild("PetKit"))

local PetModels = {}

type Kit = PetKit.Kit
type Draw = (k: Kit, c: Color3) -> ()

export type PetModel = {
	model: Model,
	root: BasePart, -- pièce de la tête : porte le nom, les lumières et les particules
	parts: { PetKit.PetPart },
	swings: { PetKit.Swing },
	feet: number, -- distance entre le centre de la tête et le sol, en studs
	top: number, -- distance entre le centre de la tête et le haut du pet
	width: number, -- largeur à garder libre pour ne pas coller les pets entre eux
}

local at = PetKit.at
local WHITE = PetKit.WHITE
local NEON = PetKit.NEON

-- Taille de la tête en studs, selon l'ordre de la rareté (1 = Common... 7 = Dominus). Les
-- Dominus sont hauts (capuche et pointes) : à 2,6, ils faisaient 8,5 studs et cachaient l'écran
-- (test dans Studio du 29/12). À 1,9, ils font 6 studs, un peu plus que le joueur.
local SIZES = { 1.6, 1.75, 1.95, 2.15, 2.4, 2.7, 1.9 }

-- Tous les dessins, par id de pet.
local designs: { [string]: Draw } = {}
for _, name in { "PetsWorlds1To7", "PetsWorlds8To14", "PetsWorlds15To20", "PetsSpecial" } do
	for id, draw in require(script.Parent:WaitForChild(name)) :: any do
		designs[id] = draw
	end
end

-- Pets en feu : de vraies flammes au-dessus de la tête (nombre = quantité).
local FLAMES: { [string]: number } = {
	braisou = 10,
	volcanou = 10,
	golemagma = 10,
	pyros = 18,
	masqueenfer = 24,
	solaire = 16,
	dominuscramoisi = 16,
}
-- Les deux Dominus les plus rares ont encore plus d'effets.
local TOP_DOMINUS = { dominusdore = true, dominusrobux = true }

-- Force de la teinte de chaque niveau de fusion (Golden, Shiny, God-like, Best Friend,
-- Soulbound, Midas Cursed), et nombre d'étincelles.
local TINTS = { 0.88, 0.7, 0.78, 0.62, 0.6, 0.92 }
local SHINES = { 10, 14, 18, 18, 20, 24 }

-- Un pet sans dessin : une petite boule avec un visage.
local function plainPet(k: Kit, c: Color3)
	k:stand({ belly = PetKit.light(c, 0.5) })
	k:head(1.04, 0.94, 0.92)
	k:eyes()
	k:mouth("open")
	k:roundEars(c, PetKit.light(c, 0.5))
end

------------------------------------------------------------------------
-- Effets
------------------------------------------------------------------------

type Puff = {
	color: ColorSequence,
	rate: number,
	life: NumberRange,
	speed: NumberRange,
	size: NumberSequence,
	spread: number?,
	glow: number?,
	fade: NumberSequence?,
	texture: string?,
}
local function particles(parent: Instance, o: Puff): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = o.color
	emitter.Rate = o.rate
	emitter.Lifetime = o.life
	emitter.Speed = o.speed
	emitter.Size = o.size
	local spread = o.spread or 180
	emitter.SpreadAngle = Vector2.new(spread, spread)
	emitter.LightEmission = o.glow or 1
	if o.fade then
		emitter.Transparency = o.fade
	end
	if o.texture then
		emitter.Texture = o.texture
	end
	emitter.Parent = parent
	return emitter
end

local function shrink(size: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, size),
		NumberSequenceKeypoint.new(1, 0),
	})
end

local function glow(root: BasePart, color: Color3, range: number, brightness: number)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Parent = root
end

local function attach(root: BasePart, y: number, z: number): Attachment
	local spot = Instance.new("Attachment")
	spot.Position = Vector3.new(0, y, z)
	spot.Parent = root
	return spot
end

-- Pièces en cercle autour du pet : draw reçoit la place de chacune.
local function circle(count: number, radius: number, y: number, draw: (i: number, cf: CFrame) -> ())
	for i = 0, count - 1 do
		local a = i / count * math.pi * 2
		draw(i, at(math.sin(a) * radius, y, math.cos(a) * radius, 0, math.deg(a), 0))
	end
end

-- Teinte d'un pet fusionné : tout prend la couleur du niveau, mais ce qui était foncé reste plus
-- foncé, pour qu'on voie encore les oreilles, le ventre et les taches. Les yeux, la bouche et
-- les pièces lumineuses ne changent pas.
local function paintTier(k: Kit, tier: number, tint: Color3)
	local deep = Color3.new(tint.R * 0.42, tint.G * 0.36, tint.B * 0.4)
	local strength = TINTS[tier] or 0.7
	for _, entry in k.parts do
		local p = entry.part
		if entry.keep or p.Material == Enum.Material.Neon then
			continue
		end
		local c = p.Color
		local bright = c.R * 0.3 + c.G * 0.59 + c.B * 0.11
		local paint = if bright < 0.6
			then deep:Lerp(tint, bright / 0.6)
			else tint:Lerp(WHITE, (bright - 0.6) * 0.9)
		p.Color = c:Lerp(paint, strength)
		p.Material = Enum.Material.SmoothPlastic
		p.Reflectance = if tier == 6 then 0.3 elseif tier == 1 then 0.14 else 0.06
	end
end

-- Décors de chaque niveau de fusion. Renvoie la hauteur ajoutée au-dessus de la tête.
local function decorateTier(k: Kit, tier: number): number
	local around = math.clamp(k.wide + 0.1, 0.85, 1.15)
	local above = math.min(k.high, 1.35)
	if tier == 3 then
		-- God-like : 6 orbes de lumière qui tournent autour de lui.
		k:turning(1.8, function()
			circle(6, around, 0.05, function(_, cf)
				k:ball(Color3.fromRGB(255, 245, 205), 0.17, cf, NEON)
			end)
		end)
	elseif tier == 4 then
		-- Best Friend : un cœur rose qui tourne au-dessus de la tête.
		k:turning(2, function()
			k:heart(Color3.fromRGB(255, 90, 170), 0.46, at(0, above + 0.34, 0), NEON)
		end)
		return 0.6
	elseif tier == 5 then
		-- Soulbound : un anneau de 8 gemmes violettes et bleues.
		k:turning(1.4, function()
			circle(8, around + 0.1, 0.32, function(i, cf)
				local color = if i % 2 == 0
					then Color3.fromRGB(170, 120, 255)
					else Color3.fromRGB(110, 220, 255)
				k:gem(color, 0.15, cf, NEON)
			end)
		end)
	elseif tier == 6 then
		-- Midas Cursed : une grande couronne d'or qui tourne au-dessus de la tête.
		local gold = Color3.fromRGB(255, 200, 40)
		k:turning(1.2, function()
			k:cyl(gold, 0.84, 0.12, at(0, above + 0.24, 0), NEON)
			circle(6, 0.38, above + 0.28, function(_, cf)
				k:tri(gold, 0.2, 0.32, 0.08, cf, NEON)
			end)
		end)
		return 0.65
	end
	return 0
end

-- Effets de la rareté : plus le pet est rare, plus il en a (demande de Nephos du 21/12).
-- Epic : étincelles. Legendary et Exclusive : plus d'étincelles, une lumière et une traînée.
-- Secret : en plus, 3 étoiles autour de la tête et un cercle lumineux au sol. Celestial et
-- Dominus : en plus, des éclats qui montent autour d'eux.
local function decorateRarity(k: Kit, order: number, color: Color3)
	if order < 5 then
		return
	end
	k:turning(1.4, function()
		circle(3, math.clamp(k.wide + 0.1, 0.85, 1.2), 0.5, function(_, cf)
			k:sparkle(color, 0.26, cf)
		end)
	end)
	local ground = k.low - k.hover + 0.1
	k:cyl(color, 1.7, 0.03, at(0, ground, 0.1), { neon = true, alpha = 0.6 })
	k:turning(-1, function()
		circle(4, 0.88, ground + 0.12, function(_, cf)
			k:gem(color:Lerp(WHITE, 0.4), 0.13, cf, NEON)
		end)
	end)
end

local function addRarityEffects(
	root: BasePart,
	s: number,
	order: number,
	color: Color3,
	fused: boolean
)
	-- Les pets fusionnés ont déjà les étincelles et la lumière de leur niveau.
	if not fused and order >= 3 then
		particles(root, {
			color = ColorSequence.new(WHITE, color),
			rate = if order >= 5 then 20 elseif order >= 4 then 13 else 6,
			life = NumberRange.new(0.6, 1.1),
			speed = NumberRange.new(0.6, 1.4),
			size = shrink(if order >= 5 then 0.5 else 0.35),
		})
		if order >= 4 then
			glow(root, color, 6, 0.7)
		end
	end
	if order >= 4 then
		local trail = Instance.new("Trail")
		trail.Attachment0 = attach(root, s * 0.3, s * 0.3)
		trail.Attachment1 = attach(root, -s * 0.3, s * 0.3)
		trail.Color = ColorSequence.new(color:Lerp(WHITE, 0.4), color)
		trail.Transparency = NumberSequence.new(0.3, 1)
		trail.LightEmission = 0.7
		trail.Lifetime = if order >= 6 then 0.6 else 0.35
		trail.MinLength = 0.05
		trail.FaceCamera = true
		trail.Parent = root
	end
	if order >= 6 then
		local rise = particles(root, {
			color = ColorSequence.new(WHITE, color),
			rate = if order >= 7 then 10 else 6,
			life = NumberRange.new(1, 1.6),
			speed = NumberRange.new(1.5, 2.5),
			size = shrink(0.25),
			spread = 15,
		})
		rise.Shape = Enum.ParticleEmitterShape.Cylinder
		rise.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	end
end

-- Lumière, étincelles et fumée des pets fusionnés.
local function addTierEffects(root: BasePart, s: number, tier: number, tint: Color3)
	-- Lumière douce (test du 16/12 : 12 pets Soulbound blanchissaient tout le sol).
	glow(root, tint, 3 + tier, 0.4 + tier * 0.08)
	particles(root, {
		color = if tier == 2 or tier == 5
			then ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 200)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 230, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 255, 140)),
			})
			else ColorSequence.new(WHITE, tint),
		rate = SHINES[tier] or 10,
		life = NumberRange.new(0.5, 1),
		speed = NumberRange.new(1, 2),
		size = shrink(if tier >= 3 then 0.6 else 0.45),
	})
	if tier == 6 then
		-- La malédiction : une fumée noire.
		particles(root, {
			color = ColorSequence.new(Color3.fromRGB(20, 10, 25), Color3.fromRGB(70, 40, 10)),
			rate = 8,
			life = NumberRange.new(0.8, 1.4),
			speed = NumberRange.new(0.4, 1),
			size = NumberSequence.new(s * 0.3, s * 0.6),
			glow = 0,
			fade = NumberSequence.new(0.3, 1),
		})
	end
end

-- Flammes au-dessus de la tête, et aura des Dominus.
local function addThemeEffects(
	k: Kit,
	root: BasePart,
	s: number,
	petId: string,
	order: number,
	color: Color3
)
	local flames = FLAMES[petId]
	if flames then
		local fire = particles(attach(root, s * 0.5, 0), {
			color = ColorSequence.new(Color3.fromRGB(255, 220, 80), Color3.fromRGB(255, 80, 20)),
			rate = flames,
			life = NumberRange.new(0.4, 0.7),
			speed = NumberRange.new(1.5, 2.5),
			size = NumberSequence.new(s * 0.5, 0.2),
			spread = 20,
			glow = 0.5,
			fade = NumberSequence.new(0.2, 1),
			texture = "rbxasset://textures/particles/fire_main.dds",
		})
		fire.LightInfluence = 0
	end
	if order >= 7 then
		local best = TOP_DOMINUS[petId] == true
		particles(root, {
			color = ColorSequence.new(color:Lerp(WHITE, 0.3), color),
			rate = if best then 18 else 8,
			life = NumberRange.new(0.8, 1.4),
			speed = NumberRange.new(0.5, 1.2),
			size = shrink(s * 0.25),
			spread = 25,
			glow = 0.6,
			fade = NumberSequence.new(0.3, 1),
		})
		if best then
			glow(root, color, 9, 1.2)
		end
	end
end

------------------------------------------------------------------------
-- Montage
------------------------------------------------------------------------

-- Construit le pet. tier = niveau de fusion (0 ou nil : aucun). preview = pour une image dans
-- une fenêtre : sans ce qui tourne autour de lui (il serait tout petit dans le cadre).
function PetModels.build(petId: string, tier: number?, preview: boolean?): PetModel
	local info = GameData.Pets[petId]
	local rarity = GameData.Rarities[info.rarity]
	local order = rarity.order
	local s = SIZES[order] or 1.6
	local model = Instance.new("Model")
	model.Name = `Pet_{petId}`
	local k = PetKit.new(model, s, info.color)
	local draw = designs[petId] or plainPet
	draw(k, info.color)

	-- Aperçu : on enlève ce qui tourne autour du pet.
	if preview then
		for i = #k.parts, 1, -1 do
			if k.parts[i].orbit then
				k.parts[i].part:Destroy()
				table.remove(k.parts, i)
			end
		end
	end

	-- Pièce centrale : la tête. Les pets sans tête ronde (robot, pixels) en ont une invisible.
	local root = k.root
	if not root then
		root = k:box(info.color, 0.8, 0.8, 0.8, at(0, 0, 0), { alpha = 1, keep = true })
	end
	local head = root :: BasePart
	head.Name = "Tete"

	local level = if tier and GameData.PetTiers[tier] then tier else 0
	local extra = 0
	if level > 0 then
		local tint = GameData.PetTiers[level].color
		paintTier(k, level, tint)
		extra = decorateTier(k, level)
		addTierEffects(head, s, level, tint)
	end
	if not preview then
		-- Le disque au sol n'est pas le bas du pet : sans ça, les pets volants montaient deux
		-- fois trop haut et leur disque flottait (test dans Studio du 23/12).
		local low = k.low
		decorateRarity(k, order, rarity.color)
		k.low = low
	end
	addRarityEffects(head, s, order, rarity.color, level > 0)
	addThemeEffects(k, head, s, petId, order, info.color)

	-- Pack de textures lisses : comme le reste du jeu, pas de matière à texture.
	TexturePack.apply(model, true) -- pets lisses (pas de picots sur les visages)
	model.PrimaryPart = head
	return {
		model = model,
		root = head,
		parts = k.parts,
		swings = k.swings,
		feet = (k.hover - k.low) * s,
		top = (math.min(k.high, 1.5) + extra) * s,
		width = math.clamp(k.wide * 2, 1.2, 1.9) * s,
	}
end

return PetModels
