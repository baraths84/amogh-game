--!strict
-- What happens once for a new player, in the order of Config.Opening. The egg comes right at the
-- start, and the rest around the first two races. A race in between stops it, and it goes on afterwards. Also opens the 7-day prizes
-- once a day.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Days = require(Shared:WaitForChild("Days"))
local Economy = require(Shared:WaitForChild("Economy"))
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Plots = require(Shared:WaitForChild("Plots"))
local Storms = require(Shared:WaitForChild("Storms"))
local Zones = require(Shared:WaitForChild("Zones"))
local EggView = require(script.Parent.EggView)
local Goodbye = require(script.Parent.Goodbye)
local Hud = require(script.Parent.Hud)
local Panels = require(script.Parent.Panels)
local RaceView = require(script.Parent.RaceView)
local RoofView = require(script.Parent.RoofView)
local Scene = require(script.Parent.Scene)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local StormView = require(script.Parent.StormView)
local Talk = require(script.Parent.Talk)
local Ui = require(script.Parent.Ui)
local VoltView = require(script.Parent.VoltView)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local player = Players.LocalPlayer
local AFTER = 10 -- seconds

local Opening = {}
Opening.busy = false
Opening.after = false -- just finished
Opening.race = false -- time for their second race
Opening.speed = false -- time for their first speed, at the shop
Opening.court = false -- time to buy their basketball court
Opening.changed = nil :: (() -> ())?
local did: { [string]: boolean } = {}
local shownDay = 0

local function racing(): boolean
	return player:GetAttribute("Racing") ~= nil
end

local function mark(name: string)
	did[name] = true
	Ask:FireServer("tip", name)
end

-- Is there a prize for today?
local function ready(state: State.State): boolean
	return Days.today(Workspace:GetServerTimeNow()) > state.prizeDay
end

-- Waits until something is true, for so many seconds at most. A race ends it too.
local function wait(seconds: number, done: () -> boolean)
	local time = 0
	while time < seconds and not racing() and not done() do
		time += task.wait(0.1)
	end
end
local function never(): boolean
	return false
end

local function changed()
	if Opening.changed then
		Opening.changed()
	end
end

