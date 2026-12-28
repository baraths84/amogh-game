-- Calamities and mutations, from the sky to the save.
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
for _, one in B.List do
	for _, storm in Storms.List do
		local plain, look = Looks.get(one.id), Looks.get(one.id .. "+" .. storm.id)
		if not (#look.pieces > #plain.pieces and look.wide < plain.wide * 2.4 + 2) then error(one.id .. " " .. storm.id .. " " .. look.wide .. " " .. plain.wide) end
	end
end
check("every brainrot has all six looks", true)
-- When they come
local seen, rolls = {}, {}
for i = 0, 99 do local id = Storms.pick((i + 0.5) / 100).id seen[id] = (seen[id] or 0) + 1 end
check("the Husatron one is the rare one", seen.huss <= 5 and seen.soaked > 20)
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
for _, storm in Storms.List do Weather.begin(storm) w.run(0.5) end
w.server("Race").begin(s)
w.run(8)
s.race.safeUntil = 1e12
w.run(30)
local changed
for _, pickup in s.race.pickups do if string.find(pickup.kind, "+", 1, true) then changed = pickup break end end
check("some on the track change too", changed ~= nil)
table.insert(s.race.carry, changed.kind)
w.server("Race").finish = nil
w.run(181)
check("and it's still mutated when you bring it home", s.data.holding[1] == changed.kind)
S.deposit(s)
local home = false
for _, item in s.data.items do home = home or item.kind == changed.kind end
check("in your base", home)
