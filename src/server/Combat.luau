--!strict
-- Aura fighting, for players and bots: blasts, bursts, shields and health.
-- Brawl and Matches decide who fights where, and what winning gives.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Sessions = require(script.Parent.Sessions)

export type Bot = {
	folder: Configuration, -- its attributes tell every screen where to draw it
	home: Vector3,
	minimum: Vector3,
	maximum: Vector3,
	speed: number,
	nextShot: number,
	seed: number,
}
export type Fighter = {
	key: string,
	arena: string,
	team: number,
	player: Player?,
	bot: Bot?,
	position: Vector3,
	health: number,
	maxHealth: number,
	damage: number,
	charge: number, -- 100 means a burst is ready
	tokens: number,
	lastShot: number,
	lastHurt: number,
	shieldUntil: number,
	shieldReady: number,
	frozen: boolean,
	helpers: { [Player]: boolean }, -- players who hurt this fighter
	onDown: (fighter: Fighter, by: Fighter?) -> (),
}
type Shot = { lands: number, target: Vector3, from: Fighter }

local Combat = {}

local fighters: { [string]: Fighter } = {}
local shots: { Shot } = {}
local nextBot = 0

local botFolder = Instance.new("Folder")
botFolder.Name = "Bots"
botFolder.Parent = Workspace

local fireRemote = Sessions.remote("Fire")
local burstRemote = Sessions.remote("Burst")
local shieldRemote = Sessions.remote("Shield")
local boltRemote = Sessions.remote("Bolt") -- from, to, seconds in the air, color
local burstFxRemote = Sessions.remote("BurstFx") -- where, radius, color

local mapOnly = RaycastParams.new()
mapOnly.FilterType = Enum.RaycastFilterType.Include
mapOnly.FilterDescendantsInstances = { Workspace:WaitForChild("Map") }

local covers: { { center: Vector3, radius: number } } = {}
for _, cover in Workspace:WaitForChild("Map"):WaitForChild("Cover"):GetChildren() do
	if cover:IsA("BasePart") then
		table.insert(covers, { center = cover.Position, radius = math.max(cover.Size.X, cover.Size.Z) / 2 + 2 })
	end
end

local function show(fighter: Fighter)
	local target: Instance = if fighter.player then fighter.player else (fighter.bot :: Bot).folder
	target:SetAttribute("Health", fighter.health)
	target:SetAttribute("MaxHealth", fighter.maxHealth)
	target:SetAttribute("Charge", fighter.charge)
end

function Combat.fighterOf(player: Player): Fighter?
	return fighters["p" .. player.UserId]
end

function Combat.join(player: Player, arena: string, team: number, frozen: boolean, onDown: (Fighter, Fighter?) -> ()): Fighter?
	local session = Sessions.all[player]
	local root = Sessions.rootOf(player)
	if not session or not root then
		return nil
	end
	local health = Stats.maxHealth(session.data.stamina, session.data.rebirths)
	local fighter: Fighter = {
		key = "p" .. player.UserId,
		arena = arena,
		team = team,
		player = player,
		bot = nil,
		position = root.Position,
		health = health,
		maxHealth = health,
		damage = Stats.damage(session.data.strength, session.data.rebirths),
		charge = 0,
		tokens = 2,
		lastShot = 0,
		lastHurt = 0,
		shieldUntil = 0,
		shieldReady = 0,
		frozen = frozen,
		helpers = {},
		onDown = onDown,
	}
	fighters[fighter.key] = fighter
	player:SetAttribute("Team", team)
	player:SetAttribute("Arena", arena)
	player:SetAttribute("Meditating", false)
	show(fighter)
	return fighter
end

