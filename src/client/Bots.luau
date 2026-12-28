--!strict
-- Draws everyone the game controls: the runners on the track, and the bots you
-- fight. The server says where bots are and what they do, and this brings them
-- to life on your screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Climb = require(Shared:WaitForChild("Climb"))
local Config = require(Shared:WaitForChild("Config"))
local Track = require(Shared:WaitForChild("Track"))
local Friends = require(script.Parent.Friends)
local Glow = require(script.Parent.Glow)
local People = require(script.Parent.People)
local Popup = require(script.Parent.Popup)
local Ui = require(script.Parent.Ui)

type Runner = { person: People.Person, stride: number, placed: boolean, isFriend: boolean, warned: boolean? }
type Fighter = {
	person: People.Person,
	friend: Friends.Friend?,
	place: string, -- where the friend is being used
	waiting: boolean, -- avatars were still loading, so it may turn into a friend
	placed: boolean, -- has been put somewhere at least once
	seed: number,
	position: Vector3,
	velocity: Vector3,
	ground: number,
	blinks: number,
	yaw: number,
	stride: number,
	pose: People.Pose,
	fill: Frame,
	tag: BillboardGui,
	health: number,
	shots: number,
	castUntil: number,
	castLeft: boolean, -- which hand threw the last blast
	flinchUntil: number,
	nextGlow: number,
}
type Fallen = { person: People.Person, base: CFrame, pose: People.Pose, since: number }

local ENEMY, ALLY = Color3.fromRGB(255, 70, 70), Color3.fromRGB(80, 200, 255)
local NIGHT, HUSH = Color3.fromRGB(20, 16, 34), Color3.fromRGB(150, 128, 214)
local BACK = Color3.fromRGB(45, 48, 62)
local SHADE = Color3.fromRGB(150, 104, 255)
local FEET = 2.9 -- how far a bot's feet are below its position
local GROUND = 0.5
local TOO_FAR = 340 -- people past this are too small to see moving
local NEARER = 130 -- the same, on a phone
local FALL_SECONDS, LIE_SECONDS = 0.45, 1.4

local runners: { Runner } = {}
local fighters: { [Instance]: Fighter } = {}
local fallen: { Fallen } = {}

-- A health bar that floats over something
local function healthBar(name: string, color: Color3, parent: Instance, isEcho: boolean): (BillboardGui, Frame)
	local gui = Instance.new("BillboardGui")
	gui.Name = "HealthBar"
	gui.Size = UDim2.fromScale(5, 1.4)
	gui.StudsOffset = Vector3.new(0, 2.4, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 110
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 0.55)
	text.BackgroundTransparency = 1
	text.FontFace = Ui.Font
	text.TextScaled = true
	text.TextColor3 = color
	text.TextStrokeTransparency = 0.3
	text.Text = name
	text.Parent = gui
	local back = Instance.new("Frame")
	back.Position = UDim2.fromScale(0, 0.62)
	back.Size = UDim2.fromScale(1, 0.3)
	back.BackgroundColor3 = BACK
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Parent = back
	if isEcho then -- so nobody thinks their friend is really playing
		text.Text = `Echo of {name}`
	end
	gui.Parent = parent
	return gui, fill
end

local function share(target: Instance): number
	local health = target:GetAttribute("Health") :: number? or 0
	local most = target:GetAttribute("MaxHealth") :: number? or 1
	return math.clamp(health / math.max(1, most), 0, 1)
end

local function near(position: Vector3): boolean
	local camera = Workspace.CurrentCamera
	return camera == nil or (camera.CFrame.Position - position).Magnitude < (if Glow.lite then NEARER else TOO_FAR)
end

-- Turns a made-up runner into one of your friends, once their avatar has loaded
local function befriend(runner: Runner)
	local friend = Friends.borrow("Track")
	local person = friend and People.wear("Runner", friend.model, 1)
	if not friend or not person then
		return
	end
	runner.person.folder:Destroy()
	runner.person, runner.isFriend, runner.placed = person, true, false
	local tag, fill = healthBar(friend.name, Color3.new(1, 1, 1), person.head, true);
	(fill.Parent :: Frame).Visible = false -- runners don't fight
	tag.MaxDistance = 60
