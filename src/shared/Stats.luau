--!strict
-- The game's maths. No Roblox services in here, so it can be tested anywhere.
local Config = require(script.Parent.Config)

export type Data = {
	strength: number,
	stamina: number,
	aura: number,
	rebirths: number,
	timePlayed: number,
}

local Stats = {}

function Stats.new(): Data
	return { strength = 0, stamina = 0, aura = 0, rebirths = 0, timePlayed = 0 }
end

function Stats.multiplier(rebirths: number): number
	return Config.RebirthMultiplier ^ rebirths
end

-- Strength and stamina must both reach this number to rebirth.
function Stats.rebirthNeed(rebirths: number): number
	return math.floor(Config.RebirthBaseNeed * Config.RebirthNeedGrowth ^ rebirths / 10 + 0.5) * 10
end

function Stats.canRebirth(strength: number, stamina: number, rebirths: number): boolean
	local need = Stats.rebirthNeed(rebirths)
	return strength >= need and stamina >= need
end

function Stats.rebirth(data: Data): boolean
	if not Stats.canRebirth(data.strength, data.stamina, data.rebirths) then
		return false
	end
	data.strength = 0
	data.stamina = 0
	data.rebirths += 1
	return true
end

function Stats.level(strength: number, stamina: number): number
	return math.floor(math.sqrt((strength + stamina) / 10)) + 1
end

function Stats.maxEnergy(stamina: number): number
	return Config.BaseEnergy + 10 * math.sqrt(stamina)
end

function Stats.auraTier(aura: number): Config.AuraTier
	local best = Config.AuraTiers[1]
	for _, tier in Config.AuraTiers do
		if aura >= tier.min then
			best = tier
		end
	end
	return best
end

-- 950 -> "950", 1234 -> "1.23K", 5600000 -> "5.6M"
function Stats.format(value: number): string
	local suffixes = { "", "K", "M", "B", "T", "Qa", "Qi" }
	local index = 1
	while value >= 1000 and index < #suffixes do
		value /= 1000
		index += 1
	end
	if index == 1 then
		return tostring(math.floor(value))
	end
	local text = string.format("%.2f", math.floor(value * 100) / 100)
	text = string.gsub(text, "%.?0+$", "")
	return text .. suffixes[index]
end

return Stats
