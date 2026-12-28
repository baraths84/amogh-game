--!strict
-- Reasons to come back: seven daily lanterns, an egg, a free spin, the spirit
-- jar that fills while you're away, and a kind word before you go.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Items = require(Shared:WaitForChild("Items"))
local Lettering = require(Shared:WaitForChild("Lettering"))
local Missions = require(Shared:WaitForChild("Missions"))
local Pets = require(Shared:WaitForChild("Pets"))
local Prizes = require(Shared:WaitForChild("Prizes"))
local Stats = require(Shared:WaitForChild("Stats"))
local Icons = require(script.Parent.Icons)
local Panels = require(script.Parent.Panels)
local Sale = require(script.Parent.Sale)
local Season = require(script.Parent.Season)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local DAY = 86400
local LEAVE_GAP = 600 -- seconds before the goodbye card can show again
local TURNS = 6 -- times the wheel goes around
local UNLIT = Color3.fromRGB(110, 78, 96)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local dayRemote = remotes:WaitForChild("Lantern") :: RemoteEvent
local eggRemote = remotes:WaitForChild("Egg") :: RemoteEvent
local jarRemote = remotes:WaitForChild("Jar") :: RemoteEvent
local buyRemote = remotes:WaitForChild("Buy") :: RemoteEvent
local spinRemote = remotes:WaitForChild("Spin") :: RemoteEvent
local afkRemote = remotes:WaitForChild("GoAfk") :: RemoteEvent
local stat = Panels.stat

local Treats = {}

local function jarHours(): number
	return Stats.jarHours(Panels.pass("BigJar"), stat("Top"))
end
local turning, again = false, 0 -- is the wheel turning, and when it can turn again at the latest
local shownJar, shownDays = false, false
local newcomer = false -- on a first visit, nothing pops up
local nextLeave = 0

local function today(): number
	return os.time() // DAY
end

local function untilTomorrow(): string
	local left = DAY - os.time() % DAY
	return if left >= 3600 then `{left // 3600}h {left % 3600 // 60}m` else `{math.max(1, left // 60)}m`
end

local function busy(): boolean
	return turning and os.clock() < again
end

function Treats.dayReady(): boolean
	return player:GetAttribute("LastDaily") ~= nil and stat("LastDaily") < today()
end

function Treats.spinReady(): boolean
	return player:GetAttribute("SpinDay") ~= nil and stat("SpinDay") < today() and not busy()
end

-- A free spin, or one that was bought
local function maySpin(): boolean
	return Treats.spinReady() or (stat("Spins") > 0 and not busy())
end

function Treats.eggReady(): boolean
	return (player:GetAttribute("EggPet") :: string? or "") ~= "" and stat("EggDay") < today()
end

-- How many things are waiting for you
function Treats.waiting(): number
	return (if Treats.dayReady() then 1 else 0) + (if Treats.spinReady() then 1 else 0) + (if Treats.eggReady() then 1 else 0) + (if stat("JarSeconds") > 0 then 1 else 0) + (if Season.ready() then 1 else 0)
end


