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
w.run(4, nil, root, hum)
check("ran a bit", -root.Position.Z > 60)
-- Huss with Shift
local input = w.service("UserInputService").InputBegan
hum.MoveDirection = Vector3.new(0.7, 0, -0.7)
local x = root.Position.X
input:Fire({ KeyCode = Enum.KeyCode.LeftShift }, false)
w.run(0.25, nil, root, hum)
check("Shift husses sideways", root.Position.X - x > 20)
check("the push ends", root:FindFirstChild("Huss") == nil)
x = root.Position.X
input:Fire({ KeyCode = Enum.KeyCode.LeftShift }, false)
w.run(0.25, nil, root, hum)
check("not again right away", root.Position.X - x < 8)
check("the server is fine with it", r.guard.strikes == 0)
check("the HUSS button shows on a computer", gui.Dash.Visible)
r.carry = { "egg", "fox" }
w.remotes.Race:FireClient(p, "carry", r.carry)
hum.MoveDirection = Vector3.new(0, 0, 1)
w.run(12, function() return if not s.race then "stop" else nil end, root, hum)
w.run(0.5)
check("walking back to the start leaves the race", s.race == nil and not p:GetAttribute("Racing"))
check("they stand outside the entrance", root.Position.Z > 12)
check("and keep their brainrots", table.concat(s.data.holding, ",") == "egg,fox")
check("without a prize", s.data.money == 0)
check("the race is off the screen", not gui.RaceInfo.Visible and not gui.Dash.Visible)
w.run(3)
check("no new race starts by itself", s.race == nil)
local zone = (w.shared("Plots").place(1) * CFrame.new(w.shared("Plots").CollectZone)).Position
root.Position = Vector3.new(zone.X, 3, zone.Z)
w.run(1)
check("they go into the base", #s.data.items == 2)
root.Position = Vector3.new(0, 3, 6)
w.run(0.5)
check("and you can race again", s.race ~= nil)