-- Each one waits until it's over
local STEPS: { [string]: () -> () } = {
	egg = function()
		local state = State.now
		if state and state.egg == 1 then
			Talk.say("Yo, I'm Don Voltino! Look up, something's falling!", 4.5, true)
			EggView.drop(state.plot)
			while not racing() and ((State.now :: State.State).egg == 1 or EggView.busy) do
				task.wait(0.1)
			end
			EggView.clear()
			if racing() then
				RoofView.reset()
			else
				RoofView.mend()
				if (State.now :: State.State).egg ~= 1 then
					Talk.say("Jinglini Monkini! His income goes straight to your wallet!", 4)
				end
			end
			if (State.now :: State.State).egg == 1 then
				return -- it comes back after the race
			end
		end
		mark("egg")
	end,
	-- Meteors fall, and the brainrot from their first race is worth a lot more
	storm = function()
		local id = Config.First.storm
		StormView.mini(id, 7.5)
		Talk.say("Uh oh, a disaster!", 3)
		Hud.shout("METEORS!", Storms.ById[id].color, 1.5)
		wait(1.8, never)
		RaceView.meteor = nil
		Ask:FireServer("meteor")
		mark("storm")
		wait(2, function()
			return RaceView.meteor ~= nil
		end)
		local hit = RaceView.meteor
		if not hit or racing() then
			return
		end
		local kind = Brainrots.ById[hit.kind]
		local plain = Brainrots.ById[(Storms.split(hit.kind))]
		Talk.say("Wait, it mutated your brainrot! Now it makes more money!", 5)
		Hud.quiet(true)
		Hud.caption({
			{ words = kind.name, color = Storms.ById[id].color },
			{ words = `${Economy.short(plain.income * (State.now :: State.State).bonus)}/s  >  ${Economy.short(kind.income * (State.now :: State.State).bonus)}/s`, color = Ui.Money },
		})
		Sounds.play("Bonk", 1, 0.6)
		Sounds.play("Win")
		local state = State.now :: State.State
		local base = Plots.place(state.plot)
		Scene.play(function(time)
			local at = Plots.roam(hit.slot,Economy.slots(state.baseLevel),Workspace:GetServerTimeNow()).Position + Vector3.new(0,3,0)
			return if time > 3.6 then nil else base * CFrame.lookAt(Vector3.new(0,7,at.Z-9),at)
		end)
		wait(3.8, never)
		Hud.caption(nil)
		Hud.quiet(false)
		wait(0.8, never)
	end,
	-- Don Voltino runs over with a free aura
	aura = function()
		RaceView.closeResults()
		 -- the money flies in
		if VoltView.owes(State.now :: State.State) then
			VoltView.visit(true, "WAIT UP!")
			wait(5, function()
				return VoltView.near
			end)
			VoltView.visit(true)
			Talk.say("You earned this. Catch!", 4)
			wait(1.4, never)
			if racing() then
				VoltView.visit(false)
				return
			end
			Ask:FireServer("aura")
			local character = player.Character
			wait(1.5, function() -- he throws it
				return VoltView.tossing() or racing()
			end)
			wait(4, function() -- until it's in them
				return not VoltView.tossing()
			end)
			if character and character.Parent and not racing() then
				Sounds.play("Win", 1, 1.2)
			end
			Talk.say("Now you run faster!", 1.6)
			wait(1.4, never) -- and right away the disaster comes
		end
		mark("aura")
		VoltView.visit(false)
	end,
	-- Their second race. They walk in and start it like any other, and then it goes to a valley
	-- far away for ten seconds.
	glance = function()
		RaceView.closeResults()
		Opening.race = true
		changed()
		while not racing() do
			task.wait(0.1)
		end
		Opening.race = false
		changed()
		while racing() do
			task.wait(0.1)
		end
		wait(2, function()
			return (State.now :: State.State).races > 1
		end)
		if (State.now :: State.State).races > 1 then -- or else they fell out of it, and get another try
			mark("glance")
		end
	end,
	dream = function()
		mark("dream")
		RaceView.closeResults()
		RaceView.dream()
		while RaceView.dreaming do
			task.wait(0.1)
		end
	end,
	-- Now they know what they need, and there's money for the first bit of it. The arrow leads
	-- to the real shop, and they buy it there.
	speed = function()
		RaceView.closeResults()
		
		local zone = Zones.at(Config.Glance.meters)
		local before = (State.now :: State.State).speed
		local function bought(): boolean
			return (State.now :: State.State).speed > before
		end
		local function show(words: string)
			local now = (State.now :: State.State).speedShown
			Hud.aim(words, Ui.Yellow, `Speed {Economy.short(now)} / {Economy.short(zone.speed)}`, now / zone.speed)
		end
		Opening.speed = true
		changed()
		wait(60, bought)
		if bought() then
			wait(8, function() -- they may want more of it
				return Panels.opened() ~= "Upgrades"
			end)
		end
		Opening.speed = false
		changed()
		if racing() then
			return -- it comes back after the race
		end
		mark("speed")
		if Panels.opened() == "Upgrades" then
			Panels.close()
		end
		if bought() then
			Hud.quiet(true)
			show("FASTER!")
			Sounds.play("Win", 0.8, 1.2)
			wait(2, never)
			Hud.aim(nil)
			Hud.quiet(false)
		end
	end,
	-- The arrow leads to their basketball court. Once it's theirs, they hear what it's for.
	court = function()
		local before = State.now :: State.State
		if before.trainer > 0 then
			mark("court")
			return
		end
		local price = Economy.trainerPrice(0) or 0
		for _ = 1, 10 do -- there is nearly always enough already
			if (State.now :: State.State).money >= price then
				break
			end
			
			wait(3, function()
				return (State.now :: State.State).money >= price
			end)
		end
		Opening.court = true
		changed()
		wait(45, function()
			return (State.now :: State.State).trainer > 0
		end)
		Opening.court = false
		changed()
		if racing() then
			return -- it comes back after the race
		end
		mark("court")
		local now = State.now :: State.State
		if now.trainer > 0 then
			local old, new = Economy.huss(before.huss), Economy.huss(now.huss)
			Sounds.play("Win", 0.9, 1.1)
			Talk.say(string.format("The court upgrades your huss! It lasts %.1f seconds now, not %.1f. Stand on it to train more.", new, old), 6.5)
			wait(6.5, never)
		end
	end,
	-- Don Voltino comes over one last time, and lets them go
	bye = function()
		if (State.now :: State.State).tips.prizes then -- someone who finished this before he did that
			mark("bye")
			return
		end
		Hud.quiet(true)
		VoltView.visit(true, "GOOD JOB!")
		wait(4, function()
			return VoltView.near
		end)
		if not racing() then
			mark("bye")
			Talk.say("Good job! You're on your own now!", 4)
			local show = Goodbye.play()
			wait(4, never)
			show()
			if not racing() then
				Talk.say("Go get that Fantastic!", 3)
				wait(2.5, never)
			end
		end
		VoltView.visit(false)
		Hud.quiet(false)
	end,
	prizes = function()
		mark("prizes")
		local state = State.now
		if state and ready(state) then
			shownDay = Days.today(Workspace:GetServerTimeNow())
			Panels.show("Prizes")
			while Panels.opened() == "Prizes" do
				task.wait(0.1)
			end
		end
	end,
}

