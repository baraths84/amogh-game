-- Trucks, V.I.P rooms, timers over the brainrots, the limited one, and the loading screen.
local options = { friends = 3 }
local w = newWorld({}, options)
local p, root, hum = w.join(7)
w.client(p)
w.run(2)
local s, Race, Trucks, Course = w.session(p), w.server("Race"), w.shared("Trucks"), w.server("Course")
local gui = p.PlayerGui.Game
local now = function() return w.workspace:GetServerTimeNow() end

-- Trucks
local fewest, longest, warned = math.huge, 0, true
for n = 1, Trucks.Count do
	local came, shut, was = 0, 0, {}
	for t = 0, 60, 0.05 do
		for lane = 1, 2 do
			local one = Trucks.on(n, lane, t)
			if one and not was[lane] then
				came += 1
				if t > 0.1 and Trucks.warning(n, lane, t - 0.1) < 0.85 then warned = false end
			end
			was[lane] = one ~= nil
		end
		if Trucks.clear(n, 0, t, 1.2) then shut = 0 else shut += 0.05 end
		longest = math.max(longest, shut)
	end
	fewest = math.min(fewest, came)
end
check("trucks keep coming on every road", fewest >= 18)
check("always with a warning first", warned)
check("and you never wait long for a gap", longest < 6)
local inRoad = 0
for _, block in Course.blocks do
	if math.abs(block.d - Trucks.road(Trucks.nearest(block.d))) < 11 + block.deep / 2 then inRoad += 1 end
end
check("nothing stands on a road", inRoad == 0)
Race.begin(s)
local r = s.race
w.run(w.shared("Config").LineUpSeconds + 3.4)
r.hus.mode, r.hus.busyUntil = "sleep", math.huge
local function put(d, x)
	root.Position = Vector3.new(x, 3, -d)
	w.server("Guard").moved(r.guard, d, x, now() + 1)
	r.flungTo, r.flungUntil, r.safeUntil = nil, 0, 0
