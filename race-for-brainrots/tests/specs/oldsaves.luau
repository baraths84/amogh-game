-- Saved games from before file 17 had numbers 200 times smaller.
local records = {}
local w = newWorld(records, { friends = 1 })
local p = w.join(7)
w.run(1)
local s = w.session(p)
s.data.money, s.data.peak, s.data.speed, s.data.strength = 5000, 40, 6, 3
w.leave(p) w.run(1)
local function old(t, depth)
	if type(t) ~= "table" or depth > 6 then return 0 end
	local n = 0
	if t.scale ~= nil then t.scale = nil n += 1 end
	for _, v in t do n += old(v, depth + 1) end
	return n
end
check("the save says which numbers it has", old(records, 0) >= 1)
w = newWorld(records, { friends = 1, job = "job2" })
p = w.join(7) w.run(1)
s = w.session(p)
check("old money is worth the same in the new numbers", s.data.money >= 1e6 and s.data.money < 1.3e6)
check("speed and strength stay", s.data.speed == 6 and s.data.strength == 3)
w.leave(p) w.run(1)
w = newWorld(records, { friends = 1, job = "job3" })
p = w.join(7) w.run(1)
check("and it happens only once", w.session(p).data.money < 1.6e6)
