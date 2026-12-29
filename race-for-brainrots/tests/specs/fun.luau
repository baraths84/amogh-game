-- The bat, racers who swing back, power-ups, jumps and special races.
local Mode = nil
local function world(options)
	options.friends = options.friends or 5
	local w = newWorld({}, options)
	local p, root, human = w.join(7)
	w.client(p)
	w.run(1)
	return w, p, root, human
end
local w, p, root = world({})
local Race, Config, Fun, Sessions = w.server("Race"), w.shared("Config"), w.server("Fun"), w.server("Sessions")
local s = w.session(p)
local FunView = w.screen("FunView")
local function events(name)
	local n, last = 0, nil
	for _, e in w.events do if e[1] == name then n, last = n + 1, e end end
	return n, last
end
s.data.races = 1
s.data.tips.glance = true
Race.begin(s)
check("no bat yet in the second race", not s.race.fun.on and next(s.race.fun.powers) == nil)
w.ask(p, "bat")
w.run(8)
check("and a swing does nothing", events("batted") == 0 and not FunView.on)
Race.cancel(s)

s.data.races = 3
s.special = nil
w.run(0.1)
Race.begin(s)
local race = s.race
w.run(0.2)
check("a bat from the third race on", race.fun.on and FunView.on)
check("power-ups lie on the track", next(race.fun.powers) ~= nil)
race.hus.busyUntil = math.huge -- he isn't part of this
w.ask(p, "bat")
check("no swing before GO", events("batted") == 0)
w.run(6)
local function beside(bot, dx)
	race.guard.trustUntil = math.huge
	root.CFrame = CFrame.new(bot.x + dx, 3, -bot.d)
	race.guard.d, race.guard.x = bot.d, bot.x + dx
