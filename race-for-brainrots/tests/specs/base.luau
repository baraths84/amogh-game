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
check("slots by rebirth: 10, 15, 16, 17, 18, 23, 24, 25, 26, 31... without an end", (function()
	for i, n in { 10, 15, 16, 17, 18, 23, 24, 25, 26, 31, 32, 33, 34, 39 } do if E.slots(i - 1) ~= n then return false end end
	return true
end)())
check("1.5x money per rebirth", near(E.bonus(1, 2), 2.25, 1e-9))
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

-- Shops open by holding E at their circle
for _, shop in { "SpeedShop", "StrengthShop" } do
	local zone = w.workspace.Map[shop].Zone.Position
	root.Position = Vector3.new(zone.X, zone.Y, zone.Z)
	w.run(0.6)
	check(shop .. " stays closed when you only walk by", not gui[shop].Visible)
	local prompt
	for _, one in w.workspace.Map[shop].Keeper:GetDescendants() do if one.Name == "Open" then prompt = one end end
	check("its prompt says hold E", prompt.KeyboardKeyCode == Enum.KeyCode.E and prompt.HoldDuration > 0 and prompt.Enabled)
	prompt.Triggered:Fire()
	w.run(0.6)
	check(shop .. " opens when you hold E", gui[shop].Visible and not prompt.Enabled)
	S.earn(s, 1e6)
	w.run(0.3)
	for _, key in if shop == "SpeedShop" then { "speed" } else { "strength", "backpack" } do
		local run0, room0 = S.speed(s), S.capacity(s)
		press(shop, key .. 1, "Buy")
		check(key .. " can be bought", s.data[key] == 1)
		if key ~= "backpack" then
			S.earn(s, 2e11)
			local cost, had = E.upgradesPrice(key, 1, 5), s.data.money
			press(shop, key .. 5, "Buy")
			check("+5 " .. key .. " costs the same as five times +1", s.data[key] == 6 and s.data.money <= had - cost + 1e4)
			press(shop, key .. 10, "Buy")
			check("+10 " .. key, s.data[key] == 16)
			local box = gui[shop].Body:FindFirstChild(key .. 10)
			check("the numbers say now and after", E.long(box.To.Text) > E.long(box.From.Text))
			box.Robux.Activated:Fire()
			check("the Robux button says it isn't on sale yet", string.find(w.notes[#w.notes], "isn't on sale yet") ~= nil and s.data[key] == 16)
		end
		if key == "speed" then check("and you're faster", S.speed(s) > run0) end
		if key == "backpack" then check("and you carry one more", S.capacity(s) == room0 + 1) end
	end
	root.Position = Vector3.new(0, 3, 84)
	w.run(0.6)
	check(shop .. " closes when you leave", not gui[shop].Visible)
end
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
check("later rebirths get very hard", E.rebirthPrice(4) == 4e11 and E.rebirthPrice(12) / E.rebirthPrice(11) == 20 and E.rebirthPrice(900) < math.huge)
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
check("the gear opens the settings", gui.Settings.Visible)
press("Settings", "Body", "SlowMode")
check("Slow Mode walks", hum.WalkSpeed == 16)
press("Settings", "Body", "SlowMode")
check("and off again", hum.WalkSpeed > 16)
-- Side menu
for _, name in { "Shop", "Rebirth", "Trade", "Index" } do
	press("Side", name)
	check(name .. " opens", gui[name].Visible)
	press(name, "Close")
	check(name .. " closes", not gui[name].Visible)
end
-- The Robux shop
press("Side", "Shop")
local field = {}
for _, one in gui.Shop.List:GetChildren() do field[one.Name] = one.Face end
check("everything on one page, with prices", field.vip.Buy ~= nil and field.strength10 ~= nil and string.find(field.juice.Buy.Words.Text, "49") ~= nil)
check("the lucky block is on top, with its chances and one button", gui.Shop.List.block.Position.Y.Offset < gui.Shop.List.juice.Position.Y.Offset and #field.block.Odds:GetChildren() == 5 and string.find(field.block.Buy.Words.Text, "49") ~= nil)
s.passes.money = true s.dirty = true
w.run(1.2)
check("a pass you have says YOURS", field.money.Buy.Words.Text == "YOURS")
s.passes.money = nil s.dirty = true
press("Shop", "Close")
-- Base skins
local base = function() return w.workspace.Bases:FindFirstChild("Base1") end
check("there's no yellow button", base():FindFirstChild("UpgradeButton") == nil)
check("and no sign for the skins", base():FindFirstChild("SkinSign") == nil)
w.screen("Panels").show("ItemShop")
press("ItemShop", "List", "BaseSkins", "Face", "Buy")
check("the item shop opens the skins", gui.Skins.Visible and not gui.Skins.Field.rainbow.Visible)
check("the Husatron one needs valley 27", string.find(gui.Skins.Field.husatron.Buy.Words.Text, "27") ~= nil)
s.data.money = 0
press("Skins", "Field", "candy", "Buy")
check("a skin isn't free", s.data.skin == "classic" and not s.data.skins.candy)
s.data.money = 2e+20
press("Skins", "Field", "galaxy", "Buy")
w.run(1.2)
check("you can buy any of them", s.data.skin == "galaxy" and s.data.money < 2e+20 and #w.workspace.Bases:GetChildren() == 4)
check("the best one counts", S.bonus(s, true) == 3)
check("the base is built again with it", base():FindFirstChild("Decor") ~= nil)
press("Skins", "Field", "husatron", "Buy")
w.ask(p, "skin", "rainbow")
w.ask(p, "skin", "nonsense")
check("no skipping ahead", not s.data.skins.husatron and not s.data.skins.rainbow and s.data.skin == "galaxy")
local kept = s.data.money
press("Skins", "Field", "classic", "Buy")
w.run(1.2)
check("switching back is free and keeps the bonus", s.data.skin == "classic" and s.data.money == kept and S.bonus(s, true) == 3)
local far = s.data.best
s.data.best = 2650
w.ask(p, "skin", "husatron")
check("the Husatron one after valley 27", s.data.skin == "husatron" and S.bonus(s, true) == 4)
s.data.best = far
press("Skins", "Close")
for _, skin in w.shared("Skins").List do
	check(skin.name .. " base isn't too heavy", #w.shared("Skins").decor(skin.id, 3) <= 125)
end
-- Items
for _ = 1, 10 do S.give(s, "egg") end
S.give(s, "king")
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
local stood = root.Position
root.Position = (base().Slots.Slot1.CFrame * CFrame.new(-6, 4, 0)).Position
w.run(1)
local button = base().Slots.Slot1:FindFirstChild("LevelButton")
check("the orange button shows price and levels", button ~= nil and button:FindFirstChild("Levels", true).Text == "Level 1 > Level 2")
s.data.money = E.levelPrice(top.kind, 1)
button.Level.Triggered:Fire() w.run(0.5)
check("holding E there buys a level", top.level == 2 and s.data.money < E.levelPrice(top.kind, 1))
check("which earns 1.5 times as much", math.abs(S.income(s) - before - was * 0.5) < 0.01)
check("the button and the name say so", button:FindFirstChild("Levels", true).Text == "Level 2 > Level 3" and string.find(base().Slots.Slot1.Tag:GetChildren()[2].Text .. base().Slots.Slot1.Tag:GetChildren()[3].Text, "Lv 2") ~= nil)
check("the next one costs more", E.levelPrice(top.kind, 2) > E.levelPrice(top.kind, 1) and E.levelPrice(top.kind, 4000) < math.huge)
root.Position = stood
w.ask(p, "level", 999) w.ask(p, "level", "x") w.run(0.3)
-- Rebirths
s.data.money = 2000
press("Side", "Rebirth")
press("Rebirth", "Go")
check("a rebirth isn't free", s.data.rebirths == 0)
for n = 1, 11 do
	s.data.money = E.rebirthPrice(s.data.rebirths)
	s.data.speed = 9
	press("Rebirth", "Go")
	check(`rebirth {n} works`, s.data.rebirths == n and s.data.speed == 0 and #s.data.items == 11)
	local floors = 0
	for _, part in base():GetChildren() do if part.Name == "Floor" then floors += 1 end end
	check(`the base has {#E.floors(n)} floors`, floors == #E.floors(n))
	local pads = 0
	for _, part in base().Slots:GetChildren() do if string.sub(part.Name, 1, 3) == "Pad" then pads += 1 end end
	check(`and {E.slots(n)} pads`, pads == E.slots(n))
end
check("levels stay after a rebirth", top.level == 2)
check("stored brainrots moved onto new slots", (function() for _, i in s.data.items do if not i.slot then return false end end return true end)())
press("Rebirth", "Close")
-- Every upper floor can be walked into: stairs, landing and door line up, with room for a head
local plots = w.shared("Plots")
local inBase = plots.place(s.plot):Inverse()
local steps, walls = {}, {}
for _, part in base():GetChildren() do
	if part.ClassName ~= "Part" then continue end
	local at = (inBase * part.CFrame).Position
	local one = { x = at.X, y = at.Y, z = at.Z, sx = part.Size.X / 2, sy = part.Size.Y / 2, sz = part.Size.Z / 2 }
	if part.Name == "Step" and at.X < -20 or part.Name == "Landing" then table.insert(steps, one) end
	if part.CanCollide then table.insert(walls, one) end
end
local blocked, tops = 0, {}
for _, step in steps do
	local top = step.y + step.sy
	tops[math.floor(top + 0.5)] = true
	for _, wall in walls do
		local under = wall.y - wall.sy
		if math.abs(wall.x - step.x) < wall.sx + 1 and math.abs(wall.z - step.z) < wall.sz + 1 and under > top + 2 and under < top + 6 then blocked += 1 end
	end
end
check("nothing hangs in your face on the stairs", blocked == 0)
local reached = true
for floor = 2, #E.floors(11) do reached = reached and tops[plots.FloorTop + (floor - 1) * plots.FloorHeight] ~= nil end
check("the stairs reach every floor", reached)
-- The tallest base next to another one
local clash = 0
for i = 1, 8 do for j = 1, 8 do if i ~= j then
	local over = plots.place(j):Inverse() * plots.place(i)
	for _, step in steps do
		local at = (over * CFrame.new(step.x - step.sx, 0, step.z)).Position
		if math.abs(at.X) < plots.Width / 2 + 2 and math.abs(at.Z) < plots.Depth / 2 + 2 then clash += 1 end
	end
end end end
check("and don't run into the neighbors", clash == 0)
-- Standing on a pad upstairs takes only that floor's money
for _, item in s.data.items do item.cash = 2e+14 end
S.give(s, "bee").slot = 21
for _, i in s.data.items do i.cash = 2e+14 end
local up = base().Slots:FindFirstChild("Pad21").Position
root.Position = Vector3.new(up.X, up.Y + 3, up.Z)
w.run(0.25)
local paid = 0
for _, i in s.data.items do if i.cash < 1.8e+14 then paid += 1 end end
check("a pad upstairs pays only its own slot", paid == 1)
root.Position = Vector3.new(0, 3, 84)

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
s.data.found.anchor = true s.dirty = true
press("Side", "Index")
local page = gui.Index.Body.All.Page
check("the index opens on valley 1", page:FindFirstChild("Card_sock") ~= nil and page.Top.Title.Text == "STARTER VALLEY")
gui.Index.Body.All.Valleys.Valley20.Activated:Fire()
w.run(0.2)
check("and turns to any other valley", page:FindFirstChild("Card_chest") ~= nil and page:FindFirstChild("Card_sock") == nil)
check("what you found shows its name, the rest is a secret", page.Card_anchor:FindFirstChild("Name").Text == "Ancorotto Vacanziero" and page.Card_chest:FindFirstChild("Name").Text == "???")
press("Index", "Mine")
check("my brainrots are listed", #gui.Index.Body.Mine:GetChildren() >= 12)
gui.Index.Body.Mine:FindFirstChild("Cell").Activated:Fire()
local had = #s.data.items
press("Index", "Foot", "Place")
local out = 0
for _, i in s.data.items do if not i.slot then out += 1 end end
check("STORE takes one off its slot", out == 1)
press("Index", "Foot", "Best")
out = 0
for _, i in s.data.items do if not i.slot then out += 1 end end
check("PLACE BEST puts it back", out == 0)
press("Index", "Foot", "Sell")
check("selling asks first", #s.data.items == had)
press("Index", "Foot", "Sell")
check("then sells", #s.data.items == had - 1)
press("Index", "Body", "All")
-- Storage limit
for _ = 1, 130 do S.give(s, "egg") end
check("storage has a limit", #s.data.items == C.MaxItems)
S.give(s, "planet")
local planets = 0
for _, i in s.data.items do if i.kind == "planet" then planets += 1 end end
check("a full storage still keeps a rare one", planets == 1 and #s.data.items == C.MaxItems)
-- Other buttons
press("Settings", "Body", "Sound") press("Settings", "Body", "Sound")
press("Tests", "Test")
for _, name in { "money", "levels", "brainrots", "rebirth" } do press("Tests", name) end
check("the Studio test buttons work", s.data.rebirths == 12)
press("Index", "Close")
local map = w.workspace.Map
for _, one in { { "Speed", "SpeedShop" }, { "Strength", "StrengthShop" } } do
	press("Go", one[1])
	w.run(0.4)
	local gap = root.Position - map[one[2]].Zone.Position
	check("the " .. one[1] .. " button takes you to the shop and opens it", math.abs(gap.X) < 1 and math.abs(gap.Z) < 1 and gui[one[2]].Visible)
end
w.ask(p, "go", "Gate") w.ask(p, "go", {})
gui.StrengthShop.Close.Activated:Fire()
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
press("Go", "Race")
w.run(0.3)
check("the JOIN RACE button starts a race", s.race ~= nil)
w.ask(p, "go", "SpeedShop")
w.run(0.1)
check("no shop trips during a race", root.Position.Z < 0)
w.run(6.5)
press("Tests", "ahead")
check("+200 m works", s.race.guard.d > 780)
gui.Dash.Activated:Fire()
press("Tests", "hurry")
w.run(6)
check("5 seconds left works", s.race == nil and gui:FindFirstChild("Results") ~= nil)
press("Results", "Ok")
check("the results close", gui:FindFirstChild("Results") == nil)
