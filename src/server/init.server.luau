--!strict
-- Starts the game, and looks after players joining, leaving and rebirthing.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Days = require(Shared:WaitForChild("Days"))
local Islets = require(script.Islets)
local Live = require(script.Live)
local Trials = require(script.Trials)
local Spirits = require(script.Spirits)
local Stats = require(Shared:WaitForChild("Stats"))
local Tips = require(Shared:WaitForChild("Tips"))
local Tour = require(Shared:WaitForChild("Tour"))
local Arts = require(script.Arts)
local Boards = require(script.Boards)
local Brawl = require(script.Brawl)
local Calamity = require(script.Calamity)
local Combat = require(script.Combat)
local Missions = require(script.Missions)
local Duels = require(script.Duels)
local Flight = require(script.Flight)
local Forms = require(script.Forms)
local Guardian = require(script.Guardian)
local Gym = require(script.Gym)
local Matches = require(script.Matches)
local Overhead = require(script.Overhead)
local Rewards = require(script.Rewards)
local Saves = require(script.Saves)
local Sessions = require(script.Sessions)
local Store = require(script.Store)
local TestMenu = require(script.TestMenu)
local Season = require(script.Season)
local Trades = require(script.Trades)
local Under = require(script.Under)
local Opening = require(script.Opening)
local Training = require(script.Training)
require(script.Tower)

local rebirthRemote = Sessions.remote("Rebirth")
local sparkRemote = Sessions.remote("Spark") -- the first aura, from Kairo
local tutorialRemote = Sessions.remote("Tutorial") -- true if finished, "Quick" after the quick tour, false if skipped
local tipRemote = Sessions.remote("Tip") -- Kairo has just taught you this
local savesInProgress = 0
local TOUR_SECONDS = 25 -- nobody can really finish the tour faster than this
local FRIENDS_SECONDS = 600 -- how long an answer about two friends is kept

-- Pays every rebirth prize you've earned and don't have. Run when you join too, so
-- people who rebirthed before a prize existed get it.
local function prizes(player: Player, session: Sessions.Session)
	local data = session.data
	for list, reached in { [Config.Perks] = data.top, [Config.Ultimates] = data.ultimates } do
		for _, perk in list do
			if perk.pet and reached >= perk.rebirths and not data.found[perk.pet] then
				Rewards.give(player, session, { pet = perk.pet })
			end
		end
	end
end

local function onCharacter(player: Player, character: Model)
	local fighter = Combat.fighterOf(player)
	if fighter then
		Combat.remove(fighter) -- resetting your character counts as being out
	end
	local session = Sessions.all[player]
	if session then
		session.lastPosition = nil
		session.stillFor = 0
		session.energy = Stats.maxEnergy(session.data.stamina)
	end
	Overhead.attach(player, character)
end

-- Friends in the same server train faster together. Asking Roblox is slow, so
-- each pair is asked about once and the answer is kept for a while.
type Friendship = { yes: boolean, at: number }
local friendships: { [Player]: { [Player]: Friendship } } = {}
local counting, countAgain = false, false

local function areFriends(a: Player, b: Player): boolean
	if a.UserId > b.UserId then
		a, b = b, a -- one answer for the pair, whoever asks
	end
	local known = friendships[a] and friendships[a][b]
	if known and os.clock() - known.at < FRIENDS_SECONDS then
		return known.yes
	end
	local ok, yes = pcall(function()
		return a:IsFriendsWithAsync(b.UserId)
	end)
	if not ok then
		return known ~= nil and known.yes
	end
	if a.Parent and b.Parent then
		friendships[a] = friendships[a] or {}
		friendships[a][b] = { yes = yes, at = os.clock() }
	end
	return yes
end

local function forgetFriends(player: Player)
	friendships[player] = nil
	for _, others in friendships do
		others[player] = nil
	end
end

local function countOnce()
	for player, session in table.clone(Sessions.all) do
		local friends = 0
		for _, other in Players:GetPlayers() do
			if other ~= player and areFriends(player, other) then
				friends += 1
			end
		end
		if Sessions.all[player] ~= session or friends == session.friends then
			continue -- they left meanwhile, or nothing changed
		end
		if friends > session.friends then
			local bonus = math.floor(math.min(Config.MaxFriendBonus, friends * Config.FriendBonus) * 100 + 0.5)
			Sessions.notify(player, `Playing with friends! +{bonus}% strength, stamina and aura`, Color3.fromRGB(90, 220, 150))
		end
		session.friends = friends
		Sessions.publish(player)
	end