-- How many races they need to have behind them
local NEEDS: { [string]: number } = { egg = 0, aura = 1, storm = 1, glance = 1, dream = 2, speed = 2, court = 2, bye = 2, prizes = 2 }
local function left(state: State.State): string?
	if state.races == 1 and state.pendingEggs > 0 and not state.tips.storm then return nil end
	for _, name in Config.Opening do
		if (name == "egg" and state.egg == 1) or (not did[name] and not state.tips[name]) then -- the egg comes until it's hatched
			local needs = NEEDS[name]
			if state.races < needs then
				return nil
			elseif needs == 1 and state.races > 1 then
				mark(name) -- raced again before it was their turn
				continue
			end
			return name
		end
	end
	return nil
end

-- Has everything been shown?
local function pending(state: State.State): boolean
	for _, name in Config.Opening do
		if (name == "egg" and state.egg == 1) or (not did[name] and not state.tips[name]) then
			return true
		end
	end
	return false
end

local function free(state: State.State): boolean
	local character = player.Character
	return character ~= nil and character:FindFirstChild("HumanoidRootPart") ~= nil and #state.holding == 0 and not racing() and not player.PlayerGui:FindFirstChild("Loading")
end

-- The arrow shows the way back to the race for a moment
function Opening.point()
	Opening.after = true
	changed()
	task.delay(AFTER, function()
		Opening.after = false
		changed()
	end)
end

function Opening.start()
	local function try()
		local state = State.now
		if not state or Panels.opened() or Opening.busy or EggView.present() or EggView.busy or not left(state) or not free(state) then
			return
		end
		Opening.busy = true
		changed()
		task.spawn(function()
			task.wait(if state.races == 0 then 0.6 else Config.OpeningWait) -- to look around, or to see the first money come in
			while true do
				local now = State.now :: State.State
				local name = left(now)
				if not name or not free(now) then
					break
				end
				STEPS[name]()
			end
			Opening.busy = false
			if not pending(State.now :: State.State) then
				Opening.point()
			end
			changed()
		end)
	end
	State.watch(try)
	task.spawn(function() -- their character or the loading screen may have been slower than the news
		while not State.now or pending(State.now :: State.State) do
			task.wait(0.25)
			try()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1.5)
			local state = State.now
			if state and state.egg ~= 1 and not Opening.busy and not EggView.busy and free(state) and state.blocks[1] and (not Panels.opened() or Panels.opened()=="Shop" or Panels.opened()=="Eggs" or Panels.opened()=="LuckyBlock") and not Hud.quieted() then
				Panels.close()
				EggView.drop(state.plot,state.blocks[1])
				while not racing() and (EggView.present() or EggView.busy) do task.wait(0.1) end
				if racing() then EggView.clear() end
				continue
			end
			if state and not pending(state) and not Opening.busy and free(state) and not Panels.opened() and ready(state) then
				local today = Days.today(Workspace:GetServerTimeNow())
				if shownDay ~= today then
					shownDay = today
					Panels.show("Prizes")
				end
			end
		end
	end)
end

return Opening