end
local bot = race.bots[1]
for i = 2, 5 do race.bots[i].d = 900 + i * 30 race.bots[i].speed = 0 end
bot.speed, bot.tripAt, bot.homeAt = 0, math.huge, math.huge
bot.carry = { "duck", "king", "egg", "sock", "apple", "duck" }
beside(bot, 40)
w.ask(p, "bat")
check("too far away", bot.state ~= "flung")
race.fun.batAt = 0
beside(bot, 6)
local before = 0
for _ in race.pickups do before += 1 end
w.ask(p, "bat")
check("BONK", bot.state == "flung" and #bot.carry == 0)
local dropped = {}
for _, one in race.pickups do if one.dropped then table.insert(dropped, one) end end
check("they drop what they carried, up to four", #dropped == Config.Bat.Drops)
local best = false
for _, one in dropped do best = best or one.kind == "king" end
check("the best one is there", best)
check("the screen shows it", events("batted") == 1)
bot.state, bot.safeUntil = "run", 0
w.ask(p, "bat")
check("not again right away", events("batted") == 1)
check("they fly away", math.abs(bot.toX - bot.fromX) > 10 or math.abs(bot.toD - bot.fromD) > 10)
-- Taking one
local one = dropped[1]
race.guard.d, race.guard.x = one.d, one.x
root.CFrame = CFrame.new(one.x, 3, -one.d)
w.ask(p, "hold", one.id)
w.run(1.2, function() root.CFrame = CFrame.new(one.x, 3, -one.d) end)
local coming = #race.coming
w.ask(p, "grab", one.id)
check("yours now", #race.carry == 1 and race.carry[1] == one.kind)
check("nothing new grows where it lay", #race.coming == coming)
w.run(Config.Bat.DropLasts + 1, function() race.hus.busyUntil = math.huge root.CFrame = CFrame.new(50, 3, -one.d) for _, b in race.bots do b.carry = {} end race.fun.backAt = math.huge end)
local left = 0
for _, x in race.pickups do if x.dropped then left += 1 end end
check("the others are gone after a while", left == 0)

-- They swing back
bot.state, bot.speed, bot.tripAt = "run", 0, math.huge
race.carry = { "duck", "king" }
race.safeUntil, race.fun.backAt = 0, 0
race.guard.trustUntil = math.huge
local lifted = false
w.run(12, function()
	if events("struck") > 0 then return end
	bot.state = "run"
	root.CFrame = CFrame.new(bot.x + 5, 3, -bot.d)
	lifted = lifted or race.fun.swing ~= nil
end)
check("the bat goes up first", events("lift") >= 1 and lifted)
check("then they hit you, and you lose the newest one", events("struck") == 1 and #race.carry == 1 and race.carry[1] == "duck")
local _, struck = events("struck")
check("it lies right there", struck[6].kind == "king" and math.abs(struck[6].d - struck[3]) < 20)
w.run(3)
-- Getting out of the way
race.fun.swing = { who = 1, at = 0 }
race.guard.d = bot.d + 60
root.CFrame = CFrame.new(bot.x, 3, -(bot.d + 60))
race.safeUntil = 0
w.run(0.3, function() root.CFrame = CFrame.new(bot.x, 3, -(bot.d + 60)) end)
check("too late, they miss", events("whiff") == 1 and #race.carry == 1)
-- Only so often
race.fun.backs, race.fun.backAt, race.safeUntil = Config.Bat.BackMost, 0, 0
w.run(5, function() bot.state = "run" root.CFrame = CFrame.new(bot.x + 5, 3, -bot.d) end)
check("only a few times in a race", events("lift") == 1)

-- POWER-UPS
local function run_into(kind)
	local id = race.fun.nextPower
	race.fun.nextPower += 1
	local at = race.guard
	race.fun.powers[id] = { id = id, kind = kind, d = at.d + 3, x = at.x }
	w.run(0.2, function() root.CFrame = CFrame.new(at.x, 3, -at.d) end)
	return race.fun.powers[id] == nil
end
for id in race.fun.powers do race.fun.powers[id] = nil end
local clock = function() return w.workspace:GetServerTimeNow() end
check("turbo", run_into("turbo") and race.boostUntil > clock() + 4 and w.screen("Runner").turboUntil > os.clock() + 4)
check("shield", run_into("shield") and race.fun.shieldUntil > clock() + 10)
check("its bubble", w.workspace.Race:FindFirstChild("Shield") ~= nil)
race.carry = { "duck" }
race.hus.mode, race.hus.d, race.hus.x, race.safeUntil, race.vipUntil = "chase", race.guard.d - 6, race.guard.x, 0, 0
w.ask(p, "touched")
check("the shield stops the Husatron", events("shielded") == 1 and #race.carry == 1 and race.hus.mode == "fly")
w.run(0.2)
check("one time", race.fun.shieldUntil == 0 and w.workspace.Race:FindFirstChild("Shield") == nil)
race.hus.mode, race.hus.busyUntil = "sleep", math.huge
race.carry = {}
for id, x in race.pickups do if not x.mine then x.d, x.x, x.gone = race.guard.d + 5, race.guard.x, math.huge end end
check("magnet", run_into("magnet"))
w.run(2, function() root.CFrame = CFrame.new(race.guard.x, 3, -race.guard.d) race.hus.busyUntil = math.huge end)
check("fills the backpack without holding E", #race.carry == Sessions.capacity(s))
check("and not more", #race.carry <= Sessions.capacity(s))
check("giant bat", run_into("giant") and race.fun.giantUntil > clock())
for _, b in race.bots do b.state, b.safeUntil, b.d, b.x, b.carry = "run", 0, race.guard.d + 4, race.guard.x + 5, {} end
race.fun.batAt = 0
w.ask(p, "bat")
local flying = 0
for _, b in race.bots do flying += if b.state == "flung" then 1 else 0 end
check("hits everyone at once", flying == #race.bots)
-- They come back
race.fun.coming = { { at = clock() - 1, d = 500 } }
w.run(0.2)
local back = false
for _, x in race.fun.powers do back = back or x.d == 500 end
check("another one turns up later", back)
-- The Golden Bat
race.fun.giantUntil, race.fun.batAt = 0, 0
s.data.boosts.bat = 60
for _, b in race.bots do b.state, b.safeUntil, b.d = "run", 0, race.guard.d + 600 end
race.bots[1].d, race.bots[1].x = race.guard.d + 16, race.guard.x
race.share = 1
w.ask(p, "bat")
check("the Golden Bat reaches farther", race.bots[1].state == "flung")
s.data.boosts.bat = 0
Race.cancel(s)
w.screen("RaceView")
-- SPECIAL RACES
for _, one in Config.Special.List do
	s.special = one.id
	Race.begin(s)
	local r = s.race
	check(one.name, r.fun.special == one.id)
	w.run(0.3)
	if one.id == "golden" then
		local gold, all = 0, 0
		for _, x in r.pickups do all += 1 gold += if string.find(x.kind, "+golden", 1, true) then 1 else 0 end
		check(`{math.floor(gold / all * 100)}% is golden`, gold / all > 0.15 and gold / all < 0.4)
	elseif one.id == "moon" then
		check("little gravity", w.workspace.Gravity == Config.Special.MoonGravity)
	else
		local n = 0
		for _ in r.fun.powers do n += 1 end
		check(`{n} power-ups`, n > 150)
	end
	w.run(1)
	r.start -= 300
	w.run(1)
	check("it ends", s.race == nil)
	w.run(0.5)
	check("and everything is as before", near(w.workspace.Gravity, 196.2, 0.1) and w.service("Lighting"):FindFirstChild("SpecialRace") == nil)
end
local n = 0
local random = Random.new(5)
for _ = 1, 2000 do
	if Fun.new(true, 9, 0, nil, function() return random:NextNumber() end).special then n += 1 end
end
check(`a special race in 1 of {math.floor(2000 / n * 10) / 10}`, near(n / 2000, Config.Special.chance, 0.04))
check("never for beginners", Fun.new(true, 3, 0, nil, function() return 0 end).special == nil and Fun.new(false, 9, 0, "moon", function() return 0 end).special == nil)

-- Every brainrot of a valley found: more money from then on
local B = w.shared("Brainrots")
s.data.found = {}
local plain = Sessions.bonus(s)
for i, one in B.ByHome[1] do
	check("not before the last one", Sessions.bonus(s) == plain)
	Sessions.give(s, one.id .. (if i == 2 then "+golden" else ""))
end
check("a whole valley pays", near(Sessions.bonus(s), plain * (1 + Config.PageBonus), 1e-9) and B.pages(s.data.found) == 1)