end

local nextFriend = 0
local function updateRunners(elapsed: number, parts: { BasePart }, places: { CFrame })
	local time = Workspace:GetServerTimeNow()
	local change = os.clock() >= nextFriend
	if change then
		nextFriend = os.clock() + 0.5
	end
	for i, runner in runners do
		if change and not runner.isFriend then
			befriend(runner)
			change = runner.isFriend == false
		end
		local x, z, dx, dz = Track.runner(i, time)
		local at = Vector3.new(x, GROUND, z)
		runner.stride += Config.Track.speed * elapsed * 0.62
		if near(at) or not runner.placed then
			runner.placed = true
			local pose = People.stride(runner.stride, Config.Track.speed, 1, 0)
			local pull, warning = Track.lunging(i, time)
			if warning > 0 then -- they look right at you, and pull their arms back
				pose.leftArm, pose.rightArm = -0.9, -0.9
				pose.lean = 0.1 + warning * 0.35
				if not runner.warned then
					runner.warned = true
					Glow.ripple(at + Vector3.new(0, 0.2, 0), ENEMY, 5, Track.Tell)
					Popup.over(runner.person.head, "!", ENEMY)
				end
			elseif pull > 0 then -- shoulder first
				pose.lean = 0.45 + pull * 0.2
				pose.leftArm, pose.rightArm = 1.3 * pull, 1.3 * pull
				runner.warned = false
			end
			People.place(runner.person, CFrame.new(at) * CFrame.Angles(0, math.atan2(-dx, -dz), 0), pose, parts, places)
		end
	end
end

local function traitOf(folder: Instance): Climb.Trait?
	local id = folder:GetAttribute("Trait")
	for _, trait in Climb.Traits do
		if trait.id == id then
			return trait
		end
	end
	return nil
end

-- What makes a tower boss look like one: curved horns, a brow plate, and broad
-- shoulder guards with glowing edges
local function crown(person: People.Person, color: Color3)
	local dark = color:Lerp(NIGHT, 0.6)
	local function add(name: string, joint: string, at: Vector3, size: Vector3, tint: Color3, turn: CFrame): BasePart
		local part = Glow.solid(name, size * person.scale, tint, person.folder, true)
		table.insert(person.pieces, { part = part, joint = joint, offset = CFrame.new(at * person.scale) * turn })
		table.insert(person.parts, part)
		return part
	end
	add("Brow", "Neck", Vector3.new(0, 0.98, -0.5), Vector3.new(1.3, 0.34, 0.5), dark, CFrame.identity)
	add("Gem", "Neck", Vector3.new(0, 1, -0.76), Vector3.new(0.28, 0.36, 0.2), color, CFrame.identity).Material = Enum.Material.Neon
	for _, side in { -1, 1 } do
		for step = 0, 3 do
			local wide = 0.42 - step * 0.08
			add("Horn", "Neck", Vector3.new(side * (0.62 + step * 0.17 - step * step * 0.03), 1.1 + step * 0.32, -0.1 + step * 0.06), Vector3.new(wide, 0.52, wide), dark:Lerp(color, step * 0.3), CFrame.Angles(0, 0, -side * (0.7 - step * 0.28)))
		end
		add("Plate", "Waist", Vector3.new(side * 0.98, 1.98, 0), Vector3.new(1.1, 0.5, 1.2), dark, CFrame.Angles(0, 0, -side * 0.3))
		add("PlateEdge", "Waist", Vector3.new(side * 1.06, 1.86, 0), Vector3.new(1.16, 0.2, 1.28), color, CFrame.Angles(0, 0, -side * 0.3)).Material = Enum.Material.Neon
	end
end

