-- Base, shops, rebirths, index, and every button on the screen.
local w = newWorld({}, { friends = 3, studio = true })
local p, root, hum = w.join(7)
w.client(p)
w.run(2)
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
check("there are 50 brainrots", #B.List == 50)
check("six rarities", #B.Rarities == 6 and B.Rarities[4].id == "Brainrot God" and B.Rarities[6].id == "Fantastic")
check("seven valleys", #w.shared("Zones").List == 7)
check("slots by rebirth: 10, 15, 16, 17, 18, 23, 24, 25, 26", (function()
	for i, n in { 10, 15, 16, 17, 18, 23, 24, 25, 26, 26 } do if E.slots(i - 1) ~= n then return false end end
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
check("no two share a name", count == 50)
local lastRare = 0
local random = Random.new(5)
for _, m in { 50, 200, 400, 600, 900, 1100, 1500 } do
	local sum = 0
	for _ = 1, 3000 do sum += B.RarityById[B.ById[E.find(m, 0, function() return random:NextNumber() end)].rarity].order end
	assert(sum > lastRare, m)
	lastRare = sum
end
check("rarer with every valley", true)

-- Shops open by walking in
for _, shop in { "SpeedShop", "StrengthShop" } do
	local zone = w.workspace.Map[shop].Zone.Position
	root.Position = Vector3.new(zone.X, zone.Y, zone.Z)
	w.run(0.6)
	check(shop .. " opens when you step in", gui[shop].Visible)
	S.earn(s, 1e6)
	w.run(0.3)
	for _, key in if shop == "SpeedShop" then { "speed" } else { "strength", "backpack" } do
		local run0, room0 = S.speed(s), S.capacity(s)
		press(shop, key .. 1, "Buy")
		check(key .. " can be bought", s.data[key] == 1)
		if key ~= "backpack" then
			S.earn(s, 1e9)
			local cost, had = E.upgradesPrice(key, 1, 5), s.data.money
			press(shop, key .. 5, "Buy")
			check("+5 " .. key .. " costs the same as five times +1", s.data[key] == 6 and s.data.money <= had - cost + 1e4)
			press(shop, key .. 10, "Buy")
			check("+10 " .. key, s.data[key] == 16)
			local box = gui[shop].Body:FindFirstChild(key .. 10)
			check("the numbers say now and after", tonumber(box.To.Text) > tonumber(box.From.Text))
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
check("strength makes a pile lighter", E.weightShare({ 1, 1, 1, 1, 1 }, 10) > E.weightShare({ 1, 1, 1, 1, 1 }, 0))
check("five without strength is very heavy", E.weightShare({ 1, 1, 1, 1, 1 }, 0) <= 0.55)
check("one is normal", E.weightShare({ 1 }, 0) == 1)

-- Slow Mode
press("Side", "SlowMode")
check("Slow Mode walks", hum.WalkSpeed == 16)
press("Side", "SlowMode")
check("and off again", hum.WalkSpeed > 16)
-- Side menu
for _, name in { "Shop", "Rebirth", "Trade", "Index" } do
	press("Side", name)
	check(name .. " opens", gui[name].Visible)
	press(name, "Close")
	check(name .. " closes", not gui[name].Visible)
end
-- Base looks
s.data.money = 0
local base = function() return w.workspace.Bases:FindFirstChild("Base1") end
base().UpgradeButton.Prompt.Triggered:Fire(p)
check("a better base isn't free", s.data.tier == 1)
s.data.money = 1e12
base().UpgradeButton.Prompt.Triggered:Fire(p)
w.run(1.2)
check("the base can be upgraded", s.data.tier == 2 and #w.workspace.Bases:GetChildren() == 8)
for _ = 1, 6 do base().UpgradeButton.Prompt.Triggered:Fire(p) end
check("up to the last one", s.data.tier == #C.BaseTiers)
-- Items
for _ = 1, 10 do S.give(s, "egg") end
S.give(s, "king")
w.server("Bases").show(s)
w.run(1.2)
local bySlot = S.bySlot(s)
local kings = 0
for _, item in bySlot do if item.kind == "king" then kings += 1 end end
check("a better one takes a slot from the worst", kings == 1 and #s.data.items == 11)
-- Rebirths
s.data.money = 10
press("Side", "Rebirth")
press("Rebirth", "Go")
check("a rebirth isn't free", s.data.rebirths == 0)
for n = 1, 6 do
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
check("stored brainrots moved onto new slots", (function() for _, i in s.data.items do if not i.slot then return false end end return true end)())
press("Rebirth", "Close")
-- Standing on a pad upstairs takes only that floor's money
for _, item in s.data.items do item.cash = 100 end
S.give(s, "bee").slot = 21
for _, i in s.data.items do i.cash = 100 end
local up = base().Slots:FindFirstChild("Pad21").Position
root.Position = Vector3.new(up.X, up.Y + 3, up.Z)
w.run(0.25)
local paid = 0
for _, i in s.data.items do if i.cash < 90 then paid += 1 end end
check("a pad upstairs pays only its own slot", paid == 1)
root.Position = Vector3.new(0, 3, 84)

-- Index
press("Side", "Index")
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
press("Sound") press("Sound")
press("Tests", "Test")
for _, name in { "money", "levels", "brainrots", "rebirth" } do press("Tests", name) end
check("the Studio test buttons work", s.data.rebirths == 7)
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
