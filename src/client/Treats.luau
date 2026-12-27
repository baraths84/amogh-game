--!strict
-- Reasons to come back: seven daily lanterns, an egg, a free spin, the spirit
-- jar that fills while you're away, and a kind word before you go.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Missions = require(Shared:WaitForChild("Missions"))
local Pets = require(Shared:WaitForChild("Pets"))
local Prizes = require(Shared:WaitForChild("Prizes"))
local Stats = require(Shared:WaitForChild("Stats"))
local Icons = require(script.Parent.Icons)
local Lanterns = require(script.Parent.Lanterns)
local Panels = require(script.Parent.Panels)
local Season = require(script.Parent.Season)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local DAY = 86400
local LEAVE_GAP = 600 -- seconds before the goodbye card can show again
local TURNS = 3 -- times the light goes around the wheel
local LIT, UNLIT = Color3.fromRGB(255, 162, 58), Color3.fromRGB(110, 78, 96)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local dayRemote = remotes:WaitForChild("Lantern") :: RemoteEvent
local eggRemote = remotes:WaitForChild("Egg") :: RemoteEvent
local jarRemote = remotes:WaitForChild("Jar") :: RemoteEvent
local spinRemote = remotes:WaitForChild("Spin") :: RemoteEvent
local afkRemote = remotes:WaitForChild("GoAfk") :: RemoteEvent
local stat = Panels.stat

local Treats = {}
local spinning = false
local shownJar, shownDays = false, false
local nextLeave = 0

local function today(): number
	return os.time() // DAY
end

local function untilTomorrow(): string
	local left = DAY - os.time() % DAY
	return if left >= 3600 then `{left // 3600}h {left % 3600 // 60}m` else `{math.max(1, left // 60)}m`
end

function Treats.dayReady(): boolean
	return player:GetAttribute("LastDaily") ~= nil and stat("LastDaily") < today()
end

function Treats.spinReady(): boolean
	return player:GetAttribute("SpinDay") ~= nil and stat("SpinDay") < today() and not spinning
end

function Treats.eggReady(): boolean
	return (player:GetAttribute("EggPet") :: string? or "") ~= "" and stat("EggDay") < today()
end

-- How many things are waiting for you
function Treats.waiting(): number
	return (if Treats.dayReady() then 1 else 0) + (if Treats.spinReady() then 1 else 0) + (if Treats.eggReady() then 1 else 0) + (if stat("JarSeconds") > 0 then 1 else 0) + (if Season.ready() then 1 else 0)
end

local function icon(prize: Prizes.Day | Prizes.Prize): string
	local cash = prize.cash or 0
	return if prize.pet then "Egg" elseif prize.keys then "Key" elseif prize.boost then "Bolt" elseif cash >= 1000 then "Pile" elseif cash >= 250 then "Coins" else "Coin"
end

