--!strict
-- Le dessin des barrières entre les mondes (23/12). Le mur d'énergie et ses règles restent dans
-- GateSystem ; ici, ce qui dit « c'est fermé » : un gros cadenas endormi au milieu de l'arche,
-- tenu par des chaînes, et des bornes lumineuses le long du mur.
--
-- Tout est dans un modèle « Verrou » : quand le joueur ouvre le monde, son écran le fait
-- disparaître (UIController.refreshGates). Les autres joueurs le voient encore chez eux.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sculpt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sculpt"))

local GateModels = {}

local at, light, dark = Sculpt.at, Sculpt.light, Sculpt.dark
local rgb = Color3.fromRGB
local GOLD, INK, NEON, METAL = Sculpt.GOLD, Sculpt.INK, Sculpt.NEON, Sculpt.METAL

local STEEL = rgb(176, 184, 206)

-- base = milieu de la barrière, -Z vers l'intérieur du monde ; opening = demi-largeur de
-- l'arche ; width = largeur du mur.
function GateModels.lock(
	base: CFrame,
	opening: number,
	width: number,
	color: Color3,
	parent: Instance
)
	local model = Instance.new("Model")
	model.Name = "Verrou"
	-- On le voit depuis le monde d'avant : l'avant du dessin regarde de ce côté.
	local k = Sculpt.new(model, base * CFrame.Angles(0, math.pi, 0), 1, { shadows = false })

	-- Le cadenas : corps doré arrondi, plaque de la couleur du monde, anse en acier.
	local y = 9
	k:group(at(0, y, -2.9), function()
		k:box(dark(GOLD, 0.18), 7.4, 6.2, 2.2, at(0, 0, 0.3), METAL)
		k:box(GOLD, 6.6, 6.9, 2.6, at(0, 0, 0.2), METAL)
		k:box(color, 5, 5.1, 0.5, at(0, 0, -1.2))
		for _, side in { -1, 1 } do
			k:box(STEEL, 1.1, 3, 1.1, at(side * 2, 4.7, 0.2), METAL)
			k:box(STEEL, 1.05, 2.4, 1.05, at(side * 1.45, 6.7, 0.2, 0, 0, side * 42), METAL)
			-- Il dort : deux paupières baissées et des joues roses.
			k:box(
				INK,
				1.3,
				0.34,
				0.3,
				at(side * 1.35, 0.95, -1.5, 0, 0, side * -10),
				{ smooth = true }
			)
			k:oval(
				rgb(255, 150, 160),
				0.9,
				0.5,
				0.3,
				at(side * 1.75, 0.1, -1.48),
				{ smooth = true }
			)
		end
		k:box(STEEL, 2.4, 1.1, 1.1, at(0, 7.45, 0.2), METAL)
		-- Le trou de la serrure fait la bouche.
		k:disc(INK, 1.2, 0.3, at(0, -0.5, -1.5), { smooth = true })
		k:tri(INK, 1.1, 1.7, 0.3, at(0, -2.1, -1.5), { smooth = true })
	end)

	-- Une chaîne de chaque côté, qui pend un peu jusqu'aux colonnes.
	for _, side in { -1, 1 } do
		local from, to = 3.9, opening - 1.4
		local links = 5
		for i = 1, links do
			local t = (i - 0.5) / links
			local x = from + (to - from) * t
			local sag = math.sin(t * math.pi) * 1.3
			local slope = math.cos(t * math.pi) * -22
			k:box(
				if i % 2 == 0 then STEEL else light(STEEL, 0.2),
				2.4,
				if i % 2 == 0 then 0.45 else 1.2,
				if i % 2 == 0 then 1.2 else 0.45,
				at(side * x, y + 0.6 - sag, -2.6, 0, 0, side * slope),
				METAL
			)
		end
		-- Les bornes : socle, et pointe de la couleur du monde.
		for i = 1, 3 do
			local x = side * (opening + 5 + (width / 2 - opening - 12) * i / 3)
			k:box(dark(color, 0.45), 2.6, 7, 2.6, at(x, 3.5, 0))
			k:box(light(color, 0.35), 1.9, 1.9, 1.9, at(x, 8.6, 0, 45, 0, 35.26), NEON)
		end
	end
	model.Parent = parent
end

return GateModels
