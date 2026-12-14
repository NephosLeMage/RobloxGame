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

local PetFollowController = {}

type PetPart = { part: BasePart, offset: CFrame, step: number? } -- step : patte qui bouge en marchant
type PetVisual = {
	model: Model,
	root: BasePart,
	parts: { PetPart },
	yaw: number, -- direction où regarde le pet (lissée)
	last: Vector3, -- position à l'image précédente (pour savoir s'il avance)
	feet: number, -- distance entre le centre de la tête et le bas des pattes
}

local visuals: { [Player]: { PetVisual } } = {}
local folder: Folder

-- Taille de la tête selon la rareté.
local SIZES = { 1.6, 1.75, 1.95, 2.15, 2.4 }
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

-- Les pets sont des têtes carrées cartoon (aucune image) : gros yeux brillants, joues roses,
-- oreilles, et des décorations selon la rareté (cornes, couronne, aura...).
local function makePet(petId: string, outline: boolean): PetVisual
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

	local isSecret = info.rarity == "Secret"
	local head = add({ Size = Vector3.one * s, Color = info.color }, CFrame.new())
	-- Bords arrondis : une plaque un peu plus claire sur le dessus.
	add(
		{ Size = Vector3.new(s * 0.9, s * 0.08, s * 0.9), Color = info.color:Lerp(WHITE, 0.2) },
		CFrame.new(0, s / 2, 0)
	)

	-- Forme spéciale (chien, télé, masque...) : certaines ont leur propre visage.
	local style = info.style
	local ownFace = style == "tv" or style == "cyclops" or style == "mask" or style == "ghost"
	local noMouth = ownFace or style == "dog" or style == "chicken"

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
	-- La bouche.
	if not noMouth then
		add(
			{ Size = Vector3.new(s * 0.16, s * 0.05, 0.08), Color = DARK },
			CFrame.new(0, -s * 0.16, -s / 2 - 0.02)
		)
	end

	-- Les oreilles (forme selon le pet).
	local variant = variantOf(petId)
	local earColor = info.color:Lerp(DARK, 0.15)
	for _, side in (if style then {} else { -1, 1 }) :: { number } do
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
			-- Oreilles de chat (cubes tournés, à moitié dans la tête).
			add(
				{ Size = Vector3.new(s * 0.3, s * 0.3, s * 0.15), Color = earColor },
				CFrame.new(side * s * 0.3, s * 0.5, 0) * CFrame.Angles(0, 0, math.rad(45))
			)
		elseif variant == 1 then
			add(
				{ Shape = Enum.PartType.Ball, Size = Vector3.one * s * 0.38, Color = earColor },
				CFrame.new(side * s * 0.42, s * 0.45, 0)
			)
		elseif variant == 2 then
			-- Grandes oreilles de lapin.
			add(
				{ Size = Vector3.new(s * 0.18, s * 0.6, s * 0.12), Color = earColor },
				CFrame.new(side * s * 0.22, s * 0.75, 0) * CFrame.Angles(0, 0, math.rad(side * -10))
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

	if style then
		decorate(style)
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
			glow.Range = 8
			glow.Brightness = 1.5
			glow.Parent = head
		end
	end

	-- Petit corps avec ventre clair, 4 pattes et une queue (sauf le fantôme qui flotte).
	if style ~= "ghost" then
		local bodyColor = info.color:Lerp(DARK, 0.12)
		local metal = style == "tv" or style == "cyclops"
		local footColor = if style == "chicken"
			then Color3.fromRGB(255, 165, 30)
			elseif metal then Color3.fromRGB(90, 95, 110)
			else info.color:Lerp(DARK, 0.3)
		add(
			{ Size = Vector3.new(s * 0.78, s * 0.5, s * 0.7), Color = bodyColor },
			CFrame.new(0, -s * 0.68, s * 0.05)
		)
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

	-- Contour noir cartoon pour ses propres pets (les "Highlight" sont limités en nombre).
	if outline then
		local highlight = Instance.new("Highlight")
		highlight.FillTransparency = 1
		highlight.OutlineColor = DARK
		highlight.OutlineTransparency = 0
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = model
	end

	model.PrimaryPart = head
	model.Parent = folder
	return {
		model = model,
		root = head,
		parts = parts,
		yaw = 0,
		last = Vector3.new(0, 1e6, 0),
		-- Le fantôme flotte un peu plus haut ; les autres marchent sur le sol.
		feet = if style == "ghost" then s * 0.7 - 1 else s * 1.1,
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

local function rebuildPets(player: Player)
	clearPets(player)
	local value = player:GetAttribute("EquippedPets")
	if typeof(value) ~= "string" or value == "" then
		return
	end
	local list = {}
	for _, petId in string.split(value, ",") do
		if GameData.Pets[petId] then
			table.insert(list, makePet(petId, player == Players.LocalPlayer))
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

local function update(dt: number)
	local t = os.clock()
	local turn = 1 - math.exp(-dt * 10) -- vitesse à laquelle le pet se tourne
	for player, list in visuals do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local look = root.CFrame.LookVector
			-- Hauteur du sol sous le joueur (par rapport au centre de son HumanoidRootPart).
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local ground = -(root.Size.Y / 2 + (if humanoid then humanoid.HipHeight else 2))
			for index, visual in list do
				-- Les pets se placent sur les côtés du joueur (gauche, droite, gauche...),
				-- jamais entre la caméra et le personnage.
				local side = if index % 2 == 1 then 1 else -1
				local rank = math.ceil(index / 2)
				local target = root.CFrame
					* CFrame.new(
						side * (2.5 + rank * 2),
						ground + visual.feet + 0.05,
						0.5 + rank * 0.8
					)
				local current = visual.last
				-- Après un portail, le pet se téléporte aussi au lieu de traverser la carte.
				local alpha = if (current - target.Position).Magnitude > 100 then 1 else 0.15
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
					entry.part.CFrame = cframe * offset
				end
			end
		end
	end
end

function PetFollowController.start()
	folder = Instance.new("Folder")
	folder.Name = "PetsVisuels"
	folder.Parent = Workspace

	Players.PlayerAdded:Connect(watchPlayer)
	Players.PlayerRemoving:Connect(clearPets)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	RunService.RenderStepped:Connect(update)
end

return PetFollowController
