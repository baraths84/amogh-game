-- The very first race of a new player.
local w = newWorld({}, { friends = 5, newcomer = true, prizes = true })
local p, root, hum = w.join(7)
w.client(p)
w.run(0.3)
local s, C = w.session(p), w.shared("Config")
local now = function() return w.workspace:GetServerTimeNow() end
local gui = p.PlayerGui.Game
local home = w.shared("Plots").place(s.plot)
local see = home:PointToObjectSpace(root.Position)
check("a new player starts inside their base", math.abs(see.X) < 1 and see.Z > -20 and see.Z < 0)
check("not a word about racing before the egg", w.workspace:FindFirstChild("Arrow") == nil and gui.Goal.Words.Text == "")
local roof = w.workspace.Bases["Base" .. s.plot].Roof
w.run(5, function() if w.workspace:FindFirstChild("BigEgg") then return "stop" end end)
w.run(0.5)
check("first only the sky", w.workspace.CurrentCamera.CFrame.LookVector.Y > 0.6 and not gui.Enabled and hum.WalkSpeed == 0)
w.run(2)
check("the roof is still whole", roof.Transparency ~= 1 and w.workspace:FindFirstChild("BrokenRoof") == nil)
w.run(2)
check("the egg breaks it", roof.Transparency == 1 and w.workspace:FindFirstChild("BrokenRoof") ~= nil)
check("and nobody can bump into the pieces", not w.workspace.BrokenRoof.RoofPiece.CanCollide and roof.CanCollide)
local egg = w.workspace:FindFirstChild("BigEgg")
w.run(2.4)
check("then you can move again", gui.Enabled and hum.WalkSpeed > 0 and gui.Goal.Words.Text == "Hatch your egg!")
check("it lands right in front of them", egg ~= nil and egg.Spot.Hatch.Enabled)
egg.Spot.Hatch.Triggered:Fire()
w.run(0.5)
local function count(kind) local n = 0 for _, item in s.data.items do if item.kind == kind then n += 1 end end return n end
check("out comes the limited jester", count("jester") == 1 and s.data.egg == 2)
check("nothing else is on the screen then", w.workspace:FindFirstChild("Dream") == nil and not gui.Prizes.Visible)
w.ask(p, "hatch")
check("everyone gets just one", count("jester") == 1)
local pet
for _, item in s.data.items do if item.kind == "jester" then pet = item end end
w.ask(p, "sell", pet.id)
check("and it can't be sold", count("jester") == 1)
check("it earns $5 a second", pet.slot ~= nil and w.shared("Economy").earns(pet.kind, pet.level) == 5)
check("its name is on the screen", gui.Caption.Visible and gui.Caption.Line1.Text == "LIMITED!")
w.run(C.Egg.Look + 1.2)
check("the roof is whole again", roof.Transparency == 0 and w.workspace:FindFirstChild("BrokenRoof") == nil and not gui.Caption.Visible)
check("the prizes wait until after the race", not gui.Prizes.Visible and s.data.prizes == 0)
check("they have their camera back", w.workspace.CurrentCamera.CameraType == Enum.CameraType.Custom)
check("then you stand in front of the race", math.abs(root.Position.X) < 1 and math.abs(root.Position.Z - 40) < 3 and s.race == nil)
check("with the arrow to it", w.workspace:FindFirstChild("Arrow") ~= nil and gui.Goal.Words.Text == "Race to get more of these!")
local W = w.shared("Economy")
local pressed = {}
local function walk(to, near) -- as fast as they can, straight there
	return function(t)
		local legs = s.race and w.server("Race").carrySpeed(s.race) or w.server("Sessions").running(s)
		local gap = Vector3.new(to.X - root.Position.X, 0, to.Z - root.Position.Z)
		hum.MoveDirection = if gap.Magnitude > near then gap.Unit else Vector3.zero
		hum.WalkSpeed = legs * 0.94
		if gap.Magnitude <= near then hum.MoveDirection = Vector3.zero return "stop" end
	end
