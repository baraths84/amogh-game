--!strict
-- Tells people what's waiting for them: red bubbles on the buttons, a word when an egg is ready, and
-- a window when they come back with what happened while they were away.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Days = require(Shared:WaitForChild("Days"))
local Economy = require(Shared:WaitForChild("Economy"))
local Hud = require(script.Parent.Hud)
local Opening = require(script.Parent.Opening)
local Panels = require(script.Parent.Panels)
local Runner = require(script.Parent.Runner)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ask = Remotes:WaitForChild("Ask") :: RemoteEvent

local Nudges = {}

local function ready(state: State.State): number
	local now, count = Workspace:GetServerTimeNow(), 0
	for _, egg in state.shells do
		if egg.ready <= now and not egg.locked then
			count += 1
		end
	end
	return count
end

local function bubbles(state: State.State)
	local eggs = ready(state)
	Hud.bubble("EggBag", if eggs > 0 then tostring(eggs) else nil)
	local pages = 0
	for home in Brainrots.ByHome do
		if not state.claimed["zone" .. home] and Brainrots.complete(state.found, home) then
			pages += 1
		end
	end
	Hud.bubble("Index", if pages > 0 then tostring(pages) else nil)
	local better = false
	for _, which in { "speed", "strength", "backpack" } do
		local price = Economy.upgradePrice(which, (state :: any)[which])
		better = better or (price ~= nil and state.money >= price)
	end
	Hud.bubble("Upgrades", if better then "!" else nil)
	Hud.bubble("Rebirth", if state.money >= Economy.rebirthPrice(state.rebirths) then "!" else nil)
end

-- An egg that got ready while they play
local waiting: { [number]: boolean } = {}
local function eggs(state: State.State)
	local now = Workspace:GetServerTimeNow()
	for _, egg in state.shells do
		if egg.ready > now then
			waiting[egg.id] = true
		elseif waiting[egg.id] and not Runner.racing and not Hud.quieted() then
			waiting[egg.id] = nil
			Hud.toast(`Your {egg.rarity} egg is ready to hatch!`, "big")
			Sounds.rise(1)
		end
	end
end

local function welcome()
	local panel = Panels.window("Welcome", "", 560, 380, Ui.Orange)
	Panels.themed(panel, "Welcome back!", Color3.fromRGB(236, 128, 24))
	local body = panel.body
	Panels.label(body, "Your base made", 2, 6, 520, 34, 25)
	local money = Panels.label(body, "", 2, 40, 520, 74, 60, Ui.Money)
	money.Name = "Money"
	local lines: { TextLabel } = {}
	for i = 1, 3 do
		lines[i] = Panels.label(body, "", 2, 122 + (i - 1) * 38, 520, 34, 24, if i == 1 then Ui.Yellow else Ui.White)
	end
	local go = Panels.btn(body, "LET'S GO!", 90, 246, 344, 62, Ui.Green, 32)
	go.Name = "Go"
	go.Activated:Connect(function()
		local state = State.now
		Panels.close()
		if state and ready(state) > 0 then
			Ask:FireServer("openEgg", 0)
		end
	end)
	local made = 0
	panel.draw = function(state)
		money.Text = `${Economy.short(made)}`
		local list = {}
		local count = ready(state)
		if count > 0 then
			table.insert(list, `{count} egg{if count > 1 then "s are" else " is"} ready to hatch!`)
		end
		local today = Days.today(Workspace:GetServerTimeNow())
		if today > state.prizeDay then
			table.insert(list, `Prize {state.prizes % #Days.List + 1} of your 7-day prizes is here`)
		end
		if today > state.wheelDay then
			table.insert(list, "Your free wheel spin is back")
		end
		for i, line in lines do
			line.Text = list[i] or ""
		end
		Ui.say(go, if count > 0 then "HATCH THEM!" else "LET'S GO!")
	end;
	(Remotes:WaitForChild("Race") :: RemoteEvent).OnClientEvent:Connect(function(what: string, amount: any)
		if what ~= "away" then
			return
		end
		made = amount
		local stop = os.clock() + 60
		while os.clock() < stop do -- after the loading screen, and never over something else
			local state = State.now
			if state and state.egg ~= 1 and not Opening.busy and not Runner.racing and Hud.free() and not Hud.quieted() and not Panels.opened() then
				Panels.show("Welcome")
				Sounds.rise(2)
				return
			end
			task.wait(0.5)
		end
	end)
end

function Nudges.start()
	welcome()
	while true do
		task.wait(0.5)
		local state = State.now
		if state then
			bubbles(state)
			eggs(state)
		end
	end
end

return Nudges
