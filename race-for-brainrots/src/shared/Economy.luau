--!strict
-- The sums the server and the screens share: speed, weight, prices, income.
local Brainrots = require(script.Parent:WaitForChild("Brainrots"))
local Config = require(script.Parent:WaitForChild("Config"))
local Storms = require(script.Parent:WaitForChild("Storms"))
local Zones = require(script.Parent:WaitForChild("Zones"))

local Economy = {}

function Economy.meters(z: number): number
	return math.clamp(-z / Config.StudsPerMeter, 0, Config.TrackMeters)
end

-- Points of speed. They have no maximum. The screen shows Economy.shown of them.
function Economy.speed(level: number, rebirths: number): number
	local bonus = 1 + Config.Rebirth.speed * math.min(rebirths, 10)
	return (Config.BaseSpeed + level + math.max(0, level - Config.SpeedFlat) ^ 3 // Config.SpeedCurve) * bonus
end

Economy.shown = Zones.shown

-- What the screen shows for a strength level. It grows like speed does.
function Economy.might(level: number): number
	return Zones.shown(Economy.speed(level, 0))
end

-- The first level that shows at least this much, no higher than most
function Economy.levelFor(shown: number, from: number, most: number, show: (number) -> number): number
	local low, high = from, math.max(from, most)
	while low < high do
		local middle = (low + high) // 2
		if show(middle) >= shown then
			high = middle
		else
			low = middle + 1
		end
	end
	return low
end

-- How many studs a second these points really are, with empty hands
function Economy.running(speed: number): number
	local early = 1 - math.exp(-math.max(0, speed - Config.BaseSpeed) / Config.EarlyOver)
	local legs = Config.BaseSpeed * (speed / Config.BaseSpeed) ^ Config.RunPower * (1 + Config.EarlyLegs * early)
	local extra = legs - Config.EasySpeed
	if extra <= 0 then
		return legs
	end
	local room = Config.TopSpeed - Config.EasySpeed
	return Config.EasySpeed + room * extra / (extra + room)
end

function Economy.capacity(level: number): number
	return Config.StartBackpack + level
end

-- What's left of your speed with these weights on your head. The heaviest one is
-- free, so one brainrot is normal speed. With no strength, five are about half.
function Economy.weightShare(weights: { number }, strength: number): number
	local total, heaviest = 0, 0
	for _, weight in weights do
		total += weight
		heaviest = math.max(heaviest, weight)
	end
	local extra = (total - heaviest) / (1 + 0.1 * strength)
	return math.max(Config.MinSpeedShare, 1 - 0.1 * extra ^ 1.16)
end

-- The weights of a list of brainrot ids
function Economy.weights(kinds: { string }): { number }
	local out = {}
	for _, kind in kinds do
		table.insert(out, Brainrots.ById[kind].weight)
	end
	return out
end

function Economy.kilos(kinds: { string }): number
	local total = 0
	for _, kind in kinds do
		total += Brainrots.ById[kind].weight * 100
	end
	return math.floor(total + 0.5)
end

-- base is the bonus of the best base skin they own
function Economy.bonus(base: number, rebirths: number): number
	return base * Config.Rebirth.money ^ rebirths
end

local function round(price: number): number
	price = math.min(price, 1e300) -- numbers end soon after that
	local size = 10 ^ math.max(0, math.floor(math.log10(price)) - 1)
	return math.floor(price / size + 0.5) * size
end

-- The price of the next level, or nil if there isn't one
function Economy.upgradePrice(which: string, level: number): number?
	local upgrade = (Config.Upgrades :: any)[which]
	return if upgrade.max and level >= upgrade.max then nil else math.min(1e300, round(upgrade.first * upgrade.growth ^ math.max(0, level - (upgrade.easy or 0)) * (upgrade.early or 1) ^ math.min(level, upgrade.easy or 0)))
end

-- What several levels cost together, or nil if there aren't that many left
function Economy.upgradesPrice(which: string, level: number, count: number): number?
	local total = 0
	for i = 0, count - 1 do
		local price = Economy.upgradePrice(which, level + i)
		if not price then
			return nil
		end
		total += price
	end
	return total
end

-- What a brainrot of this level makes in a second, before your own bonus
-- best is what their best other brainrot makes. Only the ones from the Jingle Egg go by it.
function Economy.earns(kind: string, level: number, best: number?): number
	local times = Brainrots.ById[kind].best
	if times then
		return math.max(Brainrots.ById[kind].income, (best or 0) * times)
	end
	return Brainrots.ById[kind].income * Config.Level.times ^ (level - 1)
end

-- What a huss of this level is: how many seconds it lasts, and how many you have per race
function Economy.huss(level: number): (number, number)
	local rules = Config.Huss
	return rules.seconds + rules.longer * level, rules.husses + level // rules.moreEvery
end

-- How much training the next huss level takes, or nil at the highest one
function Economy.training(level: number): number?
	return if level >= Config.Huss.most then nil else Config.Huss.first * Config.Huss.growth ^ level
end

-- What buying or upgrading the huss trainer costs, or nil if it's the best one
function Economy.trainerPrice(level: number): number?
	return if level >= Config.Trainer.most then nil else round(Config.Trainer.first * Config.Trainer.growth ^ level)
end

-- What the Fuse Machine makes of these: the cheapest one that earns more than all of them together,
-- and what that costs. It keeps the best mutation and trait among them. nil if there is no such one.
function Economy.fuse(kinds: { string }): (string?, number)
	local sum, best, bonus = 0, "", 0
	for _, kind in kinds do
		local one = Brainrots.ById[kind]
		if not one or one.limited or one.bound or kind~=kinds[1] then
			return nil, 0
		end
		local plain = Storms.split(kind)
		local income = Brainrots.ById[plain].income
		sum += income
		if one.income / income > bonus then
			best, bonus = kind, one.income / income
		end
	end
	local result: Brainrots.Kind? = nil
	for _, one in Brainrots.List do
		if one.income > sum and (not result or one.income < result.income) then
			result = one
		end
	end
	if not result or #kinds < Config.Fuse.needs then
		return nil, 0
	end
	local id = result.id .. string.sub(best, #Storms.split(best) + 1)
	return id, math.max(1, round(Brainrots.ById[id].income * Config.Fuse.seconds))
end

-- The level after a Speed or Strength Boost
function Economy.boosted(level: number): number
	local shown = Economy.might(level)
	return math.max(level + 1, Economy.levelFor(shown + math.max(Config.Boost.least, shown * Config.Boost.share), level, 1e6, Economy.might))
end

-- What the next level costs. There is no last one.
function Economy.levelPrice(kind: string, level: number): number
	return math.max(1, round(Brainrots.ById[kind].income * (if Brainrots.ById[kind].slow then Config.Level.slow else 1) * Config.Level.first * Config.Level.growth ^ (level - 1)))
end

function Economy.slots(level: number): number
	return Config.FirstFloorSlots + math.clamp(level, 0, #Config.BasePrices)
end

-- Preserve storage capacity for saves from the old multi-storey layout.
function Economy.legacyExtra(rebirths: number): number
	local tail = rebirths % 4
	return math.floor(rebirths/4)*8 + (if tail > 0 then 4 + tail else 0)
end

function Economy.room(rebirths: number): number
	return math.max(Config.MaxItems, Config.FirstFloorSlots + Economy.legacyExtra(rebirths) + Config.SpareItems)
end

function Economy.rebirthPrice(rebirths: number): number
	local rules = Config.Rebirth
	local later = math.max(0, rebirths - rules.laterFrom)
	return round(rules.first * rules.growth ^ (rebirths - later) * rules.laterGrowth ^ later)
end

-- Money for finishing a race. Farther and faster is better.
function Economy.prize(meters: number, place: number, bonus: number): number
	local share = Config.RacerPrize[place] or 0.1
	return math.floor((4000 + meters * 100 * (1 + meters / 100) ^ 1.5) * share * bonus)
end

-- How lucky someone is in a race: 0 is the plain chances. boost is 1, 2 or 4.
function Economy.luck(rebirths: number, boost: number): number
	return (1 + Config.Rebirth.luck * math.min(rebirths, 10)) * boost - 1
end

-- The luck boost that counts right now
function Economy.boost(boosts: { [string]: number }): number
	return if (boosts.luck4 or 0) > 0 then 4 elseif (boosts.luck2 or 0) > 0 then 2 else 1
end

-- The chance of every rarity in a valley, out of 100 together. The race and the Luck window both use this.
function Economy.chances(zone: Zones.Zone, luck: number): { { id: string, chance: number } }
	local total = 0
	local list: { { id: string, chance: number } } = {}
	for _, rarity in Brainrots.Rarities do
		local plain = zone.odds[rarity.id]
		if plain then
			local weight = plain * (1 + luck * (rarity.order - 1) / 3)
			total += weight
			table.insert(list, { id = rarity.id, chance = weight })
		end
	end
	for _, one in list do
		one.chance *= 100 / total
	end
	return list
end

-- Which brainrot turns up at this distance. roll is a function returning 0 to 1.
function Economy.find(meters: number, luck: number, roll: () -> number): string
	local zone, here = Zones.at(meters)
	local entries = Economy.chances(zone, luck)
	local at = roll() * 100
	local picked = entries[#entries].id
	for _, entry in entries do
		at -= entry.chance
		if at <= 0 then
			picked = entry.id
			break
		end
	end
	-- Mostly the ones that live in this valley. The rest wandered in from valleys before it.
	local locals: { Brainrots.Kind }, visitors: { Brainrots.Kind } = {}, {}
	for _, one in Brainrots.ByRarity[picked] do
		if one.home == here then
			table.insert(locals, one)
		elseif one.home < here then
			table.insert(visitors, one)
		end
	end
	local kinds = if #visitors == 0 or (#locals > 0 and roll() < Config.AtHome) then locals else visitors
	if #kinds == 0 then
		kinds = { Brainrots.ByRarity[picked][1] } -- none this early, so the first one of its rarity
	end
	return kinds[math.min(#kinds, 1 + math.floor(roll() * #kinds))].id
end

-- The best one of a rarity that lives in this valley or before it
function Economy.rare(rarity: string, index: number): string
	local best = Brainrots.ByRarity[rarity][1]
	for _, one in Brainrots.ByRarity[rarity] do
		if one.home <= index and one.income > best.income then
			best = one
		end
	end
	return best.id
end

local ENDINGS = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
function Economy.short(amount: number): string
	local step = 1
	amount = math.floor(amount)
	if amount >= 1000 ^ #ENDINGS then -- past the names
		return (string.gsub(string.format("%.1e", amount), "e%+", "e"))
	end
	while amount >= 1000 and step < #ENDINGS do
		amount /= 1000
		step += 1
	end
	if step == 1 then
		return tostring(math.floor(amount))
	end
	local text = string.format(if amount >= 100 then "%d" else "%.1f", math.floor(amount * 10) / 10)
	return (string.gsub(text, "%.0$", "")) .. ENDINGS[step]
end

-- And back: "5k" is 5000. Nil if it isn't a number.
function Economy.long(words: string): number?
	local number, ending = string.match(string.lower(words), "^%s*%$?([%d%.]+)%s*(%a*)%s*$")
	local value = tonumber(number or "")
	for i, one in ENDINGS do
		if value and string.lower(one) == ending then
			return value * 1000 ^ (i - 1)
		end
	end
	return nil
end

-- The same for money a second, where 1.2 is not 1
function Economy.rate(amount: number): string
	return if amount < 10 then (string.gsub(string.format("%.1f", amount), "%.0$", "")) else Economy.short(amount)
end

return Economy
