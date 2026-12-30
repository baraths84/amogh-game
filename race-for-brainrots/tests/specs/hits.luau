-- Every hit by the Husatron takes everything, on the server and on the screen, whatever else happens at that moment.
local w = newWorld({}, { friends = 5 })
local p, root, hum = w.join(7)
w.client(p)
w.run(2)
local s = w.session(p)
local Race, Hus, E, Zones = w.server("Race"), w.server("Husatron"), w.shared("Economy"), w.shared("Zones")
s.data.races = 5
Race.begin(s)
w.run(7)
local r = s.race
r.seconds = math.huge
local function now() return clock + 1000000 end
local function pile() local n = 0 for _, one in w.workspace:GetChildren() do if one.Name == "MyPile" then n += 1 end end return n end
local kinds = { "egg", "king", "cube" }
local kept, late, shown = 0, 0, 0
for try = 1, 60 do
	r.carry = {}
	for i = 1, 1 + try % 3 do table.insert(r.carry, kinds[i]) end
	r.safeUntil, r.flungUntil, r.flungTo = 0, 0, nil
	w.screen("Runner").flying = false
	hum.PlatformStand = false
	local d = 1200 + (try % 12) * 20
	root.Position = Vector3.new(0, 3, -d)
	w.server("Guard").moved(r.guard, d, 0, now() + 0.3)
	w.remotes.Race:FireClient(p, "carry", r.carry)
	r.hus.mode, r.hus.d, r.hus.x = "chase", d - 25, 0
	-- one brainrot right there, being picked up at the same moment
	r.pickups[9000 + try] = { id = 9000 + try, d = d + 2, x = 1, kind = "egg", gone = math.huge }
	r.holdId, r.holdAt = 9000 + try, now() - 5
	local before, grabAt = r.caught, (try % 12) * 0.05
	local t0 = clock
	w.run(4, function() -- grabs a moment before, at, and after the hit
		if clock - t0 >= grabAt and r.pickups[9000 + try] then w.ask(p, "grab", 9000 + try) end
		if r.caught > before then return "stop" end
	end, root, hum)
	if r.caught ~= before + 1 then error("no hit " .. try) end
	w.ask(p, "grab", 9000 + try)
	if #r.carry > 0 then kept += 1 end
	w.run(0.2, nil, root, hum)
	w.ask(p, "grab", 9000 + try)
	if #r.carry > 0 then late += 1 end
	if pile() > 0 then shown += 1 end
	r.pickups[9000 + try] = nil
	w.run(3, nil, root, hum)
	w.run(3, function() if not w.screen("Runner").flying then return "stop" end end, root, hum) -- a truck may have hit them where they landed
end
check("60 hits took everything", kept == 0 and late == 0)
check("and nothing stayed over their head", shown == 0)
check("a hit was never saved without a helmet", s.data.helmets == 0)

-- While he can't hit them, he never runs through them
r.carry = { "egg" }
local d = 2000
root.Position = Vector3.new(0, 3, -d)
w.server("Guard").moved(r.guard, d, 0, now() + 0.3)
r.hus.mode, r.hus.d, r.hus.x, r.safeUntil, r.flungUntil = "chase", d - 60, 0, now() + 6, 0
local closest, hits = 999, r.caught
hum.MoveDirection = Vector3.zero
w.run(5.5, function() closest = math.min(closest, math.abs(r.guard.d - r.hus.d)) end, root, hum)
check("he waits at a distance until he can hit again", closest > 15 and r.caught == hits and #r.carry == 1)

-- Next to the player he never swings at a bot
local bot = r.bots[1]
local hitBot = false
local runners = { [0] = { d = 1000, x = 0, safeUntil = 0, best = 0 }, { d = 975, x = 0, safeUntil = 0, best = 0 } }
local hus = Hus.new(0, 20)
hus.mode, hus.d = "chase", 974
Hus.step(hus, 10, 0.05, runners, 1, false, function(who) hitBot = who > 0 end)
check("every swing near you is for you", not hitBot)

-- How far does someone get in a valley they're too slow for, with him landing behind them?
local function meters(index, number)
	local zone = Zones.List[index]
	local legs = E.running(number)
	local you, him = zone.from * 8 + 10, Hus.new(0, legs)
	him.mode, him.d = "chase", you - C_LAND
	local start = you
	for _ = 1, 4000 do
		you += legs * 0.94 * 0.05
		if you > zone.to * 8 then return 100 end
		local got = false
		Hus.step(him, 100, 0.05, { [0] = { d = you, x = 0, safeUntil = 0, best = 0, least = Hus.least(you, number, legs) } }, 0, false, function() got = true end)
		if got then return (you - start) / 8 end
	end
	return 100
end
C_LAND = w.shared("Config").Husatron.LandBehind
local lines = {}
for index = 2, 27 do
	local need = Zones.List[index].power
	local half, most, enough = meters(index, need / 2), meters(index, need * 0.8), meters(index, need)
	table.insert(lines, `{index}: {math.floor(half)}/{math.floor(most)}/{math.floor(enough)}`)
	check(`{Zones.List[index].name}: half the speed ends within 15 m, the recommended speed gets through`, half < 15 and enough > 60)
end
print("ok  meters at 50% / 80% / 100% of the recommended speed  " .. table.concat(lines, "  "))
check("the first valley is fair for everyone", meters(1, 20) > 60)