local function buildRewards(gui: Instance)
	local frame = Panels.new("Rewards", "REWARDS", 640, 456, gui)
	Panels.corner("Season", "SEASON", "Season", frame)
	local intro = Ui.label("Intro", UDim2.fromOffset(20, 50), UDim2.new(1, -40, 0, 20), 14, frame)
	intro.TextColor3 = Panels.Soft
	-- The lanterns hang along a path that climbs to the seventh
	local days = {}
	for i, day in Prizes.Days do
		local last = i == #Prizes.Days
		local size = if last then 104 else 66
		local lantern = Lanterns.new("Day" .. i, UDim2.fromOffset(22 + (i - 1) * 80, if last then 84 else 122 - i * 4 + i % 2 * 22), size, UNLIT, frame)
		if day.pet then
			local pet = Pets.find(day.pet) :: Pets.Pet
			local spot = Ui.frame("Pet", UDim2.fromScale(0.5, 0.42), UDim2.fromScale(0.96, 0.8), Vector2.new(0.5, 0.5), lantern.body)
			spot.BackgroundTransparency = 1
			Panels.petView(spot)(pet, 1)
		else
			Icons.draw(icon(day), UDim2.fromScale(0.5, 0.36), 32, lantern.body)
		end
		local text = Ui.label("Text", UDim2.new(0, -8, 1, 2), UDim2.new(1, 16, 0, 16), 13, lantern.button)
		text.Text = Prizes.name(day)
		local word = Ui.label("Day", UDim2.fromScale(0, 0.62), UDim2.fromScale(1, 0.26), if last then 16 else 12, lantern.body)
		word.TextStrokeTransparency = 0.3
		word.ZIndex = 4
		lantern.button.Activated:Connect(function()
			local streak = stat("Streak")
			if Treats.dayReady() and streak % #Prizes.Days + 1 == i then
				dayRemote:FireServer()
			end
		end)
		days[i] = { lantern = lantern, word = word }
	end
	Panels.onRefresh(function()
		local ready = Treats.dayReady()
		local streak = stat("Streak")
		-- After the seventh is collected, the full row stays lit until tomorrow.
		local lit = if ready then streak % #Prizes.Days else (streak - 1) % #Prizes.Days + 1
		if streak == 0 then
			lit = 0
		end
		for i, day in days do
			local now = ready and i == lit + 1
			day.lantern.light(i <= lit or now)
			day.lantern.alert(if now then "!" else nil)
			day.word.Text = if i <= lit then "✓" elseif now then "CLAIM" else `DAY {i}`
			day.lantern.button.Rotation = if now then math.sin(os.clock() * 3) * 4 else 0
		end
		intro.Text = if ready then "Tap today's lantern to light it" else `Next lantern in {untilTomorrow()}. Miss a day? It waits for you.`
	end)

	-- Below: the egg, the wheel and the missions
	local function box(name: string, x: number, title: string): (TextButton, TextLabel, TextLabel)
		local new = Ui.button(name, UDim2.fromOffset(x, 262), UDim2.fromOffset(192, 176), Vector2.zero, Panels.Card, frame)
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

