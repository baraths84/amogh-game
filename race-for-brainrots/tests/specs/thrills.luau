-- What makes a race fun: a huss that sends the Husatron flying, close calls that pay, a big
-- moment for a rare brainrot at home, and the next goal after every race.
local w = newWorld({}, { friends = 5 })
local p, root, hum = w.join(7)
w.client(p)
w.run(2)
local s = w.session(p)
local Race, E, Zones, Config = w.server("Race"), w.shared("Economy"), w.shared("Zones"), w.shared("Config")
local gui = p.PlayerGui.Game
s.data.races = 5
s.data.egg = 0
for _, name in Config.Opening do s.data.tips[name] = true end
s.data.speed = 20
s.dirty = true
Race.begin(s)
w.run(7)
local r = s.race
r.seconds = math.huge
r.husses = 50
local function now() return clock + 1000000 end
local function at(d, behind)
	w.screen("Runner").flying = false
	hum.PlatformStand = false
	root.Position = Vector3.new(0, 3, -d)
	w.server("Guard").moved(r.guard, d, 0, now() + 0.3)
	r.safeUntil, r.flungUntil, r.flungTo, r.hussUntil, r.near = 0, 0, nil, 0, false
	r.hus.mode, r.hus.d, r.hus.x = "chase", d - behind, 0
end
hum.MoveDirection = Vector3.zero

-- HUSS
at(600, 30)
local caught = r.caught
Race.huss(s)
check("a huss near him sends him flying backwards", r.hus.mode == "fly" and r.hus.toD < 600 - 30 - 100)
w.run(0.2, nil, root, hum)
check("the screen says so and shakes softly", gui.Center.Visible and string.find(gui.Center.Text, "HUSSED") ~= nil and hum.CameraOffset.Magnitude > 0 and hum.CameraOffset.Magnitude < 1.5)
w.run(0.8, nil, root, hum)
check("the shaking stops", hum.CameraOffset.Magnitude < 0.001)
w.run(1.2, nil, root, hum)
check("then he comes after you again", r.hus.mode == "chase" and r.caught == caught)
at(600, 80)
Race.huss(s)
check("too far away does nothing to him", r.hus.mode == "chase")
at(600, 30)
r.vipUntil = now() + 5
Race.huss(s)
check("nor in a V.I.P room", r.hus.mode == "chase")
r.vipUntil = 0
s.data.speed = 0
at(2600 * 8 - 400, 30)
Race.huss(s)
check("in a valley that is far too hard he only flies a little", r.hus.mode == "fly" and r.hus.fromD - r.hus.toD == Config.Husatron.HussLeast)
at(30, 30)
Race.huss(s)
check("never farther back than where he waits", r.hus.toD >= -Config.Husatron.StartBehind)
at(600, -30)
Race.huss(s)
check("in front of you he flies ahead", r.hus.toD > 630)
s.data.speed = 20

-- Close calls. He is moved away by hand, as if they had outrun him.
local function call()
	at(1000, 12)
	r.hus.busyUntil = 0
	w.server("Husatron") -- one step with him near
	r.near = true
	r.hus.d = 1000 - 60
	r.hus.keenness = 0.01
	w.run(0.15, nil, root, hum)
	r.hus.keenness = 1
end
s.data.items = {}
r.closes, r.closeAt = 0, 0
local had = s.data.money
call()
local pay = s.data.money - had
check("getting away from right in front of him pays a bit", pay >= 5 and pay <= E.prize(130, 1, 1) * 0.2)
call()
check("not twice in a row", s.data.money - had == pay)
for _ = 1, 6 do r.closeAt = 0 call() end
check("at most three times in a race", r.closes == 3 and s.data.money - had <= pay * 3 + 3)
had = s.data.money
r.closes, r.closeAt = 0, 0
at(1000, 12)
r.near = true
w.run(1.5, nil, root, hum)
check("a hit pays nothing", r.caught > caught and s.data.money == had and not r.near)
check("a huss while he almost has you is a close call too", (function()
	at(1000, 12)
	r.near, r.closes, r.closeAt = true, 0, 0
	local before = s.data.money
	Race.huss(s)
	return s.data.money > before and r.closes == 1
end)())

-- He really is near when he's near
r.hus.mode, r.hus.busyUntil = "sleep", math.huge
w.run(4, nil, root, hum)
at(1000, 40)
r.closes, r.closeAt = 0, 0
local was = false
w.run(5, function() was = was or r.near return if was then "stop" else nil end, root, hum)
check("the server notices by itself how near he is", was)

-- The next goal
r.carry = { "king", "egg" }
r.seconds = 0
w.run(1)
local card = gui:FindFirstChild("Results")
check("the results show what you're closest to", card ~= nil and card.Next.What.Text ~= "" and string.find((card.Next:FindFirstChild("Detail") or card.Next.Bar.Detail).Text, "/") ~= nil)
local G = w.shared("Goals")
check("slow: the next valley", string.find(G.next({ speedShown = 800, money = 0, rebirths = 0, best = 0 }).words, "Lava") ~= nil)
check("rich: a rebirth", G.next({ speedShown = 800, money = 2e+32, rebirths = 0, best = 0 }).words == "You can rebirth now!")
local last = G.next({ speedShown = 1e9, money = 1000, rebirths = 3, best = 0 })
check("faster than the last valley: always a rebirth", string.find(last.words, "rebirth") ~= nil and last.share >= 0)

-- Home with a rare one
local zone = (w.shared("Plots").place(s.plot) * CFrame.new(w.shared("Plots").CollectZone)).Position
root.Position = Vector3.new(zone.X, 3, zone.Z)
w.run(1, nil, nil)
check("a rare one at home gets the whole screen", #s.data.items == 2 and gui.Caption.Visible and w.workspace.Race:FindFirstChild("Shine") ~= nil and w.workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable)
check("the results make room", gui:FindFirstChild("Results") == nil)
w.run(4)
check("and then everything is normal again", not gui.Caption.Visible and w.workspace.Race:FindFirstChild("Shine") == nil and w.workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable and not w.screen("Hud").quieted())
s.data.holding = { "egg" }
w.run(1)
check("an ordinary one doesn't", not gui.Caption.Visible)
s.data.holding = { "king" }
w.run(1)
local order = w.shared("Brainrots").RarityById[w.shared("Brainrots").ById.king.rarity].order
check("the second of a kind only if it's Secret or better", gui.Caption.Visible == (order >= 5))
w.run(4)
s.data.holding = { "cube" }
w.run(0.6)
check("a Secret always does", gui.Caption.Visible)
Race.begin(s)
w.run(0.5)
check("a race ends the moment", not gui.Caption.Visible)
w.run(6)
check("and gives the camera back", w.workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable)