-- The week, as six cards and a big one for the seventh day
local function buildDaily(gui: Instance)
	local ORANGE, GREEN, LATER = Color3.fromRGB(240, 134, 38), Color3.fromRGB(70, 152, 92), Color3.fromRGB(104, 82, 84)
	local frame = Panels.new("Daily", "DAILY REWARDS", 640, 440, gui)
	local intro = Ui.label("Intro", UDim2.new(0, 20, 1, -34), UDim2.new(1, -40, 0, 22), 15, frame)
	intro.TextColor3 = Panels.Soft
	local days = {}
	for i, day in Prizes.Days do
		local last = i == #Prizes.Days
		local wide, tall = if last then 178 else 132, if last then 336 else 162
		local x, y = 20 + (i - 1) % 3 * 142, 62 + (i - 1) // 3 * 174
		if last then
			x, y = 446, 62
		end
		local card = Ui.button("Day" .. i, UDim2.fromOffset(x, y), UDim2.fromOffset(wide, tall), Vector2.zero, Panels.Card, frame)
		card.Text = ""
		local rim = Ui.outline(card, Panels.Rim)
		local head = Ui.frame("Head", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, if last then 44 else 34), Vector2.zero, card)
		head.BackgroundTransparency = 0
		Ui.round(head, 8)
		local word = Ui.label("Word", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), if last then 24 else 19, head)
		word.TextStrokeTransparency = 0.4
		local middle = if last then 168 else 84
		if day.pet then
			local pet = Pets.find(day.pet) :: Pets.Pet
			local spot = Ui.frame("Pet", UDim2.new(0.5, 0, 0, middle), UDim2.fromOffset(160, 190), Vector2.new(0.5, 0.5), card)
			spot.BackgroundTransparency = 1
			Panels.petView(spot)(pet, 1)
			local tag = Panels.tag(UDim2.new(0.5, -48, 1, -84), UDim2.fromOffset(96, 24), 15, card)
			Panels.setTag(tag, "NEW PET", Ui.Red)
		else
			Icons.draw(Icons.prize(day), UDim2.new(0.5, 0, 0, middle), 66, card)
		end
		local text = Ui.label("Text", UDim2.new(0, 4, 1, if last then -48 else -38), UDim2.new(1, -8, 0, 28), if last then 22 else 18, card)
		text.Text = Prizes.name(day)
		text.TextStrokeTransparency = 0.4
		local tick = Ui.label("Tick", UDim2.new(0.5, -40, 0, middle - 40), UDim2.fromOffset(80, 80), 72, card)
		tick.Text, tick.TextColor3, tick.TextStrokeTransparency, tick.ZIndex, tick.Visible = "✓", Color3.fromRGB(132, 232, 126), 0, 5, false
		card.Activated:Connect(function()
			if Treats.dayReady() and stat("Streak") % #Prizes.Days + 1 == i then
				dayRemote:FireServer()
			end
		end)
		days[i] = { card = card, head = head, word = word, tick = tick, rim = rim }
	end
	Panels.onRefresh(function()
		local ready, streak = Treats.dayReady(), stat("Streak")
		-- After the seventh is collected, the whole week stays ticked until tomorrow.
		local done = if streak == 0 then 0 elseif ready then streak % #Prizes.Days else (streak - 1) % #Prizes.Days + 1
		for i, day in days do
			local now, next = ready and i == done + 1, not ready and i == done + 1
			day.head.BackgroundColor3 = if i <= done then GREEN elseif now then ORANGE else LATER
			day.word.Text = if i <= done then "DONE" elseif now then "CLAIM!" elseif next then untilTomorrow() else `DAY {i}`
			day.tick.Visible = i <= done
			day.rim.Color = if now then Ui.Gold else Panels.Rim
			day.rim.Thickness = if now then 4 else 2
			day.card.Rotation = if now then math.sin(os.clock() * 3) * 1.4 else 0
		end
		intro.Text = if ready then "Tap the orange card to claim it" else "Come back tomorrow. Miss a day? Your place is kept."
	end)
end

