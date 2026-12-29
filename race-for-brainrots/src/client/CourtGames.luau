--!strict
-- Three more games for PLAY GAMES on the basketball court: a snake, a memory game and hitting
-- the Husatron on the head. Arcade.luau shows them and keeps the best scores.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local ZERO = Vector2.zero

export type Game = {
	go: () -> (), tap: (() -> ())?, step: ((number) -> ())?,
	turn: ((number, number) -> ())?, -- the arrow keys and WASD: right and down are 1
}

local CourtGames = {}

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

-- The part right of the board: a number, some words and AGAIN
local function side(field: Frame, title: string): (TextLabel, TextLabel, TextButton)
	Ui.text("Title", title, UDim2.fromOffset(384, 12), UDim2.fromOffset(168, 28), 22, field)
	local number = Ui.text("Points", "0", UDim2.fromOffset(384, 38), UDim2.fromOffset(168, 62), 56, field, Ui.Yellow)
	local words = Ui.text("Words", "", UDim2.fromOffset(384, 106), UDim2.fromOffset(168, 70), 24, field)
	local again = Ui.button("Again", "AGAIN", UDim2.fromOffset(393, 314), UDim2.fromOffset(150, 52), ZERO, Ui.Green, field, 26)
	return number, words, again
end

-- What the snake eats and what is on the memory cards: any brainrot of the game
local function some(count: number): { string }
	local out: { string } = {}
	while #out < count do
		local kind = Brainrots.List[math.random(#Brainrots.List)].id
		if not table.find(out, kind) then
			table.insert(out, kind)
		end
	end
	return out
end

-- HUNGRY LOG: the Husatron eats brainrots and gets longer
function CourtGames.snake(field: Frame, score: (number) -> ()): Game
	local CELLS, SIZE = 14, 26
	field.BackgroundColor3 = Color3.fromRGB(44, 120, 60)
	local board = block("Board", Color3.fromRGB(126, 214, 96), UDim2.fromOffset(8, 8), UDim2.fromOffset(CELLS * SIZE, CELLS * SIZE), field)
	for i = 0, CELLS * CELLS - 1 do -- a lawn in squares
		if (i % CELLS + i // CELLS) % 2 == 0 then
			block("Lawn", Color3.fromRGB(112, 202, 84), UDim2.fromOffset(i % CELLS * SIZE, i // CELLS * SIZE), UDim2.fromOffset(SIZE, SIZE), board)
		end
	end
	local number, words, again = side(field, "EATEN")
	local head = Ui.model("husatron", UDim2.new(), UDim2.fromOffset(SIZE * 2, SIZE * 2), board)
	head.AnchorPoint = Vector2.new(0.5, 0.6)
	head.ZIndex = 4
	local foods: { [string]: ViewportFrame } = {}
	local food: ViewportFrame? = nil
	local logs: { Frame } = {}
	local body: { Vector2 } = {}
	local at, way, asked, wait, mode = Vector2.zero, Vector2.new(1, 0), {} :: { Vector2 }, 0, "ready"
	local menu = some(5)

	local function serve()
		local free: { Vector2 } = {}
		for i = 0, CELLS * CELLS - 1 do
			local spot = Vector2.new(i % CELLS, i // CELLS)
			if not table.find(body, spot) then
				table.insert(free, spot)
			end
		end
		if #free == 0 then
			return
		end
		at = free[math.random(#free)]
		if food then
			food.Visible = false
		end
		local kind = menu[math.random(#menu)]
		local view = foods[kind]
		if not view then
			view = Ui.model(kind, UDim2.new(), UDim2.fromOffset(SIZE * 1.7, SIZE * 1.7), board)
			view.AnchorPoint = Vector2.new(0.5, 0.58)
			view.ZIndex = 3
			foods[kind] = view
		end
		view.Position = UDim2.fromOffset((at.X + 0.5) * SIZE, (at.Y + 0.5) * SIZE)
		view.Visible = true
		food = view
	end
	local function draw()
		for i = 2, math.max(#body, #logs) do
			local log = logs[i]
			if not log then
				log = block("Log", if i % 2 == 0 then Color3.fromRGB(186, 122, 66) else Color3.fromRGB(164, 102, 52), UDim2.new(), UDim2.fromOffset(SIZE - 2, SIZE - 2), board, 9)
				log.ZIndex = 2
				Ui.edge(log, 2)
				logs[i] = log
			end
			log.Visible = body[i] ~= nil
			if body[i] then
				log.Position = UDim2.fromOffset(body[i].X * SIZE + 1, body[i].Y * SIZE + 1)
			end
		end
		head.Position = UDim2.fromOffset((body[1].X + 0.5) * SIZE, (body[1].Y + 0.5) * SIZE)
	end
	logs[1] = block("Log", Color3.fromRGB(186, 122, 66), UDim2.new(), UDim2.new(), board) -- his head has its own picture
	logs[1].Visible = false
	local function go()
		body = { Vector2.new(4, 7), Vector2.new(3, 7), Vector2.new(2, 7) }
		way, asked, wait, mode = Vector2.new(1, 0), {}, 0, "ready"
		number.Text, words.Text = "0", "PICK A WAY\nTO GO"
		again.Visible = false
		serve()
		draw()
	end
	local function turn(x: number, y: number)
		if mode == "over" then
			return
		end
		local new = Vector2.new(x, y)
		local last = asked[#asked] or way
		if mode == "ready" then
			if new == -way then
				return
			end
			mode = "go"
			words.Text = ""
		end
		if new ~= last and new ~= -last and #asked < 2 then -- two turns quickly after each other both count
			table.insert(asked, new)
		end
	end
	for name, one in { Up = { 0, -1, 442, 184, "\u{25B2}" }, Left = { -1, 0, 388, 238, "\u{25C0}" }, Right = { 1, 0, 496, 238, "\u{25B6}" }, Down = { 0, 1, 442, 238, "\u{25BC}" } } :: { [string]: { any } } do
		local key = Ui.button(name, one[5], UDim2.fromOffset(one[3], one[4]), UDim2.fromOffset(50, 50), ZERO, Ui.Blue, field, 24)
		key.InputBegan:Connect(function(input) -- at once, not when it's let go
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				turn(one[1], one[2])
			end
		end)
	end
	again.Activated:Connect(go)
	return {
		go = go,
		turn = turn,
		step = function(dt)
			if mode ~= "go" then
				return
			end
			wait += dt
			local eaten = #body - 3
			local every = math.max(0.09, 0.19 - eaten * 0.003)
			if wait < every then
				return
			end
			wait = math.min(wait - every, every)
			way = table.remove(asked, 1) or way
			local new = body[1] + way
			local grows = new == at
			local tail = body[#body]
			local bites = table.find(body, new) ~= nil and (grows or new ~= tail) -- the tail moves on in time
			if new.X < 0 or new.Y < 0 or new.X >= CELLS or new.Y >= CELLS or bites then
				mode = "over"
				words.Text = "BONK!"
				again.Visible = true
				Sounds.play("Bonk", 0.6)
				score(eaten)
				return
			end
			table.insert(body, 1, new)
			if grows then
				number.Text = tostring(eaten + 1)
				Sounds.play("Grab", 0.5, 1.2)
				serve()
			else
				table.remove(body)
			end
			draw()
		end,
	}
end

-- FIND THE PAIRS: turn two cards over. Every board you clear leaves you fewer mistakes.
function CourtGames.memory(field: Frame, score: (number) -> ()): Game
	field.BackgroundColor3 = Color3.fromRGB(86, 44, 150)
	local BACK, FACE = Color3.fromRGB(255, 150, 40), Color3.fromRGB(250, 240, 220)
	local number, words, again = side(field, "PAIRS")
	local tries = Ui.text("Tries", "", UDim2.fromOffset(384, 190), UDim2.fromOffset(168, 60), 22, field)
	type Card = { button: TextButton, mark: TextLabel, kind: string, view: ViewportFrame?, up: boolean, done: boolean }
	local cards: { Card } = {}
	local first: Card? = nil
	local busy, pairs_, left, boards, round = false, 0, 0, 0, 0

	local function flip(card: Card, up: boolean)
		card.up = up
		card.mark.Visible = not up
		card.button.BackgroundColor3 = if card.done then Ui.Green elseif up then FACE else BACK
		if up and not card.view then
			card.view = Ui.model(card.kind, UDim2.fromScale(0.04, 0.04), UDim2.fromScale(0.92, 0.92), card.button)
		end
		if card.view then
			card.view.Visible = up
		end
	end
	local function show()
		number.Text = tostring(pairs_)
		tries.Text = `{left} {if left == 1 then "MISS" else "MISSES"}\nLEFT`
		tries.TextColor3 = if left <= 2 then Color3.fromRGB(255, 130, 120) else Ui.White
	end
	local function deal()
		round += 1
		local kinds = some(6)
		local deck = {}
		for _, kind in kinds do
			table.insert(deck, kind)
			table.insert(deck, kind)
		end
		for i = #deck, 2, -1 do
			local j = math.random(i)
			deck[i], deck[j] = deck[j], deck[i]
		end
		for i, card in cards do
			if card.view then
				card.view:Destroy()
				card.view = nil
			end
			card.kind, card.done = deck[i], false
			flip(card, false)
		end
		first, busy = nil, false
		left = math.max(5, 10 - boards)
		show()
	end
	local function go()
		pairs_, boards = 0, 0
		words.Text = "FIND TWO\nTHE SAME"
		again.Visible = false
		deal()
	end
	local function pick(card: Card)
		if busy or card.up or card.done then
			return
		end
		flip(card, true)
		Sounds.play("Grab", 0.4, 1.4)
		local other = first
		if not other then
			first = card
			return
		end
		first = nil
		if other.kind == card.kind then
			other.done, card.done = true, true
			flip(other, true)
			flip(card, true)
			pairs_ += 1
			words.Text = "NICE!"
			show()
			for _, one in cards do
				if not one.done then
					return
				end
			end
			boards += 1
			busy = true
			words.Text = "NEXT\nBOARD!"
			Sounds.play("Win", 0.5)
			local this = round
			task.delay(1.1, function()
				if round == this then
					deal()
				end
			end)
			return
		end
		left -= 1
		busy = true
		words.Text = ""
		show()
		if left <= 0 then
			words.Text = "OUT OF\nMISSES!"
			again.Visible = true
			Sounds.play("Bonk", 0.5)
			score(pairs_)
			return
		end
		local this = round
		task.delay(0.8, function()
			if round == this then
				flip(other, false)
				flip(card, false)
				busy = false
			end
		end)
	end
	for i = 0, 11 do
		local button = Ui.button(`Card{i + 1}`, "", UDim2.fromOffset(8 + i % 4 * 93, 8 + i // 4 * 123), UDim2.fromOffset(86, 116), ZERO, BACK, field)
		local card: Card = { button = button, mark = Ui.text("Mark", "?", UDim2.new(), UDim2.fromScale(1, 1), 54, button), kind = "", view = nil, up = false, done = false }
		cards[i + 1] = card
		button.Activated:Connect(function()
			pick(card)
		end)
	end
	again.Activated:Connect(go)
	return { go = go }
end

-- BONK HIM: he looks out of a hole, you hit him. Not the little cloud!
function CourtGames.whack(field: Frame, score: (number) -> ()): Game
	local SECONDS = 30
	field.BackgroundColor3 = Color3.fromRGB(104, 196, 84)
	local number, words, again = side(field, "BONKS")
	local time = Ui.text("Time", "", UDim2.fromOffset(384, 196), UDim2.fromOffset(168, 60), 50, field)
	type Hole = { button: TextButton, him: ViewportFrame, cloud: ViewportFrame, who: string?, left: number, up: number, hit: boolean }
	local holes: { Hole } = {}
	local mode, clock, nextOne, points = "ready", 0, 0, 0
	local function clear()
		for _, hole in holes do
			hole.who, hole.up, hole.hit = nil, 0, false
			hole.him.Visible, hole.cloud.Visible = false, false
		end
	end
	local function go()
		mode, clock, nextOne, points = "go", SECONDS, 0.7, 0
		clear()
		number.Text, time.Text = "0", tostring(SECONDS)
		words.Text = "BONK HIM,\nNOT THE CLOUD"
		again.Visible = false
	end
	for i = 0, 8 do
		local button = Instance.new("TextButton")
		button.Name = `Hole{i + 1}`
		button.Text = ""
		button.AutoButtonColor = false
		button.BackgroundTransparency = 1
		button.Position = UDim2.fromOffset(10 + i % 3 * 122, 8 + i // 3 * 122)
		button.Size = UDim2.fromOffset(118, 118)
		button.Parent = field
		block("Rim", Color3.fromRGB(150, 98, 56), UDim2.fromOffset(6, 74), UDim2.fromOffset(106, 42), button, 21)
		block("Dark", Color3.fromRGB(58, 34, 24), UDim2.fromOffset(13, 79), UDim2.fromOffset(92, 32), button, 16)
		local window = block("Window", Ui.White, UDim2.fromOffset(0, 0), UDim2.fromOffset(118, 97), button)
		window.BackgroundTransparency = 1
		window.ClipsDescendants = true
		local him = Ui.model("husatron", UDim2.new(), UDim2.fromOffset(106, 106), window)
		local cloud = Ui.model("rainbow", UDim2.new(), UDim2.fromOffset(98, 98), window)
		him.Name, cloud.Name = "Him", "Cloud"
		him.Visible, cloud.Visible = false, false
		local hole: Hole = { button = button, him = him, cloud = cloud, who = nil, left = 0, up = 0, hit = false }
		holes[i + 1] = hole
		button.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
				return
			end
			if mode ~= "go" or not hole.who or hole.hit then
				return
			end
			hole.hit, hole.left = true, 0
			points = math.max(0, points + (if hole.who == "him" then 1 else -2))
			number.Text = tostring(points)
			words.Text = if hole.who == "him" then "BONK!" else "OUCH! -2"
			Sounds.play(if hole.who == "him" then "Bonk" else "Grab", 0.5, if hole.who == "him" then 1.2 else 0.7)
		end)
	end
	again.Activated:Connect(go)
	return {
		go = go,
		step = function(dt)
			if mode ~= "go" then
				return
			end
			clock -= dt
			time.Text = tostring(math.max(0, math.ceil(clock)))
			if clock <= 0 then
				mode = "over"
				clear()
				words.Text = "TIME'S UP!"
				again.Visible = true
				Sounds.play("Win", 0.5)
				score(points)
				return
			end
			local pace = 1 - clock / SECONDS -- from 0 to 1, and faster all the time
			nextOne -= dt
			if nextOne <= 0 then
				nextOne = 0.85 - pace * 0.4
				local free: { Hole } = {}
				for _, hole in holes do
					if not hole.who then
						table.insert(free, hole)
					end
				end
				if #free > 0 then
					local hole = free[math.random(#free)]
					hole.who = if math.random() < 0.24 then "cloud" else "him"
					hole.left, hole.up, hole.hit = 1.35 - pace * 0.55, 0, false
				end
			end
			for _, hole in holes do
				if not hole.who then
					continue
				end
				hole.left -= dt
				hole.up = math.clamp(hole.up + (if hole.left > 0 then dt else -dt) * (if hole.hit then 11 else 7), 0, 1)
				local view = if hole.who == "him" then hole.him else hole.cloud
				view.Visible = true
				view.Position = UDim2.fromOffset(if hole.who == "him" then 6 else 10, 100 - hole.up * 96)
				if hole.left <= 0 and hole.up <= 0 then
					view.Visible = false
					hole.who, hole.hit = nil, false
				end
			end
		end,
	}
end

return CourtGames
