--!strict
-- What makes a race a party: the bat that everyone has, racers who swing back, power-ups on
-- the track, and special races now and then. Race.luau calls all of this; none of it is in
-- the first two races of someone new. Everything is decided here, a screen can only ask to swing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Course = require(script.Parent.Course)
local Racers = require(script.Parent.Racers)

export type Power = { id: number, kind: string, d: number, x: number }
export type Fun = {
	on: boolean,
	special: string?, -- golden, moon or power
	powers: { [number]: Power }, nextPower: number,
	coming: { { at: number, d: number } },
	traps: { { id: number, d: number, x: number, expires: number } },
	trapsLeft: number, nextTrap: number,
	batAt: number, -- when they can swing again
	giantUntil: number, magnetUntil: number, shieldUntil: number,
	pullAt: number,
	backAt: number, backs: number, -- when a racer may swing back, and how often one did
	swing: { who: number, at: number }?,
	lastD: number,
	hits: number,
}

local Fun = {}

local function choose(roll: () -> number): string
	local list = Config.Powers.List
	return list[1 + math.floor(roll() * #list) % #list].id
end

local function place(fun: Fun, d: number, roll: () -> number): Power
	local x = 0
	for _ = 1, 8 do
		x = ({ -36, -18, 0, 18, 36 })[1 + math.floor(roll() * 5) % 5]
		if Course.clear(x, d, 5) then
			break
		end
	end
	local one: Power = { id = fun.nextPower, kind = choose(roll), d = d, x = x }
	fun.nextPower += 1
	fun.powers[one.id] = one
	return one
end

function Fun.new(on: boolean, races: number, start: number, sure: string?, roll: () -> number): Fun
	local special: string? = nil
	if on and (sure or (races >= Config.Special.from and roll() < Config.Special.chance)) then
		local list = Config.Special.List
		special = sure or list[1 + math.floor(roll() * #list) % #list].id
	end
	local fun: Fun = {
		on = on, special = special, powers = {}, nextPower = 1, coming = {}, traps = {}, trapsLeft = 3, nextTrap = 0, batAt = 0, giantUntil = 0, magnetUntil = 0, shieldUntil = 0, pullAt = 0,
		backAt = start + Config.Bat.BackFirst, backs = 0, swing = nil, lastD = Config.StartD, hits = 0,
	}
	if on then
		for meters = 30, Config.TrackMeters - 12, if special == "power" then Config.Powers.EveryParty else Config.Powers.Every do
			place(fun, meters * Config.StudsPerMeter, roll)
		end
	end
	return fun
end

-- The power-ups they ran through since last time, and new ones where some were taken a while ago
function Fun.touch(fun: Fun, now: number, d: number, x: number, roll: () -> number): ({ Power }, { Power })
	local got: { Power }, new: { Power } = {}, {}
	local low, high = math.min(fun.lastD, d) - Config.Powers.Reach, math.max(fun.lastD, d) + Config.Powers.Reach
	if high - low > 60 then -- they were put somewhere else
		low, high = d - Config.Powers.Reach, d + Config.Powers.Reach
	end
	fun.lastD = d
	for id, one in fun.powers do
		if one.d > low and one.d < high and math.abs(one.x - x) < Config.Powers.Reach then
			fun.powers[id] = nil
			table.insert(fun.coming, { at = now + Config.Powers.Returns, d = one.d })
			table.insert(got, one)
		end
	end
	for i = #fun.coming, 1, -1 do
		if now >= fun.coming[i].at then
			local at = fun.coming[i].d
			table.remove(fun.coming, i)
			table.insert(new, place(fun, at, roll))
		end
	end
	return got, new
end

-- Everyone a swing hits, nearest first. The giant bat hits all of them.
function Fun.swing(fun: Fun, now: number, d: number, x: number, speed: number, golden: boolean, bots: { Racers.Racer }): { number }?
	if now < fun.batAt then
		return nil
	end
	local rules, giant = Config.Bat, now < fun.giantUntil
	fun.batAt = now + (if golden then rules.GoldWait else rules.Wait) * 0.85 -- messages don't all take equally long
	local reach = (if giant then rules.GiantReach elseif golden then rules.GoldReach else rules.Reach) + speed * 0.2
	local hit: { { who: number, far: number } } = {}
	for i, bot in bots do
		local far = math.sqrt((bot.d - d) ^ 2 + (bot.x - x) ^ 2)
		if far < reach and (bot.state == "run" or bot.state == "trip") and now >= bot.safeUntil then
			table.insert(hit, { who = i, far = far })
		end
	end
	table.sort(hit, function(a, b)
		return a.far < b.far
	end)
	local out = {}
	for i, one in hit do
		if i == 1 or giant then
			table.insert(out, one.who)
		end
	end
	fun.hits += #out
	return out
end

-- Racers who want what you have. First one lifts the bat, which you can see, and then swings:
-- whoever isn't there anymore by then gets away.
-- Gives back who starts to swing, or who has swung and if it was a hit.
function Fun.back(fun: Fun, now: number, dt: number, d: number, x: number, carries: number, safe: boolean, bots: { Racers.Racer }, roll: () -> number): (string?, number)
	local rules = Config.Bat
	local swing = fun.swing
	if swing then
		if now < swing.at then
			return nil, 0
		end
		fun.swing = nil
		local bot = bots[swing.who]
		if safe or not bot or bot.state ~= "run" or math.abs(bot.d - d) > rules.BackReach + 3 or math.abs(bot.x - x) > rules.BackReach + 3 then
			return "whiff", swing.who
		end
		return "hit", swing.who
	end
	if not fun.on or safe or carries == 0 or now < fun.backAt or fun.backs >= rules.BackMost then
		return nil, 0
	end
	for i, bot in bots do
		if bot.state == "run" and math.abs(bot.d - d) < rules.BackReach and math.abs(bot.x - x) < rules.BackReach and roll() < rules.BackChance * dt then
			fun.swing = { who = i, at = now + rules.Warns }
			fun.backAt, fun.backs = now + rules.BackWait, fun.backs + 1
			return "lift", i
		end
	end
	return nil, 0
end

return Fun