local function buildRewards(gui: Instance)
	local frame = Panels.new("Rewards", "REWARDS", 640, 382, gui)
	Panels.corner("Season", "SEASON", "Season", frame)
	local week = Ui.button("Week", UDim2.fromOffset(20, 66), UDim2.fromOffset(600, 104), Vector2.zero, Panels.Card, frame)
	week.Text = ""
	Ui.outline(week, Panels.Rim)
	local weekTitle = Ui.label("Title", UDim2.fromOffset(18, 14), UDim2.fromOffset(300, 24), 20, week)
	weekTitle.Text, weekTitle.TextColor3, weekTitle.TextXAlignment = "DAILY REWARDS", Ui.Gold, Enum.TextXAlignment.Left
	local dots: { Frame } = {}
	for i = 1, #Prizes.Days do
		local dot = Ui.frame("Dot" .. i, UDim2.fromOffset(32 + (i - 1) * 40, 68), UDim2.fromOffset(if i == #Prizes.Days then 34 else 26, if i == #Prizes.Days then 34 else 26), Vector2.new(0.5, 0.5), week)
		dot.BackgroundTransparency = 0
		Ui.round(dot, 17)
		Ui.outline(dot, Panels.Rim)
		dots[i] = dot
	end
	local weekTag = Panels.tag(UDim2.new(1, -226, 0.5, -20), UDim2.fromOffset(208, 40), 18, week)
	week.Activated:Connect(function()
		Panels.open("Daily")
	end)
	Panels.onRefresh(function()
		local ready, streak = Treats.dayReady(), stat("Streak")
		local done = if streak == 0 then 0 elseif ready then streak % #Prizes.Days else (streak - 1) % #Prizes.Days + 1
		for i, dot in dots do
			dot.BackgroundColor3 = if i <= done then Color3.fromRGB(104, 206, 110) elseif ready and i == done + 1 then Color3.fromRGB(240, 134, 38) else UNLIT
		end
		Panels.setTag(weekTag, if ready then "CLAIM" else `Next in {untilTomorrow()}`, if ready then Ui.Red else Ui.Panel)
	end)

	-- Below: the egg, the wheel and the missions
	local function box(name: string, x: number, title: string): (TextButton, TextLabel, TextLabel)
		local new = Ui.button(name, UDim2.fromOffset(x, 186), UDim2.fromOffset(192, 176), Vector2.zero, Panels.Card, frame)
		new.Text = ""
		Ui.outline(new, Panels.Rim)
		local head = Ui.label("Title", UDim2.fromOffset(0, 8), UDim2.new(1, 0, 0, 20), 16, new)
		head.Text = title
		head.TextColor3 = Ui.Gold
		local line = Ui.label("Line", UDim2.fromOffset(6, 116), UDim2.new(1, -12, 0, 18), 13, new)
		line.TextColor3 = Panels.Soft
		return new, line, Panels.tag(UDim2.fromOffset(16, 140), UDim2.new(1, -32, 0, 26), 14, new)
	end
	local egg, eggLine, eggTag = box("Egg", 20, "DAILY EGG")
	local shell = Ui.frame("Shell", UDim2.new(0.5, 0, 0, 72), UDim2.fromOffset(74, 86), Vector2.new(0.5, 0.5), egg)
	shell.BackgroundColor3 = Color3.fromRGB(255, 240, 214)
	shell.BackgroundTransparency = 0
	Ui.round(shell, 37)
	local inside = Panels.petView(shell)
	egg.Activated:Connect(function()
		if Treats.eggReady() then
			eggRemote:FireServer()
		end
	end)
	local wheel, wheelLine, wheelTag = box("Wheel", 224, "LANTERN WHEEL")
	Icons.draw("Lantern", UDim2.new(0.5, 0, 0, 72), 74, wheel)
	wheelLine.Text = "One free spin every day"
	wheel.Activated:Connect(function()
		Panels.open("Wheel")
	end)
	local jobs, jobsLine, jobsTag = box("Jobs", 428, "MISSIONS")
	Icons.draw("Scroll", UDim2.new(0.5, 0, 0, 72), 72, jobs)
	jobs.Activated:Connect(function()
		Panels.open("Missions")
	end)
	Panels.onRefresh(function()
		local pet = Pets.find(player:GetAttribute("EggPet") :: string? or "")
		if pet then
			inside(pet, 1, false, not Treats.eggReady())
			eggLine.Text = `{pet.name} the {pet.animal} is inside`
		end
		Panels.setTag(eggTag, if Treats.eggReady() then "HATCH" else `Hatches in {untilTomorrow()}`, if Treats.eggReady() then Ui.Red else Ui.Panel)
		Panels.setTag(wheelTag, if Treats.spinReady() then "SPIN FREE" else `Again in {untilTomorrow()}`, if Treats.spinReady() then Ui.Red else Ui.Panel)
		local done = stat("MissionsDone")
		jobsLine.Text = if done < Missions.Count then `{done}/{Missions.Count} done today` else `All done, plus {stat("ExtraDone")} extra`
		Panels.setTag(jobsTag, "LOOK", Ui.Blue)
	end)
end

-- The Lantern Wheel: a painted wheel in a gold rim, with bulbs that chase round it
-- and a peg between every two prizes. The server has already picked the prize.
local SLICES = { Color3.fromRGB(196, 52, 62), Color3.fromRGB(44, 54, 112), Color3.fromRGB(222, 140, 52), Color3.fromRGB(96, 56, 142) }
local WHEEL, BULBS, STRIPES = 396, 16, 9 -- how wide, lights in the rim, and strips of paint in a slice
local SPIN_TIME, QUICK_TIME = 4.5, 0.35

local function buildWheel(gui: Instance)
	local count = #Prizes.Wheel
	local slice = 360 / count
	local frame = Panels.new("Wheel", "LANTERN WHEEL", 700, 500, gui)
	local rim = Ui.frame("Rim", UDim2.fromOffset(236, 278), UDim2.fromOffset(WHEEL + 34, WHEEL + 34), Vector2.new(0.5, 0.5), frame)
	rim.BackgroundColor3 = Color3.fromRGB(94, 44, 38)
	rim.BackgroundTransparency = 0
	Ui.round(rim, WHEEL)
	Ui.outline(rim, Ui.Gold).Thickness = 3
	local disc = Ui.frame("Disc", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(WHEEL, WHEEL), Vector2.new(0.5, 0.5), rim)
	disc.BackgroundTransparency = 1
	local plates = {}
	for i, prize in Prizes.Wheel do
		local color = if prize.pet then Color3.fromRGB(255, 214, 92) else SLICES[(i - 1) % #SLICES + 1]
		for strip = 1, STRIPES do -- a slice is a fan of thin strips from the middle
			local angle = (i - 1) * slice + (strip - (STRIPES + 1) / 2) * slice / STRIPES
			local arm = Ui.frame("Strip", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(math.ceil(WHEEL * math.pi / (count * STRIPES)) + 2, WHEEL), Vector2.new(0.5, 0.5), disc)
			arm.BackgroundTransparency = 1
			arm.Rotation = angle
			local paint = Ui.frame("Paint", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.5), Vector2.zero, arm)
			paint.BackgroundColor3 = color
			paint.BackgroundTransparency = 0
			Ui.round(paint, 0)
			Lettering.shade(paint, { { at = 0, color = Ui.White }, { at = 1, color = Color3.new(0.5, 0.45, 0.6) } })
		end
	end
	for i, prize in Prizes.Wheel do
		local line = Ui.frame("Line", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(4, WHEEL), Vector2.new(0.5, 0.5), disc)
		line.BackgroundTransparency = 1
		line.Rotation = (i - 0.5) * slice
		line.ZIndex = 2
		local gold = Ui.frame("Gold", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.5), Vector2.zero, line)
		gold.BackgroundColor3 = Ui.Gold
		gold.BackgroundTransparency = 0
		local peg = Ui.frame("Peg", UDim2.new(0.5, 0, 0, 4), UDim2.fromOffset(12, 12), Vector2.new(0.5, 0.5), line)
		peg.BackgroundColor3 = Color3.fromRGB(255, 240, 200)
		peg.BackgroundTransparency = 0
		Ui.round(peg, 6)
		local angle = math.rad((i - 1) * slice)
		local plate = Ui.frame("Plate" .. i, UDim2.fromScale(0.5 + math.sin(angle) * 0.355, 0.5 - math.cos(angle) * 0.355), UDim2.fromOffset(96, 88), Vector2.new(0.5, 0.5), disc)
		plate.BackgroundTransparency = 1
		plate.ZIndex = 3
		if prize.pet then
			local spot = Ui.frame("Pet", UDim2.new(0.5, 0, 0, 27), UDim2.fromOffset(70, 62), Vector2.new(0.5, 0.5), plate)
			spot.BackgroundTransparency = 1
			Panels.petView(spot)(Pets.find(prize.pet) :: Pets.Pet, 1)
		else
			Icons.draw(Icons.prize(prize), UDim2.new(0.5, 0, 0, 26), 46, plate)
		end
		local text = Ui.label("Text", UDim2.fromOffset(-6, 52), UDim2.new(1, 12, 0, 18), 15, plate)
		text.Text = Prizes.name(prize)
		text.TextStrokeTransparency = 0.1
		local chance = Ui.label("Chance", UDim2.fromOffset(0, 70), UDim2.new(1, 0, 0, 16), 13, plate)
		chance.Text = Prizes.chance(Prizes.Wheel, prize)
		chance.TextStrokeTransparency = 0.1
		plates[i] = plate
	end
	local bulbs = {}
	for i = 1, BULBS do
		local angle = (i - 0.5) / BULBS * math.pi * 2
		local bulb = Ui.frame("Bulb", UDim2.fromScale(0.5 + math.sin(angle) * 0.48, 0.5 - math.cos(angle) * 0.48), UDim2.fromOffset(12, 12), Vector2.new(0.5, 0.5), rim)
		bulb.BackgroundTransparency = 0
		bulb.ZIndex = 3
		Ui.round(bulb, 6)
		bulbs[i] = bulb
	end
	local pointer = Ui.frame("Pointer", UDim2.new(0.5, 0, 0, 10), UDim2.fromOffset(34, 34), Vector2.new(0.5, 0.5), rim)
	pointer.BackgroundColor3 = Ui.Gold
	pointer.BackgroundTransparency = 0
	pointer.Rotation = 45
	pointer.ZIndex = 5
	Ui.round(pointer, 5)
	Ui.outline(pointer, Color3.fromRGB(94, 44, 38)).Thickness = 3
	local go = Ui.button("Spin", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(104, 104), Vector2.new(0.5, 0.5), Ui.Red, rim)
	go.ZIndex = 6
	Ui.round(go, 52)
	Ui.outline(go, Ui.Gold).Thickness = 4

	-- Right: today's spin, spins you own, and more of them
	local side = Ui.frame("Side", UDim2.fromOffset(470, 66), UDim2.fromOffset(212, 416), Vector2.zero, frame)
	side.BackgroundTransparency = 0
	side.BackgroundColor3 = Panels.Card
	Ui.round(side, 16)
	Ui.outline(side, Panels.Rim)
	local big = Ui.frame("Prize", UDim2.new(0.5, 0, 0, 12), UDim2.fromOffset(136, 100), Vector2.new(0.5, 0), side)
	big.BackgroundTransparency = 0
	big.BackgroundColor3 = Color3.fromRGB(120, 84, 160):Lerp(Ui.Panel, 0.4)
	Ui.round(big, 14)
	Ui.outline(big, Pets.Rarities.Epic)
	local glim = Pets.find("glim") :: Pets.Pet
	Panels.petView(big)(glim, 1)
	local words = Ui.label("About", UDim2.fromOffset(8, 114), UDim2.new(1, -16, 0, 20), 15, side)
	words.Text = `Top prize: {glim.name} the {glim.animal}`
	local ready = Ui.label("Ready", UDim2.fromOffset(8, 136), UDim2.new(1, -16, 0, 42), 17, side)
	ready.TextWrapped = true
	ready.TextColor3 = Ui.Gold
	local press = Ui.button("Go", UDim2.new(0.5, 0, 0, 178), UDim2.fromOffset(188, 42), Vector2.new(0.5, 0), Ui.Red, side)
	local quick = Ui.button("Quick", UDim2.new(0.5, 0, 0, 225), UDim2.fromOffset(188, 32), Vector2.new(0.5, 0), Ui.Blue, side)
	quick.Text, quick.TextSize = "QUICK SPIN", 16
	local told, toldUntil = "", 0
	local function tell(message: string)
		told, toldUntil = message, os.clock() + 2.5
		ready.Text = message
	end
	-- The middle of the wheel and the big button both turn it. A quick spin goes
	-- straight to the prize, with the same chances.
	for _, button in { go, press, quick } do
		button.Activated:Connect(function()
			if busy() then
				tell("Let the wheel stop first")
			elseif maySpin() then
				spinRemote:FireServer(button == quick)
			elseif player:GetAttribute("MayBuyRandom") == true then
				tell("No spins left. Get more below!")
			else
				tell(`No spins left. Free spin in {untilTomorrow()}`)
			end
		end)
	end
	local more = {}
	for _, product in Items.Products do
		if product.spins then
			local buy = Ui.button(product.key, UDim2.new(0.5, 0, 0, 264 + #more * 47), UDim2.fromOffset(188, 42), Vector2.new(0.5, 0), Panels.Robux, side)
			buy.TextSize = 17
			buy.Activated:Connect(function()
				buyRemote:FireServer(product.key)
			end)
			table.insert(more, { buy = buy, product = product, sold = product.id ~= 0 or RunService:IsStudio() })
		end
	end
	local note = Ui.label("Note", UDim2.new(0, 10, 1, -58), UDim2.new(1, -20, 0, 50), 13, side)
	note.TextWrapped = true
	note.TextColor3 = Panels.Soft

	local peg, win = Sounds.phonk("Peg", frame), Sounds.phonk("Drop", frame)
	local function turnTo(angle: number)
		disc.Rotation = angle
		for _, plate in plates do
			plate.Rotation = -angle -- prizes stay the right way up
		end
	end
	local function light(step: number)
		for i, bulb in bulbs do
			bulb.BackgroundColor3 = if (i + step) % 4 == 0 then Color3.fromRGB(255, 244, 200) else Color3.fromRGB(196, 116, 54)
		end
	end
	light(0)
	turnTo(0)
	spinRemote.OnClientEvent:Connect(function(index: number?, why: string?, fast: boolean?)
		if not index then
			tell(why or "Try again in a moment")
			return
		end
		local seconds = if fast then QUICK_TIME else SPIN_TIME
		turning, again = true, os.clock() + seconds + 0.5 -- never locked for longer than this, whatever happens
		task.spawn(function()
			local from = disc.Rotation % 360
			-- Stops somewhere on the slice, never right on a line
			local stop = TURNS * 360 - (index - 1) * slice + (math.random() - 0.5) * slice * 0.6
			local started, last = os.clock(), 0
			while not fast and os.clock() - started < seconds do
				local along = (os.clock() - started) / seconds
				local angle = from + (stop - from) * (1 - (1 - along) ^ 3)
				turnTo(angle)
				local passed = math.floor(angle / slice + 0.5)
				if passed ~= last then
					last = passed
					peg()
					light(passed)
					pointer.Rotation = 33
				else
					pointer.Rotation += (45 - pointer.Rotation) * 0.3
				end
				task.wait()
			end
			turnTo(stop)
			if fast then
				task.wait(seconds)
			end
			turning = false
			pointer.Rotation = 45
			win()
			local plate = plates[index]
			local grow = Instance.new("UIScale")
			grow.Scale = 1.45
			grow.Parent = plate
			TweenService:Create(grow, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.12 }):Play()
			task.wait(1.4)
			grow:Destroy()
		end)
	end)
	Panels.onRefresh(function()
		local free, own = Treats.spinReady(), stat("Spins")
		local left = own + (if free then 1 else 0)
		go.Text = if busy() then "" else "SPIN"
		Panels.dim(go, not (maySpin() or busy()), Ui.Red)
		press.Text = if busy() then "TURNING..." elseif left > 1 then `SPIN  ({left} left)` elseif left == 1 then "SPIN" else "NO SPINS LEFT"
		Panels.dim(press, not maySpin(), Ui.Red)
		Panels.dim(quick, not maySpin(), Ui.Blue)
		ready.Text = if os.clock() < toldUntil
			then told
			elseif free
			then "Your free spin is ready!"
			elseif own > 0 then `{own} extra {if own == 1 then "spin" else "spins"} left`
			else `Free spin in {untilTomorrow()}`
		local allowed = player:GetAttribute("MayBuyRandom") == true
		for _, item in more do
			local product = item.product
			item.buy.Visible = item.sold and allowed and Sale.open(product.key)
			item.buy.Text = `+{product.spins} {if product.spins == 1 then "SPIN" else "SPINS"}   {Sale.tag(product.key, product.robux)}`
		end
		note.Text = if allowed then "Every chance is on the wheel. A pet you have becomes a spare." else "One free spin every day. Every chance is on the wheel."
	end)
end

-- What gathered while you were away. Collecting pours it into you.
local function buildJar(gui: Instance)
	local frame = Panels.new("Jar", "SPIRIT VAULT", 560, 400, gui)
	local about = Ui.label("About", UDim2.fromOffset(20, 54), UDim2.new(1, -40, 0, 24), 18, frame)
	about.TextColor3 = Panels.Soft
	local box = Ui.frame("Box", UDim2.fromOffset(24, 88), UDim2.new(1, -48, 0, 148), Vector2.zero, frame)
	box.BackgroundColor3, box.BackgroundTransparency = Color3.fromRGB(58, 40, 52), 0
	Ui.round(box, 12)
	Ui.outline(box, Panels.Rim)
	local big = Ui.label("Big", UDim2.fromOffset(10, 14), UDim2.new(1, -20, 0, 78), 68, box)
	big.TextColor3, big.TextStrokeTransparency, big.TextScaled = Ui.Gold, 0, true
	local small = Ui.label("Small", UDim2.fromOffset(10, 100), UDim2.new(1, -20, 0, 30), 21, box)
	small.TextStrokeTransparency = 0.3
	-- How full it got, or the training boost if one is running
	local bar = Ui.frame("Bar", UDim2.fromOffset(24, 250), UDim2.new(1, -48, 0, 32), Vector2.zero, frame)
	bar.BackgroundColor3, bar.BackgroundTransparency, bar.ClipsDescendants = Color3.fromRGB(44, 32, 42), 0, true
	Ui.round(bar, 10)
	local fill = Ui.frame("Fill", UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), Vector2.zero, bar)
	fill.BackgroundTransparency = 0
	Ui.round(fill, 10)
	local word = Ui.label("Word", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 17, bar)
	word.TextStrokeTransparency, word.ZIndex = 0.2, 3
	local go = Ui.button("Collect", UDim2.new(0.5, 0, 1, -20), UDim2.new(1, -48, 0, 78), Vector2.new(0.5, 1), Ui.Orange, frame)
	go.Text, go.TextSize = "CLAIM", 42
	local win = Sounds.phonk("Win", frame)
	local taken = 0 -- one tap is enough
	go.Activated:Connect(function()
		if stat("JarSeconds") == 0 or os.clock() < taken then
			return
		end
		taken = os.clock() + 2
		win()
		jarRemote:FireServer()
		task.delay(0.35, function()
			frame.Visible = false
		end)
	end)
	Panels.onRefresh(function()
		local seconds = stat("JarSeconds")
		if seconds == 0 then
			return -- just collected
		end
		about.Text = `You earned this while you were away for {if seconds >= 3600 then `{seconds // 3600}h {seconds % 3600 // 60}m` else `{seconds // 60} minutes`}`
		local aura, strength, stamina = stat("JarAura"), Stats.format(stat("JarStrength")), Stats.format(stat("JarStamina"))
		big.Text = if aura > 0 then `+{Stats.format(aura)} AURA` else `+{strength} STRENGTH`
		small.Text = if aura > 0 then `+{strength} strength   +{stamina} stamina` else `+{stamina} stamina`
		local boost = stat("BoostUntil") - os.time()
		local most = jarHours() * 3600
		fill.BackgroundColor3 = if boost > 0 then Color3.fromRGB(70, 152, 92) else Color3.fromRGB(196, 104, 40)
		fill.Size = UDim2.fromScale(if boost > 0 then 1 else math.clamp(seconds / most, 0.06, 1), 1)
		word.Text = if boost > 0 then string.format("2x training is on: %dm %02ds left", boost // 60, boost % 60) elseif seconds >= most then "FULL!" else `It holds {jarHours()} hours`
	end)
end

local function buildLeave(gui: Instance)
	local frame = Panels.new("Leave", "BEFORE YOU GO", 420, 216, gui)
	local about = Ui.label("About", UDim2.fromOffset(20, 54), UDim2.new(1, -40, 0, 58), 16, frame)
	about.TextWrapped = true
	local spin = Ui.button("Spin", UDim2.fromOffset(20, 124), UDim2.fromOffset(184, 70), Vector2.zero, Ui.Red, frame)
	spin.Text = "FREE SPIN"
	spin.Activated:Connect(function()
		Panels.open("Wheel")
	end)
	local afk = Ui.button("Afk", UDim2.fromOffset(216, 124), UDim2.fromOffset(184, 70), Vector2.zero, Ui.Blue, frame)
	afk.Text = "AFK ISLAND"
	afk.Activated:Connect(function()
		afkRemote:FireServer()
		frame.Visible = false
	end)
	Panels.onRefresh(function()
		local ready = Treats.spinReady()
		spin.Visible = ready
		afk.Position = UDim2.fromOffset(if ready then 216 else 118, 124)
		about.Text = if ready
			then "Today's free spin is still yours. Or stay on the AFK Island and keep earning while you do something else."
			else "Stay on the AFK Island and keep earning while you do something else. See you soon!"
	end)
end

function Treats.build(gui: Instance)
	buildRewards(gui)
	buildDaily(gui)
	buildWheel(gui)
	buildJar(gui)
	buildLeave(gui)
end

-- Shows what's waiting when you join, one window at a time. Runs while nothing
-- else needs the screen.
function Treats.greet()
	Treats.notice()
	if newcomer or Panels.isOpen() then
		return
	elseif not shownJar and stat("JarSeconds") > 0 then
		shownJar = true
		Panels.open("Jar")
	elseif not shownDays and Treats.dayReady() then
		shownJar, shownDays = true, true
		Panels.open("Daily")
	end
end

-- Call this all the time, even in the tutorial: it's how a first visit is known.
function Treats.notice()
	if player:GetAttribute("Loaded") and stat("Tutorial") == 0 then
		newcomer = true
	end
end

-- Games can't tell when you leave, but opening Roblox's menu is a good sign.
-- The card shows once you close it. free says if the screen is yours to use.
function Treats.start(free: () -> boolean)
	GuiService.MenuClosed:Connect(function()
		if os.clock() >= nextLeave and free() and not Panels.isOpen() and stat("Tutorial") == 1 then
			nextLeave = os.clock() + LEAVE_GAP
			Panels.open("Leave")
		end
	end)
end

return Treats