-- Eight lanterns in a ring. The light runs around them and slows down on your prize.
local function buildWheel(gui: Instance)
	local frame = Panels.new("Wheel", "LANTERN WHEEL", 560, 560, gui)
	local lights = {}
	for i, prize in Prizes.Wheel do
		local angle = (i - 1) / #Prizes.Wheel * math.pi * 2 - math.pi / 2
		local lantern = Lanterns.new("Light" .. i, UDim2.fromOffset(280 + math.cos(angle) * 204 - 32, 278 + math.sin(angle) * 178 - 46), 64, LIT, frame)
		Icons.draw(icon(prize), UDim2.fromScale(0.5, 0.5), 38, lantern.body)
		local text = Ui.label("Text", UDim2.new(0.5, -60, 1, 4), UDim2.fromOffset(120, 16), 15, lantern.button)
		text.Text = Prizes.name(prize)
		local chance = Ui.label("Chance", UDim2.new(0.5, -60, 1, 20), UDim2.fromOffset(120, 14), 13, lantern.button)
		chance.Text = Prizes.chance(Prizes.Wheel, prize)
		chance.TextColor3 = Ui.Gold
		lantern.light(false)
		lights[i] = lantern
	end
	local go = Ui.button("Spin", UDim2.fromOffset(280, 290), UDim2.fromOffset(150, 66), Vector2.new(0.5, 0.5), Ui.Red, frame)
	go.Activated:Connect(function()
		if Treats.spinReady() then
			spinRemote:FireServer()
		end
	end)
	local tick = Sounds.phonkHit(frame)
	local won = 0
	spinRemote.OnClientEvent:Connect(function(index: number)
		spinning = true
		task.spawn(function()
			local steps = TURNS * #lights + index
			for step = 1, steps do
				for i, light in lights do
					light.light(i == (step - 1) % #lights + 1)
				end
				if step % 4 == 0 or step == steps then
					tick()
				end
				task.wait(0.05 + 0.24 * (step / steps) ^ 4)
			end
			won = index
			task.wait(1)
			spinning = false
		end)
	end)
	Panels.onRefresh(function()
		local ready = Treats.spinReady()
		go.Text = if spinning then "..." elseif ready then "SPIN" else untilTomorrow()
		go.BackgroundTransparency = if ready then 0 else 0.6
		if not spinning and won == 0 then
			for i, light in lights do
				light.light(ready or i % 2 == 0)
			end
		end
	end)
end

-- What gathered while you were away. Collecting pours it into you.
local function buildJar(gui: Instance)
	local frame = Panels.new("Jar", "SPIRIT JAR", 420, 430, gui)
	local about = Ui.label("About", UDim2.fromOffset(20, 50), UDim2.new(1, -40, 0, 20), 15, frame)
	about.TextColor3 = Panels.Soft
	local jar = Ui.frame("Glass", UDim2.fromOffset(210, 208), UDim2.fromOffset(176, 210), Vector2.new(0.5, 0.5), frame)
	jar.BackgroundColor3 = Color3.fromRGB(150, 214, 240)
	jar.BackgroundTransparency = 0.75
	jar.ClipsDescendants = true
	Ui.round(jar, 40)
	Ui.outline(jar, Color3.fromRGB(214, 244, 255)).Thickness = 3
	local cork = Ui.frame("Cork", UDim2.fromOffset(210, 100), UDim2.fromOffset(96, 22), Vector2.new(0.5, 0.5), frame)
	cork.BackgroundColor3 = Color3.fromRGB(150, 98, 62)
	cork.BackgroundTransparency = 0
	local light = Ui.frame("Light", UDim2.fromScale(0, 1), UDim2.fromScale(1, 0.8), Vector2.new(0, 1), jar)
	light.BackgroundColor3 = Color3.fromRGB(255, 190, 84)
	light.BackgroundTransparency = 0.15
	Ui.round(light, 36)
	local lines = {}
	for i, name in { "Aura", "Strength", "Stamina" } do
		local line = Ui.label(name, UDim2.fromOffset(10, 142 + (i - 1) * 40), UDim2.new(1, -20, 0, 36), if i == 1 then 28 else 20, frame)
		line.TextStrokeTransparency = 0.2
		lines[name] = line
	end
	local go = Ui.button("Collect", UDim2.new(0.5, 0, 1, -58), UDim2.fromOffset(240, 50), Vector2.new(0.5, 1), Ui.Orange, frame)
	go.Text = "POUR IT IN"
	local tip = Ui.label("Tip", UDim2.new(0, 14, 1, -44), UDim2.new(1, -28, 0, 32), 13, frame)
	tip.TextColor3 = Panels.Soft
	tip.TextWrapped = true
	tip.Text = `It fills at half the AFK Island's speed, for up to {Config.JarHours} hours.`
	go.Activated:Connect(function()
		TweenService:Create(light, TweenInfo.new(0.5), { Size = UDim2.fromScale(1, 0) }):Play()
		jarRemote:FireServer()
		task.delay(0.55, function()
			frame.Visible = false
		end)
	end)
	Panels.onRefresh(function()
		local seconds = stat("JarSeconds")
		if seconds == 0 then
			return -- just collected
		end
		light.Size = UDim2.fromScale(1, 0.25 + 0.6 * math.min(1, seconds / (Config.JarHours * 3600)))
		about.Text = `You were away for {if seconds >= 3600 then `{seconds // 3600}h {seconds % 3600 // 60}m` else `{seconds // 60} minutes`}`
		lines.Aura.Visible = stat("JarAura") > 0
		lines.Aura.Text = `+{Stats.format(stat("JarAura"))} AURA`
		lines.Strength.Text = `+{Stats.format(stat("JarStrength"))} strength`
		lines.Stamina.Text = `+{Stats.format(stat("JarStamina"))} stamina`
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
	buildWheel(gui)
	buildJar(gui)
	buildLeave(gui)
end

-- Shows what's waiting when you join, one window at a time. Runs while nothing
-- else needs the screen.
function Treats.greet()
	if Panels.isOpen() or stat("Tutorial") == 0 then
		return
	elseif not shownJar and stat("JarSeconds") > 0 then
		shownJar = true
		Panels.open("Jar")
	elseif not shownDays and Treats.dayReady() then
		shownJar, shownDays = true, true
		Panels.open("Rewards")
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