-- Gives a bot its body, name and health bar. It's a friend if one is free.
local function dress(folder: Instance, place: string): (People.Person, Friends.Friend?, BillboardGui, Frame)
	local rival = folder:GetAttribute("Team") ~= Players.LocalPlayer:GetAttribute("Team")
	local color = if rival then ENEMY else ALLY
	local seed = folder:GetAttribute("Look") :: number? or 1
	local look = People.look(seed, if folder:GetAttribute("Big") then 1.35 else 1, color)
	local hush = folder:GetAttribute("Hush") == true
	if hush then -- a shape cut out of the dark, with nothing but eyes
		look.skin, look.hair, look.top, look.legs, look.shoes = NIGHT, NIGHT, NIGHT, NIGHT, NIGHT
		look.eyes, look.trim, look.band = Color3.fromRGB(236, 232, 255), HUSH, nil
		look.style, look.outfit, look.shorts = "Long", "Ninja", false
		look.scale = 1.7
	end
	local boss = folder:GetAttribute("Boss") :: Color3?
	local trait = traitOf(folder)
	if boss then
		look.trim, look.band, look.top = boss, boss, boss:Lerp(NIGHT, 0.72)
		look.legs, look.shoes, look.hair = NIGHT, NIGHT, boss:Lerp(NIGHT, 0.5)
		look.style, look.outfit, look.shorts = "Long", "Ninja", false
		look.scale = 1.6
	elseif trait then
		look.scale *= trait.scale
		look.trim, look.band = trait.color, trait.color
	end
	local friend = if hush or boss then nil else Friends.borrow(place)
	local person = friend and People.wear("Bot", friend.model, look.scale)
	if friend and not person then
		Friends.giveBack(friend, place)
		friend = nil
	end
	local body = person or People.build("Bot", look)
	if not person then
		People.ink(body)
	end
	if hush then
		Glow.mist(body.head, HUSH, 10, 5)
		Glow.motes(body.head, HUSH, 12)
	end
	if boss then
		crown(body, boss)
		Glow.mist(body.torso, boss, 5, 3)
	elseif trait then
		Glow.motes(body.torso, trait.color, 8)
	end
	local name = if friend then friend.name else folder:GetAttribute("Name") :: string? or ""
	local tag, fill = healthBar(if trait then `{trait.name}  {name}` else name, if hush then HUSH elseif boss then boss elseif trait then trait.color else color, body.head, not hush and not boss)
	return body, friend, tag, fill
end

local function meet(folder: Instance, position: Vector3): Fighter
	local seed = folder:GetAttribute("Look") :: number? or 1
	local place = if folder:GetAttribute("Arena") == "Brawl" then "Brawl" else "Court"
	local person, friend, tag, fill = dress(folder, place)
	return {
		person = person,
		friend = friend,
		place = place,
		waiting = friend == nil and Friends.loading(),
		placed = false,
		seed = seed,
		position = position,
		ground = (folder:GetAttribute("Ground") :: number? or 0) + GROUND,
		blinks = folder:GetAttribute("Blinks") :: number? or 0,
		velocity = Vector3.zero,
		yaw = 0,
		stride = seed,
		pose = People.idle(seed),
		fill = fill,
		tag = tag,
		health = share(folder),
		shots = folder:GetAttribute("Shots") :: number? or 0,
		castUntil = 0,
		castLeft = false,
		flinchUntil = 0,
		nextGlow = 0,
	}
end

