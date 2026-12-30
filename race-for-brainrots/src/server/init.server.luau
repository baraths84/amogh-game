--!strict
-- Starts the server: loads players, gives them a base, runs the clock, and
-- answers what their screens ask for.
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Days = require(Shared:WaitForChild("Days"))
local Smooth = require(Shared:WaitForChild("Smooth"))
local Bases = require(script.Bases)
local Boards = require(script.Boards)
local Creator = require(script.Creator)
local Sheets = require(script.Sheets)
local Course = require(script.Course)
local Fuse = require(script.Fuse)
local Limited = require(script.Limited)
local Party = require(script.Party)
local Prizes = require(script.Prizes)
local Race = require(script.Race)
local Saves = require(script.Saves)
local Sessions = require(script.Sessions)
local Shop = require(script.Shop)
local Store = require(script.Store)
local Trainer = require(script.Trainer)
local Trades = require(script.Trades)
local Weather = require(script.Weather)
local Wheel = require(script.Wheel)
local Winter = require(script.Winter)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Entry = Workspace:WaitForChild("Map"):WaitForChild("Gate"):WaitForChild("Entry") :: BasePart

local SAVE_EVERY = 90
local MOST_ASKS = 25 -- messages a second from one player

local found = Smooth.gather({ Workspace, game:GetService("ServerStorage") })
Smooth.start()
if RunService:IsStudio() then
	print(`Smooth brainrots: {found} of 100 are in this file`)
end

Course.read()
PhysicsService:RegisterCollisionGroup("Players")
PhysicsService:CollisionGroupSetCollidable("Players", "Players", false)

local function save(session: Sessions.Session, leaving: boolean): boolean
	return Saves.save(session.player.UserId, session.data, leaving)
end
Store.save = function(session)
	return save(session, false) or RunService:IsStudio()
end
Trades.save = function(session)
	save(session, false)
end
Wheel.save = Trades.save

local RACE = CFrame.new(0, 4, 40) -- right in front of the race, looking in

-- Puts someone somewhere, and turns their camera the same way
local function send(player: Player, to: CFrame)
	local character = player.Character
	if character and character:FindFirstChild("HumanoidRootPart") then
		character:PivotTo(to)
		Remotes.Race:FireClient(player, "moved", to)
	end
end

-- Players walk through each other, and spawn on their own COLLECT ZONE
local function onCharacter(player: Player, character: Model)
	local function ghost(part: Instance)
		if part:IsA("BasePart") then
			part.CollisionGroup = "Players"
		end
	end
	for _, part in character:GetDescendants() do
		ghost(part)
	end
	character.DescendantAdded:Connect(ghost)
	character:WaitForChild("HumanoidRootPart", 10)
	local session = Sessions.all[player]
	if session and not character:GetAttribute("Placed") then -- only once, even if they were slow to load
		character:SetAttribute("Placed", true)
		Shop.wear(session)
		task.wait() -- after Roblox has put them at the spawn
		if session.race then
			Race.returned(session)
		elseif session.fresh then
			session.fresh = false
			if session.data.egg == 1 then -- first the big egg, which comes through the roof of their base
				send(player, Bases.inside(session.plot))
			else
				send(player, RACE)
			end
		else
			send(player, Bases.home(session.plot))
		end
	end
end

local function onJoin(player: Player)
	if Sessions.all[player] then
		return
	end
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	local data = Saves.load(player.UserId)
	if not data then
		player:Kick("Roblox couldn't load your progress, and we don't want to lose it. Please join again in a minute!")
		return
	end
	if not player.Parent then
		Saves.save(player.UserId, data, true) -- left while loading
		return
	end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local speed = Instance.new("IntValue") -- the first one is what Roblox's list is sorted by
	speed.Name, speed.Parent = "Speed", stats
	local earns = Instance.new("StringValue")
	earns.Name, earns.Value, earns.Parent = "Money/s", "$0", stats
	stats.Parent = player
	local session: Sessions.Session = {
		player = player, data = data, plot = Bases.claim(player), race = nil, passes = {},
		dirty = true, built = "", nextGate = 0, friends = Config.Bots, asked = 0, friendBoost = 0, fresh = data.races == 0,
	}
	Sessions.all[player] = session
	Store.check(session)
	task.spawn(Creator.check, player)
	task.spawn(Wheel.check, session)
	-- What the base made while they were away
	local away = if data.seen > 0 then math.clamp(os.time() - data.seen, 0, Config.OfflineHours * 3600) else 0
	local made = Sessions.income(session, true) * away * Config.OfflineShare
	if made >= 1 then
		Bases.grow(session, away * Config.OfflineShare, true)
	end
	Bases.build(session)
	if player.Character then
		onCharacter(player, player.Character)
	end
	Sessions.push(session)
	if made >= 1 and away > 120 then
		Remotes.Race:FireClient(player, "away", made)
	end
end

local function onLeave(player: Player)
	local session = Sessions.all[player]
	if session then
		Race.cancel(session)
		Trades.left(player)
		Wheel.left(player)
		Sessions.all[player] = nil
		Bases.release(session)
		Boards.submit(session)
		save(session, true)
	end
end

