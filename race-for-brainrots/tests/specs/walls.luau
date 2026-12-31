-- You need the speed to get into a valley, or a little less.
local w = newWorld({}, { friends = 3, walls = true })
local E, C, Zones = w.shared("Economy"), w.shared("Config"), w.shared("Zones")
local B = w.shared("Brainrots")
check("the slack fits each valley", Zones.List[1].needs == 0 and Zones.List[2].needs == 600 and Zones.List[4].needs == 3000 and Zones.List[5].needs == 7000 and Zones.List[10].needs == 35000 and Zones.List[27].needs == 1431000)
for i = 2, 27 do assert(Zones.List[i].needs > Zones.List[i - 1].needs, "each needs more") end
local p, root, hum = w.join(7)
w.client(p) w.run(2)
local s, S = w.session(p), w.server("Sessions")
s.data.races, s.data.egg, s.data.best = 5, 2, 90
for _, id in { "far", "heavy", "power", "bat", "jump", "race", "prizes", "glance", "egg", "aura", "storm", "dream", "speed", "court", "bye" } do s.data.tips[id] = true end
local function go(level)
	s.data.speed = level s.dirty = true w.run(0.5)
	w.server("Race").begin(s) w.run(9)
	return s.race
end
local function walk(d, t) -- in steps nobody would call cheating
	local r = s.race
	for _ = 1, 800 do
		r.safeUntil = w.workspace:GetServerTimeNow() + 5
		local now = -root.Position.Z
		if math.abs(d - now) < 2 then break end
		root.Position = Vector3.new(0, 3, -(now + math.clamp(d - now, -2, 2)))
		w.run(0.1)
	end
	w.run(t or 0.3)
end
local r = go(0)
check("a new player stays in the first valley", r.wall == 800)
local wall = w.workspace:FindFirstChild("SpeedWall")
check("and sees the wall", wall ~= nil and wall.Wall.CanCollide and math.abs(wall.Wall.Position.Z + 801) < 1 and string.find(wall.Board:FindFirstChildOfClass("SurfaceGui").Needs.Text, "600") ~= nil)
walk(830)
check("nobody walks through it", -root.Position.Z < 804 and r.guard.d < 804)
do
	local far = 0
	for _ = 1, 60 do w.run(1) r.safeUntil = math.huge for _, bot in r.bots do far = math.max(far, bot.d) end if s.race == nil then break end end
	check("the bots stay on this side too", far > 500 and far < 802)
end
for id, one in r.pickups do
	if one.d > 806 and one.d < 830 then
		r.guard.d, r.guard.x = 798, one.x
		w.ask(p, "hold", id) w.run(1.2) w.ask(p, "grab", id) w.run(0.2)
		check("nothing can be taken from behind it", r.pickups[id] ~= nil or #r.carry == 0)
		break
	end
end
w.server("Race").cancel(s) p:SetAttribute("Racing", false) w.run(1)
r = go(4)
check("a bit too slow is fine: 800 speed gets into valley 2, not 3", E.shown(S.speed(s)) == 800 and r.wall == 1600)
walk(900)
check("and they walk right in", -root.Position.Z > 890)
s.data.boosts.juice = 600 w.run(0.5)
check("speed that comes in the race opens more", r.wall > 1600)
local was = r.wall
s.data.boosts.juice = 0 w.run(0.5)
check("and never closes what was open", r.wall == was)
w.server("Race").jump(s, 1500) w.run(1)
check("the test menu goes anywhere", r.open and -root.Position.Z > 11000 and w.workspace:FindFirstChild("SpeedWall") == nil)
w.server("Race").cancel(s)
-- Not too many new ones at once
s.data.speed, s.data.best = 60, 0
r = go(60)
check("even with a lot of speed only three new valleys open", r.wall == 4 * 800 and string.find(w.workspace.SpeedWall.Board:FindFirstChildOfClass("SurfaceGui").Needs.Text, "FIRST") ~= nil)
w.server("Race").cancel(s) w.run(1)
s.data.best = 1950
-- Really rare ones wait where you can get them
s.data.speed = 60 w.run(0.3)
for _, rare in { "Secret", "Fantastic" } do
	s.sure = rare
	w.server("Race").begin(s)
	local found
	for _, one in s.race.pickups do if one.mine then found = one end end
	local _, closed = Zones.closed(E.shown(S.speed(s)), s.data.best)
	check(`a {rare} waits in the last open valley`, found ~= nil and found.d < s.race.wall + 1 and found.d > (closed - 2) * 800)
	w.server("Race").cancel(s) w.run(1)
end
check("leveling up what earns far more costs more", E.levelPrice("supremo", 1) > 3e8 * 120 * 25 and E.levelPrice("egg", 1) < B.ById.egg.income * 130)
-- Boosts from the shop
local level, buys = 0, 0
while E.might(level) < Zones.List[27].needs do level = E.boosted(level) buys += 1 end
check(`it would take {buys} Speed Boosts to buy your way to the end`, buys >= 25)
check("the first one gives 2,000", E.might(E.boosted(0)) >= 2000)
