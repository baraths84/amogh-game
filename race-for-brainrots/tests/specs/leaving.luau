-- Walking back to the start to leave, and hussing on a computer.
local w = newWorld({}, { friends = 5 })
local p, root, hum = w.join(7)
w.client(p)
w.run(2)
local s = w.session(p)
local gui = p.PlayerGui.Game
root.Position = Vector3.new(0, 3, 6)
w.run(3.6)
check("in a race", s.race ~= nil)
w.run(1, nil, root, hum)
check("standing at the start doesn't end it", s.race ~= nil)
local r = s.race
r.hus.mode, r.hus.busyUntil = "sleep", 1e12
for _, bot in r.bots do bot.state, bot.busyUntil = "trip", 1e12 end
hum.MoveDirection = Vector3.new(0, 0, -1)
w.run(6.5, nil, root, hum)
check("ran a bit", -root.Position.Z > 60)
-- Running through a brainrot does nothing. Holding E picks it up.
local near, nearRig
for _, d in w.workspace.Race:GetDescendants() do
	if d.Name == "PickUp" and d.ClassName == "ProximityPrompt" then near = d break end
end
check("brainrots have a hold E prompt", near ~= nil and near.HoldDuration >= 0.35 and near.KeyboardKeyCode == Enum.KeyCode.E)
local at = near.Parent.Parent.CFrame.Position
hum.MoveDirection = Vector3.zero
root.Position = Vector3.new(at.X, 3, at.Z)
w.server("Guard").moved(r.guard, -at.Z, at.X, clock + 1000000 + 0.1)
w.run(0.6, nil, root, hum)
check("standing in one doesn't pick it up", #r.carry == 0)
near.PromptShown:Fire()
near.PromptButtonHoldBegan:Fire()
check("holding slows you down", w.screen("Runner").grabbing)
w.run(near.HoldDuration, nil, root, hum)
near.Triggered:Fire(p)
w.run(0.1, nil, root, hum)
check("holding E picks it up", #r.carry == 1 and not w.screen("Runner").grabbing)
hum.MoveDirection = Vector3.new(0, 0, -1)
w.run(1, nil, root, hum)
-- Huss with Q, sprint with Shift
local input = w.service("UserInputService").InputBegan
hum.MoveDirection = Vector3.new(0.7, 0, -0.7)
local x = root.Position.X
local Runner = w.screen("Runner")
w.shared("Config").SlowTimes, w.shared("Config").BoostTimes = 1, 1
check("the HUSS button shows on a computer", gui.DashKey.Visible)
check("a beginner has one huss per race", Runner.husses == 1 and r.husses == 1)
input:Fire({ KeyCode = Enum.KeyCode.Q }, false)
w.run(0.25, nil, root, hum)
check("Q husses sideways", root.Position.X - x > 20)
check("the push ends", root:FindFirstChild("Huss") == nil)
check("the server counts it", r.husses == 0 and Runner.husses == 0)
hum.MoveDirection = Vector3.new(0, 0, -1)
w.run(1, nil, root, hum)
local plain = s.data.speed == 0 and w.server("Race").carrySpeed(r)
check("then you run a lot faster", hum.WalkSpeed > plain * 1.55)
w.run(1.2, nil, root, hum)
check("for two seconds", hum.WalkSpeed < plain * 1.05)
input:Fire({ KeyCode = Enum.KeyCode.Q }, false)
w.run(0.2, nil, root, hum)
check("and there's no second one", hum.WalkSpeed < plain * 1.05)
input:Fire({ KeyCode = Enum.KeyCode.LeftShift }, false)
w.run(0.5, nil, root, hum)
check("Shift sprints, less than a huss", hum.WalkSpeed > plain * 1.2 and hum.WalkSpeed < plain * 1.3)
w.run(2, nil, root, hum)
check("for as long as you like", hum.WalkSpeed > plain * 1.2)
w.run(4, nil, root, hum)
check("and comes back", hum.WalkSpeed > plain * 1.2)
w.service("UserInputService").InputEnded:Fire({ KeyCode = Enum.KeyCode.LeftShift }, false)
check("the server is fine with it", r.guard.strikes == 0)
check("the HUSS button is gone when you have none left", not gui.DashKey.Visible)
r.carry = { "egg", "fox" }
r.hus.mode, r.hus.busyUntil, r.hus.d = "sleep", 1e12, -200
w.remotes.Race:FireClient(p, "carry", r.carry)
hum.MoveDirection = Vector3.new(0, 0, 1)
w.run(40, function() return if not s.race then "stop" else nil end, root, hum)
w.run(0.5)
check("walking back to the start leaves the race", s.race == nil and not p:GetAttribute("Racing"))
check("they stand outside the entrance", root.Position.Z > 12)
check("and keep their brainrots", table.concat(s.data.holding, ",") == "egg,fox")
check("the first one back gets exactly 10000", s.data.money == 10000)
check("the race is off the screen", not gui.RaceInfo.Visible and not gui.DashKey.Visible)
w.run(0.3)
local walk = hum.WalkSpeed
input:Fire({ KeyCode = Enum.KeyCode.LeftShift }, false)
w.run(9)
check("in the safe zone you sprint as long as you like", hum.WalkSpeed > walk * 1.5)
w.service("UserInputService").InputEnded:Fire({ KeyCode = Enum.KeyCode.LeftShift }, false)
check("no new race starts by itself", s.race == nil)
local zone = (w.shared("Plots").place(1) * CFrame.new(w.shared("Plots").CollectZone)).Position
root.Position = Vector3.new(zone.X, 3, zone.Z)
w.run(1)
check("they still have their two eggs", #s.data.holding + #s.data.incubating + #s.data.items == 2)
root.Position = Vector3.new(0, 3, 6)
w.run(0.5)
check("and you can race again", s.race ~= nil)
-- A bot that's home first takes the bonus
r = s.race
r.hus.mode, r.hus.busyUntil = "sleep", 1e12
w.run(7, nil, root, hum)
local money = s.data.money
for i, bot in r.bots do
	bot.homeAt, bot.tripAt, bot.carry = if i == 1 then 0 else math.huge, math.huge, { "egg" }
	if i == 1 then bot.d = 90 end
end
hum.MoveDirection = Vector3.new(0, 0, -1)
w.run(8, nil, root, hum)
check("a bot runs home with its brainrots", r.bots[1].state == "home" and r.firstHome == 1)
check("and is off the track", w.screen("RaceView") ~= nil)
r.carry = { "egg" }
hum.MoveDirection = Vector3.new(0, 0, 1)
w.run(20, function() return if s.race then nil else "stop" end, root, hum)
check("coming second pays no bonus", s.race == nil and s.data.money == money + 0 and s.data.holding[1] == "egg")
-- Straight in and out again with nothing
s.data.holding = {}
w.run(3)
root.Position = Vector3.new(0, 3, 6)
w.run(0.5)
r = s.race
r.hus.mode, r.hus.busyUntil = "sleep", 1e12
for _, bot in r.bots do bot.homeAt = math.huge end
w.run(6, nil, root, hum)
hum.MoveDirection = Vector3.new(0, 0, -1)
w.run(3, nil, root, hum)
hum.MoveDirection = Vector3.new(0, 0, 1)
money = s.data.money
w.run(12, function() return if s.race then nil else "stop" end, root, hum)
check("nor does coming back with nothing", s.race == nil and s.data.money == money)
