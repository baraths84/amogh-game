-- The very first race of a new player.
local w = newWorld({}, { friends = 5, newcomer = true })
local p, root, hum = w.join(7)
w.client(p)
w.run(2)
local s, C = w.session(p), w.shared("Config")
local now = function() return w.workspace:GetServerTimeNow() end
local gui = p.PlayerGui.Game
w.ask(p, "race")
local r = s.race
check("the first race lasts a minute", r.first and r.seconds == 60)
local mine
for _, one in r.pickups do if one.mine then mine = one end end
check("a rarer brainrot waits near the start", mine and mine.kind == C.First.kind and mine.d < 160 and w.shared("Brainrots").ById[mine.kind].rarity ~= "Common")
w.run(C.LineUpSeconds + C.CountdownSeconds + 5)
check("the arrow points at it", w.screen("RaceView").pointing == "GRAB IT!")
check("the Husatron still waits", r.hus.mode == "sleep")
check("nobody else takes it", r.pickups[mine.id] ~= nil)
check("the clock counts from one minute", string.match(gui.RaceInfo.Clock.Text, "^0:5%d$") ~= nil)
local function put(d, x)
	root.Position = Vector3.new(x, 3, -d)
	w.server("Guard").moved(r.guard, d, x, now() + 1)
end
put(mine.d - 3, mine.x)
w.ask(p, "hold", mine.id)
w.run(1)
w.ask(p, "grab", mine.id)
check("grabbing it brings the Husatron", #r.carry == 1 and r.hus.mode == "leap")
w.run(2)
check("on the far side, so you run home from him", r.hus.mode == "chase" and r.hus.d > r.guard.d + 20)
check("and the arrow shows the way home", w.screen("RaceView").pointing == "RUN HOME!")
r.hus.d, r.hus.x = r.guard.d, r.guard.x
w.run(0.3)
check("a bonk still takes it", r.caught == 1 and #r.carry == 0)
local again
for _, one in r.pickups do if one.mine then again = one end end
check("but another one waits where you land", again and again.d - r.guard.d < 60 and again.d > r.guard.d)
r.safeUntil = math.huge
w.run(61, function() if not s.race then return "stop" end end)
check("nobody comes home with nothing", s.race == nil and #s.data.holding == 1 and s.data.holding[1] == C.First.kind)
local dream = w.workspace:FindFirstChild("Dream")
check("then the rarest one floats over you", dream ~= nil and dream.Spot.Words.Line.Text == "TRY TO ACHIEVE THIS!")
w.run(8)
check("for a moment", w.workspace:FindFirstChild("Dream") == nil)
check("the arrow leads to your base", s.data.races == 1 and w.workspace:FindFirstChild("Arrow") ~= nil)
w.run(3)
w.ask(p, "race")
r = s.race
check("after that races are normal", not r.first and r.seconds == 240)
w.server("Race").cancel(s)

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
