--!strict
-- Starts the server: loads players, gives them a base, runs the clock, and
-- answers what their screens ask for.
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Days = require(Shared:WaitForChild("Days"))
local Smooth = require(Shared:WaitForChild("Smooth"))
local Ads = require(script.Ads)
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
Wheel.save = function(session)
	save(session, false)
end


-- One open arch over the approach, never a wall across the race lane.
local function buildUpgradeStation()
	local map = Workspace:WaitForChild("Map")
	for _,name in {"SpeedShop","StrengthShop"} do
		local old = map:FindFirstChild(name)
		if old then old.Parent = game:GetService("ServerStorage") end
	end
	local model = Instance.new("Model")
	model.Name="Upgrades"
	local center = Vector3.new(Entry.Position.X,0,Entry.Position.Z+25)
	local navy,blue,cyan = Color3.fromRGB(19,33,57),Color3.fromRGB(9,123,228),Color3.fromRGB(55,236,255)
	local function piece(name:string,x:number,y:number,z:number,w:number,h:number,d:number,color:Color3)
		local p = Instance.new("Part")
		p.Name,p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=name,true,name~="Zone" and name~="Keeper",false,name~="Zone" and name~="Keeper"
		p.Size=Vector3.new(w,h,d)
		p.Position=center+Vector3.new(x,y,z)
		p.Material=if color==cyan then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Color=color
		p.Parent=model
		return p
	end
	for _,side in {-1,1} do
		local x=side*9
		piece("Foot",x,.52,0,3.3,1,3.3,navy)
		piece("Column",x,5.7,0,1.8,10,2,blue)
		piece("Lamp",x,5.7,1.05,.42,8,.17,cyan)
		piece("Lamp",x,5.7,-1.05,.42,8,.17,cyan)
		piece("EndCap",side*8,1.6,0,1,3.2,5,blue)
		for i=0,2 do piece("Band",x,1.5+i*.8,0,2.12,.28,2.2,navy) end
	end
	piece("Counter",0,1.7,1.65,17,3.4,1.9,navy)
	piece("Facing",0,1.8,2.63,16.6,2.6,.12,blue)
	piece("Trim",0,.5,2.73,16.7,.14,.12,cyan)
	piece("Countertop",0,3.45,1.75,17.5,.35,2.4,Color3.fromRGB(228,250,255))
	piece("Backwall",0,4,-2.1,17,8,.5,navy)
	for i=-5,5 do
		local tint=if i%2==0 then blue else Color3.fromRGB(240,253,255)
		piece("Awning",i*2,8.75,.7,2,.38,7,tint).CFrame=CFrame.new(center+Vector3.new(i*2,8.75,.7))*CFrame.Angles(.16,0,0)
		piece("Valance",i*2,7.9,4.1,2,.82,.26,tint)
	end
	local banner=piece("Board",0,11.1,0,21,3.7,2.5,navy)
	piece("Trim",0,9.3,0,20.9,.15,2.6,cyan)
	for _,face in {Enum.NormalId.Front,Enum.NormalId.Back} do
		local gui=Instance.new("SurfaceGui")
		gui.Face,gui.CanvasSize,gui.LightInfluence=face,Vector2.new(840,148),0
		gui.Parent=banner
		local title=Instance.new("TextLabel")
		title.Size=UDim2.fromScale(1,1)
		title.BackgroundTransparency=1
		title.Font=Enum.Font.GothamBlack
		title.TextColor3=Color3.new(1,1,1)
		title.TextScaled,title.RichText=true,true
		title.Text='UPGRADES\n<font color="#36dcff">Speed</font>   •   <font color="#ffc134">Strength</font>   •   <font color="#58ff95">Carry</font>'
		title.Parent=gui
	end
	piece("Zone",0,3,0,16,8,9,navy).Transparency=1
	piece("Keeper",0,.15,0,.2,.2,.2,navy).Transparency=1
	model.Parent=map
end
buildUpgradeStation()
local RACE = CFrame.new(Entry.Position.X,4,Entry.Position.Z+17) -- right in front of the race, looking in

-- Puts someone somewhere, and turns their camera the same way
local function send(player: Player, to: CFrame)
	local character = player.Character
	if character and character:FindFirstChild("HumanoidRootPart") then
		character:PivotTo(to)
		Remotes.Race:FireClient(player, "moved", to)
	end
end