end

-- One count at a time. Anyone who joins or leaves during it causes one more.
local function countFriends()
	countAgain = true
	if counting then
		return
	end
	counting = true
	task.spawn(function()
		while countAgain do
			countAgain = false
			countOnce()
		end
		counting = false
	end)
end

-- Their real save is safe, because nothing is written over it. They should know that
-- what they do now won't be kept, so this comes back every minute.
local function warnUnsaved(player: Player, session: Sessions.Session)
	while Sessions.all[player] == session do
		if game.PlaceId == 0 then
			Sessions.notify(player, "Not published yet, so progress won't be saved")
			return
		end
		Sessions.notify(player, "Roblox couldn't open your save. It's safe! Rejoin in a minute, nothing you do now is kept", Color3.fromRGB(255, 120, 90))
		task.wait(60)
	end
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end

	local data, canSave = Saves.load(player.UserId)
	if player.Parent ~= Players then
		-- They left while we were loading, so hand the save back.
		if canSave then
			savesInProgress += 1
			Saves.save(player.UserId, data, true)
			savesInProgress -= 1
		end
		return
	end

	local session = Sessions.create(data, canSave)
	Sessions.all[player] = session
	if data.tutorial == 0 then
		Live.step(player, 1, "Joined")
	end
	Rewards.catchUp(session)
	prizes(player, session)
	Store.welcome(player, session)
	Sessions.publish(player)
	player:SetAttribute("Loaded", true)
	if not canSave then
		task.spawn(warnUnsaved, player, session)
	end
	countFriends()
end

-- Writes someone's progress and lets go of it. Shutting down waits for these.
local function finalSave(userId: number, data: Stats.Data)
	savesInProgress += 1
	data.lastSeen = os.time()
	Saves.save(userId, data, true)
	Boards.submit(userId, data)
	savesInProgress -= 1
end

local function closeSession(player: Player)
	forgetFriends(player)
	local session = Sessions.all[player]
	if not session then
		return
	end
	Sessions.all[player] = nil -- so this only ever runs once per player
	pcall(Rewards.finishSpins, player, session)
	if session.canSave then
		-- First, so nothing that goes wrong below can cost anyone their progress
		task.spawn(finalSave, player.UserId, Sessions.toSave(session))
	end
	Matches.leaveQueue(player)
	Duels.forget(player)
	Trades.forget(player)
	Season.forget(player)
	Islets.forget(player)
	Trials.forget(player)
	Under.forget(player)
	Opening.forget(player)
	local fighter = Combat.fighterOf(player)
	if fighter then
		Combat.remove(fighter)
	end
	countFriends()
end

Live.start()
Training.start()
Gym.start()
Flight.start()
Arts.start()
Combat.start()
Brawl.start()
Guardian.start()
TestMenu.start()
Islets.start()
Trials.start()
Under.start()
Calamity.start()
Spirits.start()
Forms.start()
Matches.start()
Rewards.start()
Boards.start()
Trades.start()

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(closeSession)

game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		task.spawn(closeSession, player)
	end
	local deadline = os.clock() + 25
	while savesInProgress > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)

-- Falling off an island puts you back on solid ground.
task.spawn(function()
	while true do
		task.wait(0.2)
		for player, session in Sessions.all do
			local root = Sessions.rootOf(player)
			if root and root.Position.Y < Config.FallHeight then
				local fighter = Combat.fighterOf(player)
				if fighter then
					Combat.remove(fighter)
				end
				local spot, message = Flight.rescue(session)
				root.AssemblyLinearVelocity = Vector3.zero;
				(player.Character :: Model):PivotTo(spot)
				Sessions.notify(player, message)
			end
		end
	end
end)