end
local began = clock
w.ask(p, "race")
local r = s.race
check("the first race lasts 30 seconds", r.first and r.seconds == 30)
local mine
for _, one in r.pickups do if one.mine then mine = one end end
check("a rarer brainrot waits near the start", mine and mine.kind == C.First.kind and mine.d < 200 and w.shared("Brainrots").ById[mine.kind].rarity ~= "Common")
w.run(C.LineUpSeconds + C.CountdownSeconds + 3)
check("the arrow points at it", w.screen("RaceView").pointing == "GRAB IT!")
check("the Husatron still waits", r.hus.mode == "sleep")
check("nobody else takes it", r.pickups[mine.id] ~= nil)
check("the clock counts from 30 seconds", string.match(gui.RaceInfo.Clock.Text, "^0:2%d$") ~= nil)
local function put(d, x)
	root.Position = Vector3.new(x, 3, -d)
	w.server("Guard").moved(r.guard, d, x, now() + 1)
end
put(mine.d - 3, mine.x)
w.ask(p, "hold", mine.id)
w.run(1)
w.ask(p, "grab", mine.id)
check("grabbing it brings the Husatron", #r.carry == 1 and r.hus.mode == "leap")
local home, closest, told = walk(Vector3.new(0, 0, 0), 1), 999, false
w.run(12, function(t)
	if not s.race or r.missed then return "stop" end
	if r.hus.mode == "chase" then closest = math.min(closest, r.hus.d - r.guard.d) end
	if gui.Press.Visible then told = true end
	return home(t)
end, root, hum)
check(`he gets really close ({math.floor(closest)} studs) and misses`, r.missed and closest < 14 and r.hus.mode == "trip" and r.caught == 0 and #r.carry == 1)
check("they were told to huss", told)
w.run(12, function(t) if not s.race then return "stop" end return home(t) end, root, hum)
check("and they get home with it", s.race == nil and #s.data.holding == 1 and s.data.holding[1] == C.First.kind and s.data.races == 1)
local arrow = function() return w.workspace:FindFirstChild("Arrow") end
check("then the arrow leads to your base", arrow() ~= nil and w.workspace:FindFirstChild("BigEgg") == nil and not gui.Press.Visible)
local zone = (w.shared("Plots").place(s.plot) * CFrame.new(w.shared("Plots").CollectZone)).Position
root.CFrame = CFrame.new(zone.X, 3, zone.Z)
w.run(1.5)
check("your first brainrot is in your base", #s.data.holding == 0 and #s.data.items == 2 and s.data.items[2].kind == C.First.kind)
-- The rest runs by itself. What happens when?
local poor = false
local seen, order, t0 = {}, {}, clock
local function saw(what) if not seen[what] then seen[what] = clock - t0 table.insert(order, what) end end
local income = w.server("Sessions").income(s)
w.run(70, function()
	if gui:FindFirstChild("Deal") then
		saw("speed")
		if s.data.money < 15 and s.data.speed == 0 then poor = true end
		if clock - t0 - seen.speed > 1.5 then gui.Deal.Activated:Fire() end
	end
	if w.workspace:FindFirstChild("Storm") then saw("storm") end
	if s.data.aura ~= "" then saw("aura") end
	if s.race then saw("glance") end
	if w.workspace:FindFirstChild("Dream") then saw("dream") end
	if gui.Prizes.Visible then saw("prizes") return "stop" end
end)
check("one thing after the other: " .. table.concat(order, " "), table.concat(order, " ") == "speed storm aura glance dream prizes")
for i = 2, #order do check(`{order[i]} comes {math.floor(seen[order[i]] - seen[order[i - 1]])} s after {order[i - 1]}`, seen[order[i]] - seen[order[i - 1]] > 3 and seen[order[i]] - seen[order[i - 1]] < 25) end
check("there was enough money for the first speed level", not poor and s.data.speed == 1)
check("the meteors made the brainrot better", s.data.items[2].kind == C.First.kind .. "+cosmic" and w.server("Sessions").income(s) > income)
check("the aura is on", s.data.auras.spark and p.Character:GetAttribute("Aura") == "spark")
check("the far valley left nothing behind", s.data.races == 2 and #s.data.holding == 0 and #s.data.items == 2 and s.data.best < 100)
check("no real disaster was needed", w.workspace:GetAttribute("Storm") == nil and w.workspace:FindFirstChild("Storm") == nil)
check("no second egg", w.workspace:FindFirstChild("BigEgg") == nil)
local before = s.data.money
gui.Prizes:FindFirstChild("Claim", true).Activated:Fire()
w.run(0.2)
check("day 1 is ready to claim", s.data.prizes == 1 and s.data.money > before)
w.ask(p, "prize")
check("once a day", s.data.prizes == 1)
w.run(3)
check("the window closes by itself", not gui.Prizes.Visible)
check("and the arrow leads back to the race", arrow() ~= nil and gui.Goal.Visible and string.find(gui.Goal.Words.Text, "Race") ~= nil)
w.run(11)
check("for a moment, and then it's gone", arrow() == nil and not string.find(gui.Goal.Words.Text, "Race"))
s.data.money, s.dirty = 5e10, true
w.run(2)
hum.Health = 0
w.run(2)
check("and never comes back", arrow() == nil and not string.find(gui.Goal.Words.Text, "more of these"))
s.data.prizeDay -= 1 s.data.prizes = 6
w.ask(p, "prize") w.run(0.2)
check("day 7 is the special base", s.data.skins.party == true and s.data.skin == "party")
s.data.prizeDay -= 1 s.data.prizes = 13
before = s.data.money
w.ask(p, "prize")
check("and coins the next time", s.data.prizes == 14 and s.data.money > before)
gui.Prizes.Visible = false
w.run(3)
w.ask(p, "race")
r = s.race
check("after that races are normal", not r.first and r.seconds == 240)
w.server("Race").cancel(s)
w.ask(p, "glance") w.ask(p, "collect") w.ask(p, "meteor")
check("the far valley comes only once", s.race == nil)

-- Someone who walks right back out
local q, body = w.join(8)
w.run(1)
local t = w.session(q)
w.server("Race").begin(t)
w.run(C.LineUpSeconds + C.CountdownSeconds + 0.5)
t.race.away = true
body.Position = Vector3.new(0, 3, -5)
w.run(0.3)
check("walking out works too, without the prize", t.race == nil and #t.data.holding == 1 and t.data.money == 0)

-- Someone who walks into the race before the egg is open gets it afterwards
local late, legs = w.join(9)
w.run(0.5)
local u = w.session(late)
w.server("Race").begin(u)
w.ask(late, "hatch")
check("no hatching during a race", u.data.egg == 1)
w.server("Race").cancel(u)
w.ask(late, "hatch")
check("but the egg is still there after it", u.data.egg == 2)

-- Someone who stands still through all of it is never caught, and never stuck
local slow, feet = w.join(10)
w.run(0.5)
local z = w.session(slow)
z.data.egg = 2
w.server("Race").begin(z)
w.run(C.LineUpSeconds + C.CountdownSeconds + 32, function() if not z.race then return "stop" end end)
check("standing still in the first race is fine", z.race == nil and #z.data.holding == 1)
w.server("Sessions").deposit(z)
z.data.tips.aura = true
w.ask(slow, "glance")
local g = z.race
check("a far valley", g.glance and g.guard.d > 4000)
for _, one in g.pickups do if one.mine then mine = one end end
w.run(C.Glance.wait + 0.2)
feet.Position = Vector3.new(mine.x, 3, -mine.d + 3)
w.server("Guard").moved(g.guard, mine.d - 3, mine.x, now() + 1)
w.ask(slow, "hold", mine.id) w.run(0.7) w.ask(slow, "grab", mine.id)
check("they can grab it", #g.carry == 1)
local t1 = clock
w.run(14, function() if not z.race then return "stop" end end)
check(`but the Husatron takes it ({math.floor((clock - t1) * 10) / 10} s)`, g.caught == 1 and #z.data.holding == 0 and z.race == nil)
