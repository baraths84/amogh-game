-- Base, shops, rebirths, index, and every button on the screen.
local w = newWorld({}, { friends = 3, studio = true })
local p, root, hum = w.join(7)
local scenery = Instance.new("Folder")
scenery.Name, scenery.Parent = "Scenery", w.workspace.Map.Track
for i = 1, 27 do
	local valley = Instance.new("Folder")
	valley.Name, valley.Parent = `Valley{i}`, scenery
	for _ = 1, 400 do Instance.new("Part").Parent = valley end
end
local arches = Instance.new("Folder")
arches.Name, arches.Parent = "Arches", w.workspace.Map.Track
for i = 1, 27 do
	local sign = Instance.new("Part")
	sign.Name, sign.Parent = `Advice{i}`, arches
	local words = Instance.new("TextLabel")
	words.Name, words.Parent = "Words", sign
end
w.client(p)
w.run(2)
do
	local one, last = arches.Advice1.Words.TextColor3, arches.Advice7.Words.TextColor3
	check("the speed signs are green or red for you", one.G > one.R and last.R > last.G)
end
local function valleys()
	local out = ""
	for i = 1, 27 do out ..= if #scenery[`Valley{i}`]:GetChildren() == 400 then "1" elseif #scenery[`Valley{i}`]:GetChildren() == 0 then "0" else "?" end
	return out
end
check("only the scenery nearby is there", valleys() == "111100000000000000000000000")
w.screen("Valleys").show(5) w.screen("Valleys").show(4) w.run(1)
check("it follows you", valleys() == "111111100000000000000000000")
w.screen("Valleys").show(1) w.run(1)
check("and comes back", valleys() == "111100000000000000000000000")
local s = w.session(p)
local E, B, C, S = w.shared("Economy"), w.shared("Brainrots"), w.shared("Config"), w.server("Sessions")
local gui = p.PlayerGui.Game
local function press(...)
	local at = gui
	for i, name in { ... } do at = at:FindFirstChild(name, i > 1) or error("no button " .. name) end
	if at.ClassName ~= "TextButton" then -- a list can have the same name as its tab
		for _, other in at.Parent:GetChildren() do if other.Name == at.Name and other.ClassName == "TextButton" then at = other end end
	end
	at.Activated:Fire()
	w.run(1.1)
