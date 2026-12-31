-- File 21: luck boosts and their chances, eggs in the inventory, opening from anywhere, the stand that goes away, and what's waiting for you.
local options = { friends = 2, policy = false, selling = true }
local w = newWorld({}, options)
local E, Items, Zones, B = w.shared("Economy"), w.shared("Items"), w.shared("Zones"), w.shared("Brainrots")
local p, root, hum = w.join(7)
w.client(p) w.run(2)
local s, S = w.session(p), w.server("Sessions")
s.data.egg, s.data.races = 2, 5
s.data.prizeDay = 1e6
for _, id in { "far","heavy","power","bat","trap","jump","race","prizes","glance","egg","aura","storm","dream","speed","court","bye","level","strength","backpack","index","rebirth" } do s.data.tips[id] = true end
s.dirty = true w.run(1)
local gui, Panels = p.PlayerGui.Game, w.screen("Panels")
-- LUCK
local b, L2, L4 = s.data.boosts, Items.Products.luck2, Items.Products.luck4
check("both numbers are in", L2.id == 3757396908 and L4.id == 3757397048 and not L2.disabled and not L4.disabled)
local market = w.service("MarketplaceService")
local n = 0
local function buy(item) n += 1 return market.ProcessReceipt({ PlayerId = 7, PurchaseId = "L" .. n, ProductId = item.id }) end
buy(L2)
check("2x is 15 minutes", math.abs(b.luck2 - 900) < 1 and E.boost(b) == 2)
w.run(5) buy(L4)
check("2x and then 4x is 30 minutes of 4x", math.abs(b.luck4 - 1800) < 1 and b.luck2 == 0 and E.boost(b) == 4)
market.ProcessReceipt({ PlayerId = 7, PurchaseId = "L" .. n, ProductId = L4.id })
check("one receipt counts once", math.abs(b.luck4 - 1800) < 1)
buy(L2)
check("2x during 4x takes nothing away", math.abs(b.luck4 - 1800) < 1 and math.abs(b.luck2 - 900) < 1)
w.run(6)
check("and waits until 4x is over", b.luck2 == 900 and b.luck4 < 1800)
b.luck4 = 0.5 w.run(3)
check("then it starts", b.luck4 == 0 and b.luck2 < 900 and E.boost(b) == 2)
b.luck2 = 2700 buy(L4)
check("more 2x than that all turns into 4x", math.abs(b.luck4 - 3600) < 1)
b.luck2, b.luck4 = 0, 0 buy(L4)
check("4x alone is 15 minutes", math.abs(b.luck4 - 900) < 1)
check("boosts are saved", w.server("Data").clean(s.data).boosts.luck4 > 800)
-- The chances
for i, zone in Zones.List do
	for _, times in { 1, 2, 4 } do
		local sum = 0
		for _, one in E.chances(zone, E.luck(3, times)) do sum += one.chance end
		check("chances add up", math.abs(sum - 100) < 1e-6)
	end
end
local far, seen, many, r = Zones.List[27], {}, 60000, 11
for _ = 1, many do
	local kind = E.find(far.from + 10, E.luck(0, 4), function() r = r * 48271 % 2147483647 return r / 2147483647 end)
	seen[B.ById[kind].rarity] = (seen[B.ById[kind].rarity] or 0) + 1
