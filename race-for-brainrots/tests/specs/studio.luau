-- What a test in real Studio on a phone found: things that covered each other, and a guide in the way.
local w = newWorld({}, { friends = 2, touch = true, view = Vector2.new(844, 332) })
local p, root, hum = w.join(7)
w.client(p) w.run(2)
local s = w.session(p)
s.data.egg, s.data.races, s.data.prizeDay = 2, 5, 1e6
for _, id in { "far","heavy","power","bat","trap","jump","race","prizes","glance","egg","aura","storm","dream","speed","court","bye","level","strength","backpack","index","rebirth" } do s.data.tips[id] = true end
s.dirty = true w.run(1)
local gui, Panels = p.PlayerGui.Game, w.screen("Panels")
local scale = gui:FindFirstChildOfClass("UIScale").Scale
check("a phone's screen is scaled", scale < 0.6)
-- Where something is, in our own units from the right and the bottom: left, right, top, bottom
local function rect(o, size)
	size = size or o.Size
	local x = o.Position.X.Offset - o.AnchorPoint.X * size.X.Offset
	local y = o.Position.Y.Offset - o.AnchorPoint.Y * size.Y.Offset
	return { x, x + size.X.Offset, y, y + size.Y.Offset }
end
local function apart(a, b) return a[2] <= b[1] or b[2] <= a[1] or a[4] <= b[3] or b[4] <= a[3] end
-- The tabs of the shop
Panels.show("Shop") w.run(0.3)
local list = gui.Shop:FindFirstChildWhichIsA("ScrollingFrame", true)
local tabs = {}
for _, one in gui.Shop:GetDescendants() do if one.Name == "Action" and one:FindFirstChild("Words") then tabs[one.Words.Text] = tabs[one.Words.Text] or one end end
for _, name in { "Luck", "Skins", "Codes" } do
	tabs[name].Activated:Fire()
	local title
	for _, one in list:GetChildren() do if one.ClassName == "TextLabel" and one.Text == `—  {if name == "Skins" then "BASE SKINS" else string.upper(name)}  —` then title = one end end
	local off = title.Position.Y.Offset * scale - list.CanvasPosition.Y
	check("the tab lands on its title", off >= 0 and off < 30 * scale)
end
Panels.close()
-- The egg button next to the results and the disasters
s.data.holding = { "egg", "egg", "egg", "egg", "egg" } s.dirty = true w.run(1)
local button = gui.EggAction
check("the button is there", button.Visible)
w.screen("RaceView").results({ place = 2, prize = 500, meters = 120, kinds = { "egg" }, results = { { who = 0, meters = 120, count = 1 }, { who = 1, meters = 90, count = 0 } } }, { "Friend" })
local card = gui.Results
check("the results leave room for it", card.Position.X.Offset <= button.Position.X.Offset - button.Size.X.Offset)
w.workspace:SetAttribute("Storms", `soaked={w.workspace:GetServerTimeNow() + 60}`) w.run(1)
for _, one in gui:GetDescendants() do if one.Name == "Event" and one.Visible then check("a disaster's square too", apart(rect(one), rect(button))) break end end
w.workspace:SetAttribute("Storms", nil) w.run(0.5)
check("three slots and the rest as a number", gui.RaceInventory.Egg3.Visible and not gui.RaceInventory.Egg4.Visible and gui.RaceInventory.Egg3.More.Text == "+2")
-- Don Voltino and the camera
local View, camera = w.screen("VoltView"), w.workspace.CurrentCamera
local volt for _, one in w.workspace:GetChildren() do if one.Name == "Voltino" then volt = one end end
root.Position = Vector3.new(0, 3, 70)
local function look(turn)
	local back = CFrame.Angles(0, turn, 0) * Vector3.new(0, 7, 20)
	camera.CFrame = CFrame.lookAt(root.Position + back, root.Position)
end
-- How far he is to the side of the line from the camera to the player, or 99 if he's behind them
local function side()
	local eye, at = camera.CFrame.Position, volt.Spot.Position
	local way = Vector3.new(root.Position.X - eye.X, 0, root.Position.Z - eye.Z)
	local from = Vector3.new(at.X - eye.X, 0, at.Z - eye.Z)
	local deep = from:Dot(way.Unit)
	if deep < 0 or deep > way.Magnitude then return 99 end
	return (from - way.Unit * deep).Magnitude
end
for i = 0, 3 do
	look(i * math.pi / 2)
	View.visit(true, "WAIT UP!") w.run(5)
	check("he comes over", View.near and (volt.Spot.Position - root.Position).Magnitude < 16)
	check("and stands beside you, not in front", side() > 6)
	View.visit(false) w.run(1.5)
	check("also after it", side() > 6)
end
-- They walk so that he ends up in between
local at = volt.Spot.Position
camera.CFrame = CFrame.lookAt(Vector3.new(at.X + 1, 10, at.Z + 9), Vector3.new(at.X + 1, 3, at.Z - 9))
root.Position = Vector3.new(at.X + 1, 3, at.Z - 9)
w.run(2)
check("he steps aside", side() > 6)
-- Words on the screen hide the small ones over its head
local Hud = w.screen("Hud")
w.server("Sessions").give(s, "king") w.server("Bases").show(s) root.Position = w.shared("Plots").place(s.plot).Position + Vector3.new(0, 3, 0) camera.CFrame = CFrame.new(root.Position) w.run(1.5)
local function tags() local n = 0 for _, one in w.workspace:GetDescendants() do if one.Name == "Tag" and one.ClassName == "BillboardGui" and one.Enabled then n += 1 end end return n end
check("it has a name over it", tags() > 0)
Hud.quiet(true) w.run(0.5)
check("not while the big words say it", tags() == 0)
Hud.quiet(false) w.run(0.5)
check("then it's back", tags() > 0)
-- The creator's button never lies over a window, big words or a race on a phone
Hud.creator(function() end) w.run(0.1)
local mine = p.PlayerGui.Top:GetChildren() for _, one in mine do if one.Name == "Creator" then mine = one end end
check("it's there in the safe zone", mine.Visible and mine.Position.Y.Offset > 60)
Panels.show("Shop") w.run(0.1)
check("not over the shop's tabs", not mine.Visible)
Panels.close() w.run(0.1)
check("back after it", mine.Visible)
Hud.quiet(true) w.run(0.1)
check("nor over big words", not mine.Visible)
Hud.quiet(false) gui.RaceInfo.Visible = true w.run(0.1)
check("nor over the race", not mine.Visible)
gui.RaceInfo.Visible = false
w.service("UserInputService").PreferredInput = Enum.PreferredInput.KeyboardAndMouse w.run(0.2)
Panels.show("Shop") w.run(0.1)
check("on a computer it's next to the gear, always", not Hud.touch() and mine.Visible and mine.Position.Y.Offset < 30)
