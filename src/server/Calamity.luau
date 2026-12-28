--!strict
-- Every ten minutes a disaster hits the islands (src/shared/Calamities.luau). Only
-- players who have rebirthed, and are out in the open, take part. Anyone in a fight,
-- a workout, the tutorial or another world is left alone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local List = require(Shared:WaitForChild("Calamities"))
local Config = require(Shared:WaitForChild("Config"))
local Combat = require(script.Parent.Combat)
local Live = require(script.Parent.Live)
local Rewards = require(script.Parent.Rewards)
local Sessions = require(script.Parent.Sessions)

local STEP = 0.1
local STARS_EVERY, LIGHT_EVERY = 3, 8
local WINDS = 3
local MUST_FACE = 0.6 -- the share of it you have to be outside for
local SAFE_AFTER = 2.5 -- seconds after losing a heart
local RED = Color3.fromRGB(255, 120, 110)

type Part = { hearts: number, faced: number, safeUntil: number, nextAt: number }
type Wind = { at: Vector3, restUntil: number }

local remote = Sessions.remote("Calamity")
local mapOnly = RaycastParams.new()
mapOnly.FilterType = Enum.RaycastFilterType.Include
local parts: { [Player]: Part } = {}
local running = false
local nextKind = math.random(#List.List)
local Calamity = {}

-- Has this player been playing long enough for a disaster to be fun?
local function ready(session: Sessions.Session): boolean
	return session.data.top >= 1 and session.data.tutorial ~= 0
end

local function outside(player: Player, session: Sessions.Session): BasePart?
	local root = Sessions.rootOf(player)
	if
		not root
		or root.Anchored
		or session.station
		or session.afk
		or Combat.fighterOf(player)
		or player:GetAttribute("World") ~= nil
		or player:GetAttribute("Trial") ~= nil
	then
		return nil
	end
	return root
end

local function hit(player: Player, part: Part)
	local now = os.clock()
	if part.hearts <= 0 or now < part.safeUntil then
		return
	end
	part.safeUntil = now + SAFE_AFTER
	part.hearts -= 1
	player:SetAttribute("Hearts", part.hearts)
	remote:FireClient(player, "Hit")
	if part.hearts == 0 then
		Sessions.notify(player, "The storm got you this time. You didn't lose anything. There's another one soon!", RED)
	end
end

local function flat(gap: Vector3): number
	return Vector3.new(gap.X, 0, gap.Z).Magnitude
end

local function ground(at: Vector3): Vector3?
	local found = Workspace:Raycast(at + Vector3.new(0, 12, 0), Vector3.new(0, -26, 0), mapOnly)
	return if found then found.Position else nil
end

-- Each of these runs once a step for everyone who's outside.
local runs: { [string]: (Player, Part, BasePart) -> () } = {}

function runs.Stars(player: Player, part: Part, root: BasePart)
	local now = os.clock()
	if now < part.nextAt then
		return
	end
	part.nextAt = now + STARS_EVERY
	local places = {}
	for i = 1, 4 do -- one right where you stand, and the rest around it
		local angle, far = i * 2.1 + math.random() * 0.8, if i == 1 then 0 else math.random(9, 20)
		local at = root.Position + Vector3.new(math.cos(angle) * far, -2.9, math.sin(angle) * far)
		table.insert(places, ground(at) or at)
	end
	remote:FireClient(player, "Stars", places)
	task.delay(List.StarSeconds, function()
		local session = Sessions.all[player]
		local after = session and parts[player] == part and outside(player, session)
		if after then
			for _, place in places do
				local gap = after.Position - place
				if flat(gap) < List.StarRadius and math.abs(gap.Y) < 9 then
					hit(player, part)
					return
				end
			end
		end
	end)
end

function runs.Tide(player: Player, part: Part, root: BasePart)
	local now = os.clock()
	if now < part.nextAt then
		return
	end
	part.nextAt = now + LIGHT_EVERY
	local light = ground(root.Position) or root.Position - Vector3.new(0, 2.9, 0)
	for try = 0, 11 do -- somewhere near that you can stand on
		local angle, far = try * 2.4 + math.random(), 16 + math.random(0, 10) - try
		local found = ground(root.Position + Vector3.new(math.cos(angle) * far, 0, math.sin(angle) * far))
		if found and math.abs(found.Y - (root.Position.Y - 3)) < 4 then
			light = found
			break
		end
	end
	remote:FireClient(player, "Light", { light })
	task.delay(List.LightSeconds, function()
		local session = Sessions.all[player]
		local after = session and parts[player] == part and outside(player, session)
		if after and flat(after.Position - light) > List.LightRadius then
			hit(player, part)
		end
	end)
end

local winds: { Wind } = {}
local function blow()
	local now = os.clock()
	for i, wind in winds do
		local best: Vector3?, distance = nil, math.huge
		for player, part in parts do
			local session = Sessions.all[player]
			local root = session and part.hearts > 0 and now > part.safeUntil and outside(player, session)
			if root then
				local gap = (root.Position - wind.at).Magnitude
				if gap < distance then
					best, distance = root.Position, gap
				end
			end
		end
		if best and distance > 140 then -- nobody near: it comes down somewhere closer
			local angle = math.random() * math.pi * 2
			wind.at = best + Vector3.new(math.cos(angle) * 55, 0, math.sin(angle) * 55)
			wind.restUntil = now + 1
		elseif best and now > wind.restUntil then
			-- Each one curls in from its own side, so running away works
			local gap = best - wind.at
			local ahead = Vector3.new(gap.X, 0, gap.Z)
			if ahead.Magnitude > 1 then
				local side = Vector3.new(-ahead.Z, 0, ahead.X).Unit * math.sin(now * 0.8 + i * 2) * 0.7
				wind.at += (ahead.Unit + side).Unit * Config.CalamityWindSpeed * STEP
			end
			wind.at = Vector3.new(wind.at.X, wind.at.Y + math.clamp(best.Y - wind.at.Y, -1.5, 1.5), wind.at.Z)
		end
		Workspace:SetAttribute("Wind" .. i, wind.at)
	end
end

function runs.Wind(player: Player, part: Part, root: BasePart)
	for _, wind in winds do
		local gap = root.Position - wind.at
		if flat(gap) < List.WindRadius and math.abs(gap.Y) < 18 and os.clock() > wind.restUntil then
			hit(player, part)
			wind.restUntil = os.clock() + 4
		end
	end
end

local function finish(player: Player, part: Part)
	player:SetAttribute("Hearts", nil)
	local session = Sessions.all[player]
	if not session or part.hearts <= 0 then
		return
	elseif part.faced < Config.CalamitySeconds * MUST_FACE then
		Sessions.notify(player, "The storm is over. Stay outside next time and survive it for a bonus!", RED)
		return
	end
	local data = session.data
	data.meters.Survived = (data.meters.Survived or 0) + 1
	session.braveTimes = if Sessions.event == "Disaster" then Config.BraveStorm else Config.BraveTimes
	session.braveUntil = os.clock() + Config.BraveSeconds
	player:SetAttribute("BraveTimes", session.braveTimes)
	player:SetAttribute("BraveUntil", Workspace:GetServerTimeNow() + Config.BraveSeconds)
	Rewards.give(player, session, { cash = List.Reward }, true)
	Sessions.notify(player, `YOU SURVIVED! {session.braveTimes}x training for {Config.BraveSeconds // 60} minutes`, Color3.fromRGB(150, 240, 170))
	remote:FireClient(player, "Survived")
	local prize = List.Prizes[data.meters.Survived]
	if prize and prize.pet and not data.found[prize.pet] then
		Rewards.give(player, session, { pet = prize.pet })
	elseif prize and prize.style then
		Rewards.style(player, session, prize.style)
	end
	Live.count(player, "Survived")
	Sessions.publish(player)
end

-- Warns everyone, runs one, and hands out the bonus. false if one is already on.
function Calamity.run(id: string?): boolean
	if running then
		return false
	end
	local kind = List.find(id)
	if not kind then
		kind = List.List[nextKind]
		nextKind = nextKind % #List.List + 1
	end
	local now = kind :: List.Kind
	running = true
	local begins = Workspace:GetServerTimeNow() + Config.CalamityWarning
	for player, session in Sessions.all do
		if ready(session) then
			parts[player] = { hearts = List.Hearts, faced = 0, safeUntil = 0, nextAt = 0 }
			player:SetAttribute("Hearts", List.Hearts)
		end
	end
	Workspace:SetAttribute("Calamity", now.id)
	Workspace:SetAttribute("CalamityAt", begins)
	Workspace:SetAttribute("CalamityUntil", begins + Config.CalamitySeconds)
	task.spawn(function()
		task.wait(Config.CalamityWarning)
		mapOnly.FilterDescendantsInstances = { Workspace:WaitForChild("Map") }
		winds = {}
		if now.id == "Wind" then
			for i = 1, WINDS do
				winds[i] = { at = Vector3.new(0, -500, 0), restUntil = 0 }
			end
		end
		local ends = os.clock() + Config.CalamitySeconds
		while os.clock() < ends do
			if now.id == "Wind" then
				blow()
			end
			for player, part in table.clone(parts) do
				local session = Sessions.all[player]
				if not session then
					parts[player] = nil
				elseif part.hearts > 0 then
					local root = outside(player, session)
					if root then
						part.faced += STEP
						runs[now.id](player, part, root)
					end
				end
			end
			task.wait(STEP)
		end
		Workspace:SetAttribute("Calamity", nil)
		for i = 1, WINDS do
			Workspace:SetAttribute("Wind" .. i, nil)
		end
		local done = parts
		parts = {}
		running = false
		for player, part in done do
			finish(player, part)
		end
	end)
	return true
end

function Calamity.start()
	task.spawn(function()
		task.wait(Config.CalamityFirst)
		while true do
			Calamity.run()
			task.wait(if Sessions.event == "Disaster" then Config.CalamityEvery / 2 else Config.CalamityEvery)
		end
	end)
end

return Calamity
