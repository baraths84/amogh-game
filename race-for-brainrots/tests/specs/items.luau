-- The item shop: daily stock, limits, prices, rare things and trails.
local w = newWorld({}, { friends = 1 })
local p, root = w.join(7)
w.client(p)
w.run(2)
local s = w.session(p)
local S, Stock = w.server("Sessions"), w.shared("Stock")
local gui = p.PlayerGui.Game
w.ask(p, "go", "ItemShop")
w.run(0.3)
check("the button takes you to the item shop", (root.Position - w.workspace.Map.ItemShop.Zone.Position).Magnitude < 8)
for _, one in w.workspace.Map.ItemShop:GetDescendants() do if one.Name == "Open" then one.Triggered:Fire() end end
w.run(0.4)
local field = gui.ItemShop.List
local function card(id) return field[id].Face end
check("it opens with a countdown", gui.ItemShop.Visible and string.find(gui.ItemShop.Timer.Words.Text, "Restock %d+:%d%d:%d%d") ~= nil)
s.data.money = 20000
w.ask(p, "coin", "juice")
check("not for free", s.data.boosts.juice <= 0 and s.data.money == 20000)
s.data.money = 2e+17
w.run(1.2)
check("every card says how many are left", card("juice").Stock.Words.Text == "x2 in Stock" and card("bat").Stock.Words.Text == "x1 in Stock")
card("juice").Buy.Activated:Fire()
w.run(0.2)
check("juice for game money", s.data.boosts.juice > 500 and s.data.money <= 2e+17)
for _ = 1, 4 do w.ask(p, "coin", "juice") end
check("only a few a day", s.data.stock.bought.juice == Stock.ById.juice.aDay)
w.run(1.2)
check("then it says so", card("juice").Buy.Words.Text == "No Stock" and card("juice").Stock.Words.Text == "NO STOCK")
local copy = w.server("Data").clean(s.data)
check("rejoining doesn't bring them back", copy.stock.bought.juice == 2 and copy.stock.day == s.data.stock.day)
s.data.stock.day -= 1
w.ask(p, "coin", "juice")
check("tomorrow does", s.data.stock.bought.juice == 1)
-- Prices
local good = Stock.ById.juice
check("never under the lowest price", Stock.price(good, 0) == good.least)
check("more for richer players", Stock.price(good, 1e6) == 9e8)
S.give(s, "king")
S.climb(s)
local peak = s.data.peak
check("it knows the most they ever made", peak > 0)
s.data.items = {}
S.climb(s)
check("hiding brainrots doesn't make it cheap", s.data.peak == peak)
-- Rare ones
local seen, days = {}, 0
for day = 1000, 1019 do
	local one, wait = Stock.rare(day)
	if wait == 0 then seen[one.id] = (seen[one.id] or 0) + 1 days += 1 end
	check("the next rare one is near", wait >= 0 and wait < 4 and Stock.rare(day + wait) == one)
end
check("each is here one day in 20", days == #Stock.Rare and seen.fire == 1 and seen.rainbow == 1)
local today, wait = Stock.rare(Stock.day(1000000))
for _, one in Stock.Rare do
	if one ~= today or wait > 0 then w.ask(p, "coin", one.id) end
end
check("not on other days", next(s.data.trails) == nil and not s.data.skins.rainbow)
local real = Stock.rare
Stock.rare = function() return Stock.ById.fire, 0 end
s.data.money = 2e+17
w.ask(p, "coin", "fire")
check("a trail can be bought", s.data.trail == "fire" and s.data.trails.fire and root:FindFirstChild("HussTrail") ~= nil)
local money = s.data.money
w.ask(p, "coin", "fire")
check("and taken off for free", s.data.trail == "" and root:FindFirstChild("HussTrail") == nil and s.data.money == money)
Stock.rare = function() return Stock.ById.rainbow, 0 end
w.ask(p, "coin", "rainbow")
check("the rainbow base too", s.data.skin == "rainbow" and s.data.skins.rainbow)
Stock.rare = real
w.ask(p, "coin", "nonsense") w.ask(p, "coin", {}) w.ask(p, "skin", 5)
copy = w.server("Data").clean(s.data)
check("all of it saves", copy.trails.fire and copy.skins.rainbow and copy.skin == "rainbow" and copy.peak == peak)
local old = w.server("Data").clean({ tier = 4 })
check("old saves keep their base looks", old.skins.lava and old.skins.ice and not old.skins.gold and old.skin == "classic")

-- The list: the rare ones are always there, with the days until they're back
s.dirty = true
w.run(1.2)
check("a trail you have can be put on", card("fire").Buy.Words.Text == "Put On")
local gone, last = 0, 0
for _, one in Stock.next(Stock.day(w.workspace:GetServerTimeNow())) do
	if one.wait > 0 and not s.data.trails[one.good.id] and not one.good.skin then
		gone += 1
		check(`{one.good.name} says when it's back`, card(one.good.id).Buy.Words.Text == "No Stock" and string.find(card(one.good.id).Stock.Words.Text, "Back") ~= nil)
	end
	check("the next one comes first", field[one.good.id].Position.Y.Offset > last)
	last = field[one.good.id].Position.Y.Offset
end
check("all of them are in the list", gone >= 3 and not field.gum.Visible)
card("juice").Info.Activated:Fire()
check("the i tells you what it does", card("juice").About.Visible and card("juice").About.Text ~= "")
card("BaseSkins").Buy.Activated:Fire()
check("base skins are in it too", gui.Skins.Visible and not gui.ItemShop.Visible)
-- RESTOCK, for Robux
local Items, market = w.shared("Items"), w.service("MarketplaceService")
local asked = 0
getmetatable(market).__index = (function(old) return function(self, key)
	if key == "PromptProductPurchase" then return function() asked += 1 end end
	return if type(old) == "function" then old(self, key) else old[key]
end end)(getmetatable(market).__index)
local function pay() return market.ProcessReceipt({ PlayerId = 7, PurchaseId = "r1", ProductId = 990 }) end
w.ask(p, "buy", "restock")
check("without a number it isn't on sale", asked == 0)
Items.Products.restock.id = 990
s.data.stock = { day = 0, bought = {} }
w.ask(p, "buy", "restock")
check("nobody pays for a shop that's still full", asked == 0)
w.ask(p, "coin", "juice") w.ask(p, "coin", "juice") w.ask(p, "coin", "juice")
check("sold out again", s.data.stock.bought.juice == 2)
w.ask(p, "buy", "restock")
check("then you can restock", asked == 1)
pay()
check("and everything is back", s.data.stock.bought.juice == nil)
w.ask(p, "coin", "juice")
check("so you can buy more", s.data.stock.bought.juice == 1)
pay()
check("one payment counts once", s.data.stock.bought.juice == 1)
Items.Products.restock.id = 0
