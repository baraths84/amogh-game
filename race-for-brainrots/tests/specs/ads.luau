-- A helmet for five minutes in return for an ad: who sees the button, and when they get the helmet.
local function make(options)
	options.friends = 2
	local w = newWorld({}, options)
	local Items = w.shared("Items")
	Items.Products.helm.id = options.id or 0
	local p, root = w.join(7)
	w.client(p) w.run(2)
	local s = w.session(p)
	s.data.egg, s.data.races, s.data.prizeDay = 2, options.races or 5, 1e6
	for _, id in { "far","heavy","power","bat","trap","jump","race","prizes","glance","egg","aura","storm","dream","speed","court","bye","level","strength","backpack","index","rebirth" } do s.data.tips[id] = true end
	s.dirty = true w.run(1)
	return w, p, s, p.PlayerGui.Game:FindFirstChild("WatchAd"), w.service("MarketplaceService")
end
local _, _, _, none = make({})
check("no button before the item has a number", none == nil)
local shown, pays, market, n = 0, true, nil, 0
local options = { id = 888, ad = "IsAvailable" }
options.show = function(player, id)
	shown += 1
	check("the right reward", id == 888 and player.UserId == 7)
	if pays == "error" then error("down") end
	if not pays then return Enum.ShowAdResult.ShowInterrupted end
	n += 1
	market.ProcessReceipt({ PlayerId = 7, PurchaseId = "ad" .. n, ProductId = id, CurrencySpent = 0 })
	return Enum.ShowAdResult.ShowCompleted
end
local w, p, s, button, m = make(options)
market = m
check("there's an ad, so there's a button", button ~= nil and button.Visible)
check("it says what they do and get", button.Do.Text == "WATCH AN AD" and button.Get.Text == "Bonk Helmet for 5 min")
w.run(20)
check("Roblox isn't asked all the time", options.looked == 1)
check("no helmet without an ad", s.data.boosts.helm == 0)
pays = false
button.Activated:Fire() w.run(1)
check("half an ad gives nothing", shown == 1 and s.data.boosts.helm == 0 and not button.Visible)
w.run(125)
check("they can try again later", button.Visible and options.looked == 2)
pays = "error" button.Activated:Fire() w.run(1)
check("nor does one that fails", shown == 2 and s.data.boosts.helm == 0)
w.run(125)
pays = true
button.Activated:Fire() w.run(1)
check("a whole ad gives five minutes", shown == 3 and s.data.boosts.helm > 297 and s.data.boosts.helm <= 300)
check("it isn't counted as Robux", s.data.robux == 0)
check("the time is on the screen", string.find(p.PlayerGui.Game.Boosts.Text, "Bonk Helmet 4:5", 1, true) ~= nil)
check("no button while it lasts", not button.Visible)
local Ads = w.server("Ads") Ads.watch(s)
check("nor another ad", shown == 3)
check("it's saved", w.server("Data").clean(s.data).boosts.helm > 290 and w.server("Data").clean({}).boosts.helm == 0)
-- A bonk
local Race = w.server("Race")
Race.begin(s) w.run(0.5)
local r = s.race
s.data.boosts.helm = 0 Ads.watch(s)
check("no ad during a race", shown == 3 and not button.Visible)
s.data.boosts.helm, s.data.helmets = 300, 2
w.run(6.5)
local root, hum = p.Character.HumanoidRootPart, p.Character.Humanoid
r.carry = { "egg", "fox" }
w.server("Guard").moved(r.guard, 1200, 0, clock + 1000000 + 0.3)
root.Position = Vector3.new(0, 3, -1200)
r.safeUntil, r.flungUntil, r.flungTo = 0, 0, nil
w.screen("Runner").flying = false hum.PlatformStand = false
r.hus.mode, r.hus.d, r.hus.x = "chase", 1160, 0
w.run(4, function() return if r.caught > 0 then "stop" else nil end, root, hum)
check("a bonk takes nothing", r.caught > 0 and #r.carry == 2)
check("and the counted ones stay", s.data.helmets == 2)
-- Who never gets ads, who is new, and Studio
local o2 = { id = 888, ad = "PlayerIneligible" }
local w2, _, _, b2 = make(o2) w2.run(250)
check("players who can't get ads never see it", not b2.Visible and o2.looked == 1)
local _, _, _, b3 = make({ id = 888, ad = "NoFill" })
check("no ad, no button", not b3.Visible)
local _, _, _, b4 = make({ id = 888, ad = "IsAvailable", races = 1 })
check("not in the first races", not b4.Visible)
local w5, _, s5, b5 = make({ studio = true })
check("Studio shows it for a look", b5.Visible)
b5.Activated:Fire() w5.run(0.5)
check("and gives it", s5.data.boosts.helm > 295)
