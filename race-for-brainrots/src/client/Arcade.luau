--!strict
-- PLAY GAMES, on your basketball court: small games for while your huss trains. A game pays
-- money, a few times a day (Config.GamePay), and a new best gives a huss. To add one, put it in GAMES here and its id in
-- Config.Games.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Days = require(Shared:WaitForChild("Days"))
local Economy = require(Shared:WaitForChild("Economy"))

local CourtGames = require(script.Parent.CourtGames)
local Hud = require(script.Parent.Hud)
local Panels = require(script.Parent.Panels)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local player = Players.LocalPlayer
local MIDDLE, ZERO = Vector2.new(0.5, 0.5), Vector2.zero
local WIDE, TALL = 560, 380 -- the size of the field a game is played on

-- build makes the game on its field. go starts it from the beginning, tap is a click, a touch
-- or the space bar, turn is the arrow keys, and step runs every frame.
type Game = CourtGames.Game
type Kind = { id: string, name: string, about: string, icon: string, color: Color3, best: string, build: (Frame, (number) -> ()) -> Game }

local Arcade = {}

local function block(name: string, color: Color3, position: UDim2, size: UDim2, parent: Instance, round: number?): Frame
	local new = Instance.new("Frame")
	new.Name = name
	new.BackgroundColor3 = color
	new.BorderSizePixel = 0
	new.Position, new.Size = position, size
	if round then
		Ui.round(new, round)
	end
	new.Parent = parent
	return new
end

-- BAT DODGE: keep the little cloud in the air, between the wooden bats
local function bats(field: Frame, score: (number) -> ()): Game
	field.BackgroundColor3 = Color3.fromRGB(110, 200, 255)
	for i, at in { { 40, 60, 110 }, { 260, 110, 90 }, { 430, 40, 120 } } do
		local puff = block(`Puff{i}`, Ui.White, UDim2.fromOffset(at[1], at[2]), UDim2.fromOffset(at[3], 34), field, 17)
		puff.BackgroundTransparency = 0.45
	end
	block("Ground", Color3.fromRGB(110, 214, 70), UDim2.fromOffset(0, TALL - 22), UDim2.fromOffset(WIDE, 22), field).ZIndex = 4
	local GAP, APART, X, SIZE = 142, 224, 120, 58
	local pairs_: { { top: Frame, low: Frame, x: number, y: number, passed: boolean } } = {}
	local WOOD, GRIP = Color3.fromRGB(178, 112, 58), Color3.fromRGB(104, 60, 32)
	for i = 1, 4 do
		local function bat(name: string, up: boolean): Frame
			local one = block(name, WOOD, UDim2.new(), UDim2.fromOffset(58, 300), field, 26)
			local edge = Ui.edge(one, 3)
			edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			block("Grip", GRIP, UDim2.new(0, 0, if up then 0 else 1, if up then 60 else -72), UDim2.new(1, 0, 0, 12), one)
			block("Shine", Color3.fromRGB(222, 160, 100), UDim2.fromOffset(12, 24), UDim2.new(0, 8, 1, -48), one, 4)
			return one
		end
		pairs_[i] = { top = bat("Top", false), low = bat("Low", true), x = 0, y = 0, passed = false }
	end
	local cloud = Ui.model("rainbow", UDim2.new(), UDim2.fromOffset(SIZE + 22, SIZE + 22), field)
	cloud.AnchorPoint = MIDDLE
	cloud.ZIndex = 3
	local points = Ui.text("Points", "0", UDim2.fromOffset(0, 12), UDim2.new(1, 0, 0, 54), 50, field)
	points.ZIndex = 5
	local hint = Ui.text("Hint", "", UDim2.fromOffset(0, TALL / 2 + 40), UDim2.new(1, 0, 0, 80), 28, field, Ui.Yellow)
	hint.ZIndex = 5
	local mode, y, fall, count, since = "ready", TALL / 2, 0, 0, 0
	local function put()
		cloud.Position = UDim2.fromOffset(X, y)
		cloud.Rotation = math.clamp(fall * 0.06, -22, 40)
		for _, pair in pairs_ do
			pair.top.Position = UDim2.fromOffset(pair.x, pair.y - GAP / 2 - 300)
			pair.low.Position = UDim2.fromOffset(pair.x, pair.y + GAP / 2)
		end
	end
	local function go()
		mode, y, fall, count = "ready", TALL / 2 - 20, 0, 0
		for i, pair in pairs_ do
			pair.x, pair.y, pair.passed = WIDE + 60 + (i - 1) * APART, math.random(110, TALL - 130), false
		end
		points.Text = "0"
		hint.Text = "TAP TO FLY!"
		put()
	end
	return {
		go = go,
		tap = function()
			if mode == "over" then
				if since > 0.5 then
					go()
				end
				return
			end
			if mode == "ready" then
				mode = "fly"
				hint.Text = ""
			end
			fall = -330
			Sounds.play("Grab", 0.35, 1.5)
		end,
		step = function(dt)
			since += dt
			if mode ~= "fly" then
				if mode == "ready" then
					cloud.Position = UDim2.fromOffset(X, y + math.sin(os.clock() * 4) * 8)
				end
				return
			end
			dt = math.min(dt, 0.05)
			fall += 1000 * dt
			y += fall * dt
			local speed = 165 + math.min(count, 40) * 2.5
			local hit = y > TALL - 22 - SIZE * 0.36 or y < -30
			for _, pair in pairs_ do
				pair.x -= speed * dt
				if pair.x < -70 then
					pair.x += APART * #pairs_
					pair.y, pair.passed = math.random(110, TALL - 130), false
				end
				if not pair.passed and pair.x + 58 < X - SIZE * 0.3 then
					pair.passed = true
					count += 1
					points.Text = tostring(count)
				end
				if pair.x < X + SIZE * 0.32 and pair.x + 58 > X - SIZE * 0.32 and math.abs(y - pair.y) > GAP / 2 - SIZE * 0.32 then
					hit = true
				end
			end
			put()
			if hit then
				mode, since = "over", 0
				hint.Text = `BONK! {count} POINT{if count == 1 then "" else "S"}\nTap to play again`
				Sounds.play("Bonk", 0.6)
				score(count)
			end
		end,
	}
