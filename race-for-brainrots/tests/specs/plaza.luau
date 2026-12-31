-- The Christmas safe zone: four bases, the Fuse Machine, the eggs, the gift, the boards and the x2 button.
local records = {}
local w = newWorld(records, { friends = 2 })
local E, B, C, Plots = w.shared("Economy"), w.shared("Brainrots"), w.shared("Config"), w.shared("Plots")
local map = w.workspace.Map
check("there are four bases", Plots.Count == 4 and #w.workspace.Bases:GetChildren() == 4)
for i = 1, 4 do
	local at = Plots.place(i).Position
	check("base " .. i .. " stands inside the walls", math.abs(at.X) + 29 < 150 and at.Z + 28 < 160 and at.Z - 34 > 80)
	for k = 1, i - 1 do check("and not in base " .. k, math.abs(Plots.place(k).Position.X - at.X) >= 60) end
end
check("a fifth player gets a base too", Plots.place(5).Position.Z > 220)
local p = w.join(7)
w.client(p) w.run(2)
local s = w.session(p)
local root = p.Character.HumanoidRootPart
local function to(part) root.CFrame = CFrame.new(part.Position.X, 3, part.Position.Z) end
s.data.egg, s.data.races = 2, 9
-- What the machine makes
for _, one in B.List do
	local out, price = E.fuse({ one.id, one.id, one.id })
	if out then
		local sum = one.income * 3
		check("three " .. one.id .. " can become something worse or better", #out == 4 and B.ById[out[1]].income <= sum * 0.5 + 200 and B.ById[out[2]].income > sum and B.ById[out[3]].income >= B.ById[out[2]].income and B.ById[out[4]].income >= B.ById[out[3]].income and price > 0)
	end
end
do
	local sum, seen = 0, { 0, 0, 0, 0 }
	for _, way in C.Fuse.ways do sum += way.chance end
	for i = 0, 9999 do seen[E.fuseWay(i / 10000)] += 1 end
	check("the chances add up to 100, and are the real ones", sum == 100 and seen[1] == 5000 and seen[2] == 3000 and seen[3] == 1600 and seen[4] == 400)
end
check("two are not enough", E.fuse({ "egg", "egg" }) == nil)
check("a limited one stays out", E.fuse({ "egg", "egg", "supremo" }) == nil and E.fuse({ "egg", "egg", "jester" }) == nil)
check("a mutation stays", string.find(E.fuse({ "egg", "egg+lava", "egg" })[1], "+lava", 1, true) ~= nil)
check("and a trait", string.find(E.fuse({ "egg~cool", "egg+lava~cool", "egg" })[4], "+lava~cool", 1, true) ~= nil)
local S = w.server("Sessions")
s.data.items = {}
for _ = 1, 4 do S.give(s, "egg") end
local ids = {} for i = 1, 3 do ids[i] = s.data.items[i].id end
s.data.money = 200000000000
to(map.SpeedShop.Zone) w.run(0.5)
w.ask(p, "fuse", ids)
check("only at the machine", #s.data.items == 4)
to(map.Fuse.Zone) w.run(0.5)
w.ask(p, "fuse", { ids[1], ids[1], ids[1] }) w.ask(p, "fuse", "x") w.ask(p, "fuse", { 1 }) w.ask(p, "fuse", { ids[1], ids[2], 0 / 0 })
check("the same one doesn't count twice", #s.data.items == 4)
s.data.money = 0 w.ask(p, "fuse", ids)
check("it costs money", #s.data.items == 4)
s.data.money = 200000000000
w.run(1.2)
local function prompt(place, name) for _, one in place:GetDescendants() do if one:IsA("ProximityPrompt") and one.Name == name then return one end end end
prompt(map.Fuse, "Fuse").Triggered:Fire(p) w.run(0.3)
local gui = p.PlayerGui.Game
local body = gui.Fuse.Body
check("the window opens", gui.Fuse.Visible)
local function cells() local out = {} for _, one in body.Bag:GetChildren() do if one.Name == "Cell" then table.insert(out, one) end end return out end
check("with all your brainrots", #cells() == 4)
for _ = 1, 3 do cells()[1].Activated:Fire() end
w.run(0.2)
check("without chances there is only the better one", body.Result2.Visible and not body.Result1.Visible and body.Chance2.Text == "100%")
s.maySpin = true s.dirty = true w.run(0.5)
check("it shows all four with their chances", body.Result1:FindFirstChild("Cell") ~= nil and body.Result4:FindFirstChild("Cell") ~= nil and #cells() == 1 and body.Chance1.Text == "50%" and body.Chance4.Text == "4%")
local wanted = E.fuse({ "egg", "egg", "egg" })
body.Fuse.Activated:Fire() w.run(0.5)
check("three went in and one came out", #s.data.items == 2 and table.find(wanted, s.data.items[2].kind) ~= nil and s.data.items[2].fused == true)
check("the window closes", not gui.Fuse.Visible)
w.run(4)
prompt(map.Fuse, "Fuse").Triggered:Fire(p) w.run(0.2)
to(map.Gift.Spot) w.run(0.5)
check("walking away closes it", not gui.Fuse.Visible)
-- The rest of that corner
prompt(map.Gift, "Gift").Triggered:Fire(p) w.run(0.3)
check("the gift opens the 7-day prizes", gui.Prizes.Visible)
w.screen("Panels").close()
to(map.LuckyEgg.Stand) w.run(0.3)
prompt(map.LuckyEgg, "Egg").Triggered:Fire(p) w.run(0.3)
do -- the Jingle Egg
	local Eggs, Items, Looks = w.shared("Eggs"), w.shared("Items"), w.shared("Looks")
	local eggs = gui.Eggs
	check("the Jingle Egg opens its window", eggs.Visible and eggs.Body.Shop.Visible)
	local sum = 0
	for i, want in { 40, 27, 18, 10, 4, 1 } do
		local one = Eggs.List[i]
		sum += one.chance
		check("animal " .. i .. " like in the picture", one.chance == want and eggs.Body.Shop[one.id].Chance.Text == want .. "%" and eggs.Body.Shop[one.id].Best.Words.Text == "Best +10%")
		check("it has its own look and can't be traded", #Looks.get(one.id).pieces > 10 and B.ById[one.id].bound)
	end
	check("the chances are all of it", sum == 100)
	for key, want in { eggs1 = { 1, 59 }, eggs3 = { 3, 149 }, eggs10 = { 10, 479 }, eggs50 = { 50, 2099 } } do
		check(key .. " has the price of the picture", Items.Products[key].eggs == want[1] and Items.Products[key].robux == want[2] and Items.Products[key].random)
		check("on its button too", string.gsub(eggs.Body.Shop[key].Price.Text, "[^%d]", "") == tostring(want[2]))
	end
	eggs.Body.Odds.Activated:Fire()
	check("ODDS shows the names and chances", eggs.Body.OddsList.Visible)
	eggs.Body.Odds.Activated:Fire()
	-- fair
	local got, many, random = {}, 40000, 5
	for _ = 1, many do
		random = random * 48271 % 2147483647
		local kind = Eggs.open(random / 2147483647)
		got[kind] = (got[kind] or 0) + 1
	end
	for _, one in Eggs.List do check("the egg is fair: " .. one.id, math.abs((got[one.id] or 0) / many * 100 - one.chance) < 0.8) end
	check("the last bit counts too", Eggs.open(0.9999999) == Eggs.List[6].id and Eggs.open(0) == Eggs.List[1].id)
	-- buying
	eggs.Body.Shop.eggs1.Activated:Fire()
	check("not on sale without a number", w.notes[#w.notes]:find("on sale") ~= nil)
	Items.Products.eggs10.id = 991
	local market, had = w.service("MarketplaceService"), #s.data.items
	market.ProcessReceipt({ PlayerId = 7, PurchaseId = "E1", ProductId = 991 }) market.ProcessReceipt({ PlayerId = 7, PurchaseId = "E1", ProductId = 991 })
	w.run(3)
	check("ten eggs are ten animals, once", #s.data.items == had + 10)
	check("you see them", eggs.Visible and eggs.Body.Won.Visible and #eggs.Body.Won.Row:GetChildren() > 1)
	local shown = 0
	for _, card in eggs.Body.Won.Row:GetChildren() do if card.Name == "Cell" then shown += if card:FindFirstChild("Count") then tonumber(string.match(card.Count.Text, "%d+")) else 1 end end
	check("all ten (" .. shown .. ")", shown == 10)
	eggs.Body.Won.Fine.Activated:Fire()
	check("and back to the egg", eggs.Body.Shop.Visible and not eggs.Body.Won.Visible)
	-- what they earn: 10% more than the best other one, and never more because of each other
	local best = 0
	for _, item in s.data.items do if not B.ById[item.kind].best then best = math.max(best, E.earns(item.kind, item.level)) end end
	w.run(0.5)
	local one for _, item in s.data.items do if B.ById[item.kind].best then one = item end end
	check("it earns 10% more than your best", math.abs(S.earns(s, one.kind, one.level) - math.max(best * 1.1, B.ById[one.kind].income)) < 0.01)
	S.give(s, "king") w.run(0.5)
	check("and grows when you find a better one", math.abs(S.earns(s, one.kind, 1) - E.earns("king", 1) * 1.1) < 0.01)
	local level = one.level s.data.money = 2e+17 w.ask(p, "level", one.id)
	check("you can't level it", one.level == level and s.data.money == 2e+17)
	check("it's saved", #w.server("Data").clean(s.data).items == #s.data.items)
	to(map.SpeedShop.Zone) w.run(0.6)
	check("walking away closes it", not eggs.Visible)
	-- the Sell stand
	to(map.SellShop.Zone) w.run(0.6)
	prompt(map.SellShop, "Open").Triggered:Fire(p) w.run(0.3)
	check("Sell opens MY BRAINROTS", gui.Index.Visible and gui.Index.Body.Mine.Visible)
	local worst for _, card in gui.Index.Body.Mine:GetChildren() do if card.Name == "Cell" and (not worst or card.LayoutOrder > worst.LayoutOrder) then worst = card end end
	local n, cash = #s.data.items, s.data.money
	worst.Activated:Fire()
	gui.Index.Body.Foot.Sell.Activated:Fire()
	check("it asks first", #s.data.items == n)
	gui.Index.Body.Foot.Sell.Activated:Fire() w.run(0.2)
	check("then it's sold", #s.data.items == n - 1 and s.data.money > cash)
	to(map.Fuse.Zone) w.run(0.6)
	check("and closes when you walk off", not gui.Index.Visible)
	s.data.items = {} S.give(s, "egg") S.give(s, "egg") w.run(0.5)
end
check("every friend counts", string.find(map.Invite.Floating.Above.Sub1.Text, "10%%") ~= nil)
check("the eggs have new names", map.Limited.Floating.Above.Words.Text == "Cristallino Supremo" and map.LuckyEgg.Floating.Above.Words.Text == "Jingle Egg")
check("the lanes only show in a race", map.Gate.ExitMat.LocalTransparencyModifier == 1)
check("the sign counts down", #map.Plaza.EventBoard.Sign.Words.Text > 10 and string.find(map.Plaza.WeekBoard.Sign.Words.Text, "Starts In") ~= nil)
-- The boards
s.data.robux = 250
w.run(95)
local boards = map.Boards
check("Robux Spent shows it", #boards.Robux.Rows:GetChildren() == 3 and boards.RobuxTitle.Sign.Words.Text == "Robux Spent")
local seen = {}
for _ = 1, 4 do seen[boards.MoneyTitle.Sign.Words.Text] = true seen[boards.SpeedTitle.Sign.Words.Text] = true w.run(14) end
check("the other two take turns with this week", seen["Money / Second"] and seen["Week Money"] and seen["Top Speed"] and seen["Week Brainrots"])
-- The x2 button on the court
s.data.trainer, s.data.huss, s.data.hussTrained = 1, 3, 0
root.CFrame = Plots.court(s.plot) * CFrame.new(0, 3, 0)
w.run(1)
local button = gui.Double
check("not right away", not button.Visible)
w.run(2.6)
check("then it comes", button.Visible)
w.run(4.5)
check("and goes when the ring is empty", not button.Visible)
local before = s.data.hussTrained w.run(4) local plain = s.data.hussTrained - before
w.run(3.2)
check("and comes back", button.Visible)
button.Activated:Fire() w.run(0.3)
before = s.data.hussTrained w.run(4) local double = s.data.hussTrained - before
check("your huss trains twice as fast", math.abs(double / plain - 2) < 0.2)
s.double = 0 w.ask(p, "double")
check("asking again right away does nothing", s.double == 0)
to(map.Fuse.Zone) w.run(1)
check("it's gone when you leave", not button.Visible)
s.nextDouble = 0 w.ask(p, "double")
check("and doesn't work from there", s.double == 0)
-- The brainrots on the grass, before you run and when you run
do
	local w2 = newWorld({}, { friends = 2 })
	local p2 = w2.join(9)
	w2.client(p2) w2.run(2)
	local s2 = w2.session(p2)
	s2.data.egg, s2.data.races, s2.dirty = 2, 5, true
	p2.Character.HumanoidRootPart.CFrame = CFrame.new(0, 3, 60)
	w2.run(2)
	local M = w2.shared("Meadow")
	local list = M.list(9, 5)
	local field = w2.workspace:FindFirstChild("Meadow")
	local function count() local n = 0 for _, one in field:GetChildren() do if one.Name == "Rig" then n += 1 end end return n end
	check("ten brainrots wait on the grass (" .. count() .. ")", count() == M.Count)
	local tags = 0
	for _, one in field:GetDescendants() do if one.Name == "Tag" then tags += 1 end end
	check("each with its name, rarity and money", tags == M.Count)
	w2.ask(p2, "go") w2.run(0.3)
	if not s2.race then p2.Character.HumanoidRootPart.CFrame = CFrame.new(w2.workspace.Map.Gate.Entry.Position) w2.run(1) end
	check("a race starts", s2.race ~= nil)
	local same = 0
	for i, spot in list do
		local one = s2.race.pickups[i]
		if one and one.d == spot.d and one.x == spot.x and one.kind == spot.kind then same += 1 end
	end
	check("the same ones stand in the race (" .. same .. ")", same == M.Count)
	check("and they aren't there twice", count() == 0)
	for _, spot in list do check("nothing stands in its way", w2.server("Course").clear(spot.x, spot.d, 3)) end
end

-- Nothing stands in anything else, and every place can be reached
do
	local spots = {}
	for _, name in { "SpeedShop", "SellShop", "StrengthShop", "ItemShop" } do spots[name] = map[name].Zone.Position end
	spots.wheel, spots.fuse, spots.egg, spots.gift, spots.friend, spots.limited = map.Wheel.Pad.Position, map.Fuse.Zone.Position, map.LuckyEgg.Stand.Position, map.Gift.Spot.Position, map.Invite.Spot.Position, map.Limited.Stand.Position
	for name, at in spots do
		check(name .. " is inside the walls", math.abs(at.X) < 148 and at.Z > 3 and at.Z < 158)
		for i = 1, 4 do
			local base = Plots.place(i).Position
			check(name .. " isn't in base " .. i, math.abs(at.X - base.X) > 31 or at.Z < 90)
			check("or on its court", (Plots.court(i).Position - at).Magnitude > 14)
		end
		for other, there in spots do check(name .. " keeps away from " .. other, name == other or (there - at).Magnitude > 13) end
	end
	check("no second world", not map.Track:FindFirstChild("World2Sign", true))
end
-- A place where Roblox doesn't allow random items for Robux
do
	local w3 = newWorld({}, { friends = 1, policy = true })
	local p3 = w3.join(11) w3.client(p3) w3.run(2)
	w3.shared("Items").Products.eggs1.id = 5
	w3.ask(p3, "buy", "eggs1")
	check("no eggs where they aren't allowed", w3.notes[#w3.notes]:find("doesn't allow these eggs") ~= nil)
end
