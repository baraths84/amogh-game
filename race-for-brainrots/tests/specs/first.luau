-- The very first race of a new player.
local w = newWorld({}, { friends = 5, newcomer = true, prizes = true })
local p, root, hum = w.join(7)
w.client(p)
w.run(0.3)
local s, C = w.session(p), w.shared("Config")
local now = function() return w.workspace:GetServerTimeNow() end
local gui = p.PlayerGui.Game
local home = w.shared("Plots").place(s.plot)
local see = home:PointToObjectSpace(root.Position)
check("a new player starts inside their base", math.abs(see.X) < 1 and see.Z > -20 and see.Z < 0)
check("not a word about racing before the egg", w.workspace:FindFirstChild("Arrow") == nil and gui.Goal.Words.Text == "" and not gui.Talk.Visible)
-- The 7-day prizes (the rest of the opening is in opening_time)
s.data.egg = 2
w.ask(p, "prize") w.ask(p, "prize")
check("once a day", s.data.prizes == 1)
s.data.prizeDay -= 1 s.data.prizes = 6
w.ask(p, "prize") w.run(0.2)
check("day 7 is the special base", s.data.skins.party == true and s.data.skin == "party")
s.data.prizeDay -= 1 s.data.prizes = 13
local before = s.data.money
w.ask(p, "prize")
check("and coins the next time", s.data.prizes == 14 and s.data.money > before)

-- Someone who walks right back out
local q, body = w.join(8)
w.run(1)
local t = w.session(q)
w.server("Race").begin(t)
w.run(C.LineUpSeconds + C.CountdownSeconds + 0.5)
t.race.away = true
body.Position = Vector3.new(0, 3, -5)
w.run(0.3)
check("walking out works too, without the prize", t.race == nil and #t.data.holding == 1 and t.data.money == 0)

-- Someone who walks into the race before the egg is open gets it afterwards
local late, legs = w.join(9)
w.run(0.5)
local u = w.session(late)
w.server("Race").begin(u)
w.ask(late, "hatch")
check("no hatching during a race", u.data.egg == 1)
w.server("Race").cancel(u)
w.ask(late, "hatch")
check("but the egg is still there after it", u.data.egg == 2)

-- Someone who stands still through all of it is never caught, and never stuck
local slow, feet = w.join(10)
w.run(0.5)
local z = w.session(slow)
z.data.egg = 2
w.server("Race").begin(z)
w.run(C.LineUpSeconds + C.CountdownSeconds + 48, function() if not z.race then return "stop" end end)
check("standing still in the first race is fine", z.race == nil and #z.data.holding == 1)
while #z.data.holding > 0 do w.server("Sessions").deposit(z, 1) end
z.data.tips.aura = true

-- The far valley: they run straight at it, and never get there
for _, trying in { true, false } do
	local legs
	z.data.races, z.data.tips.prizes, z.data.tips.glance = 1, nil, nil
	w.run(2.5)
	feet.Position = Vector3.new(0, 3, 84) w.run(1)
	w.server("Race").begin(z)
	local g = z.race
	check("it starts like any race", g.glance and g.guard.d < 100 and #g.bots > 0 and g.seconds == 240)
	w.run(C.LineUpSeconds + C.CountdownSeconds + 5, function() if not g.jumpAt then return "stop" end legs = slow.Character.Humanoid legs.WalkSpeed = 20 legs.MoveDirection = if clock + 1000000 > g.start then Vector3.new(0, 0, -1) else Vector3.zero end, feet, slow.Character.Humanoid)
	check("after a few seconds of running everyone is far away", g.jumpAt == nil and -feet.Position.Z > 4900 and g.bots[1].d > 4900)
	check("a far valley with something Fantastic", g.glance and g.guard.d > 4000)
	check("with the huss button (Q)", g.husses > 0)
	for _, one in g.pickups do if one.mine then mine = one end end
	check("and it is Fantastic", w.shared("Brainrots").ById[mine.kind].rarity == "Fantastic")
	local t1, closest = clock, 999
	legs = slow.Character.Humanoid
	w.run(16, function()
		if not z.race then return "stop" end
		closest = math.min(closest, mine.d - g.guard.d)
		if clock + 1000000 > g.flungUntil then w.ask(slow, "hold", mine.id) w.ask(slow, "grab", mine.id) end
		w.server("Race").sprint(z)
		legs.WalkSpeed = if clock + 1000000 < g.start then 0 else w.server("Race").carrySpeed(g) * 1.3
		legs.MoveDirection = if trying then Vector3.new(0, 0, -1) else Vector3.zero
	end, feet, legs)
	check(`nobody gets it ({math.floor(closest)} studs short, back after {math.floor((clock - t1) * 10) / 10} s)`, z.race == nil and closest > 20 and #z.data.holding == 0 and clock - t1 < 14)
end

-- Really rare ones, now and then
z.data.races, z.data.tips.glance = 9, true
local found, where = { Secret = 0, Fantastic = 0 }, 99
for _ = 1, 3000 do
	z.nextGate = 0
	w.server("Race").begin(z)
	for _, one in z.race.pickups do
		if one.mine then
			local rarity = w.shared("Brainrots").ById[one.kind].rarity
			found[rarity] += 1
			where = math.min(where, select(2, w.shared("Zones").at(one.d / 8)))
		end
	end
	w.server("Race").cancel(z)
	clock += 0.37
end
check(`a Secret in 1 of {math.floor(3000 / found.Secret)} races, a Fantastic in 1 of {math.floor(3000 / found.Fantastic)}`, found.Secret > 70 and found.Secret < 135 and found.Fantastic > 38 and found.Fantastic < 85)
check("too far for someone new", where >= 7)