-- Players walk through each other, and spawn on their own COLLECT ZONE
local function giveGear(player: Player, character: Model)
	local bag = player:WaitForChild("Backpack", 10)
	if not bag or player.Character ~= character then return end
	for _, name in { "Bat", "Trap" } do
		if not bag:FindFirstChild(name) and not character:FindFirstChild(name) then
			local tool = Instance.new("Tool")
			tool.Name = name
			tool.RequiresHandle = false
			tool.CanBeDropped = false
			tool.ToolTip = if name == "Bat" then "Swing at nearby racers" else "Set a snare • 3 per race"
			tool:SetAttribute("RaceGear", name)
			tool.Parent = bag
		end
	end
end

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
		task.spawn(giveGear, player, character)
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
	local plot = Bases.claim(player)
	if plot==0 then
		Saves.save(player.UserId,data,true)
		player:Kick("All four plots are occupied. Please join a different server.")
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
		player = player, data = data, plot = plot, race = nil, passes = {},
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

		Wheel.left(player)
		Sessions.all[player] = nil
		Bases.release(session)
		Boards.submit(session)
		save(session, true)
	end
end

local ACTIONS: { [string]: (Sessions.Session, any, any) -> () } = {
	race = function(session) -- the RACE button does the same as walking in
		Race.begin(session)
	end,
	go = function(session, where) -- the SPEED and STRENGTH buttons take you to that shop
		if where=="Upgrades" and not session.race then
			send(session.player,CFrame.new(Entry.Position.X,4,Entry.Position.Z+32))
		elseif (where == "ItemShop" or where == "SellShop") and not session.race then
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
		Shop.place(session, id)
	end,
	skin = function(session, id)
		Shop.skin(session, id)
	end,
	coin = function(session, id)
		Shop.coin(session, id)
	end,
	aura = Shop.aura,
	level = function(session, slot, expected)
		Shop.level(session, slot, expected)
	end,
	trainer = Trainer.buy,
	double = Trainer.double,
	fuse = Fuse.fuse,
	lockEgg = function(session,id)
		if session.race then return end
		for _,egg in session.data.incubating do
			if egg.id==id then
				egg.locked = not egg.locked
				session.dirty = true
				break
			end
		end
	end,
	redeem = function(session,raw)
		if session.race or type(raw)~="string" or #raw>40 then return end
		local code = string.upper(string.match(raw,"^%s*(.-)%s*$") or "")
		if code~="HUSSMAS" then Sessions.note(session.player,"Unknown code","bad") return end
		if session.data.claimed[code] then Sessions.note(session.player,"Code already redeemed","info") return end
		session.data.claimed[code] = true
		Sessions.earn(session,25000)
		Sessions.note(session.player,"HUSSMAS • +$25,000","good")
	end,
	indexClaim = function(session,which)
		if session.race or type(which)~="number" then return end
		local data, cash, levels = session.data, 0, 0
		for home in Brainrots.ByHome do
			local key = "zone"..home
			if (which==0 or which==home) and not data.claimed[key] and Brainrots.complete(data.found,home) then
				data.claimed[key] = true
				cash += 10000*home
				levels += 1
			end
		end
		if levels>0 then
			data.speed += levels
			Sessions.earn(session,cash)
			Sessions.note(session.player,`Index • +${cash} and +{levels} Speed level(s)`,"good")
		end
	end,
	placeEgg = Bases.placeEgg,
	expandPlot = Bases.expand,
	openEgg = function(session,id)
		if type(id) == "number" then Bases.hatch(session,id) end
	end,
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
	trap = Race.trap,
	touched = Race.touched,
	truck = Race.truck,
	best = function(session)
		if not session.race then Shop.best(session) end
	end,
	storeAll = function(session)
		if session.race then return end
		for _, item in session.data.items do
			if item.slot then
				Sessions.cashIn(session,item)
				item.slot = nil
			end
		end
		session.dirty = true
		Bases.show(session)
	end,
	sell = Shop.sell,
	buy = Store.ask,
	ad = Ads.watch,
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
		if name == "race" or name == "far" or name == "heavy" or name == "bat" or name == "power" or name == "trap" or name == "jump" or name == "level" or name == "strength" or name == "backpack" or name == "index" or name == "rebirth" or table.find(Config.Opening, name) then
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
				if Bases.shortcut(session,at) then
					send(player,RACE)
				elseif now >= session.nextGate and math.abs(gap.X) < size.X / 2 and math.abs(gap.Y) < size.Y / 2 + 2 and math.abs(gap.Z) < size.Z / 2 then
					Race.begin(session)
				elseif now >= session.nextGate and at.Z < -24 then -- nobody belongs on the track without a race
					send(player, Bases.home(session.plot))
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
