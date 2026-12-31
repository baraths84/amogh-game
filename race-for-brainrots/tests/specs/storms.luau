-- Disasters and mutations, from the sky to the save.
local w = newWorld({}, { friends = 2 })
local p, root, hum = w.join(7)
w.client(p)
w.run(2)
local s = w.session(p)
local S, B, E, Storms, Weather = w.server("Sessions"), w.shared("Brainrots"), w.shared("Economy"), w.shared("Storms"), w.server("Weather")
check("a mutated one is a brainrot too", B.ById["egg+lava"].name == "Lava Ovetto Caschetto" and B.ById["egg+lava"].income == B.ById.egg.income * 2.5 and B.ById["egg+lava"].weight == B.ById.egg.weight)
check("made-up ones aren't", B.ById["egg+gold"] == nil and B.ById["nothing+lava"] == nil and B.ById["+"] == nil and B.ById[5] == nil)
check("only a better one replaces", Storms.turn("egg+lava", "soaked") == nil and Storms.turn("egg+lava", "lava") == nil and Storms.turn("egg+lava", "huss") == "egg+huss")
local Looks = w.shared("Looks")
for i, one in B.List do
	for k, storm in Storms.List do
		if (i + k) % 3 > 0 then continue end -- a third of all 1,900, spread over both lists
		local plain, look = Looks.get(one.id), Looks.get(one.id .. "+" .. storm.id)
		if not (#look.pieces > #plain.pieces and look.wide < plain.wide * 2.4 + 2) then error(one.id .. " " .. storm.id .. " " .. look.wide .. " " .. plain.wide) end
	end
end
check("every brainrot has all the looks", #Storms.List >= 19)
local Traits = w.shared("Traits")
for i = 1, #B.List, 9 do
	local one = B.List[i]
	for _, trait in Traits.List do
		local plain, look = Looks.get(one.id), Looks.get(one.id .. "+lava~" .. trait.id)
		if not (#look.pieces > #Looks.get(one.id .. "+lava").pieces and look.wide <= plain.wide * 1.15 + 0.01) then error(one.id .. " " .. trait.id) end
	end
end
check("and every trait on top", true)
check("a trait earns more, together with a mutation", B.ById["egg~cool"].income == B.ById.egg.income * 1.5 and B.ById["egg+lava~cool"].income == B.ById.egg.income * 2.5 * 1.5 and B.ById["egg+lava~cool"].name == "Cool Lava Ovetto Caschetto")
check("made-up traits aren't", B.ById["egg~gold"] == nil and B.ById["egg+gold~cool"] == nil and B.ById["~cool"] == nil and B.ById["egg~"] == nil)
check("a mutation leaves the trait on", Storms.turn("egg~cool", "lava") == "egg+lava~cool" and Storms.turn("egg+lava~cool", "huss") == "egg+huss~cool" and Storms.turn("egg+huss~cool", "lava") == nil)
S.give(s, "egg+lava~royal")
check("the index counts it without the trait", s.data.found["egg+lava"] and s.data.found.egg and not s.data.found["egg+lava~royal"])
check("a trait saves", (function() for _, item in w.server("Data").clean(s.data).items do if item.kind == "egg+lava~royal" then return true end end return false end)())
s.data.items, s.data.found = {}, {}
-- When they come
local seen, rolls = {}, {}
for i = 0, 99 do local id = Storms.pick((i + 0.5) / 100).id seen[id] = (seen[id] or 0) + 1 end
check("the Husatron one is the rare one", (seen.huss or 0) <= 5 and (seen.void or 0) <= 2 and seen.soaked > 8)
for i, k in { "king", "bee", "egg", "apple" } do S.give(s, k) end
S.push(s)
local at = w.workspace:GetAttribute("StormAt")
local now = w.workspace:GetServerTimeNow()
check("one every 15 minutes", at % 900 == 0 and at - now <= 900 and at > now)
local before = S.income(s)
w.run(at - now - 30)
local soon = w.workspace:GetAttribute("StormSoon")
check("everyone hears which one is coming", soon ~= nil and w.workspace:GetAttribute("Storm") == nil)
w.run(33)
local id = w.workspace:GetAttribute("Storm")
check("it comes", id == soon)
check("you can see it", w.workspace:FindFirstChild("Storm") ~= nil and #w.workspace.Storm:GetChildren() > 10)
local health = root.Position
w.run(60)
check("it goes away again", w.workspace:GetAttribute("Storm") == nil and w.workspace:FindFirstChild("Storm") == nil and w.workspace:GetAttribute("StormAt") == at + 900)
local mutants = {}
for _, item in s.data.items do if string.find(item.kind, "+", 1, true) then table.insert(mutants, item) end end
check("some of your brainrots mutated, not all", #mutants >= 1 and #mutants < #s.data.items)
check("they earn more", S.income(s) > before)
check("the index knows", s.data.found[mutants[1].kind] == true)
check("nobody got hurt or moved", (root.Position - health).Magnitude < 1)
local copy = w.server("Data").clean(s.data)
local same = 0
for i, item in copy.items do if item.kind == s.data.items[i].kind then same += 1 end end
check("mutations save", same == #s.data.items and copy.found[mutants[1].kind])
mutants[1].level = 5
S.give(s, "egg+cosmic", 3)
check("a traded one stays what it was", s.data.items[#s.data.items].kind == "egg+cosmic" and s.data.items[#s.data.items].level == 3 and s.data.found["egg+cosmic"] and s.data.found.egg)
-- During a race
for i = 1, #Storms.List, 5 do Weather.begin(Storms.List[i]) w.run(0.5) end
w.server("Race").begin(s)
w.run(8)
s.race.safeUntil = 1e12
w.run(30)
local changed
for _, pickup in s.race.pickups do if string.find(pickup.kind, "+", 1, true) then changed = pickup break end end
check("some on the track change too", changed ~= nil)
table.insert(s.race.carry, changed.kind)
w.server("Race").finish = nil
w.run(241)
check("and it's still mutated when you bring it home", s.data.holding[1] == changed.kind)
while #s.data.holding > 0 do S.deposit(s, 1) end
for _, egg in s.data.incubating do egg.ready = 0 end
w.server("Bases").hatch(s, 0)
local home = false
for _, item in s.data.items do home = home or item.kind == changed.kind end
check("in your base", home)

-- Picking up, many times
-- without a screen, so nothing has to be drawn
local w = newWorld({}, { friends = 1 })
local s = w.session((w.join(9)))
local S, Race = w.server("Sessions"), w.server("Race")
s.data.races, s.data.items, s.data.holding = 5, {}, {}
local real, traits, all = S.capacity, {}, 0
S.capacity = function() return 1e9 end
for round = 1, 3 do
	Race.begin(s) w.run(7)
	local race = s.race
	race.safeUntil = 1e12
	for i = 1, 400 do
		race.pickups[1e6 + i] = { id = 1e6 + i, d = race.guard.d, x = race.guard.x, kind = "egg+lava", gone = math.huge }
		race.holdId, race.holdAt = 1e6 + i, -1e9
		Race.grab(s, 1e6 + i)
		local kind = table.remove(race.carry) -- one at a time, or the screen gets a pile of 400
		if not kind then continue end
		race.coming = {}
		all += 1
		local plain, mutation, trait = Storms.split(kind)
		if trait then traits[trait] = (traits[trait] or 0) + 1 traits.all = (traits.all or 0) + 1 end
		if plain ~= "egg" or mutation ~= "lava" then error(kind) end
	end
	Race.cancel(s) w.run(2)
end
S.capacity = real
check("1 in 10 gets a trait: " .. tostring(traits.all) .. " of " .. all, all == 1200 and traits.all > 80 and traits.all < 165)
