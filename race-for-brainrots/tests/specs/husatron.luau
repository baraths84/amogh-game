-- The Husatron: faster with distance, what a catch does, and how to trick him.
local w = newWorld({}, { friends = 0 })
local p, root, hum = w.join(7)
w.client(p)
w.run(2)
local s = w.session(p)
local Husatron, Race = w.server("Husatron"), w.server("Race")
local last = 0
for _, meters in { 0, 120, 300, 600, 800, 1100 } do
	local speed = Husatron.speedAt(meters * 4)
	check(`he is faster at {meters} m`, speed > last)
	last = speed
end
Race.begin(s)
local r = s.race
w.run(1)
local level = true
for _, bot in r.bots do level = level and bot.d == r.guard.d and math.abs(bot.x) >= 10 end
check("everyone is lined up", level)
check("the Husatron waits outside behind them", r.hus.mode == "sleep" and r.hus.d < -20)
local back = w.workspace.CurrentCamera.CFrame.LookVector.Z
check("the camera looks back at them first", back > 0.5)
check("no early starts", w.screen("Runner").held)
root.Position = Vector3.new(0, 3, -200)
w.run(0.5)
check("running ahead before GO is undone", -root.Position.Z < 30)
w.run(5.5)
local names = {}
for _, label in p.PlayerGui.Game.RaceInfo.Standings:GetChildren() do table.insert(names, label.Text) end
check("someone without friends races made-up racers", not string.find(table.concat(names), "Friend"))

local function setUp(d, carry)
	r.carry = table.clone(carry)
	w.server("Guard").moved(r.guard, d, 0, clock + 1000000 + 0.3)
	root.Position = Vector3.new(0, 3, -d)
	r.safeUntil, r.flungUntil, r.flungTo = 0, 0, nil
	w.screen("Runner").flying = false
	hum.PlatformStand = false
end
setUp(1200, { "egg", "king", "cube" })
r.hus.mode, r.hus.target, r.hus.d, r.hus.x, r.hus.rethinkAt = "chase", 0, 1150, 0, 1e12
local dBefore, all = 1200, 0
for _, bot in r.bots do bot.room = 0 all += #bot.carry end
w.remotes.Race:FireClient(p, "carry", r.carry)
local function onHead()
	local count = 0
	for _, one in w.workspace:GetChildren() do if one.Name == "MyPile" then count += 1 end end
	return count
end
check("three stand on their head", onHead() == 3)
hum.MoveDirection = Vector3.zero
w.run(3, function() return if r.caught > 0 then "stop" else nil end, root, hum)
check("he catches someone who stands still", r.caught == 1)
check("everything they carried is destroyed", #r.carry == 0)
check("nothing is left on their head", onHead() == 0)
local after = 0
for _, bot in r.bots do after += #bot.carry end
check("it goes to nobody", after - all <= 1 and #s.data.holding == 0 and #s.data.items == 0)
check("the race goes on", s.race == r)
w.run(2.5, nil, root, hum)
local back = (dBefore + root.Position.Z) / 4
check("you land 30 to 80 meters farther back", back > 28 and back < 82)
check("and can run again", not hum.PlatformStand and not w.screen("Runner").flying)
check("he can't catch you again right away", r.caught == 1)
-- Caught with nothing
setUp(1200, {})
r.hus.mode, r.hus.target, r.hus.d, r.hus.x = "chase", 0, 1160, 0
w.run(4, function() return if r.caught > 1 then "stop" else nil end, root, hum)
check("a catch with empty hands is harmless", r.caught == 2 and #r.carry == 0)
w.run(3, nil, root, hum)
-- Tossing one
setUp(1400, { "egg", "apple" })
r.hus.mode, r.hus.target, r.hus.d, r.hus.x = "chase", 0, 1350, 0
w.run(0.4, nil, root, hum)
w.ask(p, "toss", 2)
check("a tossed brainrot distracts him", r.hus.mode == "bait" and #r.carry == 1)
w.run(2, nil, root, hum)
check("he stops to eat it", r.hus.mode == "snack" and r.caught == 2)
-- Bots get caught too
local bot = r.bots[1]
bot.d, bot.x, bot.carry, bot.state, bot.safeUntil = 3000, 0, { "egg", "bee" }, "run", 0
r.hus.mode, r.hus.target, r.hus.d, r.hus.x = "chase", 1, 2996, 0
w.run(0.2, nil, root, hum)
check("bots get caught and lose theirs", bot.state == "flung" and #bot.carry == 0)
w.run(3, nil, root, hum)
check("and are thrown back", bot.d < 2950)
r.start -= 200
w.run(0.2)
check("the end comes no matter what", s.race == nil)