end
r.carry = { "egg" }
local road = Trucks.road(3)
put(road, 0)
w.ask(p, "truck", 3)
local quiet = Trucks.clear(3, 0, now() - 0.8, 0.9)
check("no truck, no hit", not quiet or r.flungUntil == 0)
local hit = false
w.run(14, function()
	if r.flungUntil > 0 then hit = true return "stop" end
	root.Position = Vector3.new(0, 3, -road)
	w.server("Guard").moved(r.guard, road, 0, now() + 1)
end)
check("standing on the road gets you hit", hit)
check("and flung back", r.guard.d < road - 60 and r.guard.d > road - 180)
check("with your brainrots", #r.carry == 1 and r.caught == 0)
w.run(3)
check("the truck's landing is where they are", math.abs(-root.Position.Z - r.guard.d) < 12)
local hush = r.flungUntil
w.ask(p, "truck", 9)
w.ask(p, "truck", "x")
w.ask(p, "truck", 0 / 0)
check("a truck far away can't hit", r.flungUntil == hush)
local Racers = w.server("Racers")
local bot = r.bots[1]
local crossed = 0
for _ = 1, 40 do
	bot.d, bot.x, bot.state, bot.want, bot.tripAt, bot.homeAt = road - 60, 0, "run", nil, math.huge, math.huge
	local t = now() + math.random() * 100
	for k = 1, 300 do
		Racers.step(bot, t + k / 15, 1 / 15, {}, false, math.random, math.huge, function() end)
		local bonk = false
		for lane = 1, 2 do
			local one = Trucks.on(3, lane, t + k / 15)
			if one and math.abs(bot.d - Trucks.lane(3, lane)) < 4 and math.abs(bot.x - one.x) < 9 then bonk = true end
		end
		if bonk then crossed += 1 break end
	end
end
check("the others mostly wait for it", crossed < 12)

-- Timers
local least, most = math.huge, 0
for _, one in r.pickups do least, most = math.min(least, one.gone - now()), math.max(most, one.gone - now()) end
check("every brainrot has its own time", least > -1 and most < 61 and most - least > 20)
put(700, 0)
w.run(1)
local clocks, good = 0, true
for _, one in w.workspace:GetDescendants() do
	if one.Name == "Clock" and one.ClassName == "BillboardGui" then
		if one.Time.Text == "" then continue end -- too far away to read
		clocks += 1
		good = good and string.match(one.Time.Text, "^%d+%.%d$") ~= nil
	end
end
check("with a clock over it", clocks > 3 and good)
local id, before = nil, 0
for key, one in r.pickups do
	before += 1
	if not id or one.gone < r.pickups[id].gone then id = key end
end
local where = r.pickups[id].d
r.pickups[id].gone = now() - 1
local held
for key, one in r.pickups do if key ~= id and one.d > 9000 then held = key break end end
r.pickups[held].gone, r.holdId, r.holdAt = now() - 1, held, now()
w.run(0.7)
local after, there = 0, false
for _, one in r.pickups do after += 1; there = there or math.abs(one.d - where) < 7 end
check("when its time is up another takes its place", r.pickups[id] == nil and there and math.abs(after - before) <= 3)
check("but not while you're picking it up", r.pickups[held] ~= nil)

-- V.I.P
check("a V.I.P room in every valley, and two in every other one", #Course.vips == 41)
local room = Course.vips[2]
r.hus.mode, r.hus.d, r.hus.x = "chase", room.d - 120, 0
for i, one in r.bots do one.d, one.state, one.homeAt = room.d - 60 - i * 5, "run", math.huge end
local doors = {}
for _, one in w.workspace.Map.Track.Vip:GetChildren() do if one.Name == "Door" then table.insert(doors, one) end end
check("every room has a solid door", #doors == 41 and doors[2].CanCollide)
for _, spot in { { 0, 0 }, { 0, -5 }, { 9, 0 }, { -9, 3 } } do
	root.Position = Vector3.new(room.x + spot[2], 3, -(room.d + spot[1]))
	w.run(1)
	check("without the pass nobody can be in it", r.vipUntil == 0 and r.hus.target == 0 and r.guard.x < 63 and root.Position.X < 63)
end
put(room.d, 56)
w.run(0.3)
check("the door says so", table.concat(w.notes, "|"):find("V.I.P only") ~= nil or gui.Toasts:FindFirstChild("V.I.P", true) ~= nil or r.vipTold > now())
s.passes.vip = true s.dirty = true
w.run(0.2)
check("the pass opens the doors", not doors[2].CanCollide)
r.vips = {}
put(room.d, room.x)
w.run(0.3)
check("with it the Husatron goes after a bot", r.vipUntil > now() + 9 and r.hus.target > 0)
r.hus.mode, r.hus.d, r.hus.x = "chase", r.guard.d, r.guard.x
local caught = r.caught
w.ask(p, "touched")
w.run(1)
check("and can't bonk you", r.caught == caught)
r.hus.d = room.d - 300 r.hus.mode, r.hus.busyUntil = "sleep", math.huge
r.vipUntil = now()
w.run(0.3)
check("until the time is up", r.hus.target == 0)
put(room.d, room.x)
w.run(0.3)
local shut
check("a room works once a race", r.vipUntil < now() and r.guard.x < 60)
w.run(10.5) shut = {} for _, one in doors do if one.CanCollide then table.insert(shut, one) end end
check("and only its own door shuts again", #shut == 1 and math.abs(-shut[1].Position.Z - room.d) < 1)
r.vips, r.bots = {}, {}
r.hus.mode, r.hus.d, r.hus.x = "chase", room.d - 60, 0
put(room.d, room.x)
w.run(0.4)
local stood = r.hus.d
w.run(1)
check("with nobody else out he just stands there", r.hus.d == stood)
Race.cancel(s)

-- The limited brainrot
check("nothing waits in the middle of the map", (function()
	for _, one in w.workspace:GetChildren() do
		local spot = one.Name == "Rig" and one:FindFirstChild("Spot")
		if spot and spot.Position.Magnitude < 5 then return false end
	end
	return true
end)())
local Items, Limited, Sessions, Brainrots = w.shared("Items"), w.server("Limited"), w.server("Sessions"), w.shared("Brainrots")
local market = w.service("MarketplaceService")
local kind = Brainrots.ById.supremo
check("it is the strongest by far", kind.income > 2 * Brainrots.ById.goldbat.income)
local listed = false
for _, one in Brainrots.List do listed = listed or one.id == "supremo" end
check("and only for sale", not listed)
w.ask(p, "buy", "limited")
check("it isn't on sale without a number", string.find(w.notes[#w.notes], "on sale") ~= nil)
local asked = 0
getmetatable(market).__index = (function(old) return function(self, key)
	if key == "PromptProductPurchase" then return function() asked += 1 end end
	return if type(old) == "function" then old(self, key) else old[key]
end end)(getmetatable(market).__index)
Items.Products.limited.id = 777
local function receipt(id, user) return market.ProcessReceipt({ PlayerId = user or 7, PurchaseId = id, ProductId = 777 }) end
local function owned() local n = 0 for _, item in s.data.items do if item.kind == "supremo" then n += 1 end end return n end
w.ask(p, "buy", "limited")
check("then Roblox asks for the Robux", asked == 1)
w.ask(p, "buy", "limited")
check("once at a time", asked == 1)
market.PromptProductPurchaseFinished:Fire(7, 777, true)
check("paying gives it", receipt("L1") == Enum.ProductPurchaseDecision.PurchaseGranted and owned() == 1)
receipt("L1")
check("exactly once", owned() == 1)
check("the pedestal counts down", w.workspace:GetAttribute("LimitedLeft") == 9)
w.ask(p, "sell", s.data.items[#s.data.items].id)
check("it can't be sold by accident", owned() == 1)
check("the index doesn't count it", s.data.found.supremo == nil)
local kept = w.server("Data").clean(s.data)
local saved = false
for _, item in kept.items do saved = saved or item.kind == "supremo" end
check("it is saved", saved)
for i = 2, 9 do Limited.sold(p, "L" .. i) end
local q = w.join(8)
w.run(1)
w.ask(p, "buy", "limited")
check("the last one is put aside for who asked first", asked == 2)
w.ask(q, "buy", "limited")
check("nobody else can pay for it meanwhile", asked == 2)
market.PromptProductPurchaseFinished:Fire(7, 777, false)
w.ask(q, "buy", "limited")
check("until they say no", asked == 3)
market.PromptProductPurchaseFinished:Fire(8, 777, true)
receipt("L10", 8)
w.ask(p, "buy", "limited")
check("after ten it is sold out", asked == 3 and w.workspace:GetAttribute("LimitedLeft") == 0)
options.outage = true
check("nothing is settled while Roblox's storage is down", receipt("L11") == Enum.ProductPurchaseDecision.NotProcessedYet and owned() == 1)
options.outage = false
while #s.data.items < 400 and #s.data.items < w.shared("Economy").room(0) do Sessions.give(s, "goldbat", 9) end
Sessions.give(s, "supremo")
check("it fits in a full storage", owned() == 2)
Sessions.give(s, "goldbat", 30)
check("and never makes room for others", owned() == 2)

-- The loading screen, only when the game really has to load
w.loading()
w.run(3)
check("no loading screen when all is there", p.PlayerGui:FindFirstChild("Loading") == nil)
