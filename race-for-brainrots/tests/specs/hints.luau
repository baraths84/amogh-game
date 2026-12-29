-- What Don Voltino says in the first long races: each thing once, one at a time
local w = newWorld({}, { friends = 5 })
local p, root, human = w.join(7)
w.client(p) w.run(1)
local s = w.session(p)
s.data.races, s.data.speed = 2, 6
s.data.tips.glance, s.data.tips.far, s.data.tips.heavy = true, nil, nil
s.dirty = true w.run(0.5)
local Race, Config, Talk = w.server("Race"), w.shared("Config"), w.screen("Talk")
Race.begin(s)
local go = runner(w, p, root, human)
local said, names = {}, {}
local say = Talk.say
Talk.say = function(words, ...)
	if words ~= "" then table.insert(said, { clock, words }) end
	return say(words, ...)
end
w.run(100, function()
	s.race.hus.busyUntil = math.huge
	return go()
end, root, human)
local text = ""
for i, one in said do
	print(math.floor(one[1] * 10) / 10, one[2])
	text ..= one[2]
	if i > 1 then check("never two at once", one[1] - said[i - 1][1] >= 6) end
	check("each one once", not names[one[2]])
	names[one[2]] = true
end
check("rarer farther away, and heavier", string.find(text, "Farther") and string.find(text, "slower"))
check("power-ups and ramps", string.find(text, "spinning") and string.find(text, "ramps"))
check("saved", s.data.tips.power and s.data.tips.jump and s.data.tips.far and s.data.tips.heavy)
check("short enough", (function() for _, one in said do if #one[2] > 56 then return false end end return true end)())
