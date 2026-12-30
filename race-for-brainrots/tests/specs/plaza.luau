-- The Christmas safe zone: four bases, the Fuse Machine, the eggs, the gift, the boards and the x2 button.
local records = {}
local w = newWorld(records, { friends = 2 })
local E, B, C, Plots = w.shared("Economy"), w.shared("Brainrots"), w.shared("Config"), w.shared("Plots")
local map = w.workspace.Map
check("there are four bases", Plots.Count == 4 and #w.workspace.Bases:GetChildren() == 4)
for i = 1, 4 do
	local at = Plots.place(i).Position
	check("base " .. i .. " stands on its white ground", math.abs(at.X) < 176 - 24 and at.Z > 120 and at.Z < 170)
	for k = 1, i - 1 do check("and not in base " .. k, math.abs(Plots.place(k).Position.X - at.X) >= 80) end
end
check("a fifth player gets a base too", Plots.place(5).Position.Z > 250)
local p = w.join(7)
w.client(p) w.run(2)
local s = w.session(p)
local root = p.Character.HumanoidRootPart
local function to(part) root.CFrame = CFrame.new(part.Position.X, 3, part.Position.Z) end
s.data.egg, s.data.races = 2, 9
-- What the machine makes
for _, one in B.List do
	local out, price = E.fuse({ one.id, one.id, one.id })
	if out then check("three " .. one.id .. " become something better", B.ById[out].income > one.income * 3 and price > 0) end
end
check("two are not enough", E.fuse({ "egg", "egg" }) == nil)
check("a limited one stays out", E.fuse({ "egg", "egg", "supremo" }) == nil and E.fuse({ "egg", "egg", "jester" }) == nil)
check("a mutation stays", string.find(E.fuse({ "egg", "egg+lava", "egg" }), "+lava", 1, true) ~= nil)
check("and a trait", string.find(E.fuse({ "egg~cool", "egg+lava~cool", "egg" }), "+lava~cool", 1, true) ~= nil)
local S = w.server("Sessions")
s.data.items = {}
for _ = 1, 4 do S.give(s, "egg") end
local ids = {} for i = 1, 3 do ids[i] = s.data.items[i].id end
s.data.money = 1e9
to(map.SpeedShop.Zone) w.run(0.5)
w.ask(p, "fuse", ids)
check("only at the machine", #s.data.items == 4)
to(map.Fuse.Zone) w.run(0.5)
w.ask(p, "fuse", { ids[1], ids[1], ids[1] }) w.ask(p, "fuse", "x") w.ask(p, "fuse", { 1 }) w.ask(p, "fuse", { ids[1], ids[2], 0 / 0 })
check("the same one doesn't count twice", #s.data.items == 4)
s.data.money = 0 w.ask(p, "fuse", ids)
check("it costs money", #s.data.items == 4)
s.data.money = 1e9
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
check("it shows what you get", body.Result:FindFirstChild("Cell") ~= nil and #cells() == 1)
local wanted = E.fuse({ "egg", "egg", "egg" })
body.Fuse.Activated:Fire() w.run(0.5)
check("three went in and one came out", #s.data.items == 2 and s.data.items[2].kind == wanted)
check("the window closes", not gui.Fuse.Visible)
w.run(4)
prompt(map.Fuse, "Fuse").Triggered:Fire(p) w.run(0.2)
to(map.Gift.Spot) w.run(0.5)
check("walking away closes it", not gui.Fuse.Visible)
-- The rest of that corner
prompt(map.Gift, "Gift").Triggered:Fire(p) w.run(0.3)
check("the gift opens the 7-day prizes", gui.Prizes.Visible)
w.screen("Panels").close()
prompt(map.LuckyEgg, "Egg").Triggered:Fire(p) w.run(0.3)
check("the Jingle Egg shows the lucky block", gui.Shop.Visible)
w.screen("Panels").close()
check("every friend counts", string.find(map.Invite.Floating.Above.Sub1.Text, "10%%") ~= nil)
check("the eggs have new names", map.Limited.Floating.Above.Words.Text == "Blizzard Egg" and map.LuckyEgg.Floating.Above.Words.Text == "Jingle Egg")
check("the lanes only show in a race", map.Gate.ExitMat.LocalTransparencyModifier == 1)
check("the sign counts down", #map.Plaza.EventBoard.Sign.Words.Text > 10 and string.find(map.Plaza.WeekBoard.Sign.Words.Text, "Starts In") ~= nil)
-- The boards
s.data.robux = 250
w.run(95)
local boards = map.Boards
check("Robux Spent shows it", #boards.Robux.Rows:GetChildren() == 3 and boards.RobuxTitle.Sign.Words.Text == "Robux Spent")
local seen = {}
for _ = 1, 4 do seen[boards.MoneyTitle.Sign.Words.Text] = true seen[boards.SpeedTitle.Sign.Words.Text] = true w.run(14) end
check("the other two take turns with this week", seen["Top Money"] and seen["Week Money"] and seen["Top Speed"] and seen["Week Brainrots"])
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