rebirthRemote.OnServerEvent:Connect(function(player: Player, ultimate: unknown)
	local session = Sessions.all[player]
	if session and ultimate == true and Stats.ultimate(session.data) then
		session.energy = Stats.maxEnergy(0)
		Sessions.publish(player)
		Live.count(player, "Ultimate", session.data.ultimates)
		Sessions.notify(player, `ULTIMATE REBIRTH {session.data.ultimates}! All training is {Config.UltimateMultiplier}x faster, forever`, Color3.fromRGB(255, 120, 110))
		Rewards.announce(player, `{player.DisplayName} did Ultimate Rebirth {session.data.ultimates}!`)
		prizes(player, session)
		Sessions.publish(player)
		return
	end
	if not session or ultimate == true or not Stats.rebirth(session.data) then
		return
	end
	session.energy = Stats.maxEnergy(0)
	Sessions.publish(player)
	Live.count(player, "Rebirth", session.data.rebirths)
	if session.data.rebirths == 1 then
		Live.step(player, 4, "First rebirth")
	end
	local message = `Rebirth {session.data.rebirths}!`
	for _, perk in Config.Perks do
		if perk.rebirths == session.data.rebirths then
			message ..= ` {perk.name}: {perk.how}`
		end
	end
	prizes(player, session)
	Sessions.publish(player)
	Sessions.notify(player, message, Color3.fromRGB(190, 140, 255))
end)

-- New players start with enough aura for their first power. It works once.
local function spark(player: Player, session: Sessions.Session)
	if session.data.sparked == 0 then
		session.data.sparked = 1
		Live.step(player, 2, "First power")
		session.data.aura = math.max(session.data.aura, Config.FormAura)
	end
end

-- Everyone starts with a spirit at their side. It works once.
local function friend(player: Player, session: Sessions.Session)
	if next(session.data.found) == nil then
		local message = Rewards.givePet(player, session, Tour.Friend.pet)
		Sessions.notify(player, message, Color3.fromRGB(255, 200, 70))
	end
end

sparkRemote.OnServerEvent:Connect(function(player: Player, what: unknown)
	local session = Sessions.all[player]
	if session and session.data.tutorial == 0 then
		spark(player, session)
		if what == "Friend" and session.data.pops > 0 then
			friend(player, session)
		end
		Sessions.publish(player)
	end
end)

tutorialRemote.OnServerEvent:Connect(function(player: Player, finished: unknown)
	local session = Sessions.all[player]
	if not session or session.data.tutorial == 1 then
		return
	end
	session.data.tutorial = 1
	spark(player, session)
	friend(player, session)
	Live.step(player, 3, "Tour over")
	Live.count(player, if finished == true then "TourFinished" elseif finished == "Quick" then "TourQuick" else "TourSkipped")
	if finished == true and session.data.timePlayed >= TOUR_SECONDS then
		session.data.cash += Tour.Cash
		Sessions.notify(player, `Tutorial complete! +{Tour.Cash} Ryo`, Color3.fromRGB(255, 200, 70))
	end
	Sessions.publish(player)
end)

tipRemote.OnServerEvent:Connect(function(player: Player, id: unknown)
	local session, tip = Sessions.all[player], Tips.find(id)
	if session and tip and not session.data.tips[tip.id] then
		session.data.tips[tip.id] = true
		Sessions.publish(player)
	end
end)

task.spawn(function()
	while true do
		task.wait(FRIENDS_SECONDS)
		countFriends() -- in case two players became friends
	end
end)

-- Autosave
task.spawn(function()
	while true do
		task.wait(Config.AutosaveSeconds)
		for player, session in Sessions.all do
			if session.canSave then
				local data = Sessions.toSave(session)
				data.lastSeen = os.time()
				task.spawn(function()
					Saves.save(player.UserId, data, false)
					Boards.submit(player.UserId, data)
				end)
			end
		end
	end
end)

-- All of a day's missions done, on a new day of the week. All seven win something.
Missions.onStamp = function(player: Player, session: Sessions.Session, stamped: number)
	Sessions.notify(player, `{Days.List[Days.index(os.time())].title} stamp! {stamped} of 7`, Days.List[Days.index(os.time())].color)
	if stamped == 7 then
		Rewards.give(player, session, { pet = "calico" })
		Rewards.style(player, session, "sevenlights")
	end
end

-- Every day has its own theme (src/shared/Days.luau).
task.spawn(function()
	while true do
		Sessions.event = Days.List[Days.index(os.time())].id
		Workspace:SetAttribute("Event", Sessions.event)
		task.wait(30)
	end
end)

-- Every ten minutes, an Aura Storm doubles everyone's aura for a minute.
task.spawn(function()
	while true do
		task.wait(Config.StormEvery)
		Sessions.stormUntil = Workspace:GetServerTimeNow() + Config.StormSeconds
		Workspace:SetAttribute("StormUntil", Sessions.stormUntil)
		for player in Sessions.all do
			Sessions.notify(player, "AURA STORM! 2x aura for 1 minute", Color3.fromRGB(180, 100, 255))
		end
	end
end)