end

-- BRAINROT ROW: three in a row, against the Husatron
local LINES = { { 1, 2, 3 }, { 4, 5, 6 }, { 7, 8, 9 }, { 1, 4, 7 }, { 2, 5, 8 }, { 3, 6, 9 }, { 1, 5, 9 }, { 3, 5, 7 } }
local function row(field: Frame, score: (number) -> ()): Game
	field.BackgroundColor3 = Color3.fromRGB(48, 32, 96)
	local cells: { TextButton } = {}
	local marks: { [number]: string } = {}
	local mode, streak, turn = "you", 0, 0
	local words = Ui.text("Words", "", UDim2.fromOffset(364, 150), UDim2.fromOffset(186, 110), 28, field, Ui.Yellow)
	Ui.model("rainbow", UDim2.fromOffset(368, 14), UDim2.fromOffset(80, 80), field)
	Ui.text("Vs", "VS", UDim2.fromOffset(436, 34), UDim2.fromOffset(44, 40), 24, field)
	Ui.model("husatron", UDim2.fromOffset(470, 14), UDim2.fromOffset(80, 80), field)
	local again = Ui.button("Again", "AGAIN", UDim2.fromOffset(377, 306), UDim2.fromOffset(160, 52), ZERO, Ui.Green, field, 26)
	local go: () -> ()
	local function won(who: string): { number }?
		for _, line in LINES do
			if marks[line[1]] == who and marks[line[2]] == who and marks[line[3]] == who then
				return line
			end
		end
		return nil
	end
	local function empty(): { number }
		local out = {}
		for i = 1, 9 do
			if not marks[i] then
				table.insert(out, i)
			end
		end
		return out
	end
	local function mark(i: number, who: string)
		marks[i] = who
		Ui.model(if who == "you" then "rainbow" else "husatron", UDim2.fromScale(0.05, 0.05), UDim2.fromScale(0.9, 0.9), cells[i])
		Sounds.play("Grab", 0.5, if who == "you" then 1.3 else 0.9)
	end
	-- True when it's over
	local function over(): boolean
		local who = if won("you") then "you" elseif won("him") then "him" else nil
		if not who and #empty() > 0 then
			return false
		end
		mode = "over"
		if who then
			for _, i in won(who) :: { number } do
				cells[i].BackgroundColor3 = if who == "you" then Ui.Green else Ui.Red
			end
		end
		if who == "you" then
			streak += 1
			score(streak)
			words.Text = `YOU WIN!\n{streak} in a row`
			Sounds.play("Win", 0.6)
		elseif who == "him" then
			streak = 0
			words.Text = "BONK!\nHe wins"
		else
			words.Text = "NOBODY\nWINS"
		end
		again.Visible = true
		return true
	end
	-- Which square finishes a line for who
	local function finishes(who: string): number?
		for _, i in empty() do
			marks[i] = who
			local yes = won(who)
			marks[i] = nil
			if yes then
				return i
			end
		end
		return nil
	end
	local function his(): number
		local free = empty()
		local slip = math.random() < 0.18 -- he misses something now and then, or nobody could ever win
		return finishes("him") or (if slip then nil else finishes("you")) or (if not marks[5] and not slip then 5 else nil) or free[math.random(#free)]
	end
	for i = 1, 9 do
		local cell = Ui.button(`Cell{i}`, "", UDim2.fromOffset(16 + (i - 1) % 3 * 117, 16 + (i - 1) // 3 * 117), UDim2.fromOffset(110, 110), ZERO, Color3.fromRGB(92, 72, 160), field)
		cells[i] = cell
		cell.Activated:Connect(function()
			if mode ~= "you" or marks[i] then
				return
			end
			mark(i, "you")
			if over() then
				return
			end
			mode = "him"
			words.Text = "HE IS\nTHINKING..."
			turn += 1
			local this = turn
			task.delay(0.55, function()
				if mode == "him" and turn == this then
					mark(his(), "him")
					if not over() then
						mode = "you"
						words.Text = "YOUR\nTURN!"
					end
				end
			end)
		end)
	end
	go = function()
		turn += 1
		marks, mode = {}, "you"
		words.Text = "YOUR\nTURN!"
		again.Visible = false
		for _, cell in cells do
			cell.BackgroundColor3 = Color3.fromRGB(92, 72, 160)
			local old = cell:FindFirstChild("Model")
			while old do
				old:Destroy()
				old = cell:FindFirstChild("Model")
			end
		end
	end
	again.Activated:Connect(function()
		go()
	end)
	return { go = go }
end

local GAMES: { Kind } = {
	{ id = "bats", name = "BAT DODGE", about = "Dodge the bats", icon = "g_bats", color = Color3.fromRGB(30, 104, 206), best = "points", build = bats },
	{ id = "row", name = "BRAINROT ROW", about = "Get three in a row", icon = "g_row", color = Color3.fromRGB(128, 48, 206), best = "wins in a row", build = row },
	{ id = "snake", name = "HUNGRY LOG", about = "Eat them all", icon = "g_snake", color = Color3.fromRGB(38, 150, 70), best = "eaten", build = CourtGames.snake },
	{ id = "memory", name = "FIND PAIRS", about = "Find two the same", icon = "g_memory", color = Color3.fromRGB(236, 120, 30), best = "pairs", build = CourtGames.memory },
	{ id = "whack", name = "BONK HIM", about = "Hit the Husatron", icon = "g_whack", color = Color3.fromRGB(220, 52, 62), best = "bonks", build = CourtGames.whack },
}

function Arcade.start()
	local button = Ui.button("PlayGames", "PLAY GAMES", UDim2.new(0.5, 0, 1, -96), UDim2.fromOffset(220, 58), Vector2.new(0.5, 1), Ui.Purple, Hud.gui, 28)
	button.Visible = false
	local playing: Kind? = nil
	local games: { [string]: { field: Frame, game: Game } } = {}
	local menu: Frame
	local function leave()
		if playing then
			games[playing.id].field.Visible = false
		end
		playing = nil
		menu.Visible = true
		ContextActionService:UnbindAction("Arcade")
	end
	local panel = Panels.window("Games", "PLAY GAMES", WIDE + 36, TALL + 112, Ui.Purple, leave)
	local body = panel.body
	menu = Ui.group("Menu", UDim2.new(), UDim2.fromScale(1, 1), ZERO, body)
	local foot = Ui.group("Foot", UDim2.fromOffset(0, TALL + 8), UDim2.new(1, 0, 0, 44), ZERO, body)
	local best = Ui.text("Best", "", UDim2.new(1, -230, 0, 0), UDim2.new(0, 230, 1, 0), 22, foot, Ui.Yellow)
	local won = Ui.fit(Ui.text("Won", "", UDim2.fromOffset(160, 0), UDim2.new(1, -396, 1, 0), 24, foot, Ui.Money), 24)
	local prizes = Ui.text("Prizes", "", UDim2.fromOffset(0, TALL + 8), UDim2.new(1, 0, 0, 44), 23, body, Ui.Yellow)
	best.TextXAlignment = Enum.TextXAlignment.Right
	local back = Ui.button("Back", "GAMES", UDim2.new(), UDim2.fromOffset(150, 42), ZERO, Ui.Blue, foot, 22)
	back.Activated:Connect(leave)
	local function top(kind: Kind): number
		local state = State.now
		return if state then state.games[kind.id] or 0 else 0
	end
	local shown: { [string]: TextLabel } = {}
	local function draw()
		foot.Visible, prizes.Visible = playing ~= nil, playing == nil
		local state = State.now
		if state then
			local today = Days.today(Workspace:GetServerTimeNow())
			local left = Config.GamePay.aDay - (if state.gamesPaid.day == today then state.gamesPaid.times else 0)
			prizes.Text = if left > 0 then `Play to win money! {left} prizes left today` else "No prizes left. New ones tomorrow!"
		end
		if playing then
			best.Text = `Best: {top(playing)} {playing.best}`
		end
		for _, kind in GAMES do
			shown[kind.id].Text = `Best: {top(kind)}`
		end
	end
	-- While a game is on, its keys don't also move you off the court
	local WAYS: { [Enum.KeyCode]: { number } } = {
		[Enum.KeyCode.W] = { 0, -1 }, [Enum.KeyCode.Up] = { 0, -1 }, [Enum.KeyCode.S] = { 0, 1 }, [Enum.KeyCode.Down] = { 0, 1 },
		[Enum.KeyCode.A] = { -1, 0 }, [Enum.KeyCode.Left] = { -1, 0 }, [Enum.KeyCode.D] = { 1, 0 }, [Enum.KeyCode.Right] = { 1, 0 },
	}
	local function hold()
		ContextActionService:BindActionAtPriority("Arcade", function(_, state: Enum.UserInputState, input: InputObject): Enum.ContextActionResult?
			local one = if playing then games[playing.id].game else nil
			if one and state == Enum.UserInputState.Begin then
				local way = WAYS[input.KeyCode]
				if way and one.turn then
					one.turn(way[1], way[2])
				elseif input.KeyCode == Enum.KeyCode.Space and one.tap then
					one.tap()
				end
			end
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.KeyCode.Space, Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D, Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right)
	end
	for i, kind in GAMES do
		local card = Ui.button(kind.id, "", if i <= 3 then UDim2.fromOffset((i - 1) * 189, 6) else UDim2.fromOffset(94 + (i - 4) * 189, 214), UDim2.fromOffset(180, 196), ZERO, kind.color, menu)
		Ui.icon(kind.icon, UDim2.fromOffset(42, 6), UDim2.fromOffset(96, 96), card)
		Ui.fit(Ui.text("Name", kind.name, UDim2.fromOffset(6, 102), UDim2.new(1, -12, 0, 30), 25, card), 25)
		Ui.text("About", kind.about, UDim2.fromOffset(6, 131), UDim2.new(1, -12, 0, 24), 16, card)
		shown[kind.id] = Ui.text("Best", "", UDim2.fromOffset(6, 156), UDim2.new(1, -12, 0, 26), 18, card, Ui.Yellow)
		card.Activated:Connect(function()
			local one = games[kind.id]
			if not one then
				local field = block("Field_" .. kind.id, Ui.White, UDim2.new(), UDim2.fromOffset(WIDE, TALL), body, 12)
				field.ClipsDescendants = true
				local built = kind.build(field, function(score)
					Ask:FireServer("score", kind.id, score)
				end)
				one = { field = field, game = built }
				games[kind.id] = one
				if built.tap then
					field.Active = true
					field.InputBegan:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
							(built.tap :: any)()
						end
					end)
				end
			end
			playing = kind
			hold()
			menu.Visible, one.field.Visible = false, true
			won.Text = ""
			one.game.go()
			draw()
		end)
	end
	panel.draw = draw;
	(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Race") :: RemoteEvent).OnClientEvent:Connect(function(what: string, amount: any, huss: any)
		if what == "gamePaid" then
			won.Text = `+${Economy.short(amount)}{if huss then "  +1 HUSS" else ""}`
			Ui.bounce(won)
			Sounds.play("Cash", 0.9)
			if huss then
				Hud.toast("New best! +1 huss in your next race", "big")
			end
		end
	end)
	button.Activated:Connect(function()
		leave()
		Panels.show("Games")
	end)
	RunService.Heartbeat:Connect(function(dt)
		local on = player:GetAttribute("Trained") ~= nil
		local open = Panels.opened()
		button.Visible = on and open == nil
		if open ~= "Games" then
			if playing then
				leave()
			end
			return
		end
		if not on then -- walked off the court
			Panels.close()
			return
		end
		foot.Visible = playing ~= nil
		local step = if playing then games[playing.id].game.step else nil
		if step then
			step(dt)
		end
	end)
end

return Arcade
