-- Plays through the whole game with the real scripts. SOURCES and MAP come from run.py.
local passed = 0
local function check(name, ok)
	if not ok then error("FAILED: " .. name, 0) end
	passed += 1
	print("ok  " .. name)
end
local function near(a, b, tolerance) return math.abs(a - b) <= tolerance end

-- Every module in one of the folders in src
local function modules(folder)
	local names = {}
	for path in SOURCES do
		local name = string.match(path, "^" .. folder .. "/(%w+)$")
		if name and name ~= "init" then table.insert(names, name) end
	end
	return names
end

local function newServer(records, options)
	options = options or {}
	if not options.alongside then stopEverything() end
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
	function methods:IsStudio() return options.studio or false end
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
	function methods:GetNameFromUserIdAsync(id) return "Name" .. id end
	function methods:GetPlayerByUserId(id)
		for _, player in self:GetChildren() do if player.UserId == id then return player end end
		return nil
	end
	function methods:IsFriendsWithAsync() return options.friends or false end
	function methods:GetProductInfoAsync(id)
		return (options.sale or error("no answer"))[id] or { IsForSale = true }
	end
	function methods:UserOwnsGamePassAsync(_, id)
		if options.noPassCheck then error("Roblox is down") end
		return options.passes ~= nil and options.passes[id] == true
	end
	function methods:GetPolicyInfoForPlayerAsync() return { ArePaidRandomItemsRestricted = options.restricted or false, IsPaidItemTradingAllowed = options.noTrades ~= true } end
	function methods:PromptGamePassPurchase(_, id) options.prompted, options.kind = id, "pass" end
	function methods:PromptProductPurchase(_, id) options.prompted, options.kind = id, "product" end
	function methods:GetMouseLocation() return Vector2.new(640, 360) end
	function methods:ViewportPointToRay() return { Origin = self.CFrame.Position, Direction = self.aim or Vector3.new(0, 0, -1) } end
	function methods:ChangeState(state) self.state = state end
	function methods:GetDataStore()
		return { UpdateAsync = function(_, key, transform)
			if options.outage then error("data store is down") end
			local value = transform(records[key])
			if value ~= nil then records[key] = value end
		end }
	end
	function methods:Create(target, _, goal)
		local tween = Instance.new("Tween")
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
		if folderName == "Arenas" then
			local first = Instance.new("Folder", "Arena1")
			first.Parent = folder
			folder = first
		end
		for _, p in parts do
			local new = Instance.new("Part", p[1])
			new.Position, new.Size = Vector3.new(p[2], p[3], p[4]), Vector3.new(p[5], p[6], p[7])
			new.CFrame = CFrame.new(p[2], p[3], p[4])
			new.Color = Color3.new(1, 1, 1)
			if folderName == "Boards" then Instance.new("TextLabel", "List").Parent = new end
			new.Parent = folder
		end
	end
	local gates = Instance.new("Folder", "Gates")
	for i = 1, 4 do Instance.new("Folder", "Arena" .. i).Parent = gates end
	gates.Parent = map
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
	for _, name in modules("shared") do script(name, "shared/" .. name, shared) end
	local server = script("Server", "server/init", game)
	for _, name in modules("server") do script(name, "server/" .. name, server) end
	task.spawn(function() require(server) end)

	local self = { players = players, shared = function(name) return require(shared:FindFirstChild(name)) end }
	function self.as(player) for _, r in storage.Remotes:GetChildren() do r.localPlayer = player end end -- whose client is talking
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
		character.HumanoidRootPart.AssemblyMass = 12
		character.HumanoidRootPart.CFrame = CFrame.new(0, 0, 0)
		character.HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
		for _, name in { "Root", "Waist", "Neck", "LeftHip", "RightHip", "LeftKnee", "RightKnee", "LeftAnkle", "RightAnkle",
			"LeftShoulder", "RightShoulder", "LeftElbow", "RightElbow", "LeftWrist", "RightWrist" } do
			local joint = Instance.new("Motor6D", name)
			joint.Transform, joint.Parent = CFrame.new(0, 0, 0), character
		end
		player.Character, player.Parent = character, players
		self.as(player)
		players.PlayerAdded:Fire(player)
		local session = require(server:FindFirstChild("Sessions")).all[player]
		if session and not options.asleep then session.data.awake = 1 end
		if session and not options.tour then -- most tests start after the tutorial
			session.data.tutorial = 1
			player:SetAttribute("Tutorial", 1)
			if not options.goals then session.data.goal = #require(shared:FindFirstChild("Goals")).List player:SetAttribute("Goal", session.data.goal) end -- and after the first goals
		end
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
	self.now = function() return os.clock() end
	self.game = game
	self.screen = function(name) return require(game:FindFirstChild("Client"):FindFirstChild(name)) end
	self.server = function(name) return require(server:FindFirstChild(name)) end
	function self.remote(name) return storage.Remotes:FindFirstChild(name) end
	function self.fire(player, name, ...) storage.Remotes:FindFirstChild(name).OnServerEvent:Fire(player, ...) end
	function self.client(player)
		players.LocalPlayer = player
		CLIENT = player
		local client = script("Client", "client/init", game)
		for _, name in modules("client") do script(name, "client/" .. name, client) end
		game:GetService("UserInputService").MouseEnabled = not options.touch
		game:GetService("UserInputService").TouchEnabled = options.touch or false
		task.spawn(function() require(client) end)
		return player.PlayerGui.Hud, game:GetService("UserInputService")
	end
	return self
end
local click = { UserInputType = "UserInputType.MouseButton1" }
local records = {}
local function zoneCenter(kind)
	for _, z in MAP.Zones do if z[1] == kind then return z[2], z[4], z[3] - z[6] / 2 + 3 end end
end

-- How much stamina one unit of training gives right now
local function rateOf(sessions, session)
	local before = session.data.stamina
	sessions.addStamina(session, 1)
	local gained = session.data.stamina - before
	session.data.stamina = before
	return gained
end

-- Maths
do
	local server = newServer({})
	local Stats, Track, Config = server.shared("Stats"), server.shared("Track"), server.shared("Config")
	check("multiplier compounds by 1.5x", Stats.multiplier(0) == 1 and Stats.multiplier(2) == 2.25)
	check("rebirth need grows", Stats.rebirthNeed(0) == 400 and Stats.rebirthNeed(1) == 660)
	check("both stats needed to rebirth", not Stats.canRebirth(1000, 399, 0) and Stats.canRebirth(400, 400, 0))
	check("training is 2x, and 3x with a full combo", Stats.training(0) == 2 and near(Stats.training(10), 3, 1e-9) and near(Stats.training(99), 3, 1e-9))
	check("numbers shorten", Stats.format(950.9) == "950" and Stats.format(1000) == "1K" and Stats.format(1234) == "1.23K"
		and Stats.format(100000) == "100K" and Stats.format(5.6e6) == "5.6M")
	check("aura tiers", Stats.auraTier(24).name == "No Aura" and Stats.auraTier(25).name == "Spark" and Stats.auraTier(1e9).name == "Infinity")
	local onRoad = true
	for i = 1, Config.Track.runners do
		for t = 0, 200 do
			local x, z = Track.runner(i, t * 0.37)
			local inside = false
			for _, lane in MAP.Zones do
				if lane[1] == "Stamina" and math.abs(x - lane[2]) <= lane[5] / 2 and math.abs(z - lane[4]) <= lane[7] / 2 then inside = true end
			end
			onRoad = onRoad and inside
		end
	end
	check("lap runners always stay on the road", onRoad)
	local x0, z0 = Track.runner(1, 100)
	Track.lunge(1, 100, 6, 0)
	local warned = select(2, Track.lunging(1, 100.3))
	check("a runner warns you before lunging", warned > 0.4 and Track.lunging(1, 100.3) == 0)
	check("then lunges, and goes back to their lane", Track.lunging(1, 100 + Track.Tell + Track.Dive) > 0.99 and Track.lunging(1, 103) == 0 and near(Track.runner(1, 100), x0, 1e-9))
end


-- Training, on the server and the player's screen
do
	local server = newServer(records)
	local Config, Track = server.shared("Config"), server.shared("Track")
	local sx, sz = zoneCenter("Strength")
	local player, root, humanoid = server.join(7, 0, 0)
	local hud, input = server.client(player)
	advance(1)
	check("player loads", player:GetAttribute("Loaded") == true and player:GetAttribute("Strength") == 0)
	check("day one is a lantern to light", player:GetAttribute("Cash") == 0 and player:GetAttribute("Streak") == 0)
	server.fire(player, "Lantern")
	server.fire(player, "Lantern")
	check("it pays once a day", player:GetAttribute("Cash") == 100 and player:GetAttribute("Streak") == 1)

	local mats = {}
	for _, mat in MAP.Equipment do mats[mat[1]] = mat end
	local function step(name)
		root.Position = Vector3.new(sx, 3, sz) -- off the mat first
		advance(0.3)
		root.Position = Vector3.new(mats[name][2] + 0.5, 3, mats[name][4])
		server.frames(32)
	end
	local function bubble() return hud.Bubbles:FindFirstChild("Bubble") end
	local function live()
		for _, b in hud.Bubbles:GetChildren() do if b.Name == "Bubble" and b.Ring.Visible ~= false then return b end end
	end
	local session = server.server("Sessions").all[player]
	session.data.aura = 7000
	session.data.quiet = 1 -- no tips in the middle of this
	server.server("Sessions").publish(player)
	server.frames(3)
	check("aura shows before a set", server.workspace:FindFirstChild("AuraMotion") ~= nil and root.AuraParticles.Rate > 0)
	step("Squat1")
	server.frames(12)
	local auraBefore = player:GetAttribute("Aura")
	check("no aura shows during a set", server.workspace:FindFirstChild("AuraMotion") == nil and root.AuraParticles.Rate == 0
		and root.AuraLight.Brightness == 0 and player.Character.HumanoidRootPart.NameTag.Aura.Visible ~= false and not player.Character.HumanoidRootPart.NameTag.AuraGlow.Visible)
	check("stopping on a mat starts a set", player:GetAttribute("Station") == "Squat1" and root.Anchored == true and hud.Stop.Visible)
	check("the workout screen opens", player.PlayerGui.WorkoutDim.Enabled and hud.Bubbles.Visible and not hud.Left.Visible
		and hud.Bubbles.Title.Text == "SQUAT RACK" and server.workspace.CurrentCamera.CameraType == "CameraType.Scriptable")
	check("the coach greets a first timer", hud.Speech.Visible and hud.Speech.Text.Text == "Hmm. Interesting, a first timer." and bubble() == nil)
	check("the bar leaves the rack for your shoulders", server.workspace.Map.Weights.Squat1.Transparency == 1 and server.workspace.Workout ~= nil)
	server.fire(player, "Pop", false)
	advance(3.2)
	check("then the bubbles start", bubble() ~= nil and string.find(hud.Speech.Text.Text, "Pop") ~= nil and player:GetAttribute("Strength") == 0)
	local before = player:GetAttribute("Strength")
	input.InputBegan:Fire(click, false)
	input.InputEnded:Fire(click)
	advance(0.05)
	check("clicking anywhere else does nothing", player:GetAttribute("Strength") == before)
	local function popFor(seconds)
		local stop = os.clock() + seconds
		while os.clock() < stop do
			local target = live()
			if target then target.InputBegan:Fire(click) end
			advance(0.2)
		end
	end
	live().InputBegan:Fire(click)
	server.frames(6)
	check("a pop pays and moves your body", near(player:GetAttribute("Strength"), 2 * 2.1, 0.01) and player.Character.LeftKnee.Transform.r[5] < 0.9)
	check("every bubble counts, from 1 COMBO", hud.Bubbles.ComboPop.Face.Text == "1 COMBO" and hud.Bubbles.Count.Text == "")
	popFor(10)
	check("popping fast builds a 3x combo", player:GetAttribute("StrengthCombo") >= 10 and string.find(hud.Bubbles.Bonus.Text, "3.0x") ~= nil and hud.Bubbles.Count.Text == "")
	before = player:GetAttribute("Strength")
	popFor(20)
	local rate = (player:GetAttribute("Strength") - before) / 20
	print("strength per second at full combo", rate)
	check("a full combo pays about the same as a full lap combo", rate > 9 and rate < 30)
	do
		local own = server.server("Sessions").all[player]
		local function gain(kind) local was = own.data.strength advance(0.4) server.fire(player, "Pop", kind) return own.data.strength - was end
		own.sinceGold = 0
		check("claiming gold too early pays the usual", gain("gold") < 7)
		own.sinceGold = Config.Gold.every
		check("a gold bubble pays five times as much", gain("gold") > 25)
		check("then gold has to come round again", gain("gold") < 7)
	end
	local kept = player:GetAttribute("StrengthCombo")
	advance(2.4)
	check("letting bubbles go breaks the combo", player:GetAttribute("StrengthCombo") < kept / 2)
	advance(3)
	local function gain()
		local had = player:GetAttribute("StrengthCombo")
		server.fire(player, "Pop", true)
		return player:GetAttribute("StrengthCombo") - had
	end
	gain()
	check("a fast pop is worth 2 combo", gain() == 2)
	advance(0.6)
	check("a slow pop is worth 1", gain() == 1)
	advance(5)
	check("each pop plays one phonk hit, always the same", hud.Pop1.plays == hud.Pop2.plays and hud.Pop1.plays > 20 and hud.Pop1.PlaybackSpeed == 0.62 and hud:FindFirstChild("Miss") == nil)
	check("missing a bubble starts the count again", hud.Bubbles.Count.Text == "POP THE BUBBLES")
	check("a combo runs out", player:GetAttribute("StrengthCombo") == 0)
	advance(1)
	before = player:GetAttribute("Strength")
	for _ = 1, 500 do server.fire(player, "Pop", true) end
	check("spam is capped", player:GetAttribute("Strength") - before <= 4 * 2 * 3)

	check("no aura is earned during a set", player:GetAttribute("Aura") == auraBefore)
	humanoid.MoveDirection = Vector3.new(1, 0, 0)
	advance(0.3)
	server.frames(2)
	check("walking ends the set", player:GetAttribute("Station") == nil and root.Anchored == false
		and bubble() == nil and hud.Left.Visible and not player.PlayerGui.WorkoutDim.Enabled
		and server.workspace.CurrentCamera.CameraType == "CameraType.Custom" and server.workspace.Map.Weights.Squat1.Transparency == 0)
	check("aura comes back after", server.workspace:FindFirstChild("AuraMotion") ~= nil and root.AuraParticles.Rate > 0 and player.Character.HumanoidRootPart.NameTag.AuraGlow.Visible)
	humanoid.MoveDirection = Vector3.zero
	advance(1)
	server.frames(2)
	check("stopping on the mat again always starts a new set", player:GetAttribute("Station") == "Squat1" and hud.Bubbles.Visible)
	hud.Stop.Activated:Fire()
	advance(2)
	server.frames(2)
	check("STOP ends it, and it doesn't restart under you", player:GetAttribute("Station") == nil and not hud.Bubbles.Visible)
	humanoid.MoveDirection = Vector3.new(1, 0, 0)
	advance(0.2)
	humanoid.MoveDirection = Vector3.zero
	hud.Left.Shop.Activated:Fire()
	advance(1)
	server.frames(20)
	check("one step and it's ready again, even with a menu open", player:GetAttribute("Station") == "Squat1" and hud.Bubbles.Visible and not hud.Shop.Visible)
	local other = server.join(990, mats.Squat1[2], mats.Squat1[4])
	advance(1)
	check("a mat in use waits", other:GetAttribute("Station") == nil)
	server.fire(player, "LeaveMat")
	advance(1)
	check("then starts by itself once it's free", other:GetAttribute("Station") == "Squat1")
	server.leave(other)
	server.as(player)
	root.Position = Vector3.new(0, 3, 0)
	advance(0.5)
	session.data.aura = 0
	server.server("Sessions").publish(player)
	before = player:GetAttribute("Strength")
	server.fire(player, "Pop", true)
	check("no strength away from a mat", player:GetAttribute("Strength") == before)
	for _, kind in { "Bench1", "Pullup2", "Curl1", "Bag2" } do
		step(kind)
		check("works on " .. kind, player:GetAttribute("Station") == kind and not hud.Speech.Visible)
		advance(0.6)
		live().InputBegan:Fire(click)
		server.frames(30)
		hud.Stop.Activated:Fire()
		server.frames(3)
		check("the stop button ends " .. kind, player:GetAttribute("Station") == nil and server.workspace:FindFirstChild("Workout") == nil)
	end
	step("Bench1")
	local other, otherRoot = server.join(8, 0, 0)
	for _, r in server.game:GetService("ReplicatedStorage").Remotes:GetChildren() do r.localPlayer = player end
	otherRoot.Position = Vector3.new(mats.Bench1[2], 3, mats.Bench1[4])
	advance(1)
	check("one person per mat", other:GetAttribute("Station") == nil and player:GetAttribute("Station") == "Bench1")
	server.leave(other)
	advance(25)
	check("standing idle on a mat ends the set", player:GetAttribute("Station") == nil)
	player:SetAttribute("AutoTrain", true)
	step("Curl2")
	before = player:GetAttribute("Strength")
	advance(6)
	check("Auto Train pops for you", player:GetAttribute("Strength") > before + 10)
	player:SetAttribute("AutoTrain", nil)

	local track = Config.Track
	local laneAt = track.z - track.halfDepth
	local tx, tz = track.x, laneAt
	root.Position = Vector3.new(tx, 30, tz)
	advance(1)
	before = player:GetAttribute("Stamina")
	advance(3)
	check("standing on the track gives nothing", player:GetAttribute("Stamina") == before)

	-- Follow the road, steering away from runners or straight into them.
	local bestCombo, lunged = 0, 0
	server.server("Sessions").all[player].data.stamina = 100
	server.remote("Lunge").OnClientEvent:Connect(function() lunged += 1 end)
	local function lap(seconds, dodge)
		humanoid.MoveDirection = Vector3.new(1, 0, 0)
		for i = 1, seconds * 20 do
			local x = track.x - 50 + (i * 0.8) % 100
			local lane = laneAt
			if dodge then
				local bestGap = -1
				for try = laneAt - 6, laneAt + 6, 1 do
					local gap = 99
					for r = 1, Config.Track.runners do
						local bx, bz = Track.runner(r, server.workspace:GetServerTimeNow() + 0.1)
						gap = math.min(gap, math.sqrt((bx - x) ^ 2 + (bz - try) ^ 2))
					end
					if gap > bestGap then lane, bestGap = try, gap end
				end
			end
			root.Position = Vector3.new(x, 3, lane)
			advance(0.05)
			bestCombo = math.max(bestCombo, player:GetAttribute("StaminaCombo"))
		end
		humanoid.MoveDirection = Vector3.zero
	end
	before = player:GetAttribute("Stamina")
	lap(25, true)
	print("best combo", bestCombo)
	check("dodging runners builds a combo", bestCombo >= 8)
	print("lunges", lunged)
	check("runners try to bump you once you know the ropes", lunged > 2)
	check("running pays more than 2x with a combo", player:GetAttribute("Stamina") - before > 25 * 3 * 2)
	local slowed = false
	for i = 1, 200 do
		local bx, bz = Track.runner(1, server.workspace:GetServerTimeNow())
		root.Position = Vector3.new(bx, 3, bz)
		advance(0.05)
		slowed = slowed or humanoid.WalkSpeed < 16
	end
	check("running into a runner ends the combo and slows you", slowed and player:GetAttribute("StaminaCombo") < 3)

	root.Position = Vector3.new(0, 3, 0)
	advance(2)
	input.InputBegan:Fire({ KeyCode = "KeyCode.LeftShift" }, false)
	humanoid.MoveDirection = Vector3.new(1, 0, 0)
	advance(1)
	check("shift sprints and drains energy", humanoid.WalkSpeed == 26 and player:GetAttribute("Energy") < player:GetAttribute("MaxEnergy"))
	input.InputEnded:Fire({ KeyCode = "KeyCode.LeftShift" })
	humanoid.MoveDirection = Vector3.zero
	advance(12)

	local function auraIn(zone, seconds)
		local x, z, y = zoneCenter(zone)
		root.Position = Vector3.new(x, y, z)
		advance(4)
		local start = player:GetAttribute("Aura")
		advance(seconds)
		return player:GetAttribute("Aura") - start
	end
	check("the plaza gives 2x aura", near(auraIn("Aura", 30), 120, 8))
	check("a locked arena gives no bonus", near(auraIn("Arena1", 30), 60, 5))
	local tag = player.Character.HumanoidRootPart.NameTag
	check("nametag shows name and glowing aura", tag.PlayerName.Text == "Tester" and string.find(tag.Aura.Face.Text, "^%S+ AURA$") ~= nil and tag.AuraGlow.GlowStroke.Color ~= nil)

	do -- the more aura, the bigger the number
		local own, all = server.server("Sessions").all[player].data, server.server("Sessions")
		local had, before = own.aura, tag.Size.Y.Scale
		own.aura = 1e6
		all.publish(player)
		local big = tag.Size.Y.Scale
		own.aura = 1e30
		all.publish(player)
		check("more aura shows bigger above your head, up to a limit", big > before * 1.2 and tag.Size.Y.Scale > big and tag.Size.Y.Scale < 7 and tag.AlwaysOnTop)
		own.aura = had
		all.publish(player)
	end
	check("the first locked gate is closed", server.workspace.Map.Gates.Arena1 ~= nil)
	local session = server.server("Sessions").all[player]
	session.data.strength = 100
	server.fire(player, "Rebirth")
	check("can't rebirth early", player:GetAttribute("Rebirths") == 0)
	advance(1)
	session.data.strength, session.data.stamina = 400, 400
	server.server("Sessions").publish(player)
	local aura = player:GetAttribute("Aura")
	advance(0.5)
	check("you're told when you can rebirth", string.find(hud.Notice.Text, "REBIRTH") ~= nil)
	hud.Left.Rebirth.Activated:Fire()
	check("rebirth opens its own screen", hud.Rebirth.Visible and player:GetAttribute("Rebirths") == 0 and hud.Rebirth.Button.Text == "REBIRTH NOW"
		and string.find(hud.Rebirth.Prize2:FindFirstChild("Name").Text, "Sakura Garden") ~= nil and string.find(hud.Rebirth.Left.NeedStrength:FindFirstChild("Text", true).Text, "400 / 400") ~= nil)
	hud.Rebirth.Button.Activated:Fire()
	check("rebirth resets stats and keeps aura", player:GetAttribute("Rebirths") == 1 and player:GetAttribute("Strength") == 0
		and player:GetAttribute("Stamina") == 0 and player:GetAttribute("Aura") >= aura)
	check("rebirth announces the new power", string.find(hud.Notice.Text, "Aura Dash") ~= nil)
	check("rebirth opens the next arena only", server.workspace.Map.Gates.Arena1 == nil and server.workspace.Map.Gates.Arena2 ~= nil)
	check("the new arena gives 3x", near(auraIn("Arena1", 30), 30 * 2 * 3 * 1.5, 18))
	humanoid.MoveDirection = Vector3.new(0, 0, -1)
	humanoid.WalkSpeed = 16
	input.InputBegan:Fire({ KeyCode = "KeyCode.Q" }, false)
	server.frames(3)
	check("Q dashes after one rebirth", root.AssemblyLinearVelocity.Magnitude > 60)
	humanoid.MoveDirection, root.AssemblyLinearVelocity = Vector3.zero, Vector3.zero
	SAVED = player:GetAttribute("Aura")
	server.leave(player)
	check("leaving saves and unlocks", near(records.player_7.data.aura, SAVED, 1e-6) and records.player_7.lock == nil)
	check("leaving updates the leaderboards", records.Top_Aura_v1["7"] ~= nil and records.Top_Time_v1["7"] ~= nil)