local ACTIONS: { [string]: (Sessions.Session, any, any) -> () } = {
	race = function(session) -- the RACE button does the same as walking in
		if not Trades.busy(session.player) then
			Race.begin(session)
		end
	end,
	go = function(session, where) -- the SPEED and STRENGTH buttons take you to that shop
		if (where == "SpeedShop" or where == "StrengthShop" or where == "ItemShop" or where == "SellShop") and not session.race and not Trades.busy(session.player) then
			local pad = ((Workspace :: any).Map[where].Zone :: BasePart).Position
			local at = Vector3.new(pad.X, 3.8, pad.Z)
			local keeper = ((Workspace :: any).Map[where].Keeper :: BasePart).Position
			send(session.player, CFrame.lookAt(at, Vector3.new(keeper.X, 3.8, keeper.Z)))
		end
	end,
	hold = Race.hold,
	grab = Race.grab,
	toss = Race.toss,
	upgrade = Shop.upgrade,
	rebirth = Shop.rebirth,
	place = function(session, id)
		if not Trades.busy(session.player) then
			Shop.place(session, id)
		end
	end,
	skin = function(session, id)
		Shop.skin(session, id)
	end,
	coin = function(session, id)
		Shop.coin(session, id)
	end,
	aura = Shop.aura,
	level = function(session, slot)
		if not Trades.busy(session.player) then
			Shop.level(session, slot)
		end
	end,
	trainer = Trainer.buy,
	double = Trainer.double,
	fuse = Fuse.fuse,
	hatch = function(session) -- the big egg of the first visit. Everyone has one, once.
		if session.data.egg == 1 and not session.race then
			session.data.egg = 2
			Sessions.give(session, Config.Egg.Kind)
			Bases.show(session)
			Remotes.Race:FireClient(session.player, "hatched", Config.Egg.Kind)
			task.spawn(save, session, false)
			if session.data.races == 0 then -- a look at it, and then off to the race
				task.delay(Config.Egg.Look + 0.5, function()
					if session.data.races == 0 and not session.race and Sessions.all[session.player] == session then
						send(session.player, RACE)
					end
				end)
			end
		end
	end,
	collect = Prizes.collect,
	meteor = Prizes.meteor,
	open = Wheel.open,
	prize = function(session)
		if Prizes.claim(session) then
			task.spawn(save, session, false)
		end
	end,
	score = Prizes.game,
	huss = Race.huss,
	sprint = Race.sprint,
	bat = Race.bat,
	touched = Race.touched,
	truck = Race.truck,
	best = Shop.best,
	sell = function(session, id)
		if not Trades.busy(session.player) then
			Shop.sell(session, id)
		end
	end,
	tradeAsk = Trades.ask,
	trade = Trades.act,
	buy = Store.ask,
	creator = Creator.act,
	spin = function(session)
		if not session.race and not Wheel.spin(session) and session.data.spins == 0 and Days.today(os.time()) <= session.data.wheelDay then
			Store.ask(session, "spin")
		end
	end,
	friends = function(session, count)
		-- No friends at all means made-up racers, so nobody runs alone
		if type(count) == "number" and count >= 1 then
			session.friends = math.clamp(math.floor(count), 1, Config.Bots)
		end
	end,
	tip = function(session, name)
		if name == "race" or name == "far" or name == "heavy" or name == "bat" or name == "power" or name == "jump" or name == "level" or name == "strength" or name == "backpack" or name == "index" or name == "rebirth" or table.find(Config.Opening, name) then
			session.data.tips[name] = true
			session.dirty = true
		end
	end,
}

Remotes.Ask.OnServerEvent:Connect(function(player: Player, action: any, a: any, b: any)
	local session = Sessions.all[player]
	local act = type(action) == "string" and ACTIONS[action]
	if session and act then
		session.asked += 1
		if session.asked <= MOST_ASKS then
			act(session, a, b)
		end
	end
end)

if RunService:IsStudio() then
	require(script.TestMenu).start(ACTIONS)
end

Winter.start()
Creator.start()
Bases.start()
Store.start()
Limited.start()
Race.start()
Weather.start()
Boards.start()
Sheets.start()
Party.start()
Trainer.start()
Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(onLeave)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end

-- Every fifth of a second: who is standing on what
task.spawn(function()
	while true do
		task.wait(0.2)
		local now = Workspace:GetServerTimeNow()
		for player, session in Sessions.all do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and not session.race then
				local at = root.Position
				local gap, size = at - Entry.Position, Entry.Size
				if now >= session.nextGate and not Trades.busy(player) and math.abs(gap.X) < size.X / 2 and math.abs(gap.Y) < size.Y / 2 + 2 and math.abs(gap.Z) < size.Z / 2 then
					Race.begin(session)
				elseif now >= session.nextGate and at.Z < -24 then -- nobody belongs on the track without a race
					send(player, Bases.home(session.plot))
				else
					Bases.stand(session, at - Vector3.new(0, 3, 0))
				end
			end
			if session.dirty then
				Sessions.push(session)
			end
		end
	end
end)

-- Every second: brainrots earn
task.spawn(function()
	local last = os.clock()
	while true do
		task.wait(1)
		local now = os.clock()
		for _, session in Sessions.all do
			session.asked = 0
			Bases.grow(session, now - last)
			Sessions.tick(session, now - last)
			Sessions.climb(session)
			Prizes.gift(session, now - last)
			Bases.build(session) -- does nothing if it stands there already
			Bases.show(session)
		end
		last = now
	end
end)

task.spawn(function()
	while true do
		task.wait(SAVE_EVERY)
		for _, session in table.clone(Sessions.all) do
			task.spawn(save, session, false)
		end
	end
end)

game:BindToClose(function()
	local left = 0
	for _, session in table.clone(Sessions.all) do
		left += 1
		task.spawn(function()
			save(session, true)
			left -= 1
		end)
	end
	local deadline = os.clock() + 25
	while left > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)