end
for _, one in E.chances(far, E.luck(0, 4)) do check("a race gives what the window says", math.abs((seen[one.id] or 0) / many * 100 - one.chance) < 0.8) end
s.data.best = 0 s.dirty = true w.run(1)
Panels.show("Luck") w.run(0.5)
local body = gui.Luck.Body
check("it opens at your valley", body.Valley.Text == Zones.at(0).name)
check("the one that runs is marked", body.Times4.Head.Text == "4x Luck (now)")
local list = E.chances(Zones.List[1], E.luck(0, 4))
check("with real numbers", body.Times4.Chance2.Text == w.screen("LuckPanel").percent(list[2].chance) and body.Times1.Chance1.Text == "90.0%")
local asked = {}
getmetatable(market).__index = (function(old) return function(self, key)
	if key == "PromptProductPurchase" then return function(_, _, id) table.insert(asked, id) end end
	return if type(old) == "function" then old(self, key) else old[key]
end end)(getmetatable(market).__index)
body.Buy4.Activated:Fire() w.run(0.5)
check("the button asks Roblox for 4x", asked[1] == L4.id)
s.maySpin = false s.dirty = true w.run(1)
body.Buy2.Activated:Fire() w.run(0.5)
check("not where Roblox forbids it", #asked == 1 and body.Buy2.Words.Text == "Not sold where you live")
s.maySpin = true Panels.close()
-- EGGS IN THE INVENTORY
local bar = gui.RaceInventory
check("no egg, no slot", not bar.Egg1.Visible and bar:FindFirstChild("EggBag") == nil)
s.data.instantUsed = 0
s.data.holding = { "egg", "fox", "king" } s.dirty = true w.run(1)
check("each egg has its slot", bar.Egg1.Visible and bar.Egg3.Visible and not bar.Egg4.Visible and bar.Egg3.Rarity.Text == B.ById.king.rarity)
check("a new one is in your hand", gui:GetAttribute("HeldEgg") == 1)
bar.Egg3.Activated:Fire() w.run(0.3)
check("tap another to hold it", gui:GetAttribute("HeldEgg") == 3)
bar.Egg3.Activated:Fire() w.run(0.3)
check("tap it again to put it away", gui:GetAttribute("HeldEgg") == 0 and not gui.EggAction.Visible)
w.service("UserInputService").InputBegan:Fire({ KeyCode = Enum.KeyCode.Four }, false) w.run(0.3)
check("or its number", gui:GetAttribute("HeldEgg") == 2)
root.Position = Vector3.new(0, 3, 90) w.run(0.5)
check("E works far from your base", gui.EggAction.Visible and gui.EggAction.Words.Text == "[E] Open Egg")
w.service("UserInputService").InputBegan:Fire({ KeyCode = Enum.KeyCode.E }, false) w.run(1)
check("it opens at once", #s.data.holding == 2 and #s.data.incubating == 0 and #s.data.items == 1 and s.data.items[1].kind == "fox")
w.run(5)
check("and the next one is in your hand", gui:GetAttribute("HeldEgg") == 2)
local Hud = w.screen("Hud")
Hud.offer(Instance.new("ProximityPrompt"), "SHOP")
w.service("UserInputService").InputBegan:Fire({ KeyCode = Enum.KeyCode.E }, false) w.run(1)
check("at a shop E is for the shop", #s.data.holding == 2)
Hud.offer(nil)
s.data.instantUsed = 10 s.dirty = true w.run(1)
check("later eggs have to grow", gui.EggAction.Words.Text == "[E] Place Egg")
gui.EggAction.Activated:Fire() w.run(1) gui.EggAction.Activated:Fire() w.run(1)
check("they grow in your base", #s.data.incubating == 2 and #s.data.holding == 0 and not bar.Egg1.Visible)
check("nothing to press yet", not gui.EggAction.Visible)
for _, egg in s.data.incubating do egg.ready = w.workspace:GetServerTimeNow() + 2 end s.dirty = true w.run(1)
w.run(3)
check("you hear when they're ready", gui.Go and gui.Go.EggBag.Bubble.Visible and gui.Go.EggBag.Bubble.Count.Text == "2")
check("and can hatch them from here", gui.EggAction.Visible and gui.EggAction.Words.Text == "[E] Hatch Egg (2)")
gui.EggAction.Activated:Fire() w.run(6)
check("one after another", #s.data.incubating == 1)
gui.EggAction.Activated:Fire() w.run(6)
check("all of them", #s.data.incubating == 0 and #s.data.items == 3 and not gui.Go.EggBag.Bubble.Visible)
s.data.holding = {} for _ = 1, 9 do table.insert(s.data.holding, "egg") end s.dirty = true w.run(1)
check("a lot of eggs fit too", bar.Egg6.Visible and bar.Egg6.More.Text == "+3")
s.data.holding = {} s.dirty = true w.run(1)
-- Bubbles
s.data.items = {} s.data.money = 0 s.dirty = true w.run(1)
check("nothing to upgrade", not (gui.Go.Upgrades:FindFirstChild("Bubble") and gui.Go.Upgrades.Bubble.Visible))
s.data.money = 1e12 s.dirty = true w.run(1)
check("now there is", gui.Go.Upgrades.Bubble.Visible)
for _, one in B.ByHome[1] do s.data.found[one.id] = true end s.dirty = true w.run(1)
check("a full page of the index", gui.Side.Index.Bubble.Visible)
s.data.money = 0 s.dirty = true w.run(1)
check("the next goal says how far you are", string.find(gui.Goal.Words.Text, " / ") ~= nil)
-- THE STAND
local stand = w.workspace.Map.Upgrades
local zone = stand.Zone.Position
s.data.items = {} s.dirty = true
w.ask(p, "race") w.run(2)
check("the upgrade stand is gone while you race", p:GetAttribute("Racing") and stand.Zone.Position.X > zone.X + 3000)
s.race.carry = { "egg", "fox" }
w.server("Race").cancel(s) p:SetAttribute("Racing", nil) w.screen("Runner").racing = false w.run(1)
check("and comes back after it", (stand.Zone.Position - zone).Magnitude < 0.1)
-- WELCOME BACK
w.service("ReplicatedStorage").Remotes.Race:FireClient(p, "away", 123456) w.run(3)
check("welcome back, with what the base made", gui.Welcome.Visible and gui.Welcome.Body.Money.Text == "$123K")
gui.Welcome.Body.Go.Activated:Fire() w.run(0.3)
check("one tap and on you go", not gui.Welcome.Visible)
