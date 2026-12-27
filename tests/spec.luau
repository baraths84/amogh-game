-- Plays through step 1 with the real scripts. SOURCES and MAP come from run.py.
local passed = 0
local function check(name, ok)
	if not ok then error("FAILED: " .. name, 0) end
	passed += 1
	print("ok  " .. name)
end
local function near(a, b, tolerance) return math.abs(a - b) <= tolerance end

local function newServer(records, options)
	options = options or {}
	local services = {}
	local game = Instance.new("DataModel")
	game.PlaceId = options.placeId or 1
	game.JobId = options.job or "job1"
	local closers = {}
	function methods:BindToClose(f) table.insert(closers, f) end
	function methods:GetService(name)
		services[name] = services[name] or Instance.new(name, name)
		return services[name]
	end
	function methods:IsStudio() return false end
	function methods:GetPlayers() return self:GetChildren() end
	function methods:GetDataStore()
		return { UpdateAsync = function(_, key, transform)
			if options.outage then error("data store is down") end
			local value = transform(records[key])
			if value ~= nil then records[key] = value end
		end }
	end
	function methods:Create(target, _, goal)
		local tween = Instance.new("Tween")
		function methods:Play() tween.Completed:Fire() end
		return tween
	end
	local storage, workspace, players = game:GetService("ReplicatedStorage"), game:GetService("Workspace"), game:GetService("Players")
	workspace.CurrentCamera = Instance.new("Camera")
	workspace.CurrentCamera.CFrame = CFrame.new(0, 0, 0)
	workspace.CurrentCamera.ViewportSize = Vector2.new(1280, 720)
	local map = Instance.new("Folder", "Map")
	map.Parent = workspace
	for folderName, parts in MAP do
		local folder = Instance.new("Folder", folderName)
		folder.Parent = map
		for _, p in parts do
			local new = Instance.new("Part", p[1])
			new.Position, new.Size = Vector3.new(p[2], p[3], p[4]), Vector3.new(p[5], p[6], p[7])
			new.Parent = folder
		end
	end
	local cache = {}
	local function require(module)
		if not cache[module] then cache[module] = { SOURCES[module.source](module, game, require) } end
		return cache[module][1]
	end
	local function script(name, source, parent)
		local new = Instance.new("ModuleScript", name)
		new.source = source
		new.Parent = parent
		return new
	end
	local shared = Instance.new("Folder", "Shared")
	shared.Parent = storage
	for _, name in { "Config", "Stats", "Zones", "Poses" } do script(name, "shared/" .. name, shared) end
	local server = script("Server", "server/init", game)
	for _, name in { "Saves", "SaveCodec", "Overhead" } do script(name, "server/" .. name, server) end
	task.spawn(function() require(server) end)

	local self = { players = players, shared = function(name) return require(shared:FindFirstChild(name)) end }
	function self.join(userId, x, z)
		local player = Instance.new("Player", "P" .. userId)
		player.UserId, player.DisplayName = userId, "Tester"
		Instance.new("PlayerGui", "PlayerGui").Parent = player
		local character = Instance.new("Model", "Character")
		for _, name in { "Head", "HumanoidRootPart" } do Instance.new("Part", name).Parent = character end
		local humanoid = Instance.new("Humanoid")
		humanoid.Health, humanoid.MoveDirection, humanoid.Parent = 100, Vector3.zero, character
		humanoid.HipHeight = 2
		character.HumanoidRootPart.Position = Vector3.new(x, 3, z)
		character.HumanoidRootPart.Size = Vector3.new(2, 2, 1)
		character.HumanoidRootPart.CFrame = CFrame.new(0, 0, 0)
		character.HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
		for _, name in { "Root", "Waist", "Neck", "LeftHip", "RightHip", "LeftKnee", "RightKnee", "LeftAnkle", "RightAnkle",
			"LeftShoulder", "RightShoulder", "LeftElbow", "RightElbow", "LeftWrist", "RightWrist" } do
			local joint = Instance.new("Motor6D", name)
			joint.Transform, joint.Parent = CFrame.new(0, 0, 0), character
		end
		player.Character, player.Parent = character, players
		for _, r in storage.Remotes:GetChildren() do r.localPlayer = player end
		players.PlayerAdded:Fire(player)
		return player, character.HumanoidRootPart, humanoid
	end
	function self.leave(player) players.PlayerRemoving:Fire(player); player.Parent = nil end
	function self.close() for _, f in closers do task.spawn(f) end end
	function self.frames(count)
		for _ = 1, count do
			advance(1 / 60)
			game:GetService("RunService").PreSimulation:Fire(1 / 60)
		end
	end
	self.workspace = workspace
	function self.fire(player, name, ...) storage.Remotes:FindFirstChild(name).OnServerEvent:Fire(player, ...) end
	function self.client(player)
		players.LocalPlayer = player
		local client = script("Client", "client/init", game)
		script("Hud", "client/Hud", client)
		script("Meditation", "client/Meditation", client)
		game:GetService("UserInputService").TouchEnabled = options.touch or false
		task.spawn(function() require(client) end)
		return player.PlayerGui.Hud, game:GetService("UserInputService")
	end
	return self
