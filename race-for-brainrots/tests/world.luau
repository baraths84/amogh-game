-- Starts a fake server with the real scripts, and players who run, grab and dodge.
-- run.py puts this in front of the test.
local function check(name, ok)
	if not ok then error("FAILED: " .. name, 0) end
	print("ok  " .. name)
end
local function near(a, b, tolerance) return math.abs(a - b) <= tolerance end

local function newWorld(records, options)
	options = options or {}
	stopEverything()
	local services, closers, keys = {}, {}, {}
	local game = Instance.new("DataModel")
	game.JobId = options.job or "job1"
	function methods:BindToClose(f) table.insert(closers, f) end
	function methods:GetService(name)
		if not services[name] then services[name] = Instance.new(name, name) end
		return services[name]
	end
	function methods:IsStudio() return options.studio or false end
	-- Messages between servers. options.offline: Roblox can't be reached. options.unfiltered: the filter fails.
	local topics = {}
	function methods:SubscribeAsync(topic, f) topics[topic] = f end
	function methods:PublishAsync(topic, data)
		if options.offline then error("no connection") end
		task.defer(function() if topics[topic] then topics[topic]({ Data = data }) end end)
	end
	function methods:FilterStringAsync(words)
		if options.unfiltered then error("filter down") end
		return { GetNonChatStringForBroadcastAsync = function() return (string.gsub(words, "badword", "#######")) end }
	end
	game.CreatorId, game.CreatorType = options.creator or 0, Enum.CreatorType.User
	function methods:GetPlayers() return self:GetChildren() end
	function methods:GetOrderedDataStore(key)
		records[key] = records[key] or {}
		return {
			SetAsync = function(_, id, value) records[key][id] = value end,
			GetSortedAsync = function(_, _, most)
				local page = {}
				for id, value in records[key] do table.insert(page, { key = id, value = value }) end
				table.sort(page, function(a, b) return a.value > b.value end)
				while #page > most do table.remove(page) end
				return { GetCurrentPage = function() return page end }
			end,
		}
	end
	function methods:GetDataStore()
		return { UpdateAsync = function(_, key, transform)
			if options.outage then error("data store is down") end
			local value = transform(records[key])
			if value ~= nil then records[key] = value end
		end }
	end
	function methods:IsLoaded() return clock >= (options.loadedAt or 0) end
	function methods:GetNameFromUserIdAsync(id) return "Name" .. id end
	function methods:GetPlayerByUserId(id)
		for _, player in self:GetChildren() do if player.UserId == id then return player end end
		return nil
	end
	function methods:UserOwnsGamePassAsync(_, id) return options.passes ~= nil and options.passes[id] == true end
	function methods:GetFriendsAsync()
		if options.friends == nil then error("Roblox is down") end
		local page = {}
		for i = 1, options.friends do table.insert(page, { Id = 1000 + i, DisplayName = "Friend " .. i, Username = "friend" .. i }) end
		return { GetCurrentPage = function() return page end, IsFinished = true }
	end
	function methods:GetHumanoidDescriptionFromUserIdAsync() error("no avatars here") end
	function methods:GetPolicyInfoForPlayerAsync() if options.policy == nil then error("no policy") end return { ArePaidRandomItemsRestricted = options.policy } end
	function methods:GetAdAvailabilityNowAsync() options.looked = (options.looked or 0) + 1 if not options.ad then error("no ads here") end return { AdAvailabilityResult = Enum.AdAvailabilityResult[options.ad] } end
	function methods:CreateAdRewardFromDevProductId(id) return { id = id } end
	function methods:ShowRewardedVideoAdAsync(player, reward) return options.show(player, reward.id) end
	function methods:Kick(why) self.kicked = why end
	function methods:RegisterCollisionGroup() end
	function methods:CollisionGroupSetCollidable() end
	function methods:SetCoreGuiEnabled() end
	function methods:BindActionAtPriority(name, f) keys[name] = f end
	function methods:UnbindAction(name) keys[name] = nil end
	function methods:ChangeState() end
	function methods:AdjustSpeed() end
	-- Animations jump to their end
	function methods:Create(target, _, goal)
		for key, value in goal do target[key] = value end
		return Instance.new("Tween")
	end
	local storage, workspace, players = game:GetService("ReplicatedStorage"), game:GetService("Workspace"), game:GetService("Players")
	workspace.Gravity = 196.2
	local steps = game:GetService("RunService")
	game:GetService("Lighting").ClockTime = 14
	workspace.CurrentCamera = Instance.new("Camera")
	workspace.CurrentCamera.CFrame = CFrame.new(0, 20, 100)
	workspace.CurrentCamera.ViewportSize = options.view or Vector2.new(1280, 720)
	SCREEN.size = workspace.CurrentCamera.ViewportSize
	local function place(item, parent)
		local new = Instance.new(item.c, item.n)
		if item.p then
			new.CFrame = CFrame.new(item.p[1], item.p[2], item.p[3], table.unpack(item.r))
			new.Size = Vector3.new(item.s[1], item.s[2], item.s[3])
		end
		if item.t then new.Text = item.t end
		for _, kid in item.k do place(kid, new) end
		new.Parent = parent
	end
	place(MAP, workspace)
	if options.before then options.before(workspace, game) end -- such as models that were imported
	local remotes = Instance.new("Folder", "Remotes")
	remotes.Parent = storage
	for _, name in { "Ask", "State", "Note", "Race", "Trade", "Snap" } do Instance.new("RemoteEvent", name).Parent = remotes end
	local cache = {}
	local function require(module)
		if not cache[module] then cache[module] = { SOURCES[module.source](module, game, require, workspace) } end
		return cache[module][1]
	end
	local function load(folder, name, parent)
		local main = Instance.new("ModuleScript", name)
		main.source = folder .. "/init"
		main.Parent = parent
		for path in SOURCES do
			local own = string.match(path, "^" .. folder .. "/(%w+)$")
			if own and own ~= "init" then
				local module = Instance.new("ModuleScript", own)
				module.source = path
				module.Parent = main
			end
		end
		return main
	end
	load("shared", "Shared", storage)
	local server = load("server", "Server", game)
	task.spawn(function() require(server) end)

	local world = { keys = keys, workspace = workspace, players = players, remotes = remotes, notes = {}, events = {}, service = function(name) return game:GetService(name) end }
	function world.shared(name) return require(storage.Shared:FindFirstChild(name)) end
	function world.server(name) return require(server:FindFirstChild(name)) end
	function world.screen(name) return require(game:FindFirstChild("Client"):FindFirstChild(name)) end
	if not options.newcomer then -- most tests are about someone who has played before
		local Data = world.server("Data")
		local new = Data.new
		Data.new = function() local data = new() data.egg = 2 for _, name in world.shared("Config").Opening do data.tips[name] = true end return data end
	end
	if not options.prizes then world.shared("Days").today = function() return 0 end end
	function world.loading() SOURCES["first/Loading"](storage, game, function(module) return world.shared(module.Name) end, workspace) end
	function world.close() for _, f in closers do task.spawn(f) end end
	function world.body(player, x, z)
		local character = Instance.new("Model", "Character")
		for _, name in { "Head", "HumanoidRootPart" } do
			local part = Instance.new("Part", name)
			part.Position = Vector3.new(x, 3, z)
			part.Size = Vector3.new(2, 2, 1)
			part.AssemblyLinearVelocity = Vector3.zero
			part.Parent = character
		end
		local humanoid = Instance.new("Humanoid")
		humanoid.JumpHeight, humanoid.JumpPower = 7.2, 50
		humanoid.MoveDirection, humanoid.WalkSpeed, humanoid.Parent = Vector3.zero, 16, character
		player.Character = character
		character.bagOf = player:FindFirstChild("Backpack")
		Instance.new("Part", "RightHand").Parent = character
		character.RightHand.Position = Vector3.new(x + 1.5, 2.5, z)
		character.Parent = workspace
		player.CharacterAdded:Fire(character)
		return character.HumanoidRootPart, humanoid
	end
	function world.join(userId, x, z)
		local player = Instance.new("Player", "P" .. userId)
		player.UserId, player.DisplayName = userId, "Tester" .. userId
		Instance.new("PlayerGui", "PlayerGui").Parent = player
		Instance.new("Backpack", "Backpack").Parent = player
		player.Parent = players
		players.PlayerAdded:Fire(player)
		local root, humanoid = world.body(player, x or 0, z or 84)
		if not options.newcomer and world.session(player) then world.session(player).data.races = math.max(1, world.session(player).data.races) end
		return player, root, humanoid
	end
	function world.leave(player)
		players.PlayerRemoving:Fire(player)
		player.Parent = nil
	end
	function world.session(player) return world.server("Sessions").all[player] end
	function world.ask(player, ...) remotes.Ask.OnServerEvent:Fire(player, ...) end
	-- This player's screen is the one that's simulated
	function world.client(player)
		players.LocalPlayer = player
		CLIENT = player
		remotes.Ask.localPlayer = player
		game:GetService("UserInputService").TouchEnabled = options.touch or false
		game:GetService("UserInputService").KeyboardEnabled = not options.touch
		game:GetService("UserInputService").PreferredInput = if options.touch then Enum.PreferredInput.Touch else Enum.PreferredInput.KeyboardAndMouse
		remotes.Note.OnClientEvent:Connect(function(text) table.insert(world.notes, text) end)
		remotes.Race.OnClientEvent:Connect(function(...) table.insert(world.events, { ... }) end)
		local client = load("client", "Client", game)
		task.spawn(function() require(client) end)
		-- Roblox keeps messages until a screen listens. This one was sent too early, so send it again.
		if world.session(player) then world.session(player).dirty = true end
	end
	-- Lets time pass. think can steer: it gets the time gone by.
	function world.run(seconds, think, root, humanoid)
		local dt = 1 / (options.fps or 30)
		local gone = 0
		while gone < seconds - 1e-6 do
			gone += dt
			if think and think(gone) == "stop" then return end
			advance(dt)
			steps.PreSimulation:Fire(dt)
			if root and humanoid and not humanoid.PlatformStand then
				local way = humanoid.MoveDirection
				if way.Magnitude > 0.05 then root.Position = root.Position + way * ((humanoid.WalkSpeed or 16) * dt) end
				local huss = root:FindFirstChild("Huss")
				if huss then root.Position = root.Position + Vector3.new(huss.PlaneVelocity.X, 0, huss.PlaneVelocity.Y) * dt end
			end
			steps.Heartbeat:Fire(dt)
			steps.PreRender:Fire(dt)
		end
	end
	world.shared("Config").Gate.on = options ~= nil and options.walls == true -- most tests run anywhere
	if not options or not options.selling then -- most tests want to see what happens before there are numbers
		for _, item in world.shared("Items").Products do item.id = 0 end
		for _, item in world.shared("Items").Passes do item.id = 0 end
	end
	return world