-- What a bot's body should be doing right now
local function poseFor(folder: Instance, view: Fighter, now: number): People.Pose
	local speed = view.velocity.Magnitude
	local pose: People.Pose
	if speed > 2 then
		local ahead = Vector3.new(-math.sin(view.yaw), 0, -math.cos(view.yaw))
		local right = Vector3.new(-ahead.Z, 0, ahead.X)
		local forward, side = ahead:Dot(view.velocity.Unit), right:Dot(view.velocity.Unit)
		pose = People.stride(view.stride, speed, forward, side)
	else
		pose = People.idle(view.seed)
		pose.leftLeg, pose.rightLeg = 0.28, -0.22
		pose.leftKnee, pose.rightKnee = 0.3, 0.25
		pose.drop = 0.12
	end
	-- Fists up, ready to fight
	pose.leftArm = pose.leftArm * 0.3 + 0.75
	pose.rightArm = pose.rightArm * 0.3 + 0.55
	pose.leftElbow, pose.rightElbow = 1.35, 1.45

	if view.position.Y - FEET > view.ground + 0.4 then
		pose.leftLeg, pose.rightLeg = 0.7, 0.2
		pose.leftKnee, pose.rightKnee = 1.1, 0.9
	end
	if folder:GetAttribute("Charging") then
		pose.leftArm, pose.rightArm = 2.5, 2.5
		pose.leftElbow, pose.rightElbow = 0.3, 0.3
		pose.spread, pose.drop, pose.nod = 0.5, 0.3, 0.3
	elseif folder:GetAttribute("Shielded") then
		pose.leftArm, pose.rightArm = 1.3, 1.3
		pose.leftElbow, pose.rightElbow = 1.2, 1.2
		pose.drop = 0.25
	elseif now < view.castUntil then
		if view.castLeft then
			pose.leftArm, pose.leftElbow, pose.twist = 1.6, 0.05, -0.35
		else
			pose.rightArm, pose.rightElbow, pose.twist = 1.6, 0.05, 0.35
		end
		pose.lean += 0.08
	end
	if now < view.flinchUntil then
		pose.lean -= 0.35
		pose.nod -= 0.3
	end
	return pose
end

local function updateBot(folder: Instance, elapsed: number, parts: { BasePart }, places: { CFrame })
	local position = folder:GetAttribute("Position") :: Vector3?
	if not position then
		return
	end
	local now = os.clock()
	local view = fighters[folder]
	if not view then
		view = meet(folder, position)
		fighters[folder] = view
	elseif view.waiting and share(folder) > 0.99 and (Friends.free(view.place) or not Friends.loading()) then
		local person, friend, tag, fill = dress(folder, view.place)
		if friend then
			view.tag:Destroy()
			view.person.folder:Destroy()
			view.person, view.friend, view.tag, view.fill, view.placed = person, friend, tag, fill, false
			view.waiting = false
		else
			tag:Destroy()
			person.folder:Destroy()
			view.waiting = Friends.loading()
		end
	end
	local blinks = folder:GetAttribute("Blinks") :: number? or 0
	if blinks ~= view.blinks then -- a shade gone from here, and out over there
		view.blinks = blinks
		Glow.blast(view.position, SHADE, 2)
		Glow.blast(position, SHADE, 2)
		view.position = position
	end
	-- The server sends ten positions a second. Easing between them looks smooth.
	local before = view.position
	view.position = before:Lerp(position, math.min(1, elapsed * 10))
	local moved = (view.position - before) * (1 / elapsed)
	view.velocity = view.velocity:Lerp(Vector3.new(moved.X, 0, moved.Z), math.min(1, elapsed * 12))
	view.stride += view.velocity.Magnitude * elapsed * 0.62

	local facing = folder:GetAttribute("Facing") :: Vector3?
	if facing then
		local goal = math.atan2(view.position.X - facing.X, view.position.Z - facing.Z)
		local turn = (goal - view.yaw + math.pi) % (2 * math.pi) - math.pi
		view.yaw += turn * math.min(1, elapsed * 9)
	end

	local shots = folder:GetAttribute("Shots") :: number? or 0
	if shots ~= view.shots then
		view.shots = shots
		view.castUntil = now + 0.25
		view.castLeft = not view.castLeft
	end
	local health = share(folder)
	if health < view.health - 0.001 then
		view.flinchUntil = now + 0.16
	end
	view.health = health
	view.fill.Size = UDim2.fromScale(health, 1)

	if folder:GetAttribute("Charging") and now > view.nextGlow then
		view.nextGlow = now + 0.2
		Glow.ripple(view.position - Vector3.new(0, 2.4, 0), ENEMY, 6, 0.35)
	end
	view.pose = People.blend(view.pose, poseFor(folder, view, now), math.min(1, elapsed * 16))
	if near(view.position) or not view.placed then
		view.placed = true
		local base = CFrame.new(view.position - Vector3.new(0, FEET, 0)) * CFrame.Angles(0, view.yaw, 0)
		People.place(view.person, base, view.pose, parts, places)
	end