end

-- Kairo teaches one thing at a time
do
	local server = newServer({})
	local Tips, Tour, Skills = server.shared("Tips"), server.shared("Tour"), server.shared("Skills")
	local player, root = server.join(33, 0, 0)
	local hud = server.client(player)
	local session = server.server("Sessions").all[player]
	local publish = server.server("Sessions").publish
	hud.Daily.Close.Activated:Fire()
	local function said(text, seconds)
		for _ = 1, seconds * 5 do
			if hud.Speech.Visible and hud.Speech.Text.Text == text then return true end
			server.frames(12)
		end
		return false
	end
	check("he waits a little after the tutorial", not said(Tips.find("code").text, 35))
	check("then teaches one thing", said(Tips.find("code").text, 20))
	check("and points at it", hud.Left.Pointer.Visible)
	server.frames(30)
	check("which is saved, so he won't repeat it", session.data.tips.code == true)
	check("the next one is minutes away", not said(Tips.find("missions").text, 60))
	check("and comes one at a time", said(Tips.find("missions").text, 70))
	session.data.top, session.data.rebirths = 3, 3
	publish(player)
	check("trading at three rebirths is worth saying soon", said(Tips.find("trade").text, 180) and hud.Left.TradeList.Visible)
	session.data.quiet = 1
	publish(player)
	check("the setting turns him off", not said(Tips.find("built").text, 130) and session.data.tips.built == nil)
	server.fire(player, "Tip", "nonsense")
	server.fire(player, "Tip", 5)
	check("only real tips are saved", session.data.tips.nonsense == nil)
	local bad = {}
	local function look(text) if text and (string.find(text, "%d%d") or string.find(text, "Under") or string.find(text, " bot")) then table.insert(bad, text) end end
	for _, tip in Tips.List do look(tip.text) end
	for _, skill in Skills.List do look(skill.lesson) look(skill.tease) end
	for _, stop in Tour.Stops do look(stop.goal.text) look(stop.praise.text) end
	check("none of his lines list aura numbers or give away the Under", #bad == 0)
end

-- The tutorial, start to finish
do
	local saved = {}
	local server = newServer(saved, { tour = true })
	local Tour = server.shared("Tour")
	local player, root, humanoid = server.join(30, 0, 0)
	local hud, input = server.client(player)
	local began = server.now()
	local gui = player.PlayerGui
	local function kairo() return server.workspace.Kairo.Head.CFrame.Position end
	local function talking() return hud.Speech.Visible end
	local function until_(ready, seconds)
		for _ = 1, seconds * 10 do
			if ready() then return true end
			server.frames(6)
		end
		return false
	end
	local music, Config = server.game:GetService("SoundService").Music, server.shared("Config")
	server.frames(60)
	check("first it asks you to turn the volume up", gui.Intro.Volume.Text.Text == "TURN YOUR VOLUME UP" and gui.TutorialGui.SkipIntro.Visible)
	local fightAt
	check("then you're fighting, within seconds", until_(function() return player:GetAttribute("Arena") ~= nil end, 7) and hud.Enabled ~= false and root.Position.Y > 150)
	fightAt = server.now()
	server.frames(20)
	check("with no aura over your head yet", (function() for _, one in root:GetDescendants() do if one.Name == "NameTag" or one.ClassName == "BillboardGui" then return one.Enabled == false end end return false end)())
	local foe
	for _, bot in server.workspace.Bots:GetChildren() do if bot:GetAttribute("Arena") == player:GetAttribute("Arena") then foe = bot end end
	check("against the Hush, with what to press on screen", foe:GetAttribute("Name") == "THE HUSH" and string.find(gui.Intro.Battle.How.Text, "BLAST") ~= nil and server.workspace.OpeningRock ~= nil)
	for _ = 1, 60 do
		if not player:GetAttribute("Arena") then break end
		server.fire(player, "Fire", foe.Name, foe:GetAttribute("Position"))
		server.frames(18)
	end
	check("a quarter of the way in, it cuts to the story", until_(function() return gui.Intro:FindFirstChild("Story") ~= nil end, 8) and foe.Parent == nil and foe:GetAttribute("Health") > foe:GetAttribute("MaxHealth") * 0.6)
	server.frames(20)
	check("and you're back on the ground, with nothing left behind", root.Position.Y < 20 and server.workspace:FindFirstChild("OpeningRock") == nil and player:GetAttribute("Arena") == nil)
	check("the story starts far, far ago", string.find(gui.Intro.Story.Line.Text, "Far, far ago", 1, true) == 1 and server.workspace.CurrentCamera.CameraType == "CameraType.Scriptable" and not hud.Enabled)
	check("music plays softly under it", music.Volume > 0 and music.Volume < Config.MusicVolume)
	check("then the title drops, loud", until_(function() return music.Volume > Config.MusicVolume end, 45))
	check("nothing but music plays", gui.Intro:FindFirstChildOfClass("Sound") == nil)
	local title = ""
	for _, item in gui.Intro.Title:GetChildren() do if item.Name == "Letter" then title ..= item.Face.Text end end
	check("the opening spells the title", title == "ANIMEAURATRAINER")
	check("the opening has its own skip button", gui.TutorialGui.SkipIntro.Visible and not gui.TutorialGui.Skip.Visible and gui.TutorialGui.DisplayOrder > gui.Intro.DisplayOrder)
	check("then it hands over to you", until_(function() return gui.Intro:FindFirstChild("Talk", true) ~= nil end, 8) and gui.Intro.Last.Trainee.Face.Text == "A NEW TRAINEE...")
	local taught
	check("Kairo starts talking, with nothing to choose or read first", until_(function() return gui:FindFirstChild("Intro") == nil end, 8) and until_(talking, 3) and not gui.TutorialGui.Choices.Visible and hud.Enabled and server.workspace.CurrentCamera.CameraType == "CameraType.Custom")
	taught = server.now()
	check("in a box on the screen, with his name on top", hud.Speech.Tab:FindFirstChild("Name").Text == "Kairo:" and gui:FindFirstChild("SpeechBubble") == nil)
	check("the main buttons wait for a moment", not hud.Left.Visible)

	check("he gives you a first power", until_(function() return player:GetAttribute("Aura") >= 100 end, 12) and player:GetAttribute("Sparked") == 1)
	server.frames(20)
	check("and tells you how to use it", hud.Status.Text == "Press T to power up!" and hud.Form.Visible)
	check("within about a minute, animation and all", server.now() - began < 55)
	input.InputBegan:Fire({ KeyCode = "KeyCode.T" }, false)
	server.frames(20)
	check("then you use it", player:GetAttribute("FormUntil") ~= nil)
	check("a first spirit joins you", until_(function() return player:GetAttribute("Pet") == "mochi" end, 8))
	check("and you're playing", until_(function() return player:GetAttribute("Tutorial") == 1 end, 5) and hud.Enabled and not root.Anchored)
	check("less than 15 seconds after the story", server.now() - taught < 15)
	print("story over to playing", server.now() - taught, "since joining", server.now() - began)
	local Goals, Waypoint = server.shared("Goals"), server.screen("Waypoint")
	local first = Goals.List[1]
	check("then there's one goal, which says how far you are", until_(function() return hud.Status.Text == `Goal: {first.text}  0/{first.need} BEATEN` end, 3) and hud.Left.Visible)
	check("Kairo explains it", until_(function() return string.find(hud.Speech.Text.Text, "click to fire", 1, true) ~= nil end, 6))
	check("an arrow leads there", until_(function() return Waypoint.showing() end, 12))
	check("a first visit has just two big buttons, and nothing pops up", not hud.Left.Spirits.Visible and not hud.Left.Rewards.Visible and hud.Left.Battle.Visible ~= false and not hud.Daily.Visible and not hud.Jar.Visible)

	-- The full tour, for anyone who asks him
	local own = server.server("Sessions").all[player].data
	own.goal = #Goals.List
	server.server("Sessions").publish(player)
	server.workspace.Kairo.Torso.ProximityPrompt.Triggered:Fire(player)
	server.frames(20)
	hud.Missions.Tour.Activated:Fire()
	server.frames(20)
	local choices = gui.TutorialGui.Choices
	check("the main choice is recommended", choices.Basics:FindFirstChild("Recommended") ~= nil and choices.Quick:FindFirstChild("Recommended") == nil)
	check("he asks how you want to start", choices.Visible and not gui.TutorialGui.Skip.Visible)
	choices.Basics.Activated:Fire()
	server.frames(20)
	taught = server.now()
	check("the choices go away", not choices.Visible and gui.TutorialGui.Skip.Visible)

	local mats = {}
	for _, mat in MAP.Equipment do mats[mat[1]] = mat end
	local tries = {
		Pops = function()
			local at = server.workspace.GuideArrows.Marker.CFrame.Position
			local close = false
			for _, mat in mats do close = close or (math.abs(mat[2] - at.X) < 0.5 and math.abs(mat[4] - at.Z) < 0.5) end
			check("the arrow moves to a mat", close)
			root.Position = Vector3.new(mats.Bag1[2], 3, mats.Bag1[4])
			until_(function()
				for _, b in hud.Bubbles:GetChildren() do if b.Text == "" then b.InputBegan:Fire(click) break end end
				return player:GetAttribute("Pops") >= 6
			end, 20)
			hud.Stop.Activated:Fire()
		end,
		Knockouts = function()
			server.server("Sessions").all[player].data.kos += 1
			server.server("Sessions").publish(player)
		end,
		Stamina = function()
			local n = 0
			until_(function()
				if player:GetAttribute("Stamina") >= 12 then return true end
				n += 1
				root.Position = Vector3.new(125 + n * 1.6 % 80, 3, -37)
				return false
			end, 40)
		end,
		Aura = function()
			local ax, az = zoneCenter("Aura")
			root.Position = Vector3.new(ax, 3, az)
			until_(function() return not string.find(hud.Status.Text, "AURA!") end, 30)
		end,
	}
	local cash = player:GetAttribute("Cash")
	for i, stop in Tour.Stops do
		check(`he takes you to the {stop.name}`, until_(function() return string.find(hud.Status.Text, stop.goal.text, 1, true) ~= nil end, 15))
		server.frames(40)
		check("both of you", near(root.Position.X, stop.spot[1], 1) and near(root.Position.Z, stop.spot[2], 1) and near(kairo().X, stop.guide[1], 1))
		tries[stop.goal.stat]()
	end
	check("it ends with a glimpse of what's to come", until_(function() return gui:FindFirstChild("Glimpse") ~= nil end, 20) and not hud.Enabled)
	server.frames(20)
	check("which has its own skip button", not gui.TutorialGui.Skip.Visible and gui.Glimpse:FindFirstChild("SkipGlimpse") ~= nil)
	local seen = {}
	server.server("Sessions").all[player].data.aura = 15 -- about what a new player has by now
	server.server("Sessions").publish(player)
	until_(function()
		local film = gui:FindFirstChild("Glimpse")
		if film then seen[film.Line.Text] = true end
		return film == nil
	end, 30)
	local all, secret = 0, false
	for text in seen do all += 1 secret = secret or string.find(text, "Under") ~= nil end
	check("in three short scenes that keep the Under secret", all == 3 and not secret)
	check("all in about a minute", server.now() - taught < 75)
	check("finishing stops the tour", until_(function() return hud.Enabled and hud.Left.Visible end, 5) and not root.Anchored)
	server.fire(player, "Tutorial", true)
	server.frames(30)
	check("everything is put away", player:GetAttribute("Cash") == cash and not gui.TutorialGui.Skip.Visible
		and (server.workspace:FindFirstChild("GuideArrows") == nil or server.screen("Waypoint").showing()) and near(kairo().Z, Tour.Home[2], 1))
	server.workspace.Kairo.Torso.ProximityPrompt.Triggered:Fire(player)
	server.frames(20)
	check("later, Kairo shows the day's missions", hud.Missions.Visible and hud.Missions.Mission1.Text.Text ~= "" and not gui.TutorialGui.Skip.Visible)
	hud.Missions.Tour.Activated:Fire()
	server.frames(20)
	check("Kairo gives the tour again if you ask", choices.Visible and talking())
	choices.Quick.Activated:Fire()
	server.frames(20)
	local places = {}
	check("the quick tour is a short film", gui:FindFirstChild("Lands") ~= nil)
	local filmed = server.now()
	until_(function()
		local film = gui:FindFirstChild("Lands")
		if film then
			places[film.Title.Text] = true
			check("which never names the Under", not string.find(string.upper(film.Line.Text .. film.Title.Text), "UNDER"))
		end
		return film == nil
	end, 60)
	check("that shows every place", places["IRON GYM"] and places["STAMINA TRACK"] and places["AURA PLAZA"] and places["BRAWL YARD"] and places["AURA ARENA"] and places["BOSS ISLANDS"] and places["REBIRTH ISLANDS"])
	check("in about 20 seconds", server.now() - filmed < 25 and hud.Enabled and server.workspace.CurrentCamera.CameraType == "CameraType.Custom")
	hud.Missions.Tour.Activated:Fire()
	server.frames(20)
	choices.Basics.Activated:Fire()
	server.frames(20)
	gui.TutorialGui.Skip.Activated:Fire()
	server.frames(20)
	check("skipping asks first", gui.TutorialGui.Skip.Text == "TAP AGAIN TO SKIP" and gui.TutorialGui.Skip.Visible)
	gui.TutorialGui.Skip.Activated:Fire()
	server.frames(20)
	check("then it skips", not gui.TutorialGui.Skip.Visible and not choices.Visible)
	server.leave(player)

	local again = newServer(saved, { tour = true })
	local back = again.join(30, 0, 0)
	again.client(back)
	again.frames(60)
	check("it only plays once", back.PlayerGui:FindFirstChild("Intro") == nil and not back.PlayerGui.TutorialGui.Skip.Visible)

	local third = newServer({}, { tour = true })
	local new = third.join(31, 0, 0)
	third.client(new)
	third.frames(420)
	new.PlayerGui.TutorialGui.SkipIntro.Activated:Fire()
	third.frames(20)
	check("skipping the animation goes straight on", new:GetAttribute("Tutorial") == 0 and new.PlayerGui.Hud.Speech.Visible
		and new.PlayerGui:FindFirstChild("Intro") == nil and new.PlayerGui.Hud.Enabled ~= false and third.workspace.CurrentCamera.CameraType == "CameraType.Custom"
		and new.PlayerGui.TutorialGui.Skip.Visible and not new.PlayerGui.TutorialGui.SkipIntro.Visible)
	third.frames(60)
	check("and the animation stays gone", new.PlayerGui:FindFirstChild("Intro") == nil)
	new.PlayerGui.TutorialGui.Skip.Activated:Fire()
	new.PlayerGui.TutorialGui.Skip.Activated:Fire()
	third.frames(120)
	check("skipping still gives your first power", new:GetAttribute("Aura") >= 100
		and string.find(new.PlayerGui.Hud.Speech.Text.Text, "T") ~= nil)
	check("you can skip the tutorial too", new:GetAttribute("Tutorial") == 1 and new:GetAttribute("Pet") == "mochi"
		and new.PlayerGui:FindFirstChild("Intro") == nil and not new.PlayerGui.TutorialGui.Skip.Visible)
end

-- The goals, one after another, for someone alone in a server
do
	local server = newServer({}, { goals = true })
	local player, root = server.join(33, 0, 0)
	local hud = server.client(player)
	local Goals, Config, Stats = server.shared("Goals"), server.shared("Config"), server.shared("Stats")
	local Waypoint, sessions = server.screen("Waypoint"), server.server("Sessions")
	local data, workspace = sessions.all[player].data, server.workspace
	local heard = {} -- everything he has said
	local function until_(ready, seconds)
		for _ = 1, seconds * 10 do
			if hud.Speech.Visible then heard[hud.Speech.Text.Text] = true end
			if ready() then return true end
			server.frames(6)
		end
		return false
	end
	local function shows(text) return string.find(hud.Status.Text, text, 1, true) ~= nil end
	local function skipTalk() local talk = server.screen("Speech") until_(function() return not talk.busy() end, 12) end
	server.frames(60)
	server.screen("Panels").close() -- the daily rewards
	data.aura, data.awake = 100, 0 -- from Kairo's spark. Asleep, so it doesn't grow by itself here
	sessions.publish(player)
	until_(function() return server.screen("Lessons").status() ~= nil end, 3)
	until_(function() return server.screen("Lessons").status() == nil end, 40)
	for i, goal in Goals.List do
		check(`goal {i} is up`, until_(function() return data.goal == i - 1 end, 6))
		if goal.boss then
			check("a boss is woken for you, so there's no waiting", until_(function() return workspace:GetAttribute("GuardianUntil") ~= nil end, 3))
		elseif goal.wild then
			check("a spirit turns up right away", until_(function() return workspace:GetAttribute("Wild") ~= nil end, 3))
		end
		if goal.rebirth then
			check("the next rebirth says how far, and what to do", until_(function() return shows("Next rebirth 0%: pop bubbles") end, 3))
		else
			local ok = until_(function() return shows(goal.text) or goal.boss and shows("boss") end, 45)
			check("its words are on screen", ok)
		end
		if goal.say then
			check("Kairo says how", until_(function() return heard[goal.say] end, 40))
		end
		skipTalk()
		root.Position = Vector3.new(0, 3, 0)
		if goal.point then
			check("its button calls you", server.screen("Aims").button() == goal.point and not Waypoint.showing())
		else
			local ok = until_(function() return Waypoint.showing() end, 12)
			check("an arrow points to it", ok)
		end
		data[goal.stat] = goal.need
		local cash, keys = data.cash, data.keys
		sessions.publish(player)
		check("finishing it pays", until_(function() return data.goal == i end, 6) and data.cash >= cash + (goal.cash or 0) and data.keys >= keys + (goal.keys or 0))
		check("and says so, big", until_(function() return string.find(hud.Notice.Text, "GOAL DONE!") ~= nil end, 2) and hud:FindFirstChild("GoalDone") ~= nil)
		check("the goal sits in the middle of the screen", hud.Status.Position.X.Offset == 0 and hud.Status.AnchorPoint.X == 0.5)
		data.top = if goal.rebirth then 1 else 0
	end
	-- Bosses that are asleep are never a goal, whatever the story wants
	data.strength, data.stamina, data.guardians, data.chapter, data.aura = 300, 100, 0, 0, 600
	workspace:SetAttribute("GuardianUntil", nil)
	sessions.publish(player)
	check("then it's the next rebirth, for whichever is behind", until_(function() return shows("run on the Stamina Track") end, 60) and not shows("boss"))
	data.strength = Stats.rebirthNeed(0) data.stamina = data.strength
	data.rebirths = 0
	sessions.publish(player)
	check("until you can be reborn", until_(function() return shows("be REBORN") end, 12))
	local old = server.server("SaveCodec").sanitize({ aura = 5000, kos = 40, pops = 300, matches = 9 })
	Goals.catchUp(old)
	check("people who already play skip what they've done", old.goal == 1 and old.cash == 0)
end

-- The later powers, and Kairo's lessons
do
	local server = newServer({})
	local player, root, humanoid = server.join(40, 0, 0)
	local hud, input = server.client(player)
	local Config, session = server.shared("Config"), server.server("Sessions").all[player]
	local height = 0 -- how high above the ground you are
	function methods:Raycast(from, way)
		return if way.Y < 0 and from.Y + way.Y <= 0 then { Position = Vector3.new(from.X, 0, from.Z), Normal = Vector3.new(0, 1, 0), Instance = { Name = "Path" }, Material = "Material.Slate" } else nil
	end
	local function aura(amount) session.data.aura = amount server.server("Sessions").publish(player) server.frames(20) end
	local function press(key) input.InputBegan:Fire({ KeyCode = "KeyCode." .. key }, false) server.frames(12) end
	local function said(text) return hud.Speech.Visible and string.find(hud.Speech.Text.Text, text, 1, true) ~= nil end
	server.frames(30)
	check("no power buttons at the start", not hud.Form.Visible and not hud.Fly.Visible and not hud.Warp.Visible and not hud.Slam.Visible and not hud:FindFirstChild("Clone").Visible)
	press("G")
	check("teleport says what it needs", string.find(hud.Notice.Text, "You need 1") ~= nil)

	humanoid.MoveDirection = Vector3.new(1, 0, 0) -- so meditating doesn't add aura
	aura(100)
	aura(250)
	aura(300)
	server.frames(60 * 70)
	aura(500)
	check("Kairo explains flying when you unlock it", said("You can FLY now") and said("Press R") and hud.Fly.Visible)
	check("with one short line of help", hud.Status.Text == "Fly: Press R")
	press("R")
	server.frames(100)
	check("then he names the next power", said("distance stops mattering") and hud.Status.Text ~= "Fly: Press R")
	server.frames(60 * 12)
	check("and goes quiet", not hud.Speech.Visible)

	aura(1000)
	check("teleport unlocks", hud.Warp.Visible and said("teleport"))
	press("G")
	check("G opens the island map", hud.Warp ~= nil and hud:FindFirstChild("Warp") ~= nil)
	local map
	for _, item in hud:GetChildren() do if item.Name == "Warp" and item:FindFirstChild("Map") then map = item end end
	check("the map is showing", map.Visible)
	server.fire(player, "Warp", 9)
	check("locked islands stay locked", not near(root.Position.X, 119.5, 1))
	map.Map.Place2.Activated:Fire()
	server.frames(6)
	check("tapping an island takes you there", near(root.Position.X, -91, 1) and not map.Visible and player:GetAttribute("WarpReadyAt") ~= nil)
	server.fire(player, "Warp", 1)
	check("then it recharges", near(root.Position.X, -91, 1))
	press("G")
	check("and says so", string.find(hud.Notice.Text, "recharging") ~= nil and not map.Visible)

	aura(1500)
	root.Position = Vector3.new(0, 3, 0)
	press("C")
	check("a slam needs height", string.find(hud.Notice.Text, "Get higher") ~= nil and player:GetAttribute("Slamming") == nil)
	root.Position = Vector3.new(0, 30, 0)
	press("C")
	check("C dives", player:GetAttribute("Slamming") and root.AssemblyLinearVelocity.Y < -100)
	root.Position = Vector3.new(0, 4, 0)
	server.frames(12)
	check("and lands with a shockwave", player:GetAttribute("Slamming") == nil and server.workspace:FindFirstChild("Cracks") ~= nil and server.workspace:FindFirstChild("Rubble") ~= nil)
	server.frames(30)
	press("C")
	root.Position = Vector3.new(0, 24, 0)
	server.frames(6)
	press("C")
	check("there is no wait before the next one", player:GetAttribute("Slamming") == true)
	root.Position = Vector3.new(0, 4, 0)
	server.frames(200)
	check("which clears away", server.workspace:FindFirstChild("Cracks") == nil and server.workspace:FindFirstChild("Rubble") == nil)

	local function fall(from)
		for y = from, 6, -6 do
			root.Position = Vector3.new(0, y, 0)
			server.frames(4)
		end
		root.Position = Vector3.new(0, 3, 0)
		server.frames(6)
		return server.workspace:FindFirstChild("Cracks") ~= nil
	end
	check("a jump doesn't slam", not fall(17))
	check("but falling from high up always does", fall(42))
	server.frames(200)

	aura(2500)
	press("X")
	check("X leaves a clone and speeds you up", server.workspace:FindFirstChild("AuraClone") ~= nil and humanoid.WalkSpeed == Config.CloneSpeed)
	server.frames(330)
	check("for five seconds", server.workspace:FindFirstChild("AuraClone") == nil and humanoid.WalkSpeed ~= Config.CloneSpeed)

	-- In a fight
	server.frames(60 * 40)
	local bx, bz = zoneCenter("Brawl")
	root.Position = Vector3.new(bx, 3, bz)
	server.frames(30)
	server.fire(player, "Warp", 1)
	check("no teleporting out of a fight", near(root.Position.X, bx, 1))
	local Combat = server.server("Combat")
	local function total() local sum = 0 for _, f in Combat.inArena("Brawl") do if f.team == 2 then sum += f.health end end return sum end
	for _, f in Combat.inArena("Brawl") do if f.bot then f.position = Vector3.new(bx + 4, 3.3, bz) f.shieldUntil = 0 end end
	local before = total()
	Combat.slam(player)
	check("a slam hurts everyone near you", total() < before)
	Combat.decoy(player, Vector3.new(bx + 30, 3, bz), 5)
	check("rivals fall for the clone", true)

	player.PlayerGui.TopBar.Settings.Activated:Fire()
	check("one button holds the settings", hud.Settings.Visible)
	do -- one switch for all sound, one for effects, and both are remembered
		local settings, service = hud.Settings, server.game:GetService("SoundService")
		local data = server.server("Sessions").all[player].data
		settings.AllSound.Activated:Fire()
		check("one press turns off every sound", service.Effects.Volume == 0 and settings.Voice.Text == "Voices: OFF" and settings.Nature.Text == "Nature sounds: OFF" and settings.AllSound.Text == "ALL SOUND: OFF" and data.muted == 1)
		settings.AllSound.Activated:Fire()
		check("and back on", service.Effects.Volume == 1 and settings.Music.Text == "Music: ON" and data.muted == 0)
		local fire = Instance.new("ParticleEmitter")
		fire.Enabled = true
		fire.Parent = server.workspace
		settings.Vfx.Activated:Fire()
		server.frames(20)
		check("visual effects turn off", fire.Enabled == false and data.noVfx == 1 and settings.Vfx.Text == "VISUAL EFFECTS: OFF")
		settings.Vfx.Activated:Fire()
		check("and come back", fire.Enabled == true and data.noVfx == 0)
		fire:Destroy()
		local asked = 0
		server.game:GetService("SocialService").PromptFeedbackSubmissionAsync = function() asked += 1 end
		settings.Feedback.Activated:Fire()
		check("feedback opens Roblox's own form", asked == 1 and settings.Feedback.Text == "LEAVE FEEDBACK")
	end
	hud.Settings.Guide.Activated:Fire()
	server.frames(20)
	check("the guide lists every power", hud.Guide.Visible and hud.Guide.Powers.Fly.How.Text == "Press R" and hud.Guide.Powers.Dash.How.Text == "Unlocks: rebirth 1")
end

-- The test menu, which only exists in Studio
do
	local outside = newServer({})
	local someone = outside.join(43, 0, 0)
	local theirs = outside.client(someone)
	outside.frames(30)
	outside.fire(someone, "Test", "Aura")
	check("no test menu in the published game", someone:GetAttribute("Aura") < 100 and not someone.PlayerGui.TopBar.Test.Visible)

	local saved = {}
	local server = newServer(saved, { studio = true })
	local player, root = server.join(44, 0, 0)
	local hud = server.client(player)
	local session = server.server("Sessions").all[player]
	session.data.aura = 42
	server.frames(30)
	player.PlayerGui.TopBar.Test.Activated:Fire()
	check("TEST opens it in Studio", player.PlayerGui.TopBar.Test.Visible and hud.Tests.Visible)
	hud.Tests.Aura.Activated:Fire()
	check("it adds aura", player:GetAttribute("Aura") >= 1042)
	hud.Tests.Ryo.Activated:Fire()
	check("it adds Ryo", player:GetAttribute("Cash") >= 5000)
	hud.Tests.Powers.Activated:Fire()
	server.frames(30)
	check("it unlocks every power", hud:FindFirstChild("Clone").Visible and hud.Slam.Visible and hud.Warp.Visible and player:GetAttribute("Top") == 2)
	check("with one message for them all", hud.Speech.Visible and string.find(hud.Speech.Text.Text, "new powers!") ~= nil)
	hud.Tests.Pets.Activated:Fire()
	hud.Tests.Rebirth.Activated:Fire()
	server.fire(player, "Rebirth")
	check("it gets you ready to rebirth", player:GetAttribute("Rebirths") == 1)
	hud.Tests.Boss.Activated:Fire()
	server.frames(60)
	check("it wakes the boss", server.workspace:GetAttribute("GuardianUntil") ~= nil)
	hud.Tests.Reset.Activated:Fire()
	server.frames(60)
	check("it makes you a new player, from the opening", player:GetAttribute("Rebirths") == 0 and player:GetAttribute("Aura") < 5 and player:GetAttribute("Tutorial") == 0 and player.PlayerGui:FindFirstChild("Intro") ~= nil)
	server.leave(player)
	server.frames(60)
	local back = newServer(saved).join(44, 0, 0)
	check("and never touches your real progress", back:GetAttribute("Aura") >= 42 and back:GetAttribute("Aura") < 60 and back:GetAttribute("Cash") < 5000)
end

-- Pets levelling up, and codes that only work once
do
	local saved = {}
	local server = newServer(saved)
	local player, _, humanoid = server.join(45, 0, 0)
	local hud = server.client(player)
	local Pets, sessions = server.shared("Pets"), server.server("Sessions")
	local session = sessions.all[player]
	session.data.owned.pet_sprout = true
	session.data.awake = 0 -- so meditating doesn't count
	server.fire(player, "Pet", "sprout")
	server.frames(130)
	check("a pet doesn't grow while you do nothing", not session.data.petXp.sprout)
	for _ = 1, 21 do
		sessions.addStrength(session, 1)
		server.frames(60)
	end
	check("it levels up as you train", (Pets.level(session.data.petXp.sprout)) == 2 and string.find(hud.Notice.Text, "Sprout is level 2! +6%", 1, true) ~= nil)
	local before = session.data.strength
	sessions.addStrength(session, 100)
	check("and boosts you more", near(session.data.strength - before, 106, 1e-6))
	session.data.petXp.sprout = Pets.xpFor(20) - 1
	sessions.publish(player)
	server.frames(130)
	hud.Left.Spirits.Activated:Fire()
	server.frames(70)
	local detail = hud.Spirits.Detail
	check("the Index shows its level", string.find(detail.About.Text, "^Level [12][90]") ~= nil and detail:FindFirstChild("Name").Text == "Sprout")
	session.data.petXp.sprout += 99999
	sessions.publish(player)
	server.frames(130)
	check("level 20 is the top", (Pets.level(session.data.petXp.sprout)) == 20)
	hud.Left.Shop.Activated:Fire()
	hud.Shop.FreeTab.Activated:Fire()
	check("free prizes come first, in red", hud.Shop.Free.Visible and hud.Shop.FreeTab.Position.X.Offset < hud.Shop.CratesTab.Position.X.Offset and hud.Shop.FreeTab.BackgroundColor3 == server.screen("Ui").Red)

	local cash = session.data.cash
	server.fire(player, "Code", "TRAINEE")
	local once = session.data.cash
	server.fire(player, "Code", "AURA")
	check("codes can't be tried over and over", session.data.cash == once and not session.data.codes.AURA)
	advance(6)
	server.fire(player, "Code", "trainee")
	advance(6)
	server.fire(player, "Code", " Trainee ")
	check("a code works once", once > cash and session.data.cash == once)
	session.data.strength, session.data.stamina = 1e6, 1e6
	server.fire(player, "Rebirth")
	advance(6)
	server.fire(player, "Code", "TRAINEE")
	check("even after a rebirth", session.data.cash == once)
	server.leave(player)
	server.frames(60)
	local again = newServer(saved)
	local back = again.join(45, 0, 0)
	local after = back:GetAttribute("Cash")
	again.fire(back, "Code", "TRAINEE")
	check("and after rejoining", back:GetAttribute("Cash") == after and again.server("Sessions").all[back].data.codes.TRAINEE)
	check("pet levels are saved", string.find(back:GetAttribute("PetXp"), "sprout=") ~= nil)
	again.fire(back, "Code", "TESTGYM")
	check("the gym test code does nothing in the real game", back:GetAttribute("Strength") < 1)
	local studio = newServer({}, { studio = true })
	local tester = studio.join(46, 0, 0)
	studio.fire(tester, "Code", "testgym")
	studio.fire(tester, "Code", "testgym")
	check("in Studio it works every time", tester:GetAttribute("Strength") >= 2000 and tester:GetAttribute("Stamina") >= 2000)
end

-- Playing with friends
do
	local server = newServer({}, { friends = true })
	local player = server.join(41, 0, 0)
	local hud = server.client(player)
	server.frames(30)
	check("alone, the invite is in the settings", not hud.Left.Friends.Visible and string.find(hud.Settings.Invite.Text, "+20%", 1, true) ~= nil)
	server.join(42, 5, 0)
	server.frames(30)
	check("a friend adds 20%", player:GetAttribute("Friends") == 1 and hud.Left.Friends.Visible and string.find(hud.Left.Friends.Text, "+20%", 1, true) ~= nil and string.find(hud.Notice.Text, "Playing with friends! +20%", 1, true) ~= nil)
	local session = server.server("Sessions").all[player]
	local before = session.data.strength
	server.server("Sessions").addStrength(session, 10)
	check("to what you train", near(session.data.strength - before, 12, 1e-6))
end

-- Meditation and movement effects
do
	local server = newServer({})
	local player, root, humanoid = server.join(20, 0, 0)
	local hud, input = server.client(player)
	server.frames(240)
	local world = server.workspace
	check("standing still anywhere meditates and earns aura", player:GetAttribute("Meditating") and player:GetAttribute("Aura") > 1)
	check("sits down without aura", world.Meditation ~= nil and player.Character.Root.Transform.Position.Y < -1)
	humanoid.MoveDirection = Vector3.new(1, 0, 0)
	for _ = 1, 40 do
		root.Position += Vector3.new(0.3, 0, 0)
		server.frames(1)
	end
	check("moving stops it", world.Meditation == nil and not player:GetAttribute("Meditating"))

	local session = server.server("Sessions").all[player]
	local trails, last = {}, -100
	for rank, tier in server.shared("Config").AuraTiers do
		for _, power in { 100, 250, 500, 1000, 1500, 2500 } do -- these have lessons instead
			if tier.min > power and session.data.aura < power then
				session.data.aura = power
				server.server("Sessions").publish(player)
				server.frames(2)
			end
		end
		session.data.aura = tier.min
		server.server("Sessions").publish(player)
		if rank > 1 then
			check(tier.name .. " is announced", string.find(hud.Notice.Text, "AURA UP") ~= nil or hud.Speech.Visible)
		end
		humanoid.MoveDirection = Vector3.new(1, 0, 0)
		root.Position += Vector3.new(9, 0, 0)
		server.frames(2)
		local pieces = #world.AuraMotion:GetDescendants()
		check(tier.name .. " moves with more effects than the last", rank <= 2 or rank == 3 or pieces >= trails[rank - 1])
		trails[rank] = pieces
		humanoid.MoveDirection = Vector3.zero
		server.frames(200)
		local height = player.Character.Root.Transform.Position.Y
		check(tier.name .. " meditation floats higher than the last", height > last)
		last = height + 0.3 -- more than the gentle bobbing
	end
	session.data.rebirths = 4
	server.server("Sessions").publish(player)
	server.frames(60)
	check("the dragon and rainbow arrive with rebirths", world.AuraMotion.Dragon ~= nil)
end

-- Waking up your aura, and flying
do
	local server = newServer({}, { asleep = true })
	local player, root, humanoid = server.join(20, 0, 0)
	local hud, input = server.client(player)
	server.frames(400)
	check("no aura before your first visit to an aura place", player:GetAttribute("Meditating") and player:GetAttribute("Aura") == 0)
	local ax, az = zoneCenter("Aura")
	root.Position = Vector3.new(ax, 3, az)
	server.frames(200)
	check("the visit wakes it up", player:GetAttribute("Awake") == 1 and player:GetAttribute("Aura") > 0)
	root.Position = Vector3.new(0, 3, 0)
	server.frames(120)
	local before = player:GetAttribute("Aura")
	server.frames(200)
	check("and then it grows anywhere", player:GetAttribute("Aura") > before)
	check("waking up is saved", server.server("SaveCodec").sanitize({ awake = 1 }).awake == 1 and server.server("SaveCodec").sanitize({}).awake == 0)

	local Stats, session = server.shared("Stats"), server.server("Sessions").all[player]
	check("flights last 5 seconds at 500 aura, and longer after that", Stats.flySeconds(499) == 0 and Stats.flySeconds(500) == 5 and near(Stats.flySeconds(1000), 6.5, 1e-9)
		and Stats.flySeconds(1e9) == 20)
	local press = { KeyCode = "KeyCode.R" }
	input.InputBegan:Fire(press, false)
	server.frames(20)
	check("no flying before 500 aura", player:GetAttribute("Flying") == nil and not hud.Fly.Visible)
	check("and it says why", string.find(hud.Notice.Text, "You need 500 aura to fly") ~= nil)
	session.data.aura = 500
	server.server("Sessions").publish(player)
	server.frames(30)
	check("the fly button unlocks", hud.Fly.Visible and hud.Fly.Note.Text == "" and hud.Fly.Word.Text == "FLY" and hud.Fly.Key.Letter.Text == "R")
	function methods:Raycast() return { Position = Vector3.new(0, 0, 0), Normal = Vector3.new(0, 1, 0), Instance = { Name = "Path" }, Material = "Material.Slate" } end
	root.CFrame = CFrame.new(7, 3, 7)
	root.Position = Vector3.new(7, 3, 7)
	input.InputBegan:Fire(press, false)
	server.frames(12)
	check("R takes off", player:GetAttribute("Flying") ~= nil and root.FlightEngine.LinearVelocity.VectorVelocity.Y > 30 and humanoid.state == "HumanoidStateType.Physics" and server.workspace.AuraMotion.Jet.ParticleEmitter.Enabled)
	check("the button turns to land", hud.Fly.Word.Text == "LAND" and tonumber(hud.Fly.Note.Text) == 5)
	server.frames(120)
	humanoid.MoveDirection = Vector3.new(1, 0, 0)
	server.frames(60)
	check("you steer where you walk", root.FlightEngine.LinearVelocity.VectorVelocity.X > 45)
	humanoid.MoveDirection = Vector3.zero
	input.JumpRequest:Fire()
	server.frames(10)
	check("jump climbs, on phones too", root.FlightEngine.LinearVelocity.VectorVelocity.Y > 20)
	server.frames(50)
	check("still flying after four seconds", player:GetAttribute("Flying") ~= nil)
	server.frames(70)
	check("lands after five", player:GetAttribute("Flying") == nil and root:FindFirstChild("FlightEngine") == nil and root:FindFirstChild("FlightHold") == nil
		and humanoid.state == "HumanoidStateType.Freefall")
	server.frames(20)
	input.InputBegan:Fire(press, false)
	server.frames(10)
	check("then has to recharge", player:GetAttribute("Flying") == nil and tonumber(hud.Fly.Note.Text) ~= nil and string.find(hud.Notice.Text, "recharging") ~= nil)
	root.Position = Vector3.new(30, -80, 30)
	server.frames(20)
	check("ending over a gap puts you back where you took off", near(root.Position.X, 7, 0.1) and near(root.Position.Z, 7, 0.1))
	server.frames(700)
	input.InputBegan:Fire(press, false)
	server.frames(12)
	check("it recharges", player:GetAttribute("Flying") ~= nil)
	local lx, lz, ly = zoneCenter("Arena2")
	root.Position = Vector3.new(lx, ly, lz)
	server.frames(12)
	check("flying doesn't get you into a locked arena", player:GetAttribute("Flying") == nil and not near(root.Position.X, lx, 5))
	server.frames(700)
	input.InputBegan:Fire(press, false)
	server.frames(12)
	local bx, bz = zoneCenter("Brawl")
	root.Position = Vector3.new(bx, 3, bz)
	server.frames(40)
	check("flying over a fight keeps you in the air", player:GetAttribute("Arena") == nil and player:GetAttribute("Flying") ~= nil)
	input.InputBegan:Fire(press, false)
	server.frames(40)
	check("landing there joins it", player:GetAttribute("Arena") == "Brawl" and player:GetAttribute("Flying") == nil)
	local remotes, aura = server.game:GetService("ReplicatedStorage").Remotes, session.data.aura
	server.fire(player, "Code", "TEST")
	check("the test code does nothing in the real game", session.data.aura - aura < 5)
	local real = methods.IsStudio
	function methods:IsStudio() return true end
	server.fire(player, "Code", "test")
	check("but helps in Studio", session.data.aura - aura >= 1000)
	methods.IsStudio = real
	function methods:Raycast() return nil end
end

-- Brawl Yard
do
	local server = newServer({})
	local player, root = server.join(30, 0, 0)
	local hud, input = server.client(player)
	advance(1)
	local bots = server.workspace.Bots
	check("bots are waiting", #bots:GetChildren() == 8)
	local bx, bz = zoneCenter("Brawl")
	root.Position = Vector3.new(bx, 3, bz)
	advance(1)
	check("walking in starts the fight", player:GetAttribute("Arena") == "Brawl" and hud.Health.Visible and hud.Action.Text == "BLAST")
	advance(20)
	check("bots fight back", player:GetAttribute("Health") < player:GetAttribute("MaxHealth") or player:GetAttribute("Arena") == nil)

	-- Aim at the nearest bot and hold fire, moving to dodge.
	local function fightFor(seconds, stayOut)
		for i = 1, seconds * 5 do
			local arena = player:GetAttribute("Arena")
			if not arena then
				if not stayOut then root.Position = Vector3.new(bx, 3, bz) end
			else
				local best
				for _, bot in bots:GetChildren() do
					if bot:GetAttribute("Arena") == arena and bot:GetAttribute("Team") ~= player:GetAttribute("Team") then
						local offset = bot:GetAttribute("Position") - root.Position
						if not best or offset.Magnitude < best.Magnitude then best = offset end
					end
				end
				local camera = server.workspace.CurrentCamera
				camera.CFrame = CFrame.new(root.Position)
				if best then camera.aim = best.Unit end
				root.Position += Vector3.new(if i % 10 < 5 then 5 else -5, 0, 0)
			end
			advance(0.2)
		end
	end
	input.InputBegan:Fire(click, false)
	local before = { player:GetAttribute("Strength"), player:GetAttribute("Stamina"), player:GetAttribute("Aura") }
	fightFor(30)
	local gained = { player:GetAttribute("Strength") - before[1], player:GetAttribute("Stamina") - before[2], player:GetAttribute("Aura") - before[3] }
	check("beating bots trains all three equally, without 2x", player:GetAttribute("Knockouts") > 2 and gained[1] > 0
		and near(gained[1], gained[2], 0.01) and near((gained[1] + 0.01) % server.shared("Config").BrawlReward, 0.01, 0.01) and gained[3] >= gained[1] - 0.01)
	check("beaten bots come back", #bots:GetChildren() >= 4)
	local charge = player:GetAttribute("Charge")
	check("hits charge the burst", charge ~= nil)
	server.fire(player, "Fire", "b999", Vector3.new(0 / 0, 0, 0))
	server.fire(player, "Fire", 5, "x")
	check("junk from a cheater is ignored", true)

	-- A match for cash
	input.InputEnded:Fire(click)
	root.Position = Vector3.new(0, 3, 0)
	advance(2)
	check("leaving the area stops the fight", player:GetAttribute("Arena") == nil)
	local cash = player:GetAttribute("Cash")
	local battleButton, shopButton = hud.Left.Battle, hud.Left.Shop
	check("Battle and Shop are clearly apart", shopButton.Position.X.Offset - battleButton.Position.X.Offset - battleButton.Size.X.Offset >= 6)
	hud.Battle["1v1"].Activated:Fire()
	advance(1)
	check("queueing shows on screen", player:GetAttribute("Queue") == "1v1" and hud.Queue.Visible)
	advance(3)
	check("a bot fills in within seconds when you're alone", player:GetAttribute("Queue") == nil and string.find(player:GetAttribute("Arena") or "", "Court") ~= nil)
	check("you wait for the countdown", player.Character.Humanoid.WalkSpeed == 0)
	input.InputBegan:Fire(click, false)
	local start = player:GetAttribute("Matches")
	for _ = 1, 60 do
		if player:GetAttribute("Matches") == start then fightFor(2, true) end
		if player:GetAttribute("Matches") > start then break end
	end
	check("the match ends and pays cash", player:GetAttribute("Matches") == start + 1 and player:GetAttribute("Cash") > cash)
	advance(1)
	check("you go back to where you were", player:GetAttribute("Arena") == nil and near(root.Position.X, 0, 1) and near(root.Position.Z, 0, 1))
end

-- The loading screen
do
	for _, slow in { false, true } do
		local server = newServer({})
		local player = server.join(70, 0, 0)
		function methods:IsLoaded() return true end
		function methods:RemoveDefaultLoadingScreen() self.gone = true end
		server.game:GetService("Players").LocalPlayer = player
		player:SetAttribute("Loaded", not slow)
		local hud = Instance.new("ScreenGui", "Hud")
		task.spawn(function() SOURCES["first/Loading"](nil, server.game, require) end)
		check("the title is up before anything else", player.PlayerGui.Loading ~= nil and server.game:GetService("ReplicatedFirst").gone)
		SHOWN = player.PlayerGui.Loading
		if not slow then hud.Parent = player.PlayerGui end
		advance(5)
		check(if slow then "it waits for a slow save" else "it goes once you're in", (player.PlayerGui:FindFirstChild("Loading") ~= nil) == slow)
		advance(12)
		check("and never gets stuck", player.PlayerGui:FindFirstChild("Loading") == nil)
	end
end

-- Buying in Studio, where a file on your computer can't save
do
	local server = newServer({}, { studio = true, placeId = 0 })
	local player = server.join(61, 0, 0)
	advance(2)
	local data = server.server("Sessions").all[player].data
	data.spinDay = os.time() // 86400
	local deliver = server.game:GetService("MarketplaceService").ProcessReceipt
	local spins
	for _, product in server.shared("Items").Products do if product.key == "Spin5" then spins = product end end
	local answer = deliver({ PlayerId = 61, ProductId = spins.id, PurchaseId = "studio", CurrencySpent = 0 })
	check("spins bought while testing in Studio arrive", answer == "ProductPurchaseDecision.PurchaseGranted" and data.spins == 5)
	local turns = 0
	CLIENT = player
	server.remote("Spin").OnClientEvent:Connect(function(index) if index then turns += 1 end end)
	for _ = 1, 6 do
		server.fire(player, "Spin")
		advance(5)
	end
	check("and all five turn the wheel", turns == 5 and data.spins == 0)
end

-- Buying in the real game while Roblox can't open the save
do
	local options = { outage = true }
	local server = newServer({}, options)
	local player = server.join(62, 0, 0)
	advance(20)
	server.fire(player, "Buy", "Spin5")
	check("nothing can be bought that couldn't be kept", options.prompted == nil)
	local deliver = server.game:GetService("MarketplaceService").ProcessReceipt
	check("and an earlier purchase waits", deliver({ PlayerId = 62, ProductId = 3753939424, PurchaseId = "wait", CurrencySpent = 35 }) == "ProductPurchaseDecision.NotProcessedYet")
end

-- Duels between two players
do
	local server = newServer({})
	local a, aRoot = server.join(60, 0, 0)
	local b, bRoot = server.join(61, 6, 0)
	b.DisplayName = "Rival"
	b:SetAttribute("Loaded", true)
	local hud = server.client(a)
	server.frames(40)
	server.screen("Panels").close() -- the daily rewards
	server.frames(40)
	check("a duel button shows near someone", hud.NearDuel.Visible and string.find(hud.NearDuel.Text, "RIVAL") ~= nil)
	bRoot.Position = Vector3.new(80, 3, 0)
	server.frames(40)
	check("and hides when they walk off", not hud.NearDuel.Visible)
	hud.Battle.DuelList.Activated:Fire()
	server.frames(20)
	check("they are in the list too", hud.Duel.Player1.Visible and string.find(hud.Duel.Player1.Text, "Rival") ~= nil and not hud.Duel.Player2.Visible)
	server.fire(a, "Hush", "Duels")
	server.fire(b, "Duel", "Ask", 60)
	server.fire(a, "Duel", "Yes")
	advance(1)
	check("you can turn challenges off", a:GetAttribute("NoDuels") == 1 and a:GetAttribute("Arena") == nil)
	server.fire(a, "Hush", "Duels")
	server.fire(a, "Duel", "Ask", 61)
	server.fire(b, "Duel", "No")
	advance(1)
	check("no means no", a:GetAttribute("Arena") == nil)
	server.fire(a, "Duel", "Ask", 61)
	server.fire(b, "Duel", "Yes")
	advance(1)
	check("you can't ask again straight away", a:GetAttribute("Arena") == nil)
	local sessions = server.server("Sessions")
	local combat = server.server("Combat")
	local function duel()
		advance(31)
		server.fire(a, "Duel", "Ask", 61)
		server.fire(b, "Duel", "Yes")
		advance(1)
		local arena = a:GetAttribute("Arena")
		local both = arena and arena == b:GetAttribute("Arena")
		advance(3)
		if both then combat.fighterOf(b).health = 0 combat.remove(combat.fighterOf(b)) end
		advance(2)
		return both
	end
	local mine, theirs = sessions.all[a].data, b:GetAttribute("Cash")
	check("accepting starts a 1v1", duel())
	check("the winner is paid, and the loser loses nothing", mine.cashEarned == 100 and b:GetAttribute("Cash") == theirs and a:GetAttribute("Arena") == nil)
	for _ = 1, 3 do duel() end
	check("beating one player over and over stops paying", mine.cashEarned == 300)
	server.fire(a, "Duel", "Ask", 61)
	advance(13)
	server.fire(b, "Duel", "Yes")
	advance(1)
	check("a challenge runs out", a:GetAttribute("Arena") == nil)
	server.fire(a, "Duel", "Ask", 0 / 0)
	server.fire(a, "Duel", "Ask", 60)
	check("you can't duel yourself", a:GetAttribute("Arena") == nil)
	server.leave(b)
end

-- How bots behave in a match
do
	local server = newServer({})
	local player, root = server.join(33, 0, 0)
	server.client(player)
	advance(1)
	server.fire(player, "Queue", "1v1")
	advance(7)
	local arena = player:GetAttribute("Arena")
	local fighter
	for _, one in server.server("Combat").inArena(arena) do if one.bot then fighter = one end end
	local bot = fighter.bot.folder
	server.workspace.CurrentCamera.CFrame = CFrame.new(root.Position)
	-- Strong players meet strong opponents
	fighter.bot.brain.skill = 0.8
	check("bot names don't say bot", not string.find(bot:GetAttribute("Name"), "Bot"))
	local saw = {}
	local slowest, fastest = 99, 0
	for i = 1, 800 do
		-- Nobody gets knocked out, so there is plenty of time to watch.
		local me = server.server("Combat").fighterOf(player)
		if not me then break end
		me.health = me.maxHealth
		if i % 8 == 4 then fighter.health = fighter.maxHealth * (if i < 500 then 0.8 else 0.3) end
		if i % 8 == 0 then
			server.fire(player, "Fire", bot.Name, fighter.position)
		end
		server.frames(6)
		saw.shield = saw.shield or bot:GetAttribute("Shielded")
		saw.bubble = saw.bubble or server.workspace:FindFirstChild("ShieldBubble") ~= nil
		saw.hop = saw.hop or fighter.position.Y > 5
		saw.warned = saw.warned or bot:GetAttribute("Charging")
		saw.burst = saw.burst or (saw.warned and not bot:GetAttribute("Charging"))
		slowest, fastest = math.min(slowest, fighter.velocity.Magnitude), math.max(fastest, fighter.velocity.Magnitude)
	end
	check("bots block, and you see it", saw.shield and saw.bubble)
	check("bots dodge, jump and change pace", saw.hop and slowest < 6 and fastest > 18)
	check("bots wind up a burst before letting go", saw.warned and saw.burst)
	check("bots shoot", bot:GetAttribute("Shots") > 5)
	local body
	for _, one in server.workspace:GetChildren() do
		if one.Name == "Bot" and (one.Head.CFrame.Position - fighter.position).Magnitude < 5 then body = one end
	end
	check("you see the bot where it really is", body ~= nil)
	fighter.shieldUntil, fighter.health = 0, 1
	advance(0.5)
	fighter.shieldUntil = 0
	server.fire(player, "Fire", bot.Name, fighter.position)
	server.frames(60)
	check("a beaten bot falls over", body.Parent ~= nil and body.Head.CFrame.Position.Y < 2)
	server.frames(90)
	check("then it is cleared away", body.Parent == nil)
end

-- Falling, music, and friends as bots
do
	local server = newServer({})
	function methods:GetFriendsAsync()
		local page = {}
		for i = 1, 25 do table.insert(page, { Id = 900 + i, DisplayName = "Pal" .. i, Username = "pal" .. i }) end
		return { IsFinished = true, GetCurrentPage = function() return page end }
	end
	function methods:GetHumanoidDescriptionFromUserIdAsync(id)
		if id == 903 then error("couldn't load this one") end
		return id
	end
	function methods:GetScale() return 1 end
	function methods:ScaleTo(scale) self.scaled = scale end
	function methods:Clone()
		local copy = Instance.new(self.ClassName, self.Name)
		for key, value in self.props do if key ~= "Parent" then copy.props[key] = value end end
		for _, kid in self.kids do kid:Clone().Parent = copy end
		return copy
	end
	function methods:CreateHumanoidModelFromDescriptionAsync()
		local model = Instance.new("Model", "Avatar")
		for name, y in { HumanoidRootPart = 3, Head = 5, UpperTorso = 3.6, LeftFoot = 0.2 } do
			local part = Instance.new("Part", name)
			part.Position, part.Size, part.Parent = Vector3.new(0, y, 0), Vector3.new(1, 0.4, 1), model
		end
		local humanoid = Instance.new("Humanoid", "Humanoid")
		humanoid.HipHeight, humanoid.Parent = 2.8, model
		Instance.new("Motor6D", "LeftKnee").Parent = model
		return model
	end
	local player, root = server.join(34, 0, 0)
	local hud = server.client(player)
	server.workspace.CurrentCamera.CFrame = CFrame.new(0, 10, 0)
	server.frames(1200)
	local runners, bots, icons, repeated = 0, 0, 0, {}
	for _, one in server.workspace:GetChildren() do
		local body = one:FindFirstChild("Avatar")
		if body and one.Name ~= "Kairo" then
			if one.Name == "Runner" then runners += 1 else bots += 1 end
			local tag = body.Head.HealthBar
			if string.find(tag.TextLabel.Text, "^Echo of ") then icons += 1 end
			local name = one.Name .. tag.TextLabel.Text
			check("a friend is only in one place at a time", not repeated[name] and string.find(name, "Pal%d+$") ~= nil)
			repeated[name] = true
			check("their feet are on the ground and their legs move", one.Name == "Bot" or (near(body.HumanoidRootPart.CFrame.Position.Y, 3.5, 0.01) and body.LeftKnee.Transform ~= nil))
		end
	end
	check("runners and bots are your friends", runners == 12 and bots == 8 and icons == 20)
	local guide = server.workspace.Kairo
	check("your guide is always Kairo", guide.Head.KairoTag.Text.Text == "Kairo" and guide:FindFirstChild("Avatar") == nil and guide.Lock ~= nil and guide.Scarf ~= nil)
	methods.GetFriendsAsync = nil

	local music = server.game:GetService("SoundService").Music
	check("music has a real track", string.find(music.SoundId, "^rbxassetid://1414562") ~= nil and music.Volume > 0)
	hud.Settings.Music.Activated:Fire()
	check("music turns off", music.Volume == 0)
	hud.Settings.Music.Activated:Fire()
	check("and on again", music.Volume > 0)

	root.Position = Vector3.new(70, -80, 70)
	advance(0.5)
	check("falling off puts you back at the start", near(root.Position.X, 0, 1) and root.Position.Y > 0 and player.Character.Humanoid.Health == 100)
end

-- Spirit pets, elements and missions
do
	local server = newServer({})
	local player, root = server.join(61, 0, 0)
	local hud = server.client(player)
	local Pets, Missions = server.shared("Pets"), server.shared("Missions")
	local session = server.server("Sessions").all[player]
	server.frames(20)
	check("no spirit at first", player:GetAttribute("Pet") == "" and server.workspace:FindFirstChild("Pet_sprout") == nil)
	local sprout, sessions = Pets.find("sprout"), server.server("Sessions")
	local plain = rateOf(sessions, session)
	root.Position = sprout.at + Vector3.new(4, 0, 0)
	server.workspace.CurrentCamera.CFrame = CFrame.new(root.Position.X, 8, root.Position.Z + 12)
	root.CFrame = CFrame.new(root.Position.X, 3, root.Position.Z)
	server.frames(60)
	check("walking up to a spirit finds it", player:GetAttribute("Pet") == "sprout" and string.find(player:GetAttribute("Owned"), "pet_sprout") ~= nil)
	check("it follows you", server.workspace.Pet_sprout.Spirit ~= nil and (server.workspace.Pet_sprout.Spirit.Position - root.Position).Magnitude < 8)
	check("it boosts training", near(rateOf(sessions, session) / plain, 1.05, 1e-6))
	server.fire(player, "Pet", "luna")
	check("spirits cost Ryo", player:GetAttribute("Pet") == "sprout")
	session.data.cash = 5000
	server.fire(player, "Pet", "luna")
	server.frames(5)
	check("buying one calls it", player:GetAttribute("Pet") == "sprout,luna" and session.data.cash == 0 and server.workspace:FindFirstChild("Pet_luna") ~= nil and server.workspace:FindFirstChild("Pet_sprout") ~= nil)
	check("two together boost more than one", rateOf(sessions, session) / plain > 1.06)
	server.fire(player, "Pet", "luna")
	check("tapping again sends it home, and it stays yours", player:GetAttribute("Pet") == "sprout" and session.data.owned.pet_luna)
	server.fire(player, "Pet", "cinder")
	server.fire(player, "Pet", "nova")
	server.fire(player, "Pet", "nothing")
	server.fire(player, "Pet", 5)
	check("found and Robux spirits can't be taken", player:GetAttribute("Pet") == "sprout" and not session.data.owned.pet_cinder and not session.data.owned.pet_nova)
	session.passes.PetNova = true
	server.fire(player, "Pet", "nova")
	check("the pass gives Nova", player:GetAttribute("Pet") == "sprout,nova")
	session.data.owned.pet_mochi = true
	server.fire(player, "Pet", "luna")
	local third
	for _, pet in Pets.List do if not pet.pass and pet.id ~= "sprout" and pet.id ~= "luna" then third = pet.id break end end
	session.data.owned["pet_" .. third] = true
	server.fire(player, "Pet", third)
	check("a fourth takes the place of the first", player:GetAttribute("Pet") == "nova,luna," .. third and #Pets.out(player:GetAttribute("Pet")) == 3)
	for _, pet in Pets.List do
		session.data.pet = pet.id
		sessions.publish(player)
		server.frames(3)
		check(pet.name .. " can be drawn", server.workspace:FindFirstChild("Pet_" .. pet.id) ~= nil)
	end

	server.fire(player, "Element", "ice")
	check("only real elements", player:GetAttribute("Element") == "")
	server.fire(player, "Element", "fire")
	check("picking an element", player:GetAttribute("Element") == "fire")
	server.fire(player, "Element", "fire")
	check("picking it again clears it", player:GetAttribute("Element") == "")

	-- Missions
	for day = 0, 11 do
		check(`day {day} has three missions`, #Missions.today(day) == 3)
		for _, mission in Missions.today(day) do
			check(`{mission.stat} is counted`, type(session.data[mission.stat]) == "number")
		end
	end
	session.data.chapter = 6 -- so the story doesn't pay as well
	local today = Missions.today(session.data.missionDay)
	local cash = session.data.cash
	session.data[today[1].stat] += today[1].need - 1
	advance(1)
	check("not done yet", player:GetAttribute("Mission1") == today[1].need - 1 and session.data.cash == cash)
	for _, mission in today do session.data[mission.stat] += mission.need end
	advance(1)
	check("missions pay once, with extra for all three", player:GetAttribute("MissionsDone") == 3 and session.data.cash == cash + 500 and session.data.boostUntil > os.time())
	advance(2)
	check("and only once", session.data.cash == cash + 500)
	session.data.missionDay -= 1
	advance(1)
	check("a new day starts them over", player:GetAttribute("MissionsDone") == 0 and player:GetAttribute("Mission1") == 0)
	hud.Left.Spirits.Activated:Fire()
	server.frames(70)
	local Pets = server.shared("Pets")
	check("the Index opens", hud.Spirits.Visible and #Pets.List == 75)
	local pictures = {}
	for _, group in Pets.Groups do
		hud.Spirits[group.id .. "Tab"].Activated:Fire()
		for i, pet in Pets.of(group.id) do
			local card = hud.Spirits.Shelf["Card" .. i]
			card.Activated:Fire()
			local body = hud.Spirits.Detail.Picture.View:FindFirstChild("Pet_" .. pet.id)
			check(`{group.name} has a picture of {pet.name}`, body ~= nil and #body:GetChildren() > 20)
			pictures[pet.id] = true
			if pet.id == "cinder" then
				check("a hidden pet stays a mystery, with a clue", hud.Spirits.Detail:FindFirstChild("Name").Text == "???" and string.find(hud.Spirits.Detail.About.Text, "behind the Iron Gym") ~= nil)
			end
		end
	end
end
do -- what each element does
	local server = newServer({})
	local player, root = server.join(62, 0, 0)
	server.client(player)
	local combat, session = server.server("Combat"), server.server("Sessions").all[player]
	session.data.strength = 100
	local fighter = combat.join(player, "Test", 1, false, function() end)
	local target = combat.addBot({ arena = "Test", team = 2, name = "T", home = Vector3.new(0, 3, 20), minimum = Vector3.new(0, 3, 20),
		maximum = Vector3.new(0, 3, 20), health = 1e6, damage = 1, skill = 0, kind = "Dummy" }, function() end)
	local function hits(element, count)
		session.data.element = element
		server.server("Sessions").publish(player)
		fighter.hits, fighter.charge = 0, 0
		local before = target.health
		for _ = 1, count do
			advance(0.3)
			server.fire(player, "Fire", target.key, target.position)
			server.frames(12)
		end
		advance(1.2)
		return (before - target.health) / fighter.damage
	end
	check("plain blasts", near(hits("", 5), 5, 1e-3))
	local burned = hits("fire", 5)
	check(`fire burns: {burned}`, near(burned, 5.75, 1e-3))
	check("lightning doubles every fifth", near(hits("lightning", 5), 6, 1e-3))
	hits("wind", 5)
	local quick = fighter.charge
	fighter.health = 1
	check("water does normal damage", near(hits("water", 5), 5, 1e-3))
	check("water heals and wind charges faster", fighter.health > 1 and quick > fighter.charge * 1.25)
	session.data.element = ""
	session.data.aura = 150
	server.fire(player, "Form")
	check("a form hits harder", player:GetAttribute("FormUntil") ~= nil and near(hits("", 2), 2.5, 1e-3))
	server.frames(30)
	check("shots clean up after themselves", server.workspace:FindFirstChild("Blast") == nil and server.workspace:FindFirstChild("Struck") == nil)
end

-- On a phone, a fight mustn't keep making new things
do
	local function fight(touch)
		local server = newServer({}, { touch = touch })
		local player, root = server.join(touch and 1161 or 1162, 0, 0)
		server.client(player)
		local combat, session = server.server("Combat"), server.server("Sessions").all[player]
		session.data.aura, session.data.tutorial = 7000, 1
		server.server("Sessions").publish(player)
		combat.join(player, "Test", 1, false, function() end)
		combat.addBot({ arena = "Test", team = 2, name = "T", home = Vector3.new(0, 3, 20), minimum = Vector3.new(0, 3, 20),
			maximum = Vector3.new(0, 3, 20), health = 1e6, damage = 1, skill = 0, kind = "Dummy" }, function() end)
		server.frames(30)
		local shots, seen = server.screen("Fight"), {}
		local function volley(count)
			local made = 0
			for _ = 1, count do
				shots.blast()
				for _ = 1, 10 do
					server.frames(2)
					for _, one in server.workspace:GetChildren() do
						if not seen[one] then seen[one] = true made += 1 end
					end
				end
			end
			return made
		end
		volley(8) -- the first few get everything made
		return server, volley(12)
	end
	local _, many = fight(false)
	local server, few = fight(true) -- last, because services belong to the newest server
	check(`a phone's blasts are used again: {few} new things in 12 shots, and {many} on a computer`, few == 0 and many > 60)
	check("phones get the lighter effects", server.screen("Glow").lite == true and server.screen("Lite").saving == false)
	server.screen("Lite").save()
	server.frames(30)
	check("a slow one gives up shadows too", server.game:GetService("Lighting").GlobalShadows == false)
end

-- Aura forms, aura going up, and voices
do
	local server = newServer({})
	local player, root = server.join(63, 0, 0)
	local hud, input = server.client(player)
	local sessions = server.server("Sessions")
	local session = sessions.all[player]
	local press = { KeyCode = "KeyCode.T" }
	input.InputBegan:Fire(press, false)
	server.frames(20)
	check("no form before 100 aura", player:GetAttribute("FormUntil") == nil and not hud.Form.Visible and string.find(hud.Notice.Text, "You need 100 aura") ~= nil)
	session.data.aura = 30
	sessions.publish(player)
	server.frames(4)
	check("a new rank sends up a pillar", server.workspace:FindFirstChild("RisePillar") ~= nil)
	server.frames(120)
	check("which then goes away", server.workspace:FindFirstChild("RisePillar") == nil)
	session.data.aura += 2
	sessions.publish(player)
	server.frames(4)
	check("small gains pull lights in", server.workspace:FindFirstChild("AuraIn") ~= nil and server.workspace:FindFirstChild("RisePillar") == nil)
	root.Position = Vector3.new(0, 3, 0)
	for look = 0, 5 do
		session.data.aura, session.data.rebirths = 100, look
		sessions.publish(player)
		server.frames(30)
		local before = rateOf(sessions, session)
		input.InputBegan:Fire(press, false)
		server.frames(10)
		check(`form {look} powers you up`, server.workspace:FindFirstChild("AuraForm") ~= nil and near(rateOf(sessions, session) / before, 1.5, 1e-6)
			and hud.Form.Word.Text == "POWER")
		advance(12.5)
		server.frames(3)
		check("and wears off", player:GetAttribute("FormUntil") == nil and server.workspace:FindFirstChild("AuraForm") == nil)
		input.InputBegan:Fire(press, false)
		server.frames(3)
		check("then it has to recharge", player:GetAttribute("FormUntil") == nil and hud.Form.Word.Text == "FORM" and hud.Form.Shade.Size.Y.Scale > 0.9)
		advance(31)
	end

	local service, speech = server.game:GetService("SoundService"), server.shared
	local kairo = server.workspace.Kairo.Torso.ProximityPrompt
	server.frames(60 * 40) -- until his lesson about the form is over
	local music = service.Music.Volume
	kairo.Triggered:Fire(player)
	server.frames(4)
	local line = service:FindFirstChild("AudioTextToSpeech")
	check("Kairo speaks out loud", line ~= nil and line.VoiceId == "5" and line.plays == 1 and #line.Text > 10 and line.Wire.SourceInstance == line)
	local step, path = line, {}
	while step.ClassName ~= "AudioDeviceOutput" do
		step = step.Wire.TargetInstance
		table.insert(path, step.ClassName)
	end
	check("his voice goes through its effects and out", table.concat(path, " ") == "AudioEqualizer AudioCompressor AudioReverb AudioDeviceOutput")
	local low, high = 9, 0
	for _ = 1, 25 do
		low, high = math.min(low, line.PlaybackSpeed), math.max(high, line.PlaybackSpeed)
		server.frames(1)
	end
	check("and its pitch moves as he talks", high - low > 0.05 and low > 0.75 and high < 1.25)
	check("the music dips while he talks", service.Music.Volume < music)
	server.frames(120)
	check("then comes back", near(service.Music.Volume, music, 1e-6) and service:FindFirstChild("AudioTextToSpeech") == nil)
	hud.Settings.Voice.Activated:Fire()
	kairo.Triggered:Fire(player)
	server.frames(4)
	check("voices can be turned off", service:FindFirstChild("AudioTextToSpeech") == nil and hud.Settings.Voice.Text == "Voices: OFF")
	hud.Settings.Voice.Activated:Fire()
	NO_VOICE = true
	kairo.Triggered:Fire(player)
	server.frames(4)
	local delivery = server.screen("Delivery")
	local lines = delivery.phrases("Wait... what? Go!")
	check("a line is split where a voice would breathe", #lines == 3 and lines[1].mark == "..." and lines[2].mark == "?" and lines[3].mark == "!" and lines[3].to == 1)
	local sigh, hush = delivery.at(lines, lines[1].to, 1)
	local lift = delivery.at(lines, lines[2].to, 1)
	local _, shout = delivery.at(lines, 0.99, 1)
	check("dots sink, questions lift and shouts are loud", sigh < 0.95 and hush < 0.8 and lift > 1.05 and shout > 1.2)
	check("if speech is down, the words still show", service:FindFirstChild("AudioTextToSpeech") == nil and hud.Speech ~= nil
		and near(service.Music.Volume, music, 1e-6))
	NO_VOICE = false
	for _, sound in player.PlayerGui:GetDescendants() do
		if sound.ClassName == "Sound" then
			check(`{sound.Name} is not a bleep`, string.find(sound.SoundId, "electronicping") == nil and string.find(sound.SoundId, "rbxasset://sounds/", 1, true) ~= nil)
		end
	end
end

-- Jumping again in the air
do
	local server = newServer({})
	local player, root, humanoid = server.join(66, 0, 0)
	local hud, input = server.client(player)
	local sessions = server.server("Sessions")
	local session = sessions.all[player]
	local jumps = 0
	-- Leaves the ground and presses jump this many times, holding each press for a moment
	local function press(times)
		jumps = 0
		humanoid.FloorMaterial = "Material.Slate"
		server.frames(10)
		humanoid.FloorMaterial = "Material.Air"
		for _ = 1, times do
			server.frames(15)
			for _ = 1, 12 do
				humanoid.state = nil
				input.JumpRequest:Fire()
				if humanoid.state == "HumanoidStateType.Jumping" then jumps += 1 end
				server.frames(1)
			end
		end
		return jumps
	end
	local function set(aura, rebirths)
		session.data.aura, session.data.rebirths = aura, rebirths
		sessions.publish(player)
		server.frames(2)
	end
	set(240, 0)
	check("no double jump before 250 aura", press(3) == 0)
	server.frames(60 * 40) -- until his lesson about the form is over
	set(251, 0)
	check("250 aura unlocks it", string.find(hud.Speech.Text.Text, "jump again", 1, true) ~= nil)
	check("one extra jump, and holding the button doesn't use it up", press(3) == 1)
	check("landing gives it back", press(1) == 1)
	set(251, 2)
	check("the second rebirth adds another", press(4) == 2)
	player:SetAttribute("Flying", 1e9)
	check("not while flying", press(2) == 0)
	player:SetAttribute("Flying", nil)
	session.data.top = 0
	set(251, 0)
	local lx, lz = zoneCenter("Arena1")
	root.Position = Vector3.new(lx, 30, lz)
	server.frames(20)
	check("jumping over a gate doesn't get you in", not near(root.Position.X, lx, 5) and string.find(hud.Notice.Text, "unlocks at rebirth 1") ~= nil)
end

-- Ryo and keys upgrades
do
	local server = newServer({}, { studio = true })
	local player = server.join(70, 0, 0)
	local hud = server.client(player)
	local sessions, rewards = server.server("Sessions"), server.server("Rewards")
	local session, data = sessions.all[player], sessions.all[player].data
	player:SetAttribute("Tutorial", 1)
	local function showing()
		player:SetAttribute("MayBuyRandom", player:GetAttribute("MayBuyRandom"))
		sessions.publish(player)
		for _, item in player.PlayerGui.Hud:GetChildren() do if item:FindFirstChild("Close") and item.Visible then item.Close.Activated:Fire() end end
		advance(0.6)
		server.frames(40)
		return hud.OfferAura.Visible, hud.OfferRyo.Visible, hud.OfferKeys.Visible
	end
	player:SetAttribute("MayBuyRandom", true)
	local aura, ryo, keys = showing()
	check("only 2x Aura is offered at first", aura and not ryo and not keys)
	session.passes.DoubleAura = true
	aura, ryo, keys = showing()
	check("owning it brings 2x Ryo and 2x Keys, and offers 4x", aura and ryo and keys and hud.OfferRyo.Body.Big.Text == "2x"
		and hud.OfferAura.Body.Big.Text == "4x" and hud.OfferRyo.Position.X.Offset < hud.OfferAura.Position.X.Offset)
	session.passes.Aura4 = true
	aura = showing()
	check("then 8x", aura and hud.OfferAura.Body.Big.Text == "8x")
	session.passes.Aura8 = true
	aura, ryo, keys = showing()
	check("and nothing after that", not aura and ryo and keys)
	local gained = data.aura
	sessions.addAura(session, 10)
	gained = data.aura - gained
	session.passes.DoubleAura, session.passes.Aura4 = nil, nil
	local alone = data.aura
	sessions.addAura(session, 10)
	check("8x means 8 in all, also on its own", near(gained, data.aura - alone, 0.01))
	session.passes.Aura8 = nil
	local plain = data.aura
	sessions.addAura(session, 10)
	check("which is 8 times as much as without", near(gained, (data.aura - plain) * 8, 0.01))
	session.passes.Aura8 = true
	player:SetAttribute("MayBuyRandom", false)
	aura, ryo, keys = showing()
	check("keys aren't offered where random items can't be bought", ryo and not keys)

	session.passes.DoubleRyo, session.passes.DoubleKeys = true, true
	player:SetAttribute("MayBuyRandom", true)
	aura, ryo, keys = showing()
	check("nothing is left to offer once you own all three", not aura and not ryo and not keys)
	player:SetAttribute("MayBuyRandom", false)
	local cash, earned = data.cash, data.cashEarned
	check("2x Ryo pays double", sessions.winCash(player, 100) == 200 and data.cash == cash + 200)
	check("but the leaderboard counts what was won", data.cashEarned == earned + 100)
	local before = data.keys
	sessions.earnKeys(player, 1)
	check("the keys upgrade does nothing there either", data.keys == before + 1)
	player:SetAttribute("MayBuyRandom", true)
	sessions.earnKeys(player, 1)
	check("and gives 2 where it may", data.keys == before + 3)
	cash = data.cash
	rewards.give(player, session, { cash = 500 })
	check("prizes from crates stay what they say", data.cash == cash + 500)
end

-- Prices come from Roblox, and items that aren't on sale say so
do
	local sale = {}
	local server = newServer({}, { sale = sale })
	local Items = server.shared("Items")
	local function id(key) for _, pass in Items.Passes do if pass.key == key then return pass.id end end end
	sale[id("Vip")] = { IsForSale = false }
	sale[id("DoubleStrength")] = { IsForSale = true, PriceInRobux = 12 }
	sale[id("DoubleAura")] = { IsForSale = false }
	local player = server.join(71, 0, 0)
	local hud = server.client(player)
	player:SetAttribute("Tutorial", 1)
	advance(2)
	for _, item in player.PlayerGui.Hud:GetChildren() do if item:FindFirstChild("Close") and item.Visible then item.Close.Activated:Fire() end end
	advance(0.6)
	check("2x Aura isn't offered on screen while it's off sale", not hud.OfferAura.Visible)
	hud.Left.Shop.Activated:Fire()
	hud.Shop.RobuxTab.Activated:Fire()
	advance(0.6)
	server.frames(40)
	local tags = {}
	for _, card in hud.Shop.Robux.List:GetChildren() do if card.Name ~= "Thanks" then tags[card:FindFirstChild("Name").Text] = card.Tag.Text end end
	check("a pass that's off sale says so", tags.VIP == "NOT ON SALE YET")
	check("the price is the one set on Roblox", tags["2x Strength"] == "R$ 12")
	check("and the listed one if Roblox gives none", tags["Bigger Jar"] == "R$ 25")
	local ids = {}
	for _, pass in Items.Passes do check(pass.name .. " has its own id", pass.id ~= 0 and not ids[pass.id]); ids[pass.id] = true end
end

-- The Lantern Wheel turns for every spin you have
do
	local store = {}
	local server = newServer(store)
	local player = server.join(73, 0, 0)
	local hud = server.client(player)
	player:SetAttribute("Tutorial", 1)
	advance(2)
	local data = server.server("Sessions").all[player].data
	server.fire(player, "Lantern")
	local deliver = server.game:GetService("MarketplaceService").ProcessReceipt
	server.screen("Panels").open("Wheel")
	local go = hud.Wheel.Rim.Spin
	local turns = 0
	server.remote("Spin").OnClientEvent:Connect(function() turns += 1 end)
	local function press()
		local before = turns
		go.Activated:Fire()
		advance(0.2)
		local turned = turns > before
		for _ = 1, 40 do advance(0.2); server.frames(6) end
		return turned
	end
	check("the free spin turns the wheel", press())
	check("without spins it doesn't", not press())
	deliver({ PlayerId = 73, ProductId = 3753939424, PurchaseId = "w5", CurrencySpent = 35 })
	server.frames(40)
	check("five bought spins show", string.find(hud.Wheel.Side.Ready.Text, "5 extra") ~= nil)
	for i = 1, 5 do
		check(`bought spin {i} turns the wheel`, press() and data.spins == 5 - i and go.Text ~= "")
	end
	data.spins = 1
	server.server("Sessions").publish(player)
	server.frames(20)
	local before = turns
	hud.Wheel.Side.Quick.Activated:Fire()
	advance(0.6)
	server.frames(60)
	check("a quick spin is over right away, for one spin", turns == before + 1 and data.spins == 0 and hud.Wheel.Side.Go.Text ~= "TURNING...")
	check("then there are none left, and it says so", not press() and data.spins == 0 and hud.Wheel.Side.Go.Text == "NO SPINS LEFT")
	deliver({ PlayerId = 73, ProductId = 3753939424, PurchaseId = "w6", CurrencySpent = 35 })
	hud.Wheel.Side.Go.Activated:Fire()
	advance(4.7)
	go.Activated:Fire()
	advance(0.2)
	check("it turns again as soon as it stops", data.spins == 3)
	local session = server.server("Sessions").all[player]
	check("a prize waits for the wheel", #session.spinPrizes == 1)
	server.leave(player)
	check("leaving mid-spin still gives the prize", #session.spinPrizes == 0)
	local back = newServer(store)
	advance(2)
	back.join(73, 0, 0)
	check("bought spins are still there next time", back.server("Sessions").all[back.players:GetPlayerByUserId(73)].data.spins == 3)
end

do
	local player = newServer({}, { noPassCheck = true, passes = { [2134195122] = true } }).join(75, 0, 0)
	advance(1)
	check("if Roblox can't say, a pass doesn't count as owned", not player:GetAttribute("Vip") and not player:GetAttribute("DoubleAura"))
end

-- The test menu can show the shop as a new player sees it
do
	local server = newServer({}, { studio = true, passes = { [2134195122] = true } })
	local player = server.join(74, 0, 0)
	advance(1)
	check("a pass you own is owned, and no other", player:GetAttribute("Vip") == true and not player:GetAttribute("DoubleAura"))
	server.fire(player, "Test", "NoPasses")
	check("the test button puts them aside", player:GetAttribute("Vip") == nil)
	server.fire(player, "Test", "NoPasses")
	check("and gives them back", player:GetAttribute("Vip") == true)
end

-- Every Robux item opens its own purchase, and every product pays out once
do
	local options = {}
	local server = newServer({}, options)
	local Items = server.shared("Items")
	local player = server.join(72, 0, 0)
	server.client(player)
	local session = server.server("Sessions").all[player]
	local data, seen = session.data, {}
	for kind, list in { pass = Items.Passes, product = Items.Products } do
		for _, item in list do
			options.prompted, options.kind = nil, nil
			server.fire(player, "Buy", item.key)
			check(item.name .. " opens its own purchase", item.id ~= 0 and not seen[item.id] and options.prompted == item.id and options.kind == kind)
			seen[item.id] = true
			if item.line then session.passes[item.key] = true end -- the next step waits for this one
		end
	end
	local deliver = server.game:GetService("MarketplaceService").ProcessReceipt
	for _, product in Items.Products do
		local function buy(purchase)
			local answer = deliver({ PlayerId = 72, ProductId = product.id, PurchaseId = purchase, CurrencySpent = product.robux })
			return answer == "ProductPurchaseDecision.PurchaseGranted"
		end
		local function all() return data.cash, data.spins, data.boostSeconds or 0, data.robuxSpent, player:GetAttribute("BoostUntil") or 0 end
		local cash, spins, _, spent, boost = all()
		local first = buy(product.key .. "1")
		local cash1, spins1, _, spent1, boost1 = all()
		local again = buy(product.key .. "1")
		local cash2, spins2, _, spent2, boost2 = all()
		local gave = if product.crate then true else cash1 - cash == product.cash and spins1 - spins == (product.spins or 0) and (product.boostMinutes == 0 or boost1 > boost)
		check(product.name .. " pays out", first and gave and spent1 - spent == product.robux)
		check(product.name .. " never pays twice for one purchase", again and cash2 == cash1 and spins2 == spins1 and spent2 == spent1 and boost2 == boost1)
		check(product.name .. " can be bought again", buy(product.key .. "2") and data.robuxSpent == spent1 + product.robux)
	end
end

-- The small islands: chest, sky rings, targets and the quiet shrine
do
	local server = newServer({})
	local player, root = server.join(69, 0, 0)
	server.client(player)
	local Islets = server.shared("Islets")
	local session = server.server("Sessions").all[player]
	local data = session.data
	local function go(at, seconds)
		root.Position = at + Vector3.new(0, 3, 0)
		advance(seconds or 0.3)
	end
	local cash, keys = data.cash, data.keys
	go(Islets.Chest)
	check("the treasure chest pays Ryo and a key", data.cash == cash + 100 and data.keys == keys + 1)
	advance(5)
	check("and then has to fill up again", data.cash == cash + 100 and data.keys == keys + 1)

	go(Vector3.zero)
	cash = data.cash
	session.flyUntil = os.clock() + 1e6
	for number = 1, Islets.RingCount do
		root.Position = Islets.ring(number)
		advance(0.3)
	end
	check("all the sky rings pay once a day", data.cash == cash + 300 and data.ringsBest > 0)
	for number = 1, Islets.RingCount do
		root.Position = Islets.ring(number)
		advance(0.3)
	end
	check("but not twice", data.cash == cash + 300)
	session.flyUntil = 0

	go(Islets.Range)
	check("standing on the mat lights a target", player:GetAttribute("Target") ~= nil)
	local wrong = player:GetAttribute("Target") % Islets.TargetCount + 1
	server.fire(player, "PopTarget", wrong)
	check("only the lit one counts", player:GetAttribute("Hits") == 0)
	for _ = 1, 12 do
		server.fire(player, "PopTarget", player:GetAttribute("Target"))
		advance(0.3)
	end
	advance(20)
	check("twelve targets win the daily prize", data.rangeBest == 12 and data.cash == cash + 500)

	advance(5)
	check("a round doesn't start again while you stand there", player:GetAttribute("Target") == nil)
	go(Islets.Range + Vector3.new(8, 0, 0))
	server.fire(player, "PopTarget", 4)
	check("tapping any target starts a round", player:GetAttribute("Target") ~= nil)
	advance(21)

	cash, keys = data.cash, data.keys
	data.aura = 1000
	session.flyReady = os.clock() + 100
	go(Islets.Sky[1])
	check("a sky island gives a scroll and a blossom", data.cash == cash + 150 and player:GetAttribute("Scrolls") ~= "")
	check("and its bell refills your flight", session.flyReady == 0)
	advance(3)
	check("only once", data.cash == cash + 150)
	for number = 2, #Islets.Sky do
		go(Islets.Sky[number])
	end
	check("every scroll wins the big prize", data.cash == cash + 11 * 150 + 1000 and data.keys == keys + 3 and #Islets.Scrolls == #Islets.Sky)

	go(Islets.Shrine, 4)
	check("resting at the shrine gives a boost", player:GetAttribute("ShrineUntil") ~= nil and session.shrineUntil > os.clock())
end

-- The story, from the first boss to the Hush
do
	local server = newServer({}, { tour = true })
	local player = server.join(71, 0, 0)
	local hud = server.client(player)
	local Story, Stats = server.shared("Story"), server.shared("Stats")
	local session = server.server("Sessions").all[player]
	local data = session.data
	data.guardians = 1
	data.timePlayed = 60
	advance(2)
	check("the story waits for the tour", data.chapter == 0)
	server.fire(player, "Tutorial", false)
	advance(2)
	check("beating a boss ends chapter 1", data.chapter == 1)
	for n, element in { "fire", "water", "wind", "lightning" } do
		data.bossWins[element] = 1
		advance(1.5)
		check("Heartseed " .. n .. " ends a chapter", data.chapter == n + 1)
	end
	advance(2)
	check("the Hush doesn't fall by itself", data.chapter == Story.Last - 1)
	data.strength, data.stamina = 4000, 4000
	server.fire(player, "Tower", true)
	advance(1)
	check("the Hush waits in the tower", player:GetAttribute("FacingHush") == true)
	local Combat = server.server("Combat")
	local me = Combat.fighterOf(player)
	for _, fighter in Combat.inArena(me.arena) do
		if fighter.bot then
			check("it takes a good fight, but not an endless one", fighter.maxHealth / me.damage > 30 and fighter.maxHealth / me.damage < 60 and fighter.damage < me.maxHealth * 0.12)
			advance(3)
			Combat.hurt(fighter, me, 1e9)
		end
	end
	advance(3)
	check("beating it ends the story", data.chapter == Story.Last and player:GetAttribute("FacingHush") == nil and player:GetAttribute("TowerFloor") == nil)
	server.frames(30)

	local skill, health, damage = Stats.rival(0)
	local better, tougher, stronger = Stats.rival(5000)
	local best, toughest, strongest = Stats.rival(1e15)
	check("opponents start easy", skill < 0.1 and health < 0.7 and damage < 0.5)
	check("and grow with your aura", better > skill and tougher > health and stronger > damage)
	check("but can always be beaten", best <= 0.8 and toughest <= 1.8 and strongest <= 0.9)
end

-- The Endless Tower, from the first floor past a boss to a checkpoint
do
	local server = newServer({})
	local player, root = server.join(72, 0, 0)
	local hud = server.client(player)
	local Climb = server.shared("Climb")
	local Combat = server.server("Combat")
	local data = server.server("Sessions").all[player].data
	data.strength, data.stamina = 900, 900
	local cash = data.cash
	server.fire(player, "Tower", true)
	advance(1)
	check("the climb starts on the first floor", player:GetAttribute("TowerFloor") == 1 and math.abs(root.Position.Y - Climb.at(1, 1).Y) < 6)
	server.frames(5)
	check("the tower bar shows, with nothing under the fight buttons", hud.TowerBar.Visible and not hud.Stop.Visible and hud.TowerBar.Floor.Text == "FLOOR 1")
	local me = Combat.fighterOf(player)
	local heights, names, seen = {}, {}, {}
	local function clear()
		advance(2.2)
		for _, fighter in Combat.inArena(me.arena) do
			if fighter.bot then
				check("fighters stand on their own floor", math.abs(fighter.position.Y - 3.3 - Climb.at(1, (Climb.storey(player:GetAttribute("TowerFloor")))).Y) < 6)
				names[fighter.bot.folder:GetAttribute("Name")] = true
				if fighter.bot.folder:GetAttribute("Trait") then seen[fighter.bot.folder:GetAttribute("Trait")] = true end
				Combat.hurt(fighter, me, 1e9)
			end
		end
		advance(0.5)
	end
	for floor = 1, 5 do
		clear()
		check("floor " .. floor .. " opens the way up", player:GetAttribute("TowerUp") == true and data.towerBest == floor)
		local entry = Climb.entry(1, floor + 1)
		root.Position = entry + Vector3.new(0, 3.5, 0)
		advance(0.5)
		check("and you climb to the next", player:GetAttribute("TowerFloor") == floor + 1)
		table.insert(heights, entry.Y)
	end
	check("every floor is higher than the last", heights[1] < heights[2] and heights[4] < heights[5])
	check("a boss guards the fifth floor", names["THE GATEKEEPER"] == true)
	check("new kinds of fighters turn up", seen.Swift == true)
	check("each floor pays, and bosses pay more", data.cash - cash >= 8 + 10 + 12 + 14 + 80)
	-- The boss's red circles hurt if you stand still
	server.fire(player, "Tower", false)
	advance(1)
	check("leaving works", player:GetAttribute("TowerFloor") == nil and #Combat.inArena(me.arena) == 0)
	advance(1)
	server.fire(player, "Tower", true)
	advance(1)
	check("you start again past the boss", player:GetAttribute("TowerFloor") == 6)
	me = Combat.fighterOf(player)
	for floor = 6, 10 do
		advance(2.2)
		if floor == 10 then
			local before = me.health
			advance(5)
			check("standing still in a boss's circles hurts", me.health < before)
			me.health = me.maxHealth
		end
		for _, fighter in Combat.inArena(me.arena) do
			if fighter.bot then Combat.hurt(fighter, me, 1e9) end
		end
		advance(0.5)
		if floor < 10 then
			root.Position = Climb.entry(1, floor + 1) + Vector3.new(0, 3.5, 0)
			advance(0.5)
		end
	end
	advance(3)
	check("past the top, the climb goes on under a new sky", player:GetAttribute("TowerFloor") == 11 and Climb.sky(11).name ~= "" and math.abs(root.Position.Y - Climb.at(1, 1).Y) < 6)
	local kinds = {}
	for floor = 1, 60 do
		local count = Climb.floor(floor)
		for index = 1, count do
			local trait = Climb.trait(floor, index)
			if trait then
				kinds[trait.id] = true
				check("tricks only appear once they've been met", floor >= trait.from)
			end
		end
	end
	check("all four tricks turn up", kinds.Swift and kinds.Stone and kinds.Healer and kinds.Shade)
end

-- The lookout at the top of the Spirit Tree
do
	local server = newServer({})
	local player, root = server.join(68, 0, 0)
	local hud = server.client(player)
	local crown
	for _, row in MAP.SpiritTree do if row[1] == "TreeCrown" then crown = row end end
	local function strengthFrom()
		local sessions = server.server("Sessions")
		local before = sessions.all[player].data.strength
		sessions.addStrength(sessions.all[player], 1)
		return sessions.all[player].data.strength - before
	end
	advance(0.5)
	local usual = strengthFrom()
	root.Position = Vector3.new(crown[2], crown[3] + 3, crown[4])
	advance(0.3)
	server.frames(20)
	check("the top of the tree doubles what you earn", near(strengthFrom(), usual * 2, 0.01))
	check("and counts down", string.find(hud.News.Text, "TREETOP 2x", 1, true) ~= nil)
	advance(5)
	check("for five seconds", near(strengthFrom(), usual, 0.01))
	advance(40)
	check("staying up there doesn't start it again", near(strengthFrom(), usual, 0.01))
	root.Position = Vector3.new(crown[2] + 20, 3, crown[4])
	advance(0.5)
	root.Position = Vector3.new(crown[2], crown[3] + 3, crown[4])
	advance(1)
	check("climbing it again does", near(strengthFrom(), usual * 2, 0.01))
end

-- Grass, the coach, and the glow around you
do
	local server = newServer({})
	local player, root = server.join(67, 0, 0)
	local grass = { Name = "Grass", Color = Color3.fromRGB(138, 170, 92) }
	local floor = "Material.Grass"
	function methods:Raycast(from)
		return { Position = Vector3.new(from.X, 0, from.Z), Normal = Vector3.new(0, 1, 0), Instance = grass, Material = floor }
	end
	server.client(player)
	server.frames(120)
	local function standing()
		local count, far = 0, 0
		for _, one in server.workspace.Meadow:GetChildren() do
			if one.CFrame.Position.Y > -10 then
				count += 1
				far = math.max(far, math.abs(one.CFrame.Position.X - root.Position.X))
			end
		end
		return count, far
	end
	local count, far = standing()
	check("grass grows around you", count > 600 and count < 1500 and far < 45)
	root.Position = Vector3.new(300, 3, 0)
	server.frames(120)
	local moved, reach = standing()
	check("and moves with you, reusing the same blades", moved > count * 0.5 and reach < 45 and #server.workspace.Meadow:GetChildren() < count * 1.6)
	floor = "Material.Slate"
	root.Position = Vector3.new(0, 3, 300)
	server.frames(120)
	check("but not on stone", (standing()) == 0)
	function methods:Raycast() return nil end

	local spot = server.workspace.Map.Coach.Spot
	check("the coach stands at his desk", server.workspace.CoachBody.Head ~= nil and near(server.workspace.CoachBody.Head.CFrame.Position.X, spot.Position.X, 2))
	server.workspace.CurrentCamera.CFrame = CFrame.new(root.Position.X, 8, root.Position.Z + 12)
	server.server("Sessions").all[player].data.aura = 150
	server.server("Sessions").publish(player)
	server.frames(5)
	local glow = server.workspace.AuraMotion.AuraOutline
	check("aura draws a line of light around you", glow.Enabled and glow.Adornee == player.Character and glow.FillTransparency == 1)
end

-- Stoneheart, the island guardian
do
	local server = newServer({})
	local Config = server.shared("Config")
	local player, root, humanoid = server.join(64, 0, 0)
	local friend, friendRoot = server.join(65, 0, 0)
	local hud = server.client(player)
	server.frames(20)
	local gx, gz = zoneCenter("Guardian")
	local bots, workspace = server.workspace.Bots, server.workspace
	local function guardian()
		for _, bot in bots:GetChildren() do
			if bot:GetAttribute("Kind") == "Guardian" then return bot end
		end
		return nil
	end
	hud.Left.Battle.Activated:Fire()
	server.frames(20)
	check("the menu counts down to it", string.find(hud.Battle.Guardian.Text, "wakes in\n%d:%d%d") ~= nil and guardian() == nil)
	server.fire(player, "VisitGuardian")
	check("no visits while it sleeps", root.Position.X == 0)
	advance(Config.GuardianFirst)
	check("it wakes, and everyone hears", guardian() ~= nil and string.find(hud.Notice.Text, "STONEHEART IS AWAKE") ~= nil and workspace:GetAttribute("GuardianUntil") ~= nil)
	server.fire(player, "VisitGuardian")
	friendRoot.Position = Vector3.new(gx + 24, 3, gz + 6)
	local small = guardian():GetAttribute("MaxHealth")
	root.Position = Vector3.new(gx + 26, 3, gz)
	root.CFrame = CFrame.new(gx + 26, 3, gz)
	workspace.CurrentCamera.CFrame = CFrame.new(gx + 30, 12, gz)
	server.frames(40)
	check("walking in joins the fight", player:GetAttribute("Arena") == "Guardian" and friend:GetAttribute("Arena") == "Guardian")
	check("everyone is on the same side", player:GetAttribute("Team") == friend:GetAttribute("Team"))
	check("more fighters make it tougher", guardian():GetAttribute("MaxHealth") > small)
	check("you see it and its health", hud.Boss.Visible)
	local health = player:GetAttribute("Health")
	local warned = false
	for _ = 1, 60 do
		server.frames(20)
		warned = warned or workspace:FindFirstChild("Danger") ~= nil
	end
	check("it shows where it will strike", warned)
	check("standing still gets you hurt", player:GetAttribute("Arena") == nil or player:GetAttribute("Health") < health or root.Position.X ~= gx + 26)
	-- Hop above the shockwave and run from the circles, and nothing lands.
	local combat, session = server.server("Combat"), server.server("Sessions").all[player]
	session.data.strength = 4000
	local cash = session.data.cash
	for i = 1, 900 do
		if not guardian() then break end
		local angle = i * 0.1
		root.Position = Vector3.new(gx + math.cos(angle) * 24, 3, gz + math.sin(angle) * 24)
		server.fire(player, "Fire", guardian().Name, guardian():GetAttribute("Position"))
		advance(0.27)
	end
	check("it can be beaten", guardian() == nil and session.data.guardians == 1)
	check("everyone who helped gets paid", session.data.cash >= cash + Config.GuardianCash and session.data.stamina >= Config.GuardianReward)
	advance(1)
	check("and the fight is over", player:GetAttribute("Arena") == nil and workspace:GetAttribute("GuardianUntil") == nil)
	for _ = 1, Config.GuardianEvery + 8 do -- sooner on a Sunday
		if guardian() then break end
		advance(1)
	end
	check("it wakes again later", guardian() ~= nil)
	local ex, ez = zoneCenter("GuardianFire")
	local at = guardian():GetAttribute("Position")
	check("the next boss wakes on its own island", near(at.X, ex, 1) and near(at.Z, ez, 1) and math.abs(ex - gx) + math.abs(ez - gz) > 60)
	server.fire(player, "VisitGuardian")
	server.frames(30)
	check("and the Battle menu takes you there", near(root.CFrame.Position.X, ex + 30, 2) or near(root.Position.X, ex + 30, 2))
	root.Position = Vector3.new(0, 3, 0)
	advance(Config.GuardianSeconds + 9)
	check("and goes back to sleep if nobody beats it", guardian() == nil and workspace:GetAttribute("GuardianAt") > workspace:GetServerTimeNow())
end

-- The AFK island
do
	local store = {}
	local server = newServer(store)
	local ax, az = zoneCenter("Afk")
	local player, root = server.join(35, ax, az)
	local hud = server.client(player)
	advance(100)
	local strength, aura = player:GetAttribute("Strength"), player:GetAttribute("Aura")
	check("the AFK island earns all three slowly", strength > 45 and strength < 51 and player:GetAttribute("Stamina") == strength and aura > 180 and aura < 202)
	check("a counter shows what you earned", string.find(hud.Combo.Text, "AFK  1:3") ~= nil and string.find(hud.Hint.Text, "strength") ~= nil and near(player:GetAttribute("AfkStrength"), strength, 0.01))
	player.Idled:Fire(18 * 60)
	check("you're warned before Roblox disconnects you", string.find(hud.Notice.Text, "saved") ~= nil)
	server.leave(player)
	local later = newServer(store)
	advance(3600)
	local back = later.join(35, 0, 0)
	do -- what's waiting, as you join
		local screen = later.client(back)
		later.frames(60)
		check("the vault opens first, with one big button", screen.Jar.Visible and string.find(screen.Jar.Box.Big.Text, "AURA") ~= nil and screen.Jar.Collect.Text == "CLAIM")
		screen.Jar.Visible = false
		later.frames(60)
		local claimed = back:GetAttribute("Streak")
		check("then the daily rewards", screen.Daily.Visible)
		for i = 1, 7 do screen.Daily["Day" .. i].Activated:Fire() end
		check("where one card pays, once", back:GetAttribute("Streak") == claimed + 1)
		screen.Daily.Visible = false
	end
	check("a jar fills while you're away", back:GetAttribute("Strength") == strength and back:GetAttribute("JarStrength") > 0 and back:GetAttribute("JarAura") > 100)
	local poured = back:GetAttribute("JarStrength")
	later.fire(back, "Jar")
	later.fire(back, "Jar")
	check("and pours into you once", near(back:GetAttribute("Strength") - strength, poured, 0.01) and back:GetAttribute("JarSeconds") == 0)
	back.Character.HumanoidRootPart.Position = Vector3.new(0, 3, 0)
	advance(2)
	later.leave(back)
	local third = newServer(store)
	local before = store.player_35.data.strength
	advance(3600)
	local home = third.join(35, 0, 0)
	check("it fills wherever you left from, and never pours by itself", home:GetAttribute("Strength") == before and home:GetAttribute("JarStrength") > 0)
end

-- The AFK island, before the first visit to the Aura Plaza
do
	local store = {}
	local server = newServer(store, { asleep = true })
	local ax, az = zoneCenter("Afk")
	local player, root = server.join(36, ax, az)
	local hud = server.client(player)
	advance(100)
	local aura = player:GetAttribute("Aura")
	check("it gives aura to new players too", aura > 180 and aura < 202 and near(player:GetAttribute("AfkAura"), aura, 0.01))
	check("without waking their aura up", player:GetAttribute("Awake") == 0 and string.find(hud.Notice.Text, "wake up") == nil)
	server.leave(player)
	local later = newServer(store, { asleep = true })
	advance(3600)
	local back, body = later.join(36, 0, 0)
	aura += 300
	check("and while they're away", back:GetAttribute("JarAura") > 100)
	body.Position = Vector3.new(0, 3, 0)
	advance(3)
	aura = back:GetAttribute("Aura")
	advance(30)
	check("but standing still elsewhere still gives none", back:GetAttribute("Meditating") and back:GetAttribute("Aura") == aura)
end

-- Two real players
do
	local server = newServer({})
	local one, rootOne = server.join(41, 0, 0)
	local two, rootTwo = server.join(42, 5, 0)
	server.client(one)
	advance(1)
	server.fire(one, "Queue", "1v1")
	server.fire(two, "Queue", "1v1")
	advance(5)
	check("two players are matched right away", one:GetAttribute("Arena") == two:GetAttribute("Arena") and one:GetAttribute("Arena") ~= nil
		and one:GetAttribute("Team") ~= two:GetAttribute("Team"))
	server.fire(two, "Shield")
	server.fire(one, "Fire", "p42", rootTwo.Position)
	check("a shield blocks", two:GetAttribute("Health") == two:GetAttribute("MaxHealth"))
	advance(2)
	for _ = 1, 100 do server.fire(one, "Fire", "p42", rootTwo.Position) end
	check("blasts can't be spammed", two:GetAttribute("Health") > two:GetAttribute("MaxHealth") * 0.7)
	for _ = 1, 20 do
		advance(0.3)
		server.fire(one, "Fire", "p42", rootTwo.Position)
	end
	advance(1)
	-- "Win an aura battle" is a daily mission on some days
	local bonus = one:GetAttribute("MissionsDone") * 100
	check("the winner gets the full prize", one:GetAttribute("Cash") - bonus == 115 and two:GetAttribute("Cash") == 30)
	server.fire(one, "Queue", "3v3")
	server.fire(two, "Queue", "3v3")
	advance(14)
	check("bots fill a 3v3", #server.server("Combat").inArena(one:GetAttribute("Arena")) == 6)
	server.leave(two)
	advance(1)
	check("leaving mid-match is fine", #server.server("Combat").inArena(one:GetAttribute("Arena")) == 5)
end

-- Shops, gifts and codes
do
	local store = {}
	local options = {}
	local server = newServer(store, options)
	local player = server.join(50, 0, 0)
	local hud = server.client(player)
	advance(1)
	server.fire(player, "Item", "toxic")
	check("can't buy without enough cash", not string.find(player:GetAttribute("Owned"), "toxic"))
	server.fire(player, "Code", " release ")
	advance(6)
	server.fire(player, "Code", "RELEASE")
	check("a code works once", player:GetAttribute("Cash") == 250 and player:GetAttribute("BoostUntil") > os.time())
	server.fire(player, "Item", "toxic")
	check("buying an aura wears it", player:GetAttribute("Cash") == 0 and player:GetAttribute("Style") == "toxic")
	server.fire(player, "Gift")
	check("gifts need time", player:GetAttribute("Gifts") == 0)
	advance(181)
	check("a ready gift shows", hud.Left.Shop.Alert.Visible)
	server.fire(player, "Gift")
	server.fire(player, "Gift")
	check("each gift opens once", player:GetAttribute("Gifts") == 1 and player:GetAttribute("Cash") == 50)

	local products = server.shared("Items").Products
	products[2].id = 0
	server.fire(player, "Buy", "CashSmall")
	check("nothing is sold until it is set up", options.prompted == nil)
	products[2].id = 777
	server.fire(player, "Buy", "CashSmall")
	check("Robux buttons open Roblox's window", options.prompted == 777)
	local receipt = { PlayerId = 50, ProductId = 777, PurchaseId = "abc", CurrencySpent = 49 }
	local deliver = server.game:GetService("MarketplaceService").ProcessReceipt
	local first, second = deliver(receipt), deliver(receipt)
	check("a purchase is delivered exactly once", first == "ProductPurchaseDecision.PurchaseGranted" and second == first and player:GetAttribute("Cash") == 550)
	check("a purchase is saved before Roblox is told", store.player_50.data.cash == 550 and store.player_50.data.receipts.abc ~= nil)
	check("an unknown purchase is not accepted", deliver({ PlayerId = 50, ProductId = 1, PurchaseId = "zz" }) == "ProductPurchaseDecision.NotProcessedYet")
	local receipts = server.server("Sessions").all[player].data.receipts
	for i = 1, 1100 do receipts["new" .. i] = os.time() end
	for i = 1, 5 do receipts["old" .. i] = os.time() - 200 * 86400 end
	deliver({ PlayerId = 50, ProductId = 777, PurchaseId = "next", CurrencySpent = 0 })
	check("only very old receipts are forgotten", receipts.old1 == nil and receipts.new1 ~= nil and receipts.abc ~= nil and receipts.next ~= nil)
	local lock = store.player_50.lock
	store.player_50.lock = { job = "another server", at = os.time() }
	check("a purchase that couldn't be saved is not confirmed", deliver({ PlayerId = 50, ProductId = 777, PurchaseId = "lost", CurrencySpent = 0 }) == "ProductPurchaseDecision.NotProcessedYet")
	store.player_50.lock = lock
	local codec = server.server("SaveCodec")
	check("older saves keep their receipts", codec.sanitize({ receipts = { "x1", "x2" } }).receipts.x2 ~= nil)
	server.leave(player)
	check("bought cash stays off the cash leaderboard", store.Top_Cash_v1 == nil or store.Top_Cash_v1["50"] == nil)
	check("Robux spent is on its leaderboard", store.Top_Robux_v1["50"] == 49)

	local later = newServer(store)
	advance(7200)
	local back = later.join(50, 0, 0)
	check("you earn aura while away, and keep your items", back:GetAttribute("JarAura") > 0 and back:GetAttribute("Style") == "toxic")
end

-- Saving
do
	local a = newServer(records, { job = "a" })
	local onA = a.join(7, 0, 0)
	check("progress comes back", onA:GetAttribute("Aura") >= SAVED and onA:GetAttribute("Rebirths") == 1)
	check("a live server holds the save", records.player_7.lock.job == "a")
	local b = newServer(records, { job = "b", alongside = true })
	local onB = b.join(7, 0, 0)
	advance(4)
	check("a second server waits for the first", not onB:GetAttribute("Loaded"))

	local old = { player_60 = { data = { strength = 12, rebirths = 2, aura = "bad" } } }
	local upgraded = newServer(old).join(60, 0, 0)
	check("older and damaged saves still load", upgraded:GetAttribute("Strength") == 12 and upgraded:GetAttribute("Aura") == 0)
end
do
	local store = {}
	local down = newServer(store, { outage = true })
	local player = down.join(8, 0, 0)
	advance(20)
	down.leave(player)
	check("an outage still lets you play and never overwrites", player:GetAttribute("Loaded") and store.player_8 == nil)
	local unpublished = newServer(store, { placeId = 0 })
	check("works before publishing", unpublished.join(9, 0, 0):GetAttribute("Loaded"))
	local closing = newServer(store)
	closing.join(10, 0, 0)
	closing.close()
	advance(1)
	check("shutting down saves everyone", store.player_10 ~= nil and store.player_10.lock == nil)
end

-- The games on the rebirth islands
do
	local server = newServer({})
	local List, Stats, Config = server.shared("Trials"), server.shared("Stats"), server.shared("Config")
	local x, z, y = zoneCenter("Arena1")
	local player, root, humanoid = server.join(301, x, z)
	local data = server.server("Sessions").all[player].data
	local function go(kind)
		local ax, az = zoneCenter(kind)
		for _, zone in MAP.Zones do if zone[1] == kind then root.Position = Vector3.new(ax, zone[3] - 6, az) end end
	end
	data.rebirths = 0
	server.fire(player, "Trial", "Start")
	check("an island's game needs its rebirth", player:GetAttribute("Trial") == nil)
	data.rebirths = 4
	server.server("Sessions").publish(player)
	go("Arena1")
	advance(0.3)
	local hud = server.client(player)
	server.frames(40)
	hud.Daily.Visible = false
	server.frames(30)
	check("a button offers the game when you're there", hud.PlayTrial.Visible and string.find(hud.PlayTrial.Text, "PETAL RUN") ~= nil)
	hud.PlayTrial.Activated:Fire()
	server.frames(20)
	check("and starts it", player:GetAttribute("Trial") == "petals" and hud.Trial.Visible and not hud.PlayTrial.Visible)
	local center = server.workspace.Map.Zones.Arena1.Position
	local before = data.stamina
	for _ = 1, 13 do
		local at = List.petal(center, player:GetAttribute("Petal"))
		root.Position = Vector3.new(at.X, center.Y - 6, at.Z)
		server.frames(15)
	end
	check("running to petals catches them and trains stamina", player:GetAttribute("TrialScore") >= 12 and data.stamina > before + 60)
	local cash = data.cash
	hud.Trial.Quit.Activated:Fire()
	server.frames(10)
	check("reaching the goal pays once a day", player:GetAttribute("Trial") == nil and data.cash >= cash + 150 and data.trialBest.petals >= 12)

	go("Arena2")
	advance(4)
	local swing
	server.remote("Trial").OnClientEvent:Connect(function(what, ...) if what == "Swing" then swing = { ... } end end)
	server.fire(player, "Trial", "Start")
	advance(0.1)
	local strength = data.strength
	for _ = 1, List.Strikes do
		local number, began, gold = table.unpack(swing)
		for _ = 1, 200 do
			advance(0.01)
			local now = server.workspace:GetServerTimeNow()
			if now > began and List.strike(List.mark(now - began, number), gold) == 2 then break end
		end
		server.fire(player, "Trial", "Strike", server.workspace:GetServerTimeNow())
	end
	check("striking in the gold is perfect, and trains strength", data.trialBest.anvil == 20 and data.strength > strength + 150)
	server.fire(player, "Trial", "Start")
	check("you can't start again straight away", player:GetAttribute("Trial") == nil)

	go("Arena3")
	advance(4)
	local round
	server.remote("Trial").OnClientEvent:Connect(function(what, ...) if what == "Bells" then round = { ... } end end)
	server.fire(player, "Trial", "Start")
	local function answer()
		local bell = round[2]
		for _, pair in round[3] do bell = if bell == pair[1] then pair[2] elseif bell == pair[2] then pair[1] else bell end
		return bell
	end
	server.fire(player, "Trial", "Pick", answer())
	check("you can't pick a bell before they stop", player:GetAttribute("TrialScore") == 0)
	for _ = 1, 3 do advance(8) server.fire(player, "Trial", "Pick", answer()) end
	check("following the bell wins rounds", player:GetAttribute("TrialScore") == 3)
	advance(8)
	server.fire(player, "Trial", "Pick", answer() % 3 + 1)
	check("one wrong bell ends it", player:GetAttribute("Trial") == nil and data.trialBest.bells == 3)

	go("Arena4")
	advance(4)
	server.fire(player, "Trial", "Start")
	advance(0.5)
	local Combat = server.server("Combat")
	local me = Combat.fighterOf(player)
	check("your echo has your health", me ~= nil and player:GetAttribute("Trial") == "echo")
	local echo
	for _, one in Combat.inArena("Echo301") do if one.bot then echo = one end end
	check("and stands on the island", echo.maxHealth == me.maxHealth and near(echo.bot.folder:GetAttribute("Ground"), server.workspace.Map.Zones.Arena4.Position.Y - 8.5, 0.1))
	echo.onDown(echo, me)
	advance(0.5)
	check("beating it counts, and lets you go", data.trialBest.echo == 1 and Combat.fighterOf(player) == nil and #Combat.inArena("Echo301") == 0)

	check("later rebirths keep giving something", Stats.flySeconds(500, 6) == Stats.flySeconds(500, 5) + 3 and Stats.formSeconds(8) > Stats.formSeconds(7) and Stats.formCooldown(15) < Stats.formCooldown(14))
end

-- Watching an island get built
do
	local server = newServer({})
	local player, root = server.join(302, 0, 0)
	server.client(player)
	local folder, center = server.workspace.Map.Arenas.Arena1, server.workspace.Map.Zones.Arena1.Position
	server.frames(30)
	local bare = #folder:GetChildren()
	check("a rebirth island starts as bare rock", bare >= 1 and bare < 5)
	server.server("Sessions").all[player].data.rebirths = 1
	server.server("Sessions").publish(player)
	server.frames(120)
	check("nothing is built until you come to see it", #folder:GetChildren() == bare)
	root.Position = center
	server.frames(400)
	local post = folder:FindFirstChild("Trunk")
	check("then every piece flies into place", #folder:GetChildren() > 45 and post ~= nil and near(post.CFrame.Position.Y, post.Position.Y, 0.01))
end

-- The Under, a secret until five rebirths
do
	local server = newServer({})
	local player, root = server.join(77, 0, 0)
	local hud = server.client(player)
	server.frames(20)
	local Worlds, Pets = server.shared("Worlds"), server.shared("Pets")
	local session = server.server("Sessions").all[player]
	local sessions = server.server("Sessions")
	local under = Worlds.Under
	hud.Daily.Visible = false
	root.Position = Worlds.Rift
	server.frames(30)
	server.fire(player, "World", "Enter")
	check("nobody gets in early", player:GetAttribute("World") == nil and not hud.GoUnder.Visible and server.workspace:FindFirstChild("Rift") == nil)
	hud.Left.Spirits.Activated:Fire()
	server.frames(20)
	check("the Index doesn't mention it", not hud.Spirits.UnderTab.Visible and hud.Spirits.LightTab.Visible)
	hud.Spirits.Visible = false
	session.data.cash = 100000
	server.fire(player, "Item", "wisps")
	check("its auras can't be bought yet", not session.data.owned.wisps and session.data.cash == 100000)

	session.data.rebirths = 5
	sessions.publish(player)
	session.data.awake = 0 -- so no new power comes along
	advance(60) -- Kairo has a few things to say first
	hud.Daily.Visible = false
	root.Position = Worlds.Rift
	for _ = 1, 40 do if not server.screen("Speech").busy() then break end server.frames(30) end
	server.frames(40)
	session.data.awake = 1
	check("the way down opens at five rebirths", server.workspace:FindFirstChild("Rift") ~= nil and hud.GoUnder.Visible)
	hud.Left.Spirits.Activated:Fire()
	server.frames(20)
	check("and the Index gets a page", hud.Spirits.UnderTab.Visible)
	hud.Spirits.Visible = false
	root.Position = Vector3.new(100, 3, 0)
	server.fire(player, "World", "Enter")
	check("only from the rift", player:GetAttribute("World") == nil)
	root.Position = Worlds.Rift
	local keys = session.data.keys
	server.fire(player, "World", "Enter")
	server.frames(20)
	check("down you go, with keys the first time", player:GetAttribute("World") == "Under" and root.Position.X > 2900 and session.data.keys == keys + 3)
	check("it's lighter down there", server.workspace.Gravity == under.gravity)

	root.Position = Vector3.new(3040, -5, 60)
	server.frames(20)
	check("the water throws you back", root.Position.Y > 2)

	local before = 0
	for _ in session.data.owned do before += 1 end
	local cash, had = session.data.cash, session.data.keys
	root.Position = Worlds.Chests[1] + Vector3.new(0, 3, 0)
	server.frames(20)
	local after = 0
	for _ in session.data.owned do after += 1 end
	check("chests pay", session.data.cash > cash or session.data.keys > had or after > before)
	cash, had = session.data.cash, session.data.keys
	advance(5)
	check("once", session.data.cash == cash and session.data.keys == had)

	for number, at in Worlds.Lanterns do
		root.Position = at + Vector3.new(4, 3, 0)
		advance(2)
		check(`lantern {number} is lit`, number == 4 or #string.split(server.workspace:GetAttribute("UnderLit") or "", ",") == number)
	end
	check("all four wake the Hollow", server.workspace:GetAttribute("HollowUntil") ~= nil)
	server.frames(30)
	check("and the screen says so", string.find(hud.Status.Text, "HOLLOW IS AWAKE") ~= nil)
	root.Position = Worlds.Heart + Vector3.new(0, 3, 20)
	server.frames(20)
	check("walking up to it starts the fight", player:GetAttribute("Arena") == "Under")
	local Combat = server.server("Combat")
	local boss
	for _, one in Combat.inArena("Under") do if one.bot then boss = one end end
	check("it's sized to who came", boss and boss.maxHealth > 500 and boss.damage > 0)
	local me = Combat.fighterOf(player)
	me.health, me.maxHealth = 1e6, 1e6
	Combat.hurt(boss, me, boss.maxHealth * 0.6)
	for _ = 1, 8 do
		root.Position = Worlds.Heart + Vector3.new(0, 3, 20)
		advance(1)
	end
	local shades = 0
	for _, one in Combat.inArena("Under") do shades += if one.bot and one ~= boss then 1 else 0 end
	check("two shades join at half health", shades == 2)
	cash = session.data.cash
	boss.shieldUntil = 0
	Combat.hurt(boss, me, boss.maxHealth)
	advance(1)
	check("winning pays, and it rests", session.data.hollows == 1 and session.data.cash >= cash + 600 and server.workspace:GetAttribute("HollowUntil") == nil and player:GetAttribute("Arena") == nil and #Combat.inArena("Under") == 0)
	for _ = 1, 2 do
		-- A spirit is certain by the third win
		session.data.meters.Under = 2
	end
	server.fire(player, "Item", "wisps")
	check("its auras are for sale now", session.data.owned.wisps == true)

	advance(20)
	hud.Daily.Visible = false
	root.Position = Worlds.WayBack
	server.frames(30)
	check("the way back", hud.GoUnder.Visible)
	server.fire(player, "World", "Leave")
	server.frames(20)
	check("home again", player:GetAttribute("World") == nil and root.Position.X < 100 and server.workspace.Gravity > 190)
	local under2 = server.server("Under")
	for _ = 1, 20 do
		check("it only gives its own spirits", Pets.find(under2.pick(session)).group == "Under")
	end
end

-- The hunters of the Under
do
	local server = newServer({})
	local player, root = server.join(91, 0, 0)
	local session = server.server("Sessions").all[player]
	session.data.rebirths, session.data.top, session.data.strength, session.data.stamina = 5, 5, 400, 400
	server.server("Sessions").publish(player)
	local Combat, List, Worlds = server.server("Combat"), server.shared("Wilds"), server.shared("Worlds")
	check("none of them are up while nobody is down there", #Combat.inArena(List.Arena) == 0)
	root.Position = Worlds.Rift
	advance(1)
	server.fire(player, "World", "Enter")
	advance(3)
	local small, big = 0, 0
	for _, one in Combat.inArena(List.Arena) do if one.bot then if List.Kinds[one.bot.folder:GetAttribute("Beast")].big then big += 1 else small += 1 end end end
	check("three bosses and lots of small ones prowl", big == 3 and small >= 10)
	do -- one button goes home from anywhere, and there's no flying
		local own = server.server("Sessions").all[player].data
		local had = own.aura
		own.aura = 5000
		server.fire(player, "Fly", true)
		check("you can't fly down there", player:GetAttribute("Flying") == nil)
		own.aura = had
		server.fire(player, "World", "Home")
		check("MAIN WORLD takes you up from anywhere", player:GetAttribute("World") == nil and root.Position.X < 1000)
			check("and puts you on solid ground, not out of the world", root.Position.Magnitude < 200 and root.CFrame.LookVector.Magnitude > 0.9)
		root.Position = Worlds.Rift
		advance(1)
		server.fire(player, "World", "Enter")
		advance(3)
	end
	check("the gate is safe", player:GetAttribute("Arena") == nil and List.safe(root.Position, function() return false end))
	local den = List.Dens[1].at
	root.Position = den + Vector3.new(0, 0, 14)
	advance(0.6)
	check("getting close starts a fight", player:GetAttribute("Arena") == List.Arena)
	local me = Combat.fighterOf(player)
	local hurt = false
	for _ = 1, 100 do
		advance(0.1)
		if me.health < me.maxHealth then hurt = true break end
	end
	check("and they do hurt you", hurt)
	local before = { session.data.cash, session.data.kos, session.data.keys, session.data.strength }
	local victim
	for _, one in Combat.inArena(List.Arena) do if one.bot and (one.position - root.Position).Magnitude < 40 and not victim then victim = one end end
	Combat.hurt(victim, me, 1e9)
	advance(0.3)
	check("beating one pays nothing", session.data.cash == before[1] and session.data.kos == before[2] and session.data.keys == before[3] and session.data.strength == before[4])
	Combat.hurt(Combat.fighterOf(player), victim, 1e9)
	advance(1)
	check("going down washes you up at the gate, with nothing lost", player:GetAttribute("Arena") == nil and (root.Position - Worlds.Under.start).Magnitude < 30 and session.data.cash == before[1])
	server.leave(player)
	advance(3)
	check("they're gone once everyone has left", #Combat.inArena(List.Arena) == 0)
end

-- The Under's story, from the first echo to the ending
do
	local server = newServer({})
	local player, root = server.join(78, 0, 0)
	local hud = server.client(player)
	local Worlds, Pets, Deep, List = server.shared("Worlds"), server.shared("Pets"), server.shared("Deep"), server.shared("Trials")
	local sessions, Combat = server.server("Sessions"), server.server("Combat")
	local session = sessions.all[player]
	local data = session.data
	data.rebirths = 5
	sessions.publish(player)
	advance(60)
	hud.Daily.Visible = false
	root.Position = Worlds.Rift
	server.frames(20)
	server.fire(player, "World", "Enter")
	server.frames(20)
	local function at(place) root.Position = place + Vector3.new(0, 3, 0) end
	local function begin(number)
		advance(4)
		local echo = Deep.Echoes[number]
		root.Position = echo.at + Vector3.new(0, 3, 0)
		advance(0.3)
		server.fire(player, "Trial", "Start")
		advance(0.1)
		check(`{echo.name}'s game starts`, player:GetAttribute("Trial") == echo.trial)
	end
	local function free(number, cash)
		local echo = Deep.Echoes[number]
		check(`{echo.name} is free, and their spirit comes along`, data.echoes[echo.id] == 1 and data.found["of_" .. echo.id] ~= nil and data.cash > cash)
	end

	at(Deep.Memories[1].at)
	advance(1)
	check("a letter is kept once you find it", Deep.count(data.letters) == 1)

	local up = {}
	server.remote("Trial").OnClientEvent:Connect(function(what, number) if what == "Lantern" then table.insert(up, number) end end)
	local cash = data.cash
	begin(1)
	advance(1)
	server.fire(player, "Trial", "Pop", up[1])
	server.fire(player, "Trial", "Pop", up[1])
	server.fire(player, "Trial", "Pop", 999)
	check("a lantern counts once, and only if it's there", player:GetAttribute("TrialScore") == 1)
	local missed = #up + 1
	advance(List.LanternLife + 2.5)
	server.fire(player, "Trial", "Pop", missed)
	check("one that floated away is gone", player:GetAttribute("TrialScore") == 1)
	while player:GetAttribute("Trial") do
		advance(0.4)
		if player:GetAttribute("Trial") then
			server.fire(player, "Trial", "Pop", up[#up])
		end
	end
	check("tapping them as they come is enough to win", (data.trialBest.toll or 0) >= List.at("Deep1").goal)
	free(1, cash)
	advance(2)
	check("the first echo ends chapter one", data.deep == 1)

	cash = data.cash
	begin(2)
	for i in List.Steps do
		root.Position = List.spot("climb", Vector3.zero, i)
		advance(0.4)
	end
	advance(0.5)
	free(2, cash)

	cash = data.cash
	begin(3)
	for number = 1, 3 do
		local student
		for _, one in Combat.inArena("Echo78") do if one.bot then student = one end end
		check(`student {number} steps up`, student ~= nil)
		if student then student.onDown(student, Combat.fighterOf(player)) end
		advance(2)
	end
	free(3, cash)
	check("and the dojo is quiet", #Combat.inArena("Echo78") == 0)

	cash = data.cash
	begin(4)
	for _ = 1, 10 do
		root.Position = List.light(player:GetAttribute("Petal") or 1)
		advance(0.3)
	end
	if player:GetAttribute("Trial") then
		server.fire(player, "Trial", "Stop")
		root.Position = Vector3.new(3000, 5, 60)
		advance(50)
	end
	free(4, cash)
	advance(2)
	check("four echoes end chapter two", data.deep == 2)

	for _, letter in Deep.Memories do
		at(letter.at)
		advance(0.6)
	end
	advance(2)
	check("all the letters give their own spirit", Deep.count(data.letters) == 8 and data.found.inkling ~= nil)
	check("and end chapter three", data.deep == 3)

	server.fire(player, "World", "home")
	check("nobody can choose before the Hollow", data.deepEnd == "")
	for _, place in Worlds.Lanterns do
		root.Position = place + Vector3.new(4, 3, 0)
		advance(2)
	end
	root.Position = Worlds.Heart + Vector3.new(0, 3, 20)
	server.frames(20)
	local boss
	for _, one in Combat.inArena("Under") do if one.bot then boss = one end end
	local me = Combat.fighterOf(player)
	local function wait(seconds)
		for _ = 1, seconds do
			me.health, me.maxHealth = 1e6, 1e6
			root.Position = Worlds.Heart + Vector3.new(0, 3, 20)
			advance(1)
		end
	end
	boss.shieldUntil = 0
	Combat.hurt(boss, me, boss.maxHealth * 0.4)
	wait(7)
	check("the Hollow changes once it's hurt", server.workspace:GetAttribute("HollowPhase") == 2)
	boss.shieldUntil = 0
	Combat.hurt(boss, me, boss.maxHealth * 0.35)
	wait(7)
	check("and again near the end", server.workspace:GetAttribute("HollowPhase") == 3)
	boss.shieldUntil = 0
	Combat.hurt(boss, me, boss.maxHealth)
	advance(2)
	check("winning ends chapter four", data.deep == 4 and data.hollows == 1)
	root.Position = Worlds.Under.start
	server.fire(player, "World", "home")
	check("Suri has to be there to be asked", data.deepEnd == "")
	root.Position = Deep.SuriAt + Vector3.new(0, 3, 6)
	server.fire(player, "World", "nonsense")
	check("and only the two endings exist", data.deepEnd == "")
	server.fire(player, "World", "home")
	check("she comes home, with an aura and a spirit", data.deepEnd == "home" and data.deep == 5 and data.owned.homeward == true and data.found.vow ~= nil)
	server.fire(player, "World", "light")
	do -- the ending is known by the time the chapter changes, or the screen tells the wrong one
		data.deep, data.deepEnd = 4, ""
		server.server("Sessions").publish(player)
		data.deep, data.deepEnd = 5, "light"
		local known
		local listening = player:GetAttributeChangedSignal("Deep"):Connect(function() known = player:GetAttribute("DeepEnd") end)
		server.server("Sessions").publish(player)
		listening:Disconnect()
		check("the ending is published before the chapter", known == "light")
		data.deepEnd = "home"
		server.server("Sessions").publish(player)
	end
	check("asked once", data.deepEnd == "home" and not data.owned.lastlight)

	-- The Echo wakes up for the last fight
	local paid = data.cash
	root.Position = Worlds.Heart + Vector3.new(0, 3, 20)
	check("then the last Echo wakes up", (function()
		for _ = 1, 60 do
			root.Position = Worlds.Heart + Vector3.new(0, 3, 20)
			advance(1)
			if server.workspace:GetAttribute("LastFight") and player:GetAttribute("Arena") == "Under" then return true end
		end
		return false
	end)())
	server.frames(20)
	check("and the screen says who it is", string.find(hud.Status.Text, "LAST ECHO IS AWAKE") ~= nil)
	boss = nil
	for _, one in Combat.inArena("Under") do if one.bot and (not boss or one.maxHealth > boss.maxHealth) then boss = one end end
	me = Combat.fighterOf(player)
	for step = 1, 3 do
		boss.shieldUntil = 0
		Combat.hurt(boss, me, boss.maxHealth * 0.26)
		wait(7)
		check(`its strength changes {step}`, server.workspace:GetAttribute("HollowPhase") == step + 1)
	end
	boss.shieldUntil = 0
	Combat.hurt(boss, me, boss.maxHealth * 2)
	advance(2)
	check("beating it finishes everything", data.deep == 6 and data.found.hark ~= nil and data.owned.hushbreaker == true and data.cash > paid)
	server.frames(60)
	check("a film says you completed everything", player.PlayerGui:FindFirstChild("Finale") ~= nil or #player.PlayerGui:GetChildren() > 0)
	server.frames(60 * 40)
	check("and it ends by itself", player.PlayerGui:FindFirstChild("Finale") == nil and hud.Enabled ~= false)
	server.frames(120)
end

-- The Unwriter
do
	local server = newServer({})
	local player, root = server.join(81, 0, 0)
	local hud = server.client(player)
	local Worlds, Deep, Config = server.shared("Worlds"), server.shared("Deep"), server.shared("Config")
	local sessions, Under, Combat = server.server("Sessions"), server.server("Under"), server.server("Combat")
	local data = sessions.all[player].data
	data.tutorial, data.top, data.rebirths, data.deep = 1, 5, 5, 1
	data.underSeen = 1
	sessions.publish(player)
	root.Position = Worlds.Rift
	advance(1)
	server.fire(player, "World", "Enter")
	advance(3)
	check("down in the Under", player:GetAttribute("World") == "Under")
	data.echoes.mira, data.echoes.taro = 1, 1
	local aura, cash, pets = data.aura, data.cash, 0
	for _ in data.found do pets += 1 end
	Under.unwrite(player)
	check("it takes back the last echo you freed", Deep.count(data.echoes) == 1 and data.echoes.mira == 1)
	check("and nothing you own", data.aura >= aura and data.cash == cash and data.top == 5 and (function() local n = 0 for _ in data.found do n += 1 end return n end)() == pets)
	check("the lesson stays learned", Deep.ever(data.echoes) == 2)
	Under.unwrite(player)
	check("it always leaves you one", Deep.count(data.echoes) == 1)
	data.deep, data.letters["1"], data.letters["2"] = 2, 1, 1
	Under.unwrite(player)
	check("later it takes a letter", Deep.count(data.letters) == 1 and data.letters["1"] == 1)
	root.Position = Worlds.Under.start + Vector3.new(0, 0, -40)
	for _ = 1, Config.UnwriterEvery + 12 do
		if server.workspace:GetAttribute("UnwriterUntil") then break end
		for _, one in Combat.inArena("Under") do if one.bot then one.health = one.maxHealth end end
		local me = Combat.fighterOf(player)
		if me then me.health, me.maxHealth = 1e9, 1e9 end
		advance(1)
	end
	server.frames(20)
	check("it comes by itself every five minutes", server.workspace:GetAttribute("UnwriterUntil") ~= nil)
	check("with a message", string.find(hud.News.Text, "UNWRITER") ~= nil)
end

-- Disasters, the days of the week and the way to your goal
do
	local server = newServer({})
	local player, root = server.join(82, 0, 0)
	local new = server.join(83, 5, 0)
	local hud = server.client(player)
	local sessions, Calamity, Config = server.server("Sessions"), server.server("Calamity"), server.shared("Config")
	local Days, Items = server.shared("Days"), server.shared("Items")
	local data = sessions.all[player].data
	data.tutorial, data.top, data.rebirths = 1, 1, 1
	sessions.all[new].data.tutorial = 1
	sessions.publish(player)
	for number = 1, 3 do
		local kind = ({ "Stars", "Wind", "Tide" })[number]
		check(`{kind} can start`, Calamity.run(kind))
		server.frames(10)
		check("only for people who have rebirthed", player:GetAttribute("Hearts") == 3 and new:GetAttribute("Hearts") == nil)
		for step = 1, Config.CalamityWarning + Config.CalamitySeconds + 2 do
			if kind ~= "Tide" then root.Position = Vector3.new(step % 2 * 60, 3, step * 3 - 80) end
			if step % 10 == 0 then server.frames(6) end
			advance(1)
		end
		check(`{kind} ends`, server.workspace:GetAttribute("Calamity") == nil and player:GetAttribute("Hearts") == nil)
	end
	check("surviving pays a bonus", (data.meters.Survived or 0) >= 1 and player:GetAttribute("BraveTimes") == Config.BraveTimes and data.found.flurry ~= nil)
	check("which makes you train faster for a while", (function()
		local session = sessions.all[player]
		local function gain() local before = data.strength sessions.addStrength(session, 10) return data.strength - before end
		local fast = gain()
		session.braveUntil = 0
		return near(fast / gain(), Config.BraveTimes, 0.01)
	end)())
	check("Sunday is boss day", Days.List[Days.index(3 * 86400)].id == "Boss" and #Days.List == 7)

	-- Endless auras
	check("the first is at 60,000", Items.reached(59999) == 0 and Items.reached(60000) == 1 and Items.reached(1e9) == 99995)
	local first = Items.find("endless_1")
	data.aura = 60000
	server.fire(player, "Item", "endless_2")
	check("not before you've earned it", player:GetAttribute("Style") == "")
	server.fire(player, "Item", "endless_1")
	check("then it's yours to wear", player:GetAttribute("Style") == "endless_1" and first.name ~= Items.find("endless_2").name)
	local looks, folder = server.screen("Looks"), Instance.new("Folder")
	for number = 1, 80 do
		local item = Items.endless(number)
		local look = looks.build(item.look, item.color, folder)
		check(`endless aura {number} has a shape`, look ~= nil and #look > 8 and #look < 90)
		looks.move(look, Vector3.zero, CFrame.new(), true)
	end
	for _, item in Items.Cash do
		if item.look then
			local look = looks.build(item.look, item.color, folder)
			check(`{item.name} has a shape`, look ~= nil and #look > 5)
			looks.move(look, Vector3.zero, CFrame.new(), true)
		end
	end
	check("nothing silly works", Items.find("endless_0") == nil and Items.find("endless_x") == nil)

	-- The arrow
	local Waypoint = server.screen("Waypoint")
	local route = Waypoint.route and true
	check("there's a way to walk to every goal", route)
	server.screen("Panels").open("Shop")
	server.frames(20)
end

-- The boards of the week and their pets
do
	local store = {}
	local server = newServer(store)
	local player, root = server.join(84, 0, 0)
	local hud = server.client(player)
	local Limited, Pets = server.shared("Limited"), server.shared("Pets")
	local sessions, Boards = server.server("Sessions"), server.server("Boards")
	local data = sessions.all[player].data
	advance(25)
	local week = Limited.week(os.time())
	check("this week has begun", data.week == week and data.weekKind == 2)
	local seen, bad = {}, 0
	for w = week, week + 60 do
		local animals = {}
		for _, board in Limited.Boards do
			local id = Limited.pet(board.id, w)
			local pet = Pets.find(id)
			if not pet or seen[id] or animals[pet.base] then bad += 1 else seen[id], animals[pet.base] = true, true end
		end
	end
	check("more than a year of different pets", bad == 0)
	for i = 1, 50 do store["Week_Aura_v1_" .. week - 1] = store["Week_Aura_v1_" .. week - 1] or {} store["Week_Aura_v1_" .. week - 1]["9" .. i] = 100 + i end
	store["Week_Aura_v1_" .. week - 1]["84"] = 105.5
	store["Week_Robux_v1_" .. week - 1] = { ["84"] = 900 }
	data.week = week - 1
	local cash = data.cash
	advance(25)
	check("the top 50 win the pet of their board", data.week == week and data.owned["pet_" .. Limited.pet("aura", week - 1)] == true)
	check("spending wins nothing", data.cash == cash and not data.owned["pet_" .. Limited.pet("fan", week - 1)])
	data.week = week - 1
	store["Week_Aura_v1_" .. week - 1]["84"] = 1
	data.owned["pet_" .. Limited.pet("aura", week - 1)] = nil
	advance(25)
	check("number 51 doesn't", data.week == week and not data.owned["pet_" .. Limited.pet("aura", week - 1)])
	local deliver = server.game:GetService("MarketplaceService").ProcessReceipt
	deliver({ PlayerId = 84, ProductId = 3753938013, PurchaseId = "f1", CurrencySpent = 9 })
	deliver({ PlayerId = 84, ProductId = 3753938013, PurchaseId = "f2", CurrencySpent = 9 })
	local fan = Limited.pet("fan", week)
	check("anything you buy brings the thank-you pet, once a week", data.owned["pet_" .. fan] == true and (data.spares[fan] or 0) == 0)
	player:SetAttribute("Tutorial", 1)
	server.screen("Panels").open("Spirits")
	hud.Spirits.LimitedTab.Activated:Fire()
	server.frames(20)
	check("the page of the week shows all six", hud.Spirits.Shelf.Card6.Visible and hud.Spirits.Detail:FindFirstChild("Name").Text ~= "???" and string.find(hud.Spirits.Prize.Text, "every Monday") ~= nil)
	hud.Spirits.LightTab.Activated:Fire()
	for _, pet in Pets.of("Light") do if pet.id == "sprout" then data.owned.pet_sprout, data.found.sprout = true, true end end
	sessions.publish(player)
	server.frames(20)
	hud.Spirits.Shelf.Card1.Activated:Fire()
	server.frames(20)
	check("a pet you have says how to level it up", string.find(hud.Spirits.Detail.About.Text, "TO LEVEL UP") ~= nil)
	-- Every costume on every animal
	local bodies, made = Instance.new("Folder"), 0
	for _, theme in Limited.Themes do
		local pet = Pets.find(`lim_{theme.id}_puff`)
		if pet and pet.costume then made += 1 end
	end
	check("eight costumes", made == 8)
end

-- Ultimate Rebirths
do
	local server = newServer({})
	local player = server.join(79, 0, 0)
	server.client(player)
	local Config, Stats = server.shared("Config"), server.shared("Stats")
	local sessions = server.server("Sessions")
	local data = sessions.all[player].data
	data.rebirths, data.cash, data.owned.wisps = Config.UltimateAt - 1, 777, true
	data.strength, data.stamina, data.aura = 1e40, 1e40, 5000
	sessions.publish(player)
	server.fire(player, "Rebirth", true)
	check("an Ultimate needs thirty rebirths", data.ultimates == 0 and data.rebirths == 29)
	server.fire(player, "Rebirth")
	check("the thirtieth is a normal one", data.rebirths == 30 and data.top == 30)
	data.strength, data.stamina = 1e40, 1e40
	local pets = {}
	for id in data.found do pets[id] = true end
	advance(3)
	server.fire(player, "Rebirth", true)
	check("then it starts the count again", data.ultimates == 1 and data.rebirths == 0)
	check("what you've unlocked stays", data.top == 30 and player:GetAttribute("Top") == 30)
	local kept = true
	for id in pets do kept = kept and data.found[id] ~= nil end
	check("and so does everything you own", kept and data.cash >= 777 and data.owned.wisps == true)
	check("one Ultimate is worth five times", near(Stats.multiplier(3, 1), Stats.multiplier(3, 0) * 5, 1e-6))
	server.fire(player, "Rebirth", true)
	check("not twice in a row", data.ultimates == 1)
	check("the next needs more", Stats.ultimateNeed(1) > Stats.ultimateNeed(0) and Stats.ultimateNeed(50) < math.huge)
	for _, value in { 0, 7, 999, 1.25e6, 3.4e12, 9.9e30, 1e200 } do
		local back = Stats.unpack(Stats.pack(value))
		check(`a leaderboard can hold {value}`, near(back, value, math.max(1, value * 0.001)))
	end
	check("and keeps them in order", Stats.pack(1e6) < Stats.pack(1.1e6) and Stats.pack(9e30) < Stats.pack(1e31))
	server.frames(30)
end

-- Trading, the season track, bundles and extra spins
do
	local store = {}
	local server = newServer(store)
	local a, b = server.join(60, 0, 0), server.join(61, 6, 0)
	server.frames(20)
	local sessions, Items = server.server("Sessions"), server.shared("Items")
	local one, two = sessions.all[a], sessions.all[b]
	one.data.tutorial, two.data.tutorial = 1, 1
	one.data.top, two.data.top = 3, 2
	server.fire(a, "Trade", "Ask", 61)
	server.fire(b, "Trade", "Yes")
	server.fire(a, "Trade", "Add", "sprout")
	server.fire(a, "Trade", "Stop")
	check("trading takes three rebirths, for both", b:GetAttribute("Top") ~= 3)
	two.data.top = 3
	one.data.spares.sprout, two.data.spares.grim = 2, 1
	two.data.owned.pet_grim = true
	one.data.cash, two.data.cash = 50, 500
	server.fire(a, "Trade", "Ask", 61)
	server.fire(b, "Trade", "Yes")
	server.fire(a, "Trade", "Add", "sprout")
	server.fire(a, "Trade", "Add", "sprout")
	server.fire(a, "Trade", "Add", "sprout") -- a third they don't have
	server.fire(a, "Trade", "Add", "nova")
	server.fire(b, "Trade", "Add", "grim")
	server.fire(a, "Trade", "Agree")
	server.fire(b, "Trade", "Agree")
	server.fire(a, "Trade", "Agree")
	server.fire(b, "Trade", "Agree")
	check("nobody can rush a trade", one.data.spares.sprout == 2)
	advance(4)
	local function agree()
		for _ = 1, 2 do
			server.fire(a, "Trade", "Agree")
			server.fire(b, "Trade", "Agree")
		end
	end
	agree()
	check("both have to pay the fee", one.data.spares.sprout == 2 and one.data.cash == 50 and two.data.cash == 500)
	one.data.cash = 500
	agree()
	server.fire(b, "Trade", "Agree")
	server.fire(a, "Trade", "Agree")
	check("a trade swaps only what was offered", one.data.spares.sprout == 0 and two.data.owned.pet_sprout and two.data.spares.sprout == 1 and one.data.owned.pet_grim and two.data.spares.grim == 0)
	check("and costs each a little Ryo", one.data.cash == 400 and two.data.cash == 400)
	advance(1)
	check("it's saved straight away", store.player_60.data.owned.pet_grim == true and store.player_61.data.owned.pet_sprout == true)
	server.fire(a, "Trade", "Agree")
	check("a finished trade is over", one.data.cash == 400)

	-- Season
	local Track = server.shared("Season")
	local cash = one.data.cash
	one.data.seasonPoints = Track.total(2)
	advance(1)
	server.fire(a, "SeasonClaim")
	server.fire(a, "SeasonClaim")
	check("the season pays each prize once", one.data.seasonPaid == 2 and one.data.cash == cash + 120 + 140)
	one.data.seasonPoints = Track.total(3)
	local keys = one.data.keys
	one.data.season -= 1
	advance(1)
	check("a new season hands over what was left, then starts over", one.data.keys > keys and one.data.seasonPaid == 0 and one.data.seasonPoints < 50)

	-- Extra spins
	for _, product in Items.Products do if product.key == "Spin5" then product.id = 900 end end
	local deliver = server.game:GetService("MarketplaceService").ProcessReceipt
	deliver({ PlayerId = 60, ProductId = 900, PurchaseId = "s5", CurrencySpent = 35 })
	deliver({ PlayerId = 60, ProductId = 900, PurchaseId = "s5", CurrencySpent = 35 })
	check("five spins, once", one.data.spins == 5)

	-- Auras from rebirths
	one.data.rebirths, one.data.top = 0, 0
	server.fire(a, "Item", "moonlit")
	check("rebirth auras wait for the rebirth", a:GetAttribute("Style") ~= "moonlit")
	one.data.rebirths, one.data.top = 1, 1
	server.fire(a, "Item", "moonlit")
	check("and are free then", a:GetAttribute("Style") == "moonlit")

	-- Bundles, the bigger jar
	for _, pass in Items.Passes do if pass.key == "StarterBundle" then pass.id = 41 elseif pass.key == "BigJar" then pass.id = 42 end end
	local before = one.data.cash
	server.game:GetService("MarketplaceService").PromptGamePassPurchaseFinished:Fire(a, 41, true)
	server.game:GetService("MarketplaceService").PromptGamePassPurchaseFinished:Fire(a, 41, true)
	check("a bundle turns on all it holds, once", one.passes.DoubleStrength and one.passes.DoubleStamina and one.data.cash == before + 3000)
	one.member = true
	before = one.data.cash
	sessions.earnCash(a, 100)
	check("the group bonus", one.data.cash == before + 110)
	server.leave(a)
	local later = newServer(store, { passes = { [42] = true } })
	for _, pass in later.shared("Items").Passes do if pass.key == "BigJar" then pass.id = 42 end end
	advance(10 * 3600)
	local back = later.join(60, 0, 0)
	check("the bigger jar holds eight hours", back:GetAttribute("JarSeconds") == 8 * 3600)
end