end
-- Rules from Barath
check("there are 100 brainrots", #B.List == 100)
check("six rarities", #B.Rarities == 6 and B.Rarities[4].id == "Brainrot God" and B.Rarities[6].id == "Fantastic")
check("27 valleys, one right after the other", #w.shared("Zones").List == 27 and w.shared("Zones").List[27].to == w.shared("Config").TrackMeters)
check("10 places, and 1 more for each step of the base", E.slots(0) == 10 and E.slots(10) == 20 and E.slots(99) == 20)
check("2.25x money per rebirth", near(E.bonus(1, 2), 2.25 ^ 2, 1e-9))
for _, one in B.List do
	assert(one.weight > 0 and one.income > 0 and #w.shared("Looks").get(one.id).pieces > 4, one.id)
end
check("each has a look, weight and income", true)
local seen = {}
for _, one in B.List do seen[one.name] = true end
local count = 0
for _ in seen do count += 1 end
check("no two share a name", count == 100)
local lastRare = 0
local random = Random.new(5)
for _, m in { 50, 200, 400, 600, 900, 1100, 1500 } do
	local sum = 0
	for _ = 1, 3000 do sum += B.RarityById[B.ById[E.find(m, 0, function() return random:NextNumber() end)].rarity].order end
	assert(sum > lastRare, m)
	lastRare = sum
end
check("rarer with every valley", true)

-- No maximum
do
	local d = s.data
	local keep = { d.money, d.speed, d.strength, d.backpack }
	d.speed, d.strength, d.backpack, d.money = 500, 500, 0, 1e290
	for _, key in { "speed", "strength" } do w.ask(p, "upgrade", key, 10) w.run(0.2) check(key .. " goes on past 500", d[key] == 510) end
	for _ = 1, 4 do w.ask(p, "upgrade", "backpack", 1) w.run(0.2) end
	check("the backpack stops at 5 brainrots", S.capacity(s) == 5)
	check("the number keeps growing, your legs stay in control", S.speed(s) > 1e6 and S.running(s) > 100 and S.running(s) < C.TopSpeed)
	local last = 0
	for level = 0, 3000, 50 do local now = E.running(E.speed(level, 0)) check("always a bit faster", now > last) last = now end
	d.money, d.speed, d.strength, d.backpack = table.unpack(keep)
end
check("big numbers stay short", E.short(1.25e15) == "1.2Qa" and E.short(3.45e33) == "3.4Dc" and E.short(5e40) == "5.0e40")
check("later rebirths get very hard", E.rebirthPrice(12) / E.rebirthPrice(11) > C.Rebirth.laterGrowth * 0.9 and E.rebirthPrice(900) < math.huge)
for _, zone in w.shared("Zones").List do
	local you = E.running(zone.power) * E.weightShare({ 1, 1 }, 0) * 0.92 -- a bit is lost on turns
	local him = w.server("Husatron").speedAt(zone.from * 8 + 1) * w.server("Husatron").new(0, E.running(zone.power)).keenness
	check(`speed {zone.speed} outruns him in {zone.name}, and not by much`, you > him and you - him < 8.5)
end
check("strength makes a pile lighter", E.weightShare({ 1, 1, 1, 1, 1 }, 10) > E.weightShare({ 1, 1, 1, 1, 1 }, 0))
check("five without strength is very heavy", E.weightShare({ 1, 1, 1, 1, 1 }, 0) <= 0.55)
-- Every upgrade can be felt, also the later ones
do
	local ids = { "sock", "star", "piggy" }
	for _, one in w.shared("Brainrots").List do if one.home == 9 and #ids < 8 then table.insert(ids, one.id) end end
	local pile = E.weights({ ids[4], ids[4], ids[5], ids[5], ids[4] })
	for _, level in { 0, 1, 5, 10, 11, 15, 25, 30 } do
		local now, after = E.weightShare(pile, level), E.weightShare(pile, level + 5)
		check(`5 strength from level {level} on helps with five from valley 9`, after / now > 1.02)
	end
	for _, level in { 0, 1, 5, 10, 15, 25, 40, 60 } do
		local now, after = E.running(E.speed(level, 0)), E.running(E.speed(level + 5, 0))
		check(`5 speed from level {level} on helps`, after / now > 1.03)
	end
	check("the first speed upgrade can be felt", E.running(E.speed(1, 0)) / E.running(E.speed(0, 0)) > 1.025)
end
check("one is normal", E.weightShare({ 1 }, 0) == 1)

-- The settings
p.PlayerGui.Top.Settings.Activated:Fire()
check("the gear opens the settings", gui.Settings.Visible) press("Settings", "Close")
press("Side", "SlowMode")
check("Slow Mode walks", hum.WalkSpeed == 16)
press("Side", "SlowMode")
check("and off again", hum.WalkSpeed > 16)
-- Items
for _ = 1, 10 do S.give(s, "egg") end
S.give(s, "king")
local base = function() return w.workspace.Bases:FindFirstChild("Base1") end
w.server("Bases").show(s)
w.run(1.2)
local bySlot = S.bySlot(s)
local kings = 0
for _, item in bySlot do if item.kind == "king" then kings += 1 end end
check("a better one takes a slot from the worst", kings == 1 and #s.data.items == 11)
-- Levels
local top = S.bySlot(s)[1]
s.data.money = E.levelPrice(top.kind, 1) - 1
w.ask(p, "level", 1) w.run(0.3)
check("a level isn't free", top.level == 1)
s.data.money = E.levelPrice(top.kind, 1)
local before, was = S.income(s), E.earns(top.kind, 1) * S.bonus(s)
w.ask(p, "level", 1) w.run(0.5)
check("a level can be bought", top.level == 2)
check("which earns 1.5 times as much", math.abs(S.income(s) - before - was * 0.5) < 0.01)
check("the next one costs more", E.levelPrice(top.kind, 2) > E.levelPrice(top.kind, 1) and E.levelPrice(top.kind, 4000) < math.huge)
w.ask(p, "level", 999) w.ask(p, "level", "x") w.run(0.3)
-- Rebirths
s.data.money = 2000 s.data.speed = 9
w.ask(p, "rebirth") w.run(0.3)
check("a rebirth isn't free", s.data.rebirths == 0)
s.data.money = E.rebirthPrice(0)
w.ask(p, "rebirth") w.run(0.3)
check("and needs 5,000 speed", s.data.rebirths == 0)
for n = 1, 11 do
	s.data.money, s.data.speed = E.rebirthPrice(s.data.rebirths), 40
	w.ask(p, "rebirth") w.run(1.1)
	check(`rebirth {n} works`, s.data.rebirths == n and s.data.speed == 0 and #s.data.items == 11)
end
check("levels stay after a rebirth", top.level == 2)
-- Index
local homes = 0
for i = 1, 27 do homes += if #B.ByHome[i] >= 3 and #B.ByHome[i] <= 5 then 1 else 0 end
check("every valley is home to 3 to 5 brainrots", homes == 27)
local roll = Random.new(11)
local early, atHome = 0, 0
for i, zone in w.shared("Zones").List do
	for _ = 1, 200 do
		local one = B.ById[E.find(zone.from + 50, 0, function() return roll:NextNumber() end)]
		if one.home > i then early += 1 end
		if one.home == i then atHome += 1 end
	end
end
check("hardly ever does one turn up before its own valley", early < 27 * 200 * 0.03)
check("many live where you find them", atHome > 27 * 200 * 0.3)
local findable = 0
for _, one in B.List do findable += if (w.shared("Zones").List[one.home].odds[one.rarity] or 0) > 0 then 1 else 0 end
check("all 100 can be found in their own valley", findable == 100)
-- Storage limit
for _ = 1, 130 do S.give(s, "egg") end
check("storage has a limit", #s.data.items == C.MaxItems)
S.give(s, "planet")
local planets = 0
for _, i in s.data.items do if i.kind == "planet" then planets += 1 end end
check("a full storage still keeps a rare one", planets == 1 and #s.data.items == C.MaxItems)
-- The basketball court
local function court() return w.workspace.Court end
local spot = w.shared("Plots").court(s.plot)
local screen = court().Screen
local function buy() screen.Buy.Triggered:Fire() w.run(0.5) end
root.CFrame = CFrame.new(-290, 3, 280)
s.data.money = 30000
buy()
check("the court can't be bought from far away", s.data.trainer == 0)
w.run(1)
check("and nothing pops up there", not court().LockSpot.Lock.Enabled and not court().HussSpot.Huss.Enabled)
root.CFrame = spot * CFrame.new(0, 3, -4) w.run(1)
s.data.money = 29800
buy()
check("the sign says so on both sides", screen.Words.Title.Text == "Buy Court" and screen.Behind.Title.Text == "Buy Court")
check("the court isn't free", s.data.trainer == 0 and court().LockSpot.Lock.Enabled)
root.CFrame = spot * CFrame.new(0, 3, 0)
w.run(3)
check("and does nothing before you buy it", s.data.huss == 0 and s.data.hussTrained == 0)
s.data.money = 30000
buy()
check("it costs $150", s.data.trainer == 1 and s.data.money < 20000)
check("the lock is gone", not court().LockSpot.Lock.Enabled and court().HussSpot.Huss.Enabled)
w.run(18)
check("just standing on it trains your huss", s.data.huss >= 1)
local play = gui:FindFirstChild("PlayGames", true)
check("and you can play games meanwhile", play ~= nil and play.Visible)
s.data.money = E.trainerPrice(1)
buy()
check("it can be upgraded", s.data.trainer == 2 and screen.Words.Title.Text == "Upgrade Court")
s.data.trainer, s.data.huss = 10, 19 s.data.hussTrained = E.training(19) - 1 s.dirty = true
w.run(1)
s.data.money = 2e+32
w.ask(p, "trainer") w.run(1)
local long, many = E.huss(s.data.huss)
check("the best huss lasts 6 seconds, six times a race", s.data.huss == 20 and math.abs(long - 6) < 0.01 and many == 6 and s.data.trainer == 10)
for i = 1, w.shared("Plots").Count do -- the way from the race to the COLLECT ZONE stays free
	local Plots = w.shared("Plots")
	local at = Plots.place(i):PointToObjectSpace(Plots.court(i).Position)
	check("court " .. i .. " isn't in the way", math.abs(at.X) - Plots.Court > 4.5)
end
root.CFrame = CFrame.new(0, 3, 60) w.run(0.5)
w.ask(p, "race")
w.run(0.3)
check("the RACE button starts a race", s.race ~= nil)
w.ask(p, "go", "Upgrades")
w.run(0.1)
check("no shop trips during a race", root.Position.Z < 0)
w.run(6.5)
press("Tests", "Test") press("Tests", "ahead")
check("+200 m works", s.race.guard.d > 780)
gui.Dash.Activated:Fire()
press("Tests", "hurry")
w.run(6)
check("5 seconds left works", s.race == nil and gui:FindFirstChild("Results") ~= nil)
press("Results", "Ok")
check("the results close", gui:FindFirstChild("Results") == nil)