end

local function leave(folder: Instance, view: Fighter)
	fighters[folder] = nil
	view.tag:Destroy()
	if view.friend then
		Friends.giveBack(view.friend, view.place)
	end
	if share(folder) > 0 then
		view.person.folder:Destroy() -- the match ended with them still standing
		return
	end
	Glow.ripple(view.position, ENEMY, 5, 0.4)
	local floor = Vector3.new(view.position.X, view.ground, view.position.Z)
	table.insert(fallen, {
		person = view.person,
		base = CFrame.new(floor) * CFrame.Angles(0, view.yaw, 0),
		pose = view.pose,
		since = os.clock(),
	})
end

-- Knocked out bots topple backwards, lie there a moment, then fade away.
local function updateFallen(parts: { BasePart }, places: { CFrame })
	for i = #fallen, 1, -1 do
		local one = fallen[i]
		local age = os.clock() - one.since
		if age > LIE_SECONDS + 0.4 then
			one.person.folder:Destroy()
			table.remove(fallen, i)
			continue
		end
		local fall = math.min(1, age / FALL_SECONDS) ^ 2
		local limp = People.idle(0)
		limp.leftArm, limp.rightArm, limp.spread = 0.3, -0.1, 0.9
		limp.leftKnee, limp.step = 0.5, 0.15
		local base = one.base * CFrame.new(0, 0.55 * fall, 0) * CFrame.Angles(fall * math.pi / 2, 0, 0)
		People.place(one.person, base, People.blend(one.pose, limp, fall), parts, places)
		if age > LIE_SECONDS then
			People.fade(one.person, (age - LIE_SECONDS) / 0.4)
		end
	end
end

-- Other players' health while they fight
type Bar = { gui: BillboardGui, fill: Frame, team: any }
local playerBars: { [Player]: Bar } = {}
local function updatePlayers()
	local me = Players.LocalPlayer
	for _, player in Players:GetPlayers() do
		local arena = player:GetAttribute("Arena")
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local bar = playerBars[player]
		local team = me:GetAttribute("Team")
		if bar and (not arena or not root or bar.gui.Adornee ~= root or bar.team ~= team) then
			bar.gui:Destroy()
			playerBars[player] = nil
			bar = nil
		end
		if player ~= me and arena and root and root:IsA("BasePart") then
			if not bar then
				local color = if player:GetAttribute("Team") == team then ALLY else ENEMY
				local gui, fill = healthBar("", color, me:WaitForChild("PlayerGui"), false)
				gui.StudsOffset = Vector3.new(0, -3.6, 0)
				gui.Adornee = root
				local fresh: Bar = { gui = gui, fill = fill, team = team }
				playerBars[player] = fresh
				bar = fresh
			end;
			(bar :: Bar).fill.Size = UDim2.fromScale(share(player), 1)
		end
	end
end

local Bots = {}

-- A name and health bar over anything else that fights
function Bots.bar(name: string, color: Color3, parent: Instance): (BillboardGui, Frame)
	return healthBar(name, color, parent, false)
end

-- Where a bot is on your screen
function Bots.position(folder: Instance): Vector3?
	local view = fighters[folder]
	return if view then view.position else nil
end

function Bots.start()
	Friends.start()
	for i = 1, Config.Track.runners do
		runners[i] = { person = People.build("Runner", People.runner(i)), stride = i * 1.7, placed = false, isFriend = false }
	end
	local botFolder = Workspace:WaitForChild("Bots")
	RunService.PreSimulation:Connect(function(elapsed)
		local parts: { BasePart }, places: { CFrame } = {}, {}
		updateRunners(elapsed, parts, places)
		for _, folder in botFolder:GetChildren() do
			if not folder:GetAttribute("Kind") then -- the guardian has its own body
				updateBot(folder, elapsed, parts, places)
			end
		end
		for folder, view in table.clone(fighters) do
			if folder.Parent ~= botFolder then
				leave(folder, view)
			end
		end
		updateFallen(parts, places)
		People.move(parts, places)
		updatePlayers()
	end)
end

return Bots