function Combat.addBot(
	arena: string,
	team: number,
	name: string,
	home: Vector3,
	minimum: Vector3,
	maximum: Vector3,
	health: number,
	damage: number,
	frozen: boolean,
	onDown: (Fighter, Fighter?) -> ()
): Fighter
	nextBot += 1
	local folder = Instance.new("Configuration")
	folder.Name = "b" .. nextBot
	folder:SetAttribute("Name", name)
	folder:SetAttribute("Team", team)
	folder:SetAttribute("Arena", arena)
	folder:SetAttribute("Position", home)
	folder:SetAttribute("Big", health >= 200 and arena == "Brawl")
	local fighter: Fighter = {
		key = folder.Name,
		arena = arena,
		team = team,
		player = nil,
		bot = {
			folder = folder,
			home = home,
			minimum = minimum,
			maximum = maximum,
			speed = 12,
			nextShot = os.clock() + 1 + math.random(),
			seed = math.random() * 10,
		},
		position = home,
		health = health,
		maxHealth = health,
		damage = damage,
		charge = 0,
		tokens = 0,
		lastShot = 0,
		lastHurt = 0,
		shieldUntil = 0,
		shieldReady = 0,
		frozen = frozen,
		helpers = {},
		onDown = onDown,
	}
	fighters[fighter.key] = fighter
	show(fighter)
	folder.Parent = botFolder
	return fighter
end

function Combat.remove(fighter: Fighter)
	if fighters[fighter.key] ~= fighter then
		return
	end
	fighters[fighter.key] = nil
	if fighter.bot then
		fighter.bot.folder:Destroy()
	end
	local player = fighter.player
	if player then
		player:SetAttribute("Arena", nil)
		player:SetAttribute("Team", nil)
		player:SetAttribute("Shielded", false)
	end
end

-- Everyone still standing in an arena
function Combat.inArena(arena: string): { Fighter }
	local found = {}
	for _, fighter in fighters do
		if fighter.arena == arena then
			table.insert(found, fighter)
		end
	end
	return found
end

local function hurt(victim: Fighter, by: Fighter, amount: number)
	local now = os.clock()
	if fighters[victim.key] ~= victim or victim.frozen or now < victim.shieldUntil then
		return
	end
	victim.health = math.max(0, victim.health - amount)
	victim.lastHurt = now
	if by.player then
		victim.helpers[by.player] = true
		by.charge = math.min(100, by.charge + 100 * amount / (by.damage * 12))
		show(by)
	end
	show(victim)
	if victim.health <= 0 then
		victim.onDown(victim, by)
	end
end

local function colorOf(player: Player): Color3
	return Stats.auraColor(player:GetAttribute("Aura") :: number? or 0, player:GetAttribute("Style") :: string? or "")
end

local function showBolt(from: Vector3, to: Vector3, seconds: number, color: Color3, except: Player?)
	for _, player in Players:GetPlayers() do
		if player ~= except then
			boltRemote:FireClient(player, from, to, seconds, color)
		end
	end
end

local function canAct(player: Player): Fighter?
	local fighter = Combat.fighterOf(player)
	local root = Sessions.rootOf(player)
	if not fighter or fighter.frozen or not root then
		return nil
	end
	fighter.position = root.Position
	return fighter
end

fireRemote.OnServerEvent:Connect(function(player: Player, targetKey: unknown, aim: unknown)
	local fighter = canAct(player)
	if not fighter then
		return
	end
	local now = os.clock()
	fighter.tokens = math.min(2, fighter.tokens + (now - fighter.lastShot) / Config.BlastSeconds)
	fighter.lastShot = now
	if fighter.tokens < 0.9 then
		return
	end
	fighter.tokens -= 1

	local target = if type(targetKey) == "string" then fighters[targetKey] else nil
	if target and target.arena == fighter.arena and target.team ~= fighter.team then
		local offset = target.position - fighter.position
		if offset.Magnitude <= Config.BlastRange and not Workspace:Raycast(fighter.position, offset, mapOnly) then
			showBolt(fighter.position, target.position, 0.1, colorOf(player), player)
			hurt(target, fighter, fighter.damage)
			return
		end
	end
	if typeof(aim) == "Vector3" and ((aim :: Vector3) - fighter.position).Magnitude <= Config.BlastRange * 2 then
		showBolt(fighter.position, aim :: Vector3, 0.1, colorOf(player), player)
	end
end)

burstRemote.OnServerEvent:Connect(function(player: Player)
	local fighter = canAct(player)
	if not fighter or fighter.charge < 100 then
		return
	end
	fighter.charge = 0
	show(fighter)
	local _, rank = Stats.auraTier(player:GetAttribute("Aura") :: number? or 0)
	local power = fighter.damage * Config.BurstPower * (1 + 0.1 * (rank - 1))
	burstFxRemote:FireAllClients(fighter.position, Config.BurstRadius, colorOf(player))
	for _, other in Combat.inArena(fighter.arena) do
		if other.team ~= fighter.team and (other.position - fighter.position).Magnitude <= Config.BurstRadius then
			hurt(other, fighter, power)
		end
	end
	fighter.charge = 0 -- a burst doesn't charge the next one
	show(fighter)
end)

