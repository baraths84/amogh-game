-- The games on the basketball court.
local w = newWorld({}, { friends = 2 })
local p, root = w.join(7)
w.client(p)
w.run(2)
local s = w.session(p)
local gui = p.PlayerGui.Game
local Panels = w.screen("Panels")
local play = gui:FindFirstChild("PlayGames", true)
s.data.trainer = 1 s.dirty = true
root.CFrame = w.shared("Plots").court(s.plot) * CFrame.new(0, 3, 0)
w.run(1)
check("PLAY GAMES shows on your court", play.Visible)
play.Activated:Fire() w.run(0.2)
local menu = gui.Games:FindFirstChild("Menu", true)
check("there are five games", #menu:GetChildren() == 5)
local TOUCH = { UserInputType = Enum.UserInputType.Touch, KeyCode = Enum.KeyCode.Unknown }
local function open(id)
	menu[id].Activated:Fire() w.run(0.1)
	return gui.Games:FindFirstChild("Field_" .. id, true)
end
local function key(code)
	return w.keys.Arcade and w.keys.Arcade("Arcade", Enum.UserInputState.Begin, { KeyCode = code })
end
-- Snake
local field = open("snake")
check("keys stay in the game", key(Enum.KeyCode.Space) == Enum.ContextActionResult.Sink)
key(Enum.KeyCode.D)
w.run(3)
check("the snake hits the wall", field.Words.Text == "BONK!" and field.Again.Visible and s.data.games.snake ~= nil)
field.Again.Activated:Fire()
field.Up.InputBegan:Fire(TOUCH) w.run(0.3)
check("the buttons steer too", field.Words.Text == "" and not field.Again.Visible)
gui.Games:FindFirstChild("Back", true).Activated:Fire()
check("back in the menu the keys are yours", w.keys.Arcade == nil and menu.Visible)
-- Memory, by someone who remembers everything
field = open("memory")
local seen, points = {}, 0
local function kind(i)
	local view = field["Card" .. i]:FindFirstChild("Model")
	return view and #view:GetDescendants() .. "_" .. tostring(view.CurrentCamera.CFrame.Position)
end
for a = 1, 11 do
	for b = a + 1, 12 do
		local was = field.Points.Text
		field["Card" .. a].Activated:Fire()
		field["Card" .. b].Activated:Fire()
		w.run(1)
		if field.Points.Text ~= was then points += 1 break end
	end
	if field.Again.Visible then break end
end
check("wrong pairs cost misses, and then it's over", field.Again.Visible and s.data.games.memory == points and tonumber(field.Points.Text) == points)
gui.Games:FindFirstChild("Back", true).Activated:Fire()
-- Whack
field = open("whack")
local hits = 0
for _ = 1, 320 do
	w.run(0.1)
	for i = 1, 9 do
		local hole = field["Hole" .. i]
		if hole.Window.Him.Visible and field.Words.Text ~= "TIME'S UP!" then
			local was = tonumber(field.Points.Text)
			hole.InputBegan:Fire(TOUCH)
			hits += tonumber(field.Points.Text) - was
		end
	end
end
check("bonking him gives points for 30 seconds", hits > 15 and field.Words.Text == "TIME'S UP!" and s.data.games.whack == hits)
root.CFrame = CFrame.new(0, 3, 60) w.run(1)
check("walking off the court ends it", Panels.opened() == nil and w.keys.Arcade == nil)
