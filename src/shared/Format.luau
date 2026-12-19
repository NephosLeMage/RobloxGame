--!strict
-- Affichage des grands nombres : 1500 -> "1.5K", 2300000 -> "2.3M".

local SUFFIXES = {
	"",
	"K",
	"M",
	"B",
	"T",
	"Qa",
	"Qi",
	"Sx",
	"Sp",
	"Oc",
	"No",
	"De",
	"UDe",
	"DDe",
	"TDe",
	"QaDe",
}

local Format = {}

function Format.number(n: number): string
	n = math.floor(n)
	if n < 1000 then
		return tostring(n)
	end
	local index = 1
	local value = n
	while value >= 1000 and index < #SUFFIXES do
		value /= 1000
		index += 1
	end
	-- Un chiffre après la virgule, sans ".0" inutile.
	local text = string.format("%.1f", math.floor(value * 10) / 10)
	text = string.gsub(text, "%.0$", "")
	return text .. SUFFIXES[index]
end

-- Durée lisible : 42 -> "42s", 75 -> "1:15", 7980 -> "2h 13m".
function Format.duration(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	if seconds < 60 then
		return `{seconds}s`
	elseif seconds < 3600 then
		return string.format("%d:%02d", seconds // 60, seconds % 60)
	end
	return string.format("%dh %02dm", seconds // 3600, (seconds % 3600) // 60)
end

-- Chance en « 1 sur n » (demande de Nephos du 15/12 : « 1/n au lieu de X % »).
-- percent = chance en pourcentage : 25 -> "1/4", 0.5 -> "1/200", 60 -> "1/1.7".
function Format.odds(percent: number): string
	if percent <= 0 then
		return "-"
	end
	local n = 100 / percent
	if n < 10 then
		local text = string.format("%.1f", math.floor(n * 10 + 0.5) / 10)
		text = string.gsub(text, "%.0$", "")
		return `1/{text}`
	elseif n < 10000 then
		return `1/{math.floor(n + 0.5)}`
	end
	return `1/{Format.number(n + 0.5)}`
end

-- Multiplicateur court : 1.25 -> "1.25", 1.5 -> "1.5", 2 -> "2", 155.4 -> "155".
function Format.multiplier(value: number): string
	if value >= 100 then
		return Format.number(value)
	end
	local text = string.format("%.2f", value)
	text = string.gsub(text, "0+$", "")
	text = string.gsub(text, "%.$", "")
	return text
end

return Format