end

-- Someone who plays fairly well: runs, picks up what's near, and sidesteps things
local function runner(world, player, root, humanoid, wish)
	local Course = world.server("Course")
	local held, since
	return function()
		local session = world.session(player)
		local race = session.race
		if not race then return "stop" end
		local d, x = -root.Position.Z, root.Position.X
		-- Holds E at what's near, standing still for it
		if held then
			local one = race.pickups[held]
			if not one or clock - since > 1.2 or clock + 1000000 < race.flungUntil then
				held = nil
			else
				humanoid.MoveDirection = Vector3.zero
				if clock - since >= world.shared("Config").HoldSeconds[world.shared("Brainrots").RarityById[world.shared("Brainrots").ById[one.kind].rarity].order] then
					world.ask(player, "grab", held)
					held = nil
				end
				return
			end
		elseif #race.carry < math.min(world.server("Sessions").capacity(session), wish and wish.most or 99) and clock + 1000000 > race.start then
			for id, one in race.pickups do
				if one.d >= (wish and wish.least or 0) and (one.d - d) ^ 2 + (one.x - x) ^ 2 < 49 then
					held, since = id, clock
					world.ask(player, "hold", id)
					humanoid.MoveDirection = Vector3.zero
					return
				end
			end
		end
		local aim = x
		local room = world.server("Sessions").capacity(session)
		if wish and wish.toss and race.hus.mode == "chase" and #race.carry > 1 and math.abs(race.hus.d - d) < 24 then
			world.ask(player, "toss", 1)
		end
		if #race.carry < math.min(room, wish and wish.most or 99) then
			local score = 0
			for _, one in race.pickups do
				local ahead = one.d - d
				if ahead > 2 and one.d > (wish and wish.least or 0) and ahead < 100 and math.abs(one.x - x) < ahead * 0.8 then
					local s = world.shared("Brainrots").ById[one.kind].income ^ 0.3 / (15 + ahead + math.abs(one.x - x))
					if s > score then score, aim = s, one.x end
				end
			end
		end
		aim = Course.dodge(x, d) or aim
		if d > 21560 then
			humanoid.MoveDirection = Vector3.zero
			return
		end
		local side = math.clamp((aim - x) / 6, -1, 1) * 0.7
		humanoid.MoveDirection = Vector3.new(side, 0, -math.sqrt(1 - side * side))
	end
end
