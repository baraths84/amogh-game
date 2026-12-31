local rec = {}
local w = newWorld(rec, { friends = 3, newcomer = false, policy = false })
local E, C, B, P = w.shared("Economy"), w.shared("Config"), w.shared("Brainrots"), w.shared("Plots")
local p, root, hum = w.join(7)
w.client(p) w.run(2)
local s, S = w.session(p), w.server("Sessions")
s.data.egg, s.data.races = 2, 5
for _, id in { "far","heavy","power","bat","jump","race","prizes","glance","egg","aura","storm","dream","speed","court","bye","level","strength","backpack" } do s.data.tips[id] = true end
s.dirty = true w.run(1)
local gui = p.PlayerGui.Game
local base = P.place(s.plot)
local function at(x, z) root.Position = (base * CFrame.new(x, 3, z)).Position w.run(0.4) end
check("gear in the bag", p.Backpack:FindFirstChild("Bat") ~= nil and p.Backpack:FindFirstChild("Trap") ~= nil)
-- Eggs
s.data.instantUsed = 0
s.data.holding = { "egg", "fox", "king" } s.dirty = true w.run(1)
at(0, 0)
gui:SetAttribute("HeldEgg", 1) w.run(0.5)
check("egg in hand, button to place it", gui.EggAction.Visible)
gui.EggAction.Activated:Fire() w.run(1)
check("placed", #s.data.holding == 2 and #s.data.incubating == 1)
gui:SetAttribute("HeldEgg", 0)
w.ask(p, "openEgg", s.data.incubating[1].id) w.run(1)
check("hatched at once (first 10)", #s.data.incubating == 0 and #s.data.items == 1 and s.data.items[1].kind == "egg")
s.data.instantUsed = 10
w.ask(p, "placeEgg", 1, 2) w.run(0.3) w.ask(p, "placeEgg", 1, 1) w.run(0.3)
check("then it takes time", #s.data.incubating == 2 and s.data.incubating[1].ready > w.workspace:GetServerTimeNow() + 20)
w.ask(p, "openEgg", 0) check("can't be opened early", #s.data.items == 1)
for _, bad in { "x", {}, -1, 0/0, 1.5, 99 } do w.ask(p, "placeEgg", bad, 0) w.ask(p, "openEgg", bad) w.ask(p, "lockEgg", bad) w.ask(p, "expandPlot", bad) w.ask(p, "sell", bad, bad) w.ask(p, "sell", { bad }, 5) w.ask(p, "indexClaim", bad) w.ask(p, "redeem", bad) w.ask(p, "trap", bad) w.ask(p, "level", bad, bad) w.run(1.1) end
check("nonsense does nothing", #s.data.items == 1 and #s.data.incubating == 2)
-- Saves
local clean = w.server("Data").clean(s.data)
check("eggs are saved", #clean.incubating == 2 and clean.incubating[2].kind == s.data.incubating[2].kind)
w.run(130) w.ask(p, "openEgg", 0) w.run(1)
s.data.incubating[1] = s.data.incubating[1] and s.data.incubating[1] or nil
for _, e in s.data.incubating do e.ready = 0 end w.ask(p, "openEgg", 0) w.run(1)
check("all hatch", #s.data.incubating == 0 and #s.data.items == 3)
-- Income
local m = s.data.money w.run(10)
check("money comes by itself", s.data.money - m > S.income(s) * 8)
-- Upgrades
s.data.money = 1e9
w.ask(p, "expandPlot", 0) w.run(0.5)
check("bigger base", s.data.baseLevel == 1)
root.Position = w.workspace.Map.Upgrades.Zone.Position w.run(1.5)
for _, u in { "speed", "strength", "backpack" } do local b = s.data[u] w.ask(p, "upgrade", u, 1) w.run(0.3) check("upgrade " .. u, s.data[u] == b + 1) end
-- Rebirth
s.data.money = 1e12 w.ask(p, "rebirth") w.run(0.3)
check("too slow to rebirth", s.data.rebirths == 0)
s.data.speed = 26 w.ask(p, "rebirth") w.run(0.5) check("rebirth", s.data.rebirths == 1)
-- Selling
s.data.items[1].slot = nil
local it = s.data.items[1] local total = math.floor(S.earns(s, it.kind, it.level) * C.SellSeconds) local n = #s.data.items
w.ask(p, "sell", { it.id }, total) w.run(0.5) check("sell", #s.data.items == n - 1)
w.ask(p, "storeAll") w.run(.3) w.ask(p, "best") w.run(.3) check("best on slots", s.data.items[1].slot ~= nil)
w.ask(p, "redeem", " hussmas ") w.ask(p, "redeem", "HUSSMAS") w.run(.3) check("code once", s.data.claimed.HUSSMAS == true)
-- Fuse
local ids = {} s.data.money = 1e15 for _ = 1, 3 do table.insert(ids, S.give(s, "egg").id) end
root.Position = w.workspace.Map.Fuse.Zone.Position w.run(1)
n = #s.data.items w.ask(p, "fuse", ids) w.run(1) check("fuse", #s.data.items == n - 2)
-- Every window
for _, name in { "Shop", "Skins", "Index", "Rebirth", "Upgrades", "Fuse", "EggBag", "Plot", "Eggs", "ItemShop", "SellShop", "Rewards", "Games" } do
	local ok, err = pcall(function() w.screen("Panels").show(name) w.run(0.6) end)
	print("window", name, ok, w.screen("Panels").opened(), ok and "" or string.sub(tostring(err), 1, 120))
	pcall(function() w.screen("Panels").close() end)
end
-- Lucky block / jingle
s.data.blocks = { "jingle", "jingle", "jingle" } s.dirty = true w.run(.5) n = #s.data.items
w.ask(p, "open", true, 3) w.run(1) check("open all", #s.data.items == n + 3 and #s.data.blocks == 0)
-- Race with gear
w.server("Race").begin(s) w.run(9)
hum:EquipTool(p.Backpack.Trap) w.run(.2)
w.ask(p, "trap") w.run(.5) check("trap set", s.race.fun.trapsLeft == 2)
local room = S.capacity(s)
s.race.carry = { "egg", "fox" } w.run(.5)
root.Position = Vector3.new(0, 3, -60) s.race.guard.d = 60 w.run(.3)
local go = runner(w, p, root, hum) w.run(60, go, root, hum)
s.race.carry = { "egg" } s.race.start -= 300 w.run(3)
w.leave(p) w.run(1)
check("leaves cleanly", w.session(p) == nil)
local ps = {} for i = 1, 5 do ps[i] = w.join(20 + i) w.run(.5) end
