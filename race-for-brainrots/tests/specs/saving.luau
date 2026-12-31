-- Saves, two servers, and purchases.
local records = {}
local w = newWorld(records, { friends = 3 })
local p, root = w.join(7)
w.run(1)
local s = w.session(p)
local S = w.server("Sessions")
S.earn(s, 2469000)
S.give(s, "king") S.give(s, "egg")
s.data.speed, s.data.rebirths, s.data.holding = 4, 1, { "bee" }
s.data.tips.far = true
w.leave(p)
w.run(1)
check("leaving frees the base", #w.workspace.Bases:GetChildren() == 4 and w.workspace.Bases.Base1:GetAttribute("Owner") == nil)
advance(3600)
w = newWorld(records, { friends = 3, job = "job2" })
p = w.join(7)
w.run(1)
s = w.session(p)
check("everything comes back", s.data.money >= 2469000 and #s.data.items == 3 and s.data.speed == 4 and s.data.rebirths == 1 and s.data.tips.far)
check("they spawn on the COLLECT ZONE, so what they carried goes in the base", #s.data.holding == 0 and s.data.items[3].kind == "bee")
check("the base earned while they were away", s.data.items[1].cash > 200000)
check("the same brainrot stands on a slot", s.data.items[1].slot ~= nil)
-- A second server while the first still has it
local w2 = newWorld(records, { friends = 3, job = "job3" })
local other = w2.join(7)
w2.run(40)
check("another server can't take a save that's in use", w2.session(other) == nil and other.kicked ~= nil)
-- Data stores down
local w3 = newWorld({}, { outage = true })
local sad = w3.join(8)
w3.run(40)
check("no progress is risked when Roblox is down", w3.session(sad) == nil and sad.kicked ~= nil)
-- Broken saves are repaired
local clean = w3.server("Data").clean({ money = 0 / 0, speed = -9, backpack = 99, tier = -4, rebirths = 1, items = { { kind = "egg", slot = 1 }, { kind = "egg", slot = 1 }, { kind = "nope" }, 5, { kind = "bee", slot = 99 } }, holding = { "x", "bee" } })
check("a broken save is repaired", clean.money == 0 and clean.speed == 0 and clean.backpack == 2 and clean.skin == "classic" and #clean.items == 3 and clean.items[2].slot == nil and clean.items[3].slot == nil and #clean.holding == 1)
-- Leaving in a race
local store = {}
local w4 = newWorld(store, { friends = 3 })
local q = w4.join(9)
w4.run(1)
w4.server("Race").begin(w4.session(q))
w4.run(5)
w4.leave(q)
w4.run(2)
check("leaving in the middle of a race is fine", store.player_9 ~= nil and store.player_9.lock == nil)
-- Robux
local w5 = newWorld({}, { friends = 3, passes = { [111] = true } })
local items = w5.shared("Items")
items.Passes.money.id, items.Products.cash.id = 111, 222
local buyer = w5.join(10)
w5.run(1)
local b = w5.session(buyer)
check("a pass they own counts", b.passes.money and w5.server("Sessions").bonus(b) == 2)
local receipt = { PlayerId = 10, PurchaseId = "abc", ProductId = 222 }
local market = w5.service("MarketplaceService")
local first = market.ProcessReceipt(receipt)
local had = b.data.money
check("the Money Truck pays", had > 0 and first == Enum.ProductPurchaseDecision.PurchaseGranted)
market.ProcessReceipt(receipt)
check("but only once", b.data.money == had)

-- Ten levels for Robux
items.Products.speed10.id = 333
b.data.speed = 2
market.ProcessReceipt({ PlayerId = 10, PurchaseId = "ten", ProductId = 333 })
check("+10 speed for Robux", b.data.speed == 12)
market.ProcessReceipt({ PlayerId = 10, PurchaseId = "ten", ProductId = 333 })
check("only once", b.data.speed == 12)
b.data.money = 2e+14
w5.server("Shop").rebirth(b)
check("and a rebirth keeps it", b.data.rebirths == 1 and w5.shared("Economy").might(b.data.speed) >= 2000 and b.data.speed <= 12)
check("an unknown product isn't taken", market.ProcessReceipt({ PlayerId = 10, PurchaseId = "x", ProductId = 999 }) == Enum.ProductPurchaseDecision.NotProcessedYet)
-- Boosts
local store5 = w5.server("Sessions")
items.Products.pack.id, items.Products.bat.id = 444, 445
local slow, poor, truck = store5.speed(b), store5.bonus(b), w5.server("Store").truck(b)
market.ProcessReceipt({ PlayerId = 10, PurchaseId = "pack", ProductId = 444 })
market.ProcessReceipt({ PlayerId = 10, PurchaseId = "pack", ProductId = 444 })
check("a Huss Pack gives all three, once", b.data.helmets == 3 and b.data.boosts.juice > 590 and b.data.boosts.juice <= 600 and b.data.boosts.bat <= 600)
check("juice is 1.5x speed and the bat 2x money", math.abs(store5.speed(b) - slow * 1.5) < 0.01 and store5.bonus(b) == poor * 2)
check("the bat doesn't grow the Money Truck", w5.server("Store").truck(b) == truck)
check("the Husatron doesn't get faster from it", store5.running(b, true) < store5.running(b))
market.ProcessReceipt({ PlayerId = 10, PurchaseId = "bat", ProductId = 445 })
check("buying more adds time", b.data.boosts.bat > 1190)
local kept = w5.server("Data").clean(b.data)
check("boosts are saved", kept.helmets == 3 and kept.boosts.bat > 1190 and w5.server("Data").clean({ boosts = { juice = -5, junk = 9 }, helmets = "x" }).boosts.juice == 0)
b.data.boosts.juice = 2
w5.run(4)
check("and run out", b.data.boosts.juice == 0 and store5.speed(b) == slow)
