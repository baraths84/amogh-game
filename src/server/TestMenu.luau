--!strict
-- The test menu, for trying anything right away in Roblox Studio. The server
-- does the checking, so none of it can run in the published game. Nothing you
-- get from it is saved: your real progress is back the next time you press Play.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bosses = require(Shared:WaitForChild("Bosses"))
local Pets = require(Shared:WaitForChild("Pets"))
local Skills = require(Shared:WaitForChild("Skills"))
local Stats = require(Shared:WaitForChild("Stats"))
local Calamity = require(script.Parent.Calamity)
local Combat = require(script.Parent.Combat)
local Flight = require(script.Parent.Flight)
local Guardian = require(script.Parent.Guardian)
local Matches = require(script.Parent.Matches)
local Rewards = require(script.Parent.Rewards)
local Opening = require(script.Parent.Opening)
local Sessions = require(script.Parent.Sessions)
local Spirits = require(script.Parent.Spirits)
local Under = require(script.Parent.Under)

local COLOR = Color3.fromRGB(120, 230, 160)
local AURA, RYO, GYM = 1000, 5000, 1000

local testRemote = Sessions.remote("Test")

local TestMenu = {}

-- Back to where new players start, out of any fight
local function home(player: Player)
	Matches.leaveQueue(player)
	local fighter = Combat.fighterOf(player)
	if fighter then
		Combat.remove(fighter)
	end
	if Sessions.rootOf(player) then
		(player.Character :: Model):PivotTo(Flight.Start)
	end
end

-- Each returns what to tell the player.
local actions: { [string]: (Player, Sessions.Session) -> string } = {}

function actions.Aura(_, session)
	session.data.awake = 1
	session.data.aura += AURA
	return `+{AURA} aura`
end

function actions.Ryo(_, session)
	session.data.cash += RYO
	return `+{RYO} Ryo`
end

function actions.Gym(_, session)
	session.data.strength += GYM
	session.data.stamina += GYM
	return `+{GYM} strength and stamina`
end

function actions.PetLevel(_, session)
	local names = {}
	for _, pet in Pets.out(session.data.pet) do
		local level = math.min(Pets.MaxLevel, Pets.level(session.data.petXp[pet.id] or 0) + 5)
		session.data.petXp[pet.id] = Pets.xpFor(level)
		table.insert(names, `{pet.name} is level {level}`)
	end
	return if #names > 0 then table.concat(names, ", ") else "Call a pet first, in SPIRITS"
end

function actions.Powers(_, session)
	local data = session.data
	data.awake = 1
	for _, skill in Skills.List do
		data.aura = math.max(data.aura, skill.aura)
		data.top = math.max(data.top, skill.rebirths)
	end
	return "Every power is unlocked"
end

function actions.Pets(_, session)
	for _, pet in Pets.List do
		session.data.owned[Pets.key(pet)] = true
		session.data.found[pet.id] = true
	end
	return "Every pet is yours. Choose one in the SHOP"
end

function actions.Rebirth(_, session)
	local need = Stats.rebirthNeed(session.data.rebirths, session.data.ultimates)
	session.data.strength = math.max(session.data.strength, need)
	session.data.stamina = math.max(session.data.stamina, need)
	return "Ready to rebirth"
end

function actions.Ultimate(_, session)
	session.data.rebirths = math.max(session.data.rebirths, Stats.ultimateNeed(session.data.ultimates))
	return "Open REBIRTH. The way to Ultimate is at the bottom"
end

function actions.Under(_, session)
	session.data.rebirths = math.max(session.data.rebirths, 5)
	return "Five rebirths. Kairo wants a word, by the big sword"
end

-- Each press wakes the next boss, so you can try them all.
local nextBoss = 0
function actions.Boss()
	local boss = Bosses.List[nextBoss % #Bosses.List + 1]
	if not Guardian.wakeNow(boss.id) then
		return "Beat the boss that's awake first"
	end
	nextBoss += 1
	return `Waking {boss.name}`
end

function actions.Wild()
	Spirits.showWild()
	return "A wild spirit is out"
end

function actions.Disaster()
	return if Calamity.run() then "A disaster hits in 10 seconds. You need at least one rebirth" else "One is already on"
end

function actions.Unwriter()
	return if Under.callUnwriter() then "The Unwriter is coming" else "Go down to the Under first"
end

function actions.LastFight(player, session)
	return if Under.skipToLast(player, session) then "The story is at its last chapter. Walk up to the Last Gate" else "Go down to the Under first"
end

function actions.Keys(_, session)
	session.data.keys += 10
	return "+10 keys"
end

-- Tomorrow, for everything that waits a day
function actions.NextDay(_, session)
	local data = session.data
	data.lastDaily -= 1
	data.spinDay = 0
	data.eggDay -= 1
	data.missionDay = 0
	return "The lantern, wheel, egg and missions are ready again"
end

function actions.Jar(_, session)
	session.data.lastSeen = os.time() - 4 * 3600
	Rewards.fillJar(session, os.time())
	return "Your jar is as full as after 4 hours away"
end

-- Roblox says you own every pass in your own game. This shows it as a new
-- player sees it, with prices, until you press it again.
function actions.NoPasses(player, session)
	if session.heldPasses then
		session.passes, session.heldPasses = session.heldPasses, nil
		return "You have your passes back"
	end
	session.heldPasses = session.passes
	for key in session.passes do
		player:SetAttribute(key, nil)
	end
	session.passes = {}
	return "You own no passes. The SHOP shows prices, like for a new player"
end

function actions.Spins(_, session)
	session.data.spins += 5
	return "+5 wheel spins"
end

function actions.Replay(player, session)
	session.data.tutorial = 0
	session.data.sparked = 0
	Opening.again(player)
	home(player)
	return "Starting from the opening"
end

function actions.Reset(player, session)
	session.data = Stats.new()
	Opening.again(player)
	session.gifts = 0
	session.strengthCombo, session.staminaCombo = 0, 0
	session.flyUntil, session.formUntil, session.cloneUntil = 0, 0, 0
	session.energy = Stats.maxEnergy(0)
	home(player)
	return "You're a new player"
end

function TestMenu.start()
	if not RunService:IsStudio() then
		return
	end
	Workspace:SetAttribute("TestMenu", true) -- shows the button
	testRemote.OnServerEvent:Connect(function(player: Player, name: unknown)
		local session = Sessions.all[player]
		local action = if type(name) == "string" then actions[name] else nil
		if not session or not action then
			return
		end
		Sessions.stopSaving(session)
		Sessions.notify(player, `Test: {action(player, session)}`, COLOR)
		Sessions.publish(player)
		if name == "Replay" or name == "Reset" then
			testRemote:FireClient(player, name)
		end
	end)
end

return TestMenu