shieldRemote.OnServerEvent:Connect(function(player: Player)
	local fighter = canAct(player)
	local now = os.clock()
	if not fighter or now < fighter.shieldReady then
		return
	end
	fighter.shieldUntil = now + Config.ShieldSeconds
	fighter.shieldReady = now + Config.ShieldCooldown
	player:SetAttribute("Shielded", true)
	task.delay(Config.ShieldSeconds, function()
		player:SetAttribute("Shielded", false)
	end)
end)

local function nearestEnemy(fighter: Fighter): (Fighter?, number)
	local best: Fighter? = nil
	local bestDistance = 90
	for _, other in fighters do
		if other.arena == fighter.arena and other.team ~= fighter.team then
			local distance = (other.position - fighter.position).Magnitude
			if distance < bestDistance then
				best, bestDistance = other, distance
			end
		end
	end
	return best, bestDistance
end

local function moveBot(fighter: Fighter, bot: Bot, elapsed: number)
	local now = os.clock()
	local target, distance = nearestEnemy(fighter)
	local goal = if target then target.position else bot.home
	local offset = Vector3.new(goal.X - fighter.position.X, 0, goal.Z - fighter.position.Z)
	if offset.Magnitude > 1 then
		local forward = offset.Unit
		local sideways = Vector3.new(-forward.Z, 0, forward.X)
		-- Close in, then circle at a distance so bots are fun to aim at.
		local approach = if not target then 1 elseif distance > 22 then 1 elseif distance < 14 then -0.7 else 0
		local move = forward * approach + sideways * (if target then math.sin(now * 0.7 + bot.seed) else 0)
		local position = fighter.position + move * bot.speed * elapsed
		for _, cover in covers do
			local away = Vector3.new(position.X - cover.center.X, 0, position.Z - cover.center.Z)
			if away.Magnitude < cover.radius and away.Magnitude > 0.01 then
				position += away.Unit * (cover.radius - away.Magnitude)
			end
		end
		fighter.position = Vector3.new(
			math.clamp(position.X, bot.minimum.X, bot.maximum.X),
			bot.home.Y,
			math.clamp(position.Z, bot.minimum.Z, bot.maximum.Z)
		)
	end
	bot.folder:SetAttribute("Position", fighter.position)
	bot.folder:SetAttribute("Facing", goal)

	if target and distance < 60 and now >= bot.nextShot then
		bot.nextShot = now + 1.3 + math.random() * 0.8
		-- Bot blasts fly slowly to where you were, so moving dodges them.
		local seconds = distance / 55
		table.insert(shots, { lands = now + seconds, target = target.position, from = fighter })
		showBolt(fighter.position, target.position, seconds, Color3.fromRGB(255, 90, 80))
	end
end

local function step(elapsed: number)
	local now = os.clock()
	for _, fighter in table.clone(fighters) do
		local player = fighter.player
		if player then
			local root = Sessions.rootOf(player)
			if root then
				fighter.position = root.Position
			end
			if fighter.arena == "Brawl" and fighter.health < fighter.maxHealth and now - fighter.lastHurt > 4 then
				fighter.health = math.min(fighter.maxHealth, fighter.health + fighter.maxHealth * 0.1 * elapsed)
				show(fighter)
			end
		elseif fighter.bot and not fighter.frozen then
			moveBot(fighter, fighter.bot, elapsed)
		end
	end
	for i = #shots, 1, -1 do
		local shot = shots[i]
		if now >= shot.lands then
			table.remove(shots, i)
			for _, fighter in table.clone(fighters) do
				if
					fighter.arena == shot.from.arena
					and fighter.team ~= shot.from.team
					and (fighter.position - shot.target).Magnitude < 3.5
				then
					hurt(fighter, shot.from, shot.from.damage)
				end
			end
		end
	end
end

function Combat.start()
	task.spawn(function()
		while true do
			step(task.wait(0.1))
		end
	end)
end

return Combat
