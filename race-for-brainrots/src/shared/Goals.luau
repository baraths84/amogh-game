--!strict
-- What a player is closest to getting. The results show it after every race, so there's always
-- one more thing to race for.
local Economy = require(script.Parent.Economy)
local Zones = require(script.Parent.Zones)

export type Goal = { words: string, detail: string, share: number }
export type Standing = { speedShown: number, money: number, rebirths: number }

local Goals = {}

function Goals.next(now: Standing): Goal
	local price = Economy.rebirthPrice(now.rebirths)
	local best: Goal = {
		words = if now.money >= price then "You can rebirth now!" else "Your next rebirth",
		detail = `${Economy.short(math.min(now.money, price))} / ${Economy.short(price)}`,
		share = math.clamp(now.money / price, 0, 1),
	}
	for _, zone in Zones.List do
		if zone.speed > now.speedShown then
			local share = now.speedShown / zone.speed
			if share > best.share then
				best = { words = `Fast enough for {zone.name}`, detail = `Speed {Economy.short(now.speedShown)} / {Economy.short(zone.speed)}`, share = share }
			end
			break
		end
	end
	return best
end

return Goals