end
local function zoneCenter(kind)
	for _, z in MAP.Zones do if z[1] == kind then return z[2], z[4] end end
end

-- Maths
do
	local Stats = newServer({}).shared("Stats")
	check("multiplier compounds by 1.5x", Stats.multiplier(0) == 1 and Stats.multiplier(2) == 2.25)
	check("rebirth need grows", Stats.rebirthNeed(0) == 400 and Stats.rebirthNeed(1) == 640)
	check("both stats needed to rebirth", not Stats.canRebirth(1000, 399, 0) and Stats.canRebirth(400, 400, 0))
	check("numbers shorten", Stats.format(950.9) == "950" and Stats.format(1000) == "1K" and Stats.format(1234) == "1.23K"
		and Stats.format(100000) == "100K" and Stats.format(5.6e6) == "5.6M")
	check("aura tiers", Stats.auraTier(24).name == "No Aura" and Stats.auraTier(25).name == "Spark" and Stats.auraTier(1e9).name == "Legend")
end

-- A full session, on the server and the player's screen
local records = {}
do
	local server = newServer(records)
	local sx, sz = zoneCenter("Strength")
	local player, root, humanoid = server.join(7, 0, 0)
	local hud, input = server.client(player)
	advance(1)
	check("player loads", player:GetAttribute("Loaded") == true and player:GetAttribute("Strength") == 0)

	input.InputBegan:Fire({ UserInputType = "UserInputType.MouseButton1" }, false)
	advance(5)
	check("no strength outside the yard", player:GetAttribute("Strength") == 0 and hud.Train.Visible == false)

	root.Position = Vector3.new(sx, 3, sz)
	advance(10)
	check("holding click trains about 4 per second", near(player:GetAttribute("Strength"), 40, 4))
	check("screen shows strength and TRAIN button", hud.Train.Visible and string.find(hud.Bottom.Strength.Text.Text, "Strength  %d+") ~= nil)
	input.InputEnded:Fire({ UserInputType = "UserInputType.MouseButton1" })
	local before = player:GetAttribute("Strength")
	advance(5)
	check("letting go stops training", player:GetAttribute("Strength") == before)
	for _ = 1, 500 do server.fire(player, "Rep") end
	check("spam clicking is capped", player:GetAttribute("Strength") - before <= 5)

	local tx, tz = zoneCenter("Stamina")
	root.Position = Vector3.new(tx, 3, tz)
	advance(1)
	before = player:GetAttribute("Stamina")
	advance(5)
	check("standing on the track gives nothing", player:GetAttribute("Stamina") == before)
	local function run(seconds, speed)
		humanoid.MoveDirection = Vector3.new(1, 0, 0)
		for i = 1, seconds * 10 do
			local side = if i // 20 % 2 == 0 then 1 else -1
			root.Position += Vector3.new(side * speed / 10, 0, 0)
			advance(0.1)
		end
		humanoid.MoveDirection = Vector3.zero
	end
	run(10, 16)
	check("running trains stamina", player:GetAttribute("Stamina") > 15)

	input.InputBegan:Fire({ KeyCode = "KeyCode.LeftShift" }, false)
	humanoid.MoveDirection = Vector3.new(1, 0, 0)
	advance(1)
	check("shift sprints and drains energy", humanoid.WalkSpeed == 26 and player:GetAttribute("Energy") < player:GetAttribute("MaxEnergy"))
	advance(9)
	local lowest = player:GetAttribute("Energy")
	input.InputEnded:Fire({ KeyCode = "KeyCode.LeftShift" })
	advance(12)
	check("energy recovers", humanoid.WalkSpeed == 16 and player:GetAttribute("Energy") > lowest)

	local ax, az = zoneCenter("Aura")
	root.Position = Vector3.new(ax, 3, az)
	local start = player:GetAttribute("Aura")
	advance(60)
	check("the plaza gives 2 aura a second", near(player:GetAttribute("Aura") - start, 118, 4))
	local tag = player.Character.Head.NameTag
	check("nametag shows name and aura", tag.PlayerName.Text == "Tester" and string.find(tag.Aura.Text, "Glow") ~= nil)
	check("aura text glows", tag.LightInfluence == 0 and tag.AuraGlow.GlowStroke.Color ~= nil)
	check("aura particles", player.Character.HumanoidRootPart.AuraParticles.Rate > 0)

	server.fire(player, "Rebirth")
	check("can't rebirth early", player:GetAttribute("Rebirths") == 0)
	root.Position = Vector3.new(sx, 3, sz)
	input.InputBegan:Fire({ UserInputType = "UserInputType.MouseButton1" }, false)
	advance(120)
	root.Position = Vector3.new(tx, 3, tz)
	run(150, 16)
	local aura = player:GetAttribute("Aura")
	SHOT = hud
	hud.Rebirth.Button.Activated:Fire()
	check("rebirth asks to confirm", player:GetAttribute("Rebirths") == 0 and hud.Rebirth.Button.Text == "TAP AGAIN")
	hud.Rebirth.Button.Activated:Fire()
	check("rebirth resets stats and keeps aura", player:GetAttribute("Rebirths") == 1 and player:GetAttribute("Strength") == 0
		and player:GetAttribute("Stamina") == 0 and player:GetAttribute("Aura") == aura)
	root.Position = Vector3.new(sx, 3, sz)
	advance(10)
	check("training is 1.5x after rebirth", near(player:GetAttribute("Strength"), 60, 6))
	SAVED = player:GetAttribute("Strength")
	server.leave(player)
	check("leaving saves and unlocks", records.player_7.data.strength == SAVED and records.player_7.lock == nil)
