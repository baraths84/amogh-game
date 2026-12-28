--!strict
-- What Kairo says on his own: one short message every two minutes at most. First
-- the things you haven't been taught yet, in Tips.luau, then nudges about things
-- you haven't done lately. He waits while you're busy, and settings turn it off.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bosses = require(Shared:WaitForChild("Bosses"))
local Config = require(Shared:WaitForChild("Config"))
local Missions = require(Shared:WaitForChild("Missions"))
local Pets = require(Shared:WaitForChild("Pets"))
local Skills = require(Shared:WaitForChild("Skills"))
local Story = require(Shared:WaitForChild("Story"))
local Stats = require(Shared:WaitForChild("Stats"))
local Tips = require(Shared:WaitForChild("Tips"))
local Arrows = require(script.Parent.Arrows)
local Guide = require(script.Parent.Guide)
local Panels = require(script.Parent.Panels)

local EVERY = 120
local FIRST = 45 -- seconds after the tutorial
local SOON = 20 -- after his last words, for the things worth saying right away
local POINT_SECONDS = 7
local BOSS_SOON = 90 -- seconds
local TRAIL = 110 -- close enough to a wild spirit for a trail to it

local player = Players.LocalPlayer
local stat = Panels.stat
local tipRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Tip") :: RemoteEvent
local Reminders = {}
local nextAt, saidAt = 0, 0
local last: { [string]: number } = {} -- when you last did, or were reminded of, each thing
local trailing = false

-- The wild spirit that's out now, if you haven't caught it: who, and which place
local function wild(): (Pets.Pet?, number)
	local out = Workspace:GetAttribute("Wild") :: string?
	local id, place = string.match(out or "", "^(.-),(%d+)$")
	if not id or player:GetAttribute("WildCaught") == out then
		return nil, 0
	end
	return Pets.find(id), tonumber(place) or 1
end

-- What Kairo would say about each thing, or nil if there's nothing to say
local topics: { [string]: () -> string? } = {}

topics.Boss = function(): string?
	local boss = Bosses.find(Workspace:GetAttribute("Boss") :: string?)
	local wait = (Workspace:GetAttribute("GuardianAt") :: number? or 0) - Workspace:GetServerTimeNow()
	if Workspace:GetAttribute("GuardianUntil") then
		return `{boss.name} is awake! Press BATTLE to join the fight.`
	elseif wait > 0 and wait < BOSS_SOON then
		return `{boss.name} wakes in about {math.ceil(wait / 10) * 10} seconds. Get ready!`
	end
	return nil
end

topics.Story = function(): string?
	local now = Story.Chapters[stat("Chapter") + 1]
	-- Bosses have their own reminder, once one is near
	return if now and stat("Chapter") + 1 == Story.Last then `{now.goal}. The Spirit Tree is waiting for us.` else nil
end

topics.Chest = function(): string?
	if os.time() >= stat("ChestAt") + Config.ChestSeconds then
		return "The treasure chest is full again. Cross the little bridge by the market!"
	end
	return nil
end

topics.Pets = function(): string?
	local pet, place = wild()
	if pet then
		return `A wild {pet.animal} is at the {Skills.Places[place].name}. Go catch it!`
	elseif stat("Keys") > 0 then
		return "You have a key! Open a crate in the SHOP. There could be a spirit inside."
	end
	for _, one in Pets.List do
		if one.at and not Panels.has("Found", one.id) then
			return `There's a spirit {one.where}. Can you find it?`
		end
	end
	return "Your Index has gaps. Tap SPIRITS to see who's missing."
end

topics.Missions = function(): string?
	local done = stat("MissionsDone")
	if done >= Missions.Count then
		return nil
	end
	for i, mission in Missions.today(stat("MissionDay")) do
		if stat("Mission" .. i) < mission.need then
			return `Mission: {string.lower(string.sub(mission.text, 1, 1))}{string.sub(mission.text, 2)}. You have {Missions.Count - done} left today.`
		end
	end
	return nil
end

topics.Battle = function(): string?
	for _, other in Players:GetPlayers() do
		if other ~= player and other:GetAttribute("Queue") then
			return `{other.DisplayName} is looking for a {other:GetAttribute("Queue")}. Press BATTLE and take them on!`
		end
	end
	return if stat("Level") >= 3 then "You're strong enough for an aura battle. Press BATTLE and win some Ryo!" else nil
end

-- The boss comes first when it's near. Then it's whatever has waited longest.
local function pick(): string?
	local best: string?, oldest = nil, math.huge
	for topic, message in topics do
		local at = last[topic] or 0
		if topic == "Boss" then
			at -= EVERY * 3
		end
		if at < oldest and message() then
			best, oldest = topic, at
		end
	end
	return best
end

-- A soft trail to a wild spirit nearby. at is where you are, or nil to hide it.
function Reminders.trail(at: Vector3?)
	local pet, place = wild()
	local spot = if pet then Skills.wildSpot(place) else nil
	if at and spot and (at - spot).Magnitude < TRAIL then
		trailing = true
		local floor = Vector3.new(0, 2.8, 0)
		Arrows.update({ at - floor, spot - floor }, spot + Vector3.new(0, 4, 0))
	elseif trailing then
		trailing = false
		Arrows.hide()
	end
end

-- An attribute as a number. For a list, how many things are in it.
local function see(name: string): number
	if name == "Players" then
		return #Players:GetPlayers()
	elseif name == "CanRebirth" then
		return if Stats.canRebirth(stat("Strength"), stat("Stamina"), stat("Rebirths"), stat("Ultimates")) then 1 else 0
	end
	local value = player:GetAttribute(name)
	if type(value) == "string" then
		return if value == "" then 0 else #string.split(value, ",")
	end
	return if type(value) == "number" then value else 0
end

-- The next thing to teach, if there is one
local function lesson(): Tips.Tip?
	for _, tip in Tips.List do
		if not Panels.has("Tips", tip.id) and tip.ready(see) and not (tip.known and tip.known(see)) then
			return tip
		end
	end
	return nil
end

-- Runs a few times a second. free says if nothing else has your attention.
function Reminders.update(free: boolean, say: (string) -> ())
	local now = os.clock()
	if stat("Tutorial") == 0 then
		nextAt = 0
		return
	elseif nextAt == 0 then
		nextAt = now + FIRST
	end
	if not free then
		saidAt = now
		return
	elseif stat("Quiet") == 1 then
		return
	end
	local tip = lesson()
	if now < nextAt and not (tip and tip.soon and now > saidAt + SOON) then
		return
	end
	nextAt = now + EVERY
	-- A boss that's awake won't wait. The lesson will.
	if tip and not (topics.Boss() and see("BossWins") > 0) then
		tipRemote:FireServer(tip.id)
		say(tip.text)
		if tip.point then
			Guide.point(tip.point, POINT_SECONDS)
		end
		return
	end
	local topic = pick()
	local message = topic and topics[topic]()
	if topic and message then
		last[topic] = now
		say(message)
	end
end

-- Doing something counts too, so you aren't told about what you just did.
function Reminders.start()
	local signs: { [string]: string } = { Matches = "Battle", Found = "Pets", BossWins = "Boss", Chapter = "Story", MissionsDone = "Missions" }
	for attribute, topic in signs do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			last[topic] = os.clock()
		end)
	end
end

return Reminders
