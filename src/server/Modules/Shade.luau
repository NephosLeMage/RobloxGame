--!strict
--!native
-- Ombres plus légères (24/12, demande de Nephos : « optimiser le jeu tout en le gardant beau »).
--
-- Un arbre, c'est une vingtaine de boules de feuilles, et chacune faisait calculer son ombre.
-- Au milieu du feuillage, l'ombre d'une boule tombe en entier dans celle de ses voisines : elle
-- ne change rien à l'image. On l'éteint, et l'ombre de l'arbre reste exactement la même.
--
-- Pour chaque modèle, on regarde l'ombre de ses pièces au sol comme des ovales, pour plusieurs
-- hauteurs du soleil (chaque monde a son heure, voir AmbientController). Une pièce perd son
-- ombre si, à chaque fois, son contour est couvert par des pièces qui gardent la leur.

local Shade = {}

-- Combien l'ombre glisse sur le sol (X, Z) quand on monte d'un stud.
local SUNS = {
	Vector2.new(0, 0),
	Vector2.new(0.45, 0),
	Vector2.new(-0.45, 0),
	Vector2.new(0.4, 0.6),
	Vector2.new(-0.4, 0.6),
	Vector2.new(0.4, -0.6),
	Vector2.new(-0.4, -0.6),
}
local EDGE = 0.86 -- le bord d'une ombre est flou : ce qui dépasse à peine ne se voit pas
local MOST = 260 -- au-delà, le modèle est trop gros pour être comparé pièce par pièce

type Caster = {
	part: BasePart,
	position: Vector3,
	round: boolean,
	block: boolean,
	-- Les trois demi-axes de la pièce, dans le monde.
	x: Vector3,
	y: Vector3,
	z: Vector3,
	area: number,
}

-- L'ombre ovale d'une pièce : son centre et l'inverse de sa matrice (a b ; b c).
type Shadow = { u: number, v: number, a: number, b: number, c: number }

-- Un bloc : le rayon de soleil qui arrive en (u, v) sur le sol le traverse-t-il ?
local function crosses(caster: Caster, sun: Vector2, u: number, v: number): boolean
	local from = Vector3.new(u, 0, v) - caster.position
	local ray = Vector3.new(-sun.X, 1, -sun.Y)
	local low, high = -math.huge, math.huge
	for _, axis in { caster.x, caster.y, caster.z } do
		local length = axis:Dot(axis)
		local start, step = from:Dot(axis) / length, ray:Dot(axis) / length
		if math.abs(step) < 1e-6 then
			if math.abs(start) > 1 then
				return false
			end
		else
			local one, other = (-1 - start) / step, (1 - start) / step
			low = math.max(low, math.min(one, other))
			high = math.min(high, math.max(one, other))
		end
	end
	return low <= high
end

local function casterOf(part: BasePart): Caster
	local size, cf = part.Size / 2, part.CFrame
	local x, y, z = cf.RightVector * size.X, cf.UpVector * size.Y, cf.LookVector * size.Z
	return {
		part = part,
		position = cf.Position,
		round = part:FindFirstChildOfClass("SpecialMesh") ~= nil
			or (part:IsA("Part") and part.Shape == Enum.PartType.Ball),
		block = part:IsA("Part")
			and part.Shape == Enum.PartType.Block
			and part:FindFirstChildOfClass("SpecialMesh") == nil,
		x = x,
		y = y,
		z = z,
		area = (math.abs(x.X) + math.abs(y.X) + math.abs(z.X))
			* (math.abs(x.Z) + math.abs(y.Z) + math.abs(z.Z)),
	}
end

-- Un point du monde, posé sur le sol dans la direction du soleil.
local function onGround(point: Vector3, sun: Vector2): (number, number)
	return point.X + sun.X * point.Y, point.Z + sun.Y * point.Y
end

-- L'ovale contenu dans l'ombre de la pièce (exact pour une boule, plus petit pour un bloc).
local function shadowOf(caster: Caster, sun: Vector2): Shadow
	local u, v = onGround(caster.position, sun)
	local a, b, c = 0, 0, 0
	for _, axis in { caster.x, caster.y, caster.z } do
		local p, q = onGround(axis, sun)
		a += p * p
		b += p * q
		c += q * q
	end
	local det = math.max(a * c - b * b, 1e-6)
	return { u = u, v = v, a = c / det, b = -b / det, c = a / det }
end

-- Le contour de l'ombre d'une pièce, en quelques points.
local OUTLINE = 10
local function outlineOf(caster: Caster, sun: Vector2): { Vector2 }
	local points = {}
	local u, v = onGround(caster.position, sun)
	if not caster.round then
		-- Bloc, cylindre ou coin : ses 8 coins.
		for _, i in { -EDGE, EDGE } do
			for _, j in { -EDGE, EDGE } do
				for _, k in { -EDGE, EDGE } do
					local p, q = onGround(caster.x * i + caster.y * j + caster.z * k, sun)
					table.insert(points, Vector2.new(u + p, v + q))
				end
			end
		end
		return points
	end
	local a, b, c = 0, 0, 0
	for _, axis in { caster.x, caster.y, caster.z } do
		local p, q = onGround(axis, sun)
		a += p * p
		b += p * q
		c += q * q
	end
	-- Le cercle étiré en ovale (racine de la matrice).
	local first = math.sqrt(math.max(a, 1e-6))
	local cross = b / first
	local second = math.sqrt(math.max(c - cross * cross, 0))
	for index = 1, OUTLINE do
		local angle = index / OUTLINE * math.pi * 2
		local cos, sin = math.cos(angle) * EDGE, math.sin(angle) * EDGE
		table.insert(points, Vector2.new(u + first * cos, v + cross * cos + second * sin))
	end
	return points
end

-- Éteint les ombres qui ne servent à rien dans un modèle. Renvoie combien.
function Shade.trim(model: Instance): number
	local casters: { Caster } = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.CastShadow and part.Transparency < 1 then
			table.insert(casters, casterOf(part))
		end
	end
	if #casters < 3 or #casters > MOST then
		return 0
	end
	-- Les petites d'abord : ce sont les grandes qui gardent leur ombre.
	table.sort(casters, function(one: Caster, other: Caster): boolean
		return one.area < other.area
	end)
	local shadows: { { Shadow } } = {}
	for index, sun in SUNS do
		local list = {}
		for number, caster in casters do
			list[number] = shadowOf(caster, sun)
		end
		shadows[index] = list
	end
	local off: { [number]: boolean } = {}
	local count = 0
	for number, caster in casters do
		local covered = true
		for index, sun in SUNS do
			for _, point in outlineOf(caster, sun) do
				local inside = false
				for other, shadow in shadows[index] do
					if other ~= number and not off[other] then
						local du, dv = point.X - shadow.u, point.Y - shadow.v
						if
							shadow.a * du * du + 2 * shadow.b * du * dv + shadow.c * dv * dv
								<= 1
							or (
								casters[other].block
								and crosses(casters[other], sun, point.X, point.Y)
							)
						then
							inside = true
							break
						end
					end
				end
				if not inside then
					covered = false
					break
				end
			end
			if not covered then
				break
			end
		end
		if covered then
			off[number] = true
			caster.part.CastShadow = false
			count += 1
		end
	end
	return count
end

return Shade