end

-- Meditation
do
	local server = newServer({})
	local player, root, humanoid = server.join(20, 0, 0)
	local hud, input = server.client(player)
	server.frames(240)
	local world = server.workspace
	check("standing still anywhere meditates and earns aura", player:GetAttribute("Meditating") and player:GetAttribute("Aura") > 1)
	check("sits down without aura", world.Meditation ~= nil and player.Character.Root.Transform.Position.Y < -1)
	root.Position = Vector3.new(20, 3, 0)
	humanoid.MoveDirection = Vector3.new(1, 0, 0)
	server.frames(30)
	check("moving stops it", world.Meditation == nil and not player:GetAttribute("Meditating"))
	humanoid.MoveDirection = Vector3.zero

	local sx, sz = zoneCenter("Strength")
	root.Position = Vector3.new(sx, 3, sz)
	input.InputBegan:Fire({ UserInputType = "UserInputType.MouseButton1" }, false)
	server.frames(240)
	check("working out is not meditating", world.Meditation == nil and not player:GetAttribute("Meditating"))
	input.InputEnded:Fire({ UserInputType = "UserInputType.MouseButton1" })
	server.frames(240)
	check("resting after a workout meditates", world.Meditation ~= nil)

	local last = -100
	for _, tier in server.shared("Config").AuraTiers do
		player:SetAttribute("Aura", tier.min)
		if tier.min > 0 then
			check(tier.name .. " is announced", string.find(hud.Notice.Text, string.upper(tier.name)) ~= nil)
		end
		server.frames(60)
		player:SetAttribute("Aura", tier.min)
		server.frames(1)
		local height = player.Character.Root.Transform.Position.Y
		local orbs = 0
		for _, item in world.Meditation:GetChildren() do if item.Name == "Orb" then orbs += 1 end end
		check(tier.name .. " meditation floats higher than the last", height > last and orbs == tier.meditation.orbs)
		last = height + 0.3 -- more than the gentle bobbing
	end
end

-- Saving
do
	local a, b = newServer(records, { job = "a" }), nil
	local onA = a.join(7, 0, 0)
	check("progress comes back", onA:GetAttribute("Strength") == SAVED and onA:GetAttribute("Rebirths") == 1)
	check("a live server holds the save", records.player_7.lock.job == "a")

	b = newServer(records, { job = "b" })
	local onB = b.join(7, 0, 0)
	advance(4)
	check("a second server waits for the first", not onB:GetAttribute("Loaded"))
end
do
	local store = {}
	local down = newServer(store, { outage = true })
	local player = down.join(8, 0, 0)
	advance(20)
	down.leave(player)
	check("an outage still lets you play and never overwrites", player:GetAttribute("Loaded") and next(store) == nil)

	local unpublished = newServer(store, { placeId = 0 })
	check("works before publishing", unpublished.join(9, 0, 0):GetAttribute("Loaded"))

	local closing = newServer(store)
	closing.join(10, 0, 0)
	closing.close()
	advance(1)
	check("shutting down saves everyone", store.player_10 ~= nil and store.player_10.lock == nil)
end
print(passed .. " checks passed")
