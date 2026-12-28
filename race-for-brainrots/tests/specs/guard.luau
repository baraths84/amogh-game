-- People who cheat.
local w = newWorld({}, { friends = 3, studio = false })
local p, root, hum = w.join(7)
w.client(p)
w.run(2)
local s = w.session(p)
local Race = w.server("Race")
w.ask(p, "upgrade", "speed") w.ask(p, "rebirth") w.ask(p, "sell", 1) w.ask(p, "place", 99) w.ask(p, "best")
check("nothing is free", s.data.speed == 0 and s.data.rebirths == 0 and s.data.money == 0)
for _, bad in { "nope", 5, true, {}, "toString" } do w.ask(p, bad, bad, bad) end
w.ask(p, nil)
w.ask(p, "grab", "x") w.ask(p, "toss", {}) w.ask(p, "upgrade", {}) w.ask(p, "upgrade", "money") w.ask(p, "sell", {}) w.ask(p, "buy", "x") w.ask(p, "friends", 0 / 0) w.ask(p, "friends", 1e9) w.ask(p, "tradeAsk", "x") w.ask(p, "trade", "ready")
check("nonsense does nothing", s.data.money == 0 and s.friends >= 1 and s.friends <= 5)
w.ask(p, "test", "money")
check("the test menu doesn't exist outside Studio", s.data.money == 0)
w.run(1.2)
Race.begin(s)
local r = s.race
w.ask(p, "grab", next(r.pickups))
check("no grabbing before GO", #r.carry == 0)
w.run(5.8)
local far, close
for id, one in r.pickups do
	if one.d > 5000 then far = id end
	if one.d < 70 then close = close or one end
end
w.ask(p, "grab", far)
check("no grabbing from far away", #r.carry == 0)
local id = next(r.pickups)
local one = r.pickups[id]
local d, x = one.d, one.x
one.d, one.x = r.guard.d, r.guard.x
w.ask(p, "grab", id)
check("no grabbing without holding E", #r.carry == 0)
w.ask(p, "hold", id)
w.ask(p, "grab", id)
check("or without holding it long enough", #r.carry == 0)
one.d, one.x = d, x
root.Position = Vector3.new(0, 3, -3000)
w.run(0.5, nil, root, hum)
check("a teleport is pulled back", -root.Position.Z < 200 and r.best < 200)
-- Honest running is never pulled back
local pulls = 0
local go = runner(w, p, root, hum)
local lastZ = root.Position.Z
r.hus.busyUntil, r.hus.mode = 1e12, "sleep"
w.run(40, function()
	if root.Position.Z > lastZ + 15 then pulls += 1 end
	lastZ = root.Position.Z
	return go()
end, root, hum)
check("honest running is never pulled back", pulls == 0 and r.guard.strikes <= 8)
local room = w.server("Sessions").capacity(s)
for _ = 1, 10 do
	for id, one in r.pickups do
		one.d, one.x = r.guard.d, r.guard.x
		Race.hold(s, id)
		r.holdAt = 0
		Race.grab(s, id)
		break
	end
end
check("nobody carries more than their backpack holds", #r.carry <= room)
w.ask(p, "race")
check("no second race on top", s.race == r)
w.ask(p, "upgrade", "speed")
check("no shopping during a race", s.data.speed == 0)
-- Speed hack: four times as fast as allowed
local best0 = r.guard.d
for _ = 1, 150 do
	root.Position = Vector3.new(root.Position.X, 3, root.Position.Z - 4 * 24 / 30)
	w.run(1 / 30)
end
local allowed = Race.carrySpeed(r) * 1.2 * 5 + 170
check("a speed hack gains almost nothing", r.guard.d - best0 < allowed)
