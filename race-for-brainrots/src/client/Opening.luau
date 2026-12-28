--!strict
-- What happens once after someone's very first race, in the order of Config.Opening. A race
-- in between stops it, and it goes on from there afterwards. Also opens the 7-day prizes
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
local State = require(script.Parent.State)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local player = Players.LocalPlayer

local Opening = {}
Opening.busy = false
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
			if (State.now :: State.State).egg == 1 then
				return -- it comes back after the race
			end
		end
		mark("egg")
	end,
	dream = function()
		mark("dream")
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
		if not did[name] and not state.tips[name] then
			return name
		end
	end
	return nil
end

local function free(state: State.State): boolean
	return state.races > 0 and #state.holding == 0 and not racing() and not player.PlayerGui:FindFirstChild("Loading")
end

local function changed()
	if Opening.changed then
		Opening.changed()
	end
end

function Opening.start()
	State.watch(function(state)
		if Opening.busy or not left(state) or not free(state) then
			return
		end
		Opening.busy = true
		changed()
		task.spawn(function()
			task.wait(Config.OpeningWait) -- to see the first money come in
			while true do
				local now = State.now :: State.State
				local name = left(now)
				if not name or not free(now) then
					break
				end
				STEPS[name]()
			end
			Opening.busy = false
			changed()
		end)
	end)
	task.spawn(function()
		while true do
			task.wait(1.5)
			local state = State.now
			if state and not left(state) and not Opening.busy and not EggView.busy and free(state) and state.blocks[1] and Panels.opened() ~= "Trade" then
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
			if state and not left(state) and not Opening.busy and free(state) and not Panels.opened() and ready(state) then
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
