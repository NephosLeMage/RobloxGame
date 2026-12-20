--!strict
-- Le dessin de chaque œuf (demande de Nephos du 19/12 : « rendre chaque œuf unique »).
-- Chaque œuf a son motif sur la coquille (pois, rayures, spirale, taches, étoiles...) et
-- un objet sur le dessus (feuille, cactus, champignon, flamme, couronne, auréole...).
-- Utilisé par le serveur (œufs posés dans le monde, EggSystem) et par le client
-- (animation d'éclosion, HatchController) : le même œuf aux deux endroits.
-- Tout est fait en Parts (aucune image).

local EggLooks = {}

type Look = {
	pattern: string, -- motif sur la coquille
	topper: string, -- objet sur le dessus
	second: Color3?, -- 2e couleur (sinon : un clair de la couleur de l'œuf)
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local WHITE = rgb(255, 255, 255)

local LOOKS: { [string]: Look } = {
	prairie = { pattern = "dots", topper = "sprout", second = WHITE },
	foret = { pattern = "stripes", topper = "leaves", second = rgb(60, 120, 50) },
	plage = { pattern = "zigzag", topper = "starfish", second = rgb(255, 240, 200) },
	desert = { pattern = "spots", topper = "cactus", second = rgb(200, 150, 80) },
	canyon = { pattern = "stripes", topper = "rocks", second = rgb(170, 80, 50) },
	neige = { pattern = "dots", topper = "snowcap", second = WHITE },
	glacier = { pattern = "stripes", topper = "ice", second = rgb(210, 245, 255) },
	marais = { pattern = "spots", topper = "lilypad", second = rgb(70, 110, 40) },
	champignons = { pattern = "dots", topper = "mushroom", second = WHITE },
	cristaux = { pattern = "stars", topper = "crystals", second = rgb(220, 170, 255) },
	bonbons = { pattern = "spiral", topper = "lollipop", second = WHITE },
	ruines = { pattern = "stripes", topper = "pyramid", second = rgb(240, 200, 90) },
	cendres = { pattern = "cracks", topper = "smoke", second = rgb(60, 55, 60) },
	volcan = { pattern = "cracks", topper = "flame", second = rgb(255, 140, 30) },
	etoiles = { pattern = "stars", topper = "star", second = rgb(255, 240, 120) },
	jungle = { pattern = "spots", topper = "palm", second = rgb(40, 110, 50) },
	recif = { pattern = "dots", topper = "coral", second = rgb(255, 130, 160) },
	arcenciel = { pattern = "rainbow", topper = "cloud", second = WHITE },
	neon = { pattern = "neonStripes", topper = "antenna", second = rgb(0, 255, 230) },
	galaxie = { pattern = "stars", topper = "planetRing", second = rgb(200, 160, 255) },
	levy = { pattern = "checker", topper = "kingCross", second = rgb(30, 30, 35) },
	-- Grand œuf admin (20/12) : damier rouge et blanc, couronne en or.
	grandmaster = { pattern = "checker", topper = "goldCrown", second = WHITE },
	celeste = { pattern = "dots", topper = "halo", second = rgb(255, 230, 140) },
	robuxSmall = { pattern = "stripes", topper = "coin", second = rgb(255, 215, 60) },
	robuxBig = { pattern = "spiral", topper = "crown", second = rgb(255, 255, 255) },
}

-- Construit le motif et l'objet du dessus de l'œuf `eggId` dans `parent`.
-- center = centre de l'œuf ; a = demi-largeur, b = demi-hauteur (en studs).
function EggLooks.decorate(
	eggId: string,
	color: Color3,
	center: CFrame,
	a: number,
	b: number,
	parent: Instance
)
	local look: Look = LOOKS[eggId] or { pattern = "zigzag", topper = "none", second = nil }
	local k = a / 2.6 -- taille par rapport à un œuf du monde
	local second = look.second or color:Lerp(WHITE, 0.55)
	local dark = color:Lerp(Color3.new(0, 0, 0), 0.3)

	local function piece(props: { [string]: any }): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Reflectance = 0.1
		for key, value in props do
			(p :: any)[key] = value
		end
		p.Parent = parent
		return p
	end
	-- Boule étirée (une Part « Ball » reste toujours ronde : on prend un maillage sphère).
	local function oval(position: Vector3, size: Vector3, c: Color3): Part
		local p = piece({ Size = size, CFrame = CFrame.new(position), Color = c })
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end
	local function ball(position: Vector3, diameter: number, c: Color3, neon: boolean?): Part
		return piece({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * diameter,
			CFrame = CFrame.new(position),
			Color = c,
			Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		})
	end
	-- Point de la coquille dans la direction `normal` (repère de l'œuf).
	local function surface(normal: Vector3): Vector3
		local n = normal.Unit
		return (center * CFrame.new(n.X * a, n.Y * b, n.Z * a)).Position
	end
	-- Petite boule à moitié enfoncée dans la coquille.
	local function bead(normal: Vector3, diameter: number, c: Color3, neon: boolean?)
		local d = diameter * k
		ball(surface(normal) - center:VectorToWorldSpace(normal.Unit) * d * 0.3, d, c, neon)
	end
	local function onSphere(theta: number, y: number): Vector3
		local horizontal = math.sqrt(math.max(0, 1 - y * y))
		return Vector3.new(math.cos(theta) * horizontal, y, math.sin(theta) * horizontal)
	end
	-- Bande pleine autour de l'œuf, à la hauteur y (-1 en bas, 1 en haut).
	local function ring(y: number, thickness: number, c: Color3, neon: boolean?)
		local radius = a * math.sqrt(math.max(0, 1 - y * y)) + 0.06 * k
		piece({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(thickness * k, radius * 2, radius * 2),
			CFrame = center * CFrame.new(0, y * b, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Color = c,
			Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		})
	end
	local top = center * CFrame.new(0, b, 0)
	local function at(x: number, y: number, z: number): Vector3
		return (top * CFrame.new(x * k, y * k, z * k)).Position
	end

	-- Motif de la coquille.
	local pattern = look.pattern
	if pattern == "zigzag" then
		for i = 0, 17 do
			bead(onSphere(i / 18 * math.pi * 2, if i % 2 == 0 then 0.12 else -0.12), 0.8, second)
		end
	elseif pattern == "dots" then
		for i = 1, 10 do
			local y = if i % 2 == 0 then 0.55 else -0.4
			bead(
				onSphere(i / 10 * math.pi * 2 + (if i % 2 == 0 then 0.3 else 0), y),
				1.3,
				if i % 3 == 0 then dark else second
			)
		end
	elseif pattern == "stripes" then
		ring(0.45, 0.45, second)
		ring(0, 0.55, dark)
		ring(-0.45, 0.45, second)
	elseif pattern == "neonStripes" then
		ring(0.4, 0.3, second, true)
		ring(-0.05, 0.3, rgb(255, 60, 200), true)
		ring(-0.5, 0.3, second, true)
	elseif pattern == "rainbow" then
		local colors = {
			rgb(255, 90, 90),
			rgb(255, 170, 60),
			rgb(255, 235, 80),
			rgb(110, 220, 110),
			rgb(90, 170, 255),
			rgb(170, 110, 255),
		}
		for i, c in colors do
			ring(0.6 - (i - 1) * 0.24, 0.42, c)
		end
	elseif pattern == "spiral" then
		for i = 0, 26 do
			local t = i / 26
			bead(onSphere(t * math.pi * 4, 0.75 - t * 1.5), 0.75, second)
		end
	elseif pattern == "spots" then
		for i = 1, 6 do
			bead(onSphere(i / 6 * math.pi * 2, if i % 2 == 0 then 0.35 else -0.3), 1.9, second)
		end
	elseif pattern == "stars" then
		for i = 1, 14 do
			local y = math.sin(i * 1.7) * 0.75
			bead(onSphere(i * 2.4, y), if i % 4 == 0 then 0.9 else 0.5, second, true)
		end
	elseif pattern == "cracks" then
		for line = 1, 4 do
			local theta0 = line / 4 * math.pi * 2
			for step = 0, 6 do
				local y = 0.6 - step * 0.2
				local theta = theta0 + (if step % 2 == 0 then 0.12 else -0.12)
				bead(onSphere(theta, y), 0.45, second, true)
			end
		end
	elseif pattern == "checker" then
		for row = 0, 2 do
			for i = 0, 11 do
				bead(
					onSphere(i / 12 * math.pi * 2, 0.4 - row * 0.4),
					0.85,
					if (i + row) % 2 == 0 then second else WHITE
				)
			end
		end
	end

	-- Objet du dessus.
	local topper = look.topper
	if topper == "sprout" then
		piece({
			Size = Vector3.new(0.25, 1, 0.25) * k,
			CFrame = CFrame.new(at(0, 0.4, 0)),
			Color = rgb(70, 170, 60),
		})
		for _, side in { -1, 1 } do
			local leaf =
				oval(at(side * 0.5, 0.9, 0), Vector3.new(1, 0.3, 0.6) * k, rgb(110, 210, 80))
			leaf.CFrame = CFrame.new(at(side * 0.5, 0.9, 0))
				* CFrame.Angles(0, 0, math.rad(side * -25))
		end
	elseif topper == "leaves" or topper == "palm" then
		local count = if topper == "palm" then 5 else 3
		for i = 1, count do
			local angle = i / count * math.pi * 2
			piece({
				Size = Vector3.new(0.35, 0.2, 1.6) * k,
				CFrame = CFrame.new(at(0, 0.2, 0))
					* CFrame.Angles(0, angle, 0)
					* CFrame.new(0, 0.25 * k, 0.7 * k)
					* CFrame.Angles(math.rad(-25), 0, 0),
				Color = if i % 2 == 0 then rgb(60, 150, 60) else rgb(100, 200, 80),
			})
		end
	elseif topper == "starfish" or topper == "star" then
		local c = if topper == "star" then rgb(255, 230, 90) else rgb(255, 130, 90)
		for i = 1, 5 do
			piece({
				Size = Vector3.new(0.4, 0.3, 1.1) * k,
				CFrame = CFrame.new(at(0, 0.2, 0))
					* CFrame.Angles(0, i / 5 * math.pi * 2, 0)
					* CFrame.new(0, 0, 0.45 * k),
				Color = c,
				Material = if topper == "star"
					then Enum.Material.Neon
					else Enum.Material.SmoothPlastic,
			})
		end
	elseif topper == "cactus" then
		piece({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(1.4, 0.6, 0.6) * k,
			CFrame = CFrame.new(at(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = rgb(80, 170, 80),
		})
		piece({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.6, 0.4, 0.4) * k,
			CFrame = CFrame.new(at(0.45, 0.7, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = rgb(80, 170, 80),
		})
		ball(at(0, 1.35, 0), 0.35 * k, rgb(255, 120, 170))
	elseif topper == "rocks" then
		ball(at(-0.3, 0.25, 0.1), 0.7 * k, rgb(150, 110, 90))
		ball(at(0.35, 0.2, -0.1), 0.55 * k, rgb(120, 90, 75))
		ball(at(0, 0.55, 0), 0.45 * k, rgb(170, 130, 100))
	elseif topper == "snowcap" then
		oval(at(0, -0.25, 0), Vector3.new(2.4, 1, 2.4) * k, WHITE)
		ball(at(0, 0.35, 0), 0.5 * k, rgb(255, 90, 90))
	elseif topper == "ice" or topper == "crystals" then
		local c = if topper == "ice" then rgb(170, 230, 255) else rgb(190, 110, 255)
		for i = 0, 2 do
			local shard = piece({
				Size = Vector3.new(0.4, 1.3 - i * 0.25, 0.4) * k,
				CFrame = CFrame.new(at((i - 1) * 0.35, 0.5, 0))
					* CFrame.Angles(0, math.rad(45), math.rad((i - 1) * 20)),
				Color = c,
				Material = if topper == "ice" then Enum.Material.Glass else Enum.Material.Neon,
				Transparency = if topper == "ice" then 0.25 else 0,
			})
			shard.Reflectance = 0.3
		end
	elseif topper == "lilypad" then
		piece({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.15, 1.6, 1.6) * k,
			CFrame = CFrame.new(at(0, 0, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = rgb(90, 190, 90),
		})
		ball(at(0.2, 0.3, 0.1), 0.55 * k, rgb(255, 150, 200))
	elseif topper == "mushroom" then
		piece({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.7, 0.5, 0.5) * k,
			CFrame = CFrame.new(at(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = rgb(250, 240, 220),
		})
		oval(at(0, 0.75, 0), Vector3.new(1.7, 0.8, 1.7) * k, rgb(230, 60, 70))
		ball(at(0.4, 0.95, 0.2), 0.3 * k, WHITE)
		ball(at(-0.35, 0.95, -0.25), 0.25 * k, WHITE)
	elseif topper == "lollipop" then
		piece({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(1.2, 0.15, 0.15) * k,
			CFrame = CFrame.new(at(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = WHITE,
		})
		piece({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.25, 1.1, 1.1) * k,
			CFrame = CFrame.new(at(0, 1.4, 0)),
			Color = rgb(255, 110, 170),
		})
		piece({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.27, 0.6, 0.6) * k,
			CFrame = CFrame.new(at(0, 1.4, 0)),
			Color = WHITE,
		})
	elseif topper == "pyramid" then
		for level = 0, 2 do
			local size = 1.2 - level * 0.4
			piece({
				Size = Vector3.new(size, 0.3, size) * k,
				CFrame = CFrame.new(at(0, 0.15 + level * 0.3, 0)),
				Color = rgb(240, 200, 100),
			})
		end
	elseif topper == "smoke" then
		for i = 0, 2 do
			local puff = ball(
				at(0.15 * (i - 1), 0.3 + i * 0.45, 0),
				(0.8 - i * 0.15) * k,
				rgb(150, 145, 150)
			)
			puff.Transparency = 0.15
		end
	elseif topper == "flame" then
		ball(at(0, 0.35, 0), 0.9 * k, rgb(255, 90, 30), true)
		ball(at(0, 0.85, 0), 0.6 * k, rgb(255, 170, 40), true)
		ball(at(0, 1.2, 0), 0.35 * k, rgb(255, 235, 120), true)
	elseif topper == "coral" then
		for i = 1, 3 do
			piece({
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.9, 0.25, 0.25) * k,
				CFrame = CFrame.new(at(0, 0.35, 0))
					* CFrame.Angles(0, i * 2.1, math.rad(90 - 25))
					* CFrame.new(0.2 * k, 0, 0),
				Color = rgb(255, 120, 150),
			})
			ball(
				at(math.cos(i * 2.1) * 0.35, 0.8, math.sin(i * 2.1) * 0.35),
				0.35 * k,
				rgb(255, 170, 190)
			)
		end
	elseif topper == "cloud" then
		for i = -1, 1 do
			ball(
				at(i * 0.45, 0.25 + (if i == 0 then 0.2 else 0), 0),
				(if i == 0 then 0.9 else 0.7) * k,
				WHITE
			)
		end
	elseif topper == "antenna" then
		piece({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(1, 0.12, 0.12) * k,
			CFrame = CFrame.new(at(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = rgb(200, 200, 210),
		})
		ball(at(0, 1.05, 0), 0.4 * k, rgb(255, 60, 200), true)
	elseif topper == "planetRing" then
		local ringPart = piece({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.12, a * 2.9, a * 2.9),
			CFrame = center * CFrame.Angles(math.rad(20), 0, math.rad(90)),
			Color = second,
			Material = Enum.Material.Neon,
			Transparency = 0.35,
		})
		ringPart.Name = "Anneau"
	elseif topper == "kingCross" or topper == "crown" or topper == "goldCrown" then
		-- Couronne violette : en or, elle disparaissait sur le Big Robux Egg (doré).
		-- En or sur le Grandmaster Egg (rouge), où elle se voit bien.
		local c = if topper == "kingCross"
			then rgb(30, 30, 35)
			elseif topper == "goldCrown" then rgb(255, 200, 40)
			else rgb(150, 60, 230)
		piece({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.35, 1.3, 1.3) * k,
			CFrame = CFrame.new(at(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = c,
			Reflectance = 0.3,
		})
		if topper == "kingCross" then
			piece({
				Size = Vector3.new(0.25, 0.9, 0.25) * k,
				CFrame = CFrame.new(at(0, 0.7, 0)),
				Color = c,
			})
			piece({
				Size = Vector3.new(0.7, 0.25, 0.25) * k,
				CFrame = CFrame.new(at(0, 0.8, 0)),
				Color = c,
			})
		else
			for i = 0, 4 do
				local angle = i / 5 * math.pi * 2
				-- Une pointe de couronne et une perle au bout.
				piece({
					Size = Vector3.new(0.3, 0.8, 0.3) * k,
					CFrame = CFrame.new(at(math.cos(angle) * 0.5, 0.6, math.sin(angle) * 0.5)),
					Color = c,
					Reflectance = 0.3,
				})
				ball(
					at(math.cos(angle) * 0.5, 1.1, math.sin(angle) * 0.5),
					0.3 * k,
					if i % 2 == 0 then rgb(255, 70, 120) else rgb(90, 200, 255),
					true
				)
			end
		end
	elseif topper == "halo" then
		piece({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.15, 1.8, 1.8) * k,
			CFrame = CFrame.new(at(0, 0.8, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = rgb(255, 235, 130),
			Material = Enum.Material.Neon,
		})
		for _, side in { -1, 1 } do
			oval(
				center:PointToWorldSpace(Vector3.new(side * (a + 0.5 * k), 0.4 * b, 0)),
				Vector3.new(0.4, 1.6, 1.1) * k,
				WHITE
			)
		end
	elseif topper == "coin" then
		piece({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.3, 1.2, 1.2) * k,
			CFrame = CFrame.new(at(0, 0.75, 0)) * CFrame.Angles(0, math.rad(90), 0),
			Color = rgb(255, 205, 50),
			Reflectance = 0.35,
		})
	end
end

return EggLooks
