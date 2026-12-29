--!strict
-- What happens once for a new player, in the order of Config.Opening. The egg comes right at the
-- start, and the rest after the first race. A race in between stops it, and it goes on afterwards. Also opens the 7-day prizes
-- once a day.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Days = require(Shared:WaitForChild("Days"))
local EggView = require(script.Parent.EggView)
local Panels = require(script.Parent.Panels)
local RaceView = require(script.Parent.RaceView)
local RoofView = require(script.Parent.RoofView)
local State = require(script.Parent.State)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local player = Players.LocalPlayer
local AFTER = 10 -- seconds

local Opening = {}
Opening.busy = false
Opening.after = false -- just finished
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

-- Each one waits until it's over
local STEPS: { [string]: () -> () } = {
	egg = function()
		local state = State.now
		if state and state.egg == 1 then
			EggView.drop(state.plot)
			while not racing() and ((State.now :: State.State).egg == 1 or EggView.busy) do
				task.wait(0.1)
			end
			EggView.clear()
			if racing() then
				RoofView.reset()
			else
				RoofView.mend()
			end
			if (State.now :: State.State).egg == 1 then
				return -- it comes back after the race
			end
		end
		mark("egg")
	end,
	dream = function()
		mark("dream")
		RaceView.closeResults()
		RaceView.dream()
		while RaceView.dreaming do
			task.wait(0.1)
		end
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

local function left(state: State.State): string?
	for _, name in Config.Opening do
		if (name == "egg" and state.egg == 1) or (not did[name] and not state.tips[name]) then -- the egg comes until it's hatched
			return if name == "egg" or state.races > 0 then name else nil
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

local function changed()
	if Opening.changed then
		Opening.changed()
	end
end

function Opening.start()
	local function try()
		local state = State.now
		if not state or Opening.busy or not left(state) or not free(state) then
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
			if not pending(State.now :: State.State) then -- the arrow shows the way back to the race for a moment, and never again
				Opening.after = true
				task.delay(AFTER, function()
					Opening.after = false
					changed()
				end)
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
			if state and not pending(state) and not Opening.busy and not EggView.busy and free(state) and state.blocks[1] and Panels.opened() ~= "Trade" then
				Panels.close()
				local many = #state.blocks
				EggView.drop(state.plot, state.blocks[1])
				while not racing() and (#(State.now :: State.State).blocks >= many or EggView.busy) do
					if #(State.now :: State.State).blocks > many then
						many = #(State.now :: State.State).blocks -- bought another one meanwhile
					end
					task.wait(0.1)
				end
				EggView.clear()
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
