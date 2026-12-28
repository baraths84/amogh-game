--!strict
-- Aura fighting, for players and bots: blasts, bursts, shields and health.
-- Brawl and Matches decide who fights where, and what winning gives.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Climb = require(Shared:WaitForChild("Climb"))
local Config = require(Shared:WaitForChild("Config"))
local Elements = require(Shared:WaitForChild("Elements"))
local Stats = require(Shared:WaitForChild("Stats"))
local BotBrain = require(script.Parent.BotBrain)
local Sessions = require(script.Parent.Sessions)

export type Bot = {
	folder: Configuration, -- its attributes tell every screen where to draw it
	home: Vector3,
	minimum: Vector3,
	maximum: Vector3,
	sight: number, -- how far they notice opponents
	brain: BotBrain.Brain,
	hopStarted: number,
	still: boolean, -- something else decides what it does
	pace: number, -- 1 is a normal speed
}
export type BotSetup = {
	arena: string,
	team: number,
	name: string,
	home: Vector3,
	minimum: Vector3, -- the area they stay in
	maximum: Vector3,
	health: number,
	damage: number,
	skill: number,
	sight: number?,
	big: boolean?,
	hush: boolean?, -- the end of the story
	frozen: boolean?,
	kind: string?, -- "Guardian", or nil for a person
	trait: Climb.Trait?, -- a trick some tower fighters have
	boss: Color3?, -- a tower boss, in its own color
}
export type Fighter = {
	key: string,
	arena: string,
	team: number,
	player: Player?,
	bot: Bot?,
	position: Vector3,
	velocity: Vector3,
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
	hits: number,
	helpers: { [Player]: boolean }, -- players who hurt this fighter
	onDown: (fighter: Fighter, by: Fighter?) -> (),
}
type Shot = { lands: number, target: Vector3, from: Fighter, seen: { [string]: boolean } }

local HOP_SECONDS, HOP_HEIGHT = 0.65, 5
local STAND = 3.3 -- how far a fighter's middle is above the ground
local ENEMY, ALLY = Color3.fromRGB(255, 90, 80), Color3.fromRGB(90, 200, 255)

local Combat = {}

local fighters: { [string]: Fighter } = {}
local shots: { Shot } = {}
local decoys: { [Player]: { position: Vector3, ends: number } } = {}
local nextBot = 0

local botFolder = Instance.new("Folder")
botFolder.Name = "Bots"
botFolder.Parent = Workspace

local fireRemote = Sessions.remote("Fire")
local burstRemote = Sessions.remote("Burst")
local shieldRemote = Sessions.remote("Shield")
local boltRemote = Sessions.remote("Bolt") -- from, to, seconds in the air, color, aura rank, element
local burstFxRemote = Sessions.remote("BurstFx") -- where, radius, color

local mapOnly = RaycastParams.new()
mapOnly.FilterType = Enum.RaycastFilterType.Include
mapOnly.FilterDescendantsInstances = { Workspace:WaitForChild("Map") }

local covers: { BotBrain.Cover } = {}
local SAME_FLOOR = 9 -- cover further up or down than this is on another floor
for _, cover in Workspace:WaitForChild("Map"):WaitForChild("Cover"):GetChildren() do
	if cover:IsA("BasePart") then
		table.insert(covers, { center = cover.Position, radius = math.max(cover.Size.X, cover.Size.Z) / 2 + 2 })
	end
end

-- More cover, for places that aren't in the Cover folder
function Combat.addCover(center: Vector3, radius: number)
	table.insert(covers, { center = center, radius = radius })
end

-- A streak of light that everyone in the fight sees, and nothing else
function Combat.glow(arena: string, from: Vector3, to: Vector3, color: Color3)
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Arena") == arena then
			boltRemote:FireClient(player, from, to, 0.5, color, 2)
		end
	end
end

-- Steps out of thin air somewhere else
function Combat.blink(fighter: Fighter, to: Vector3)
	local bot = fighter.bot
	if bot then
		fighter.position = Vector3.new(math.clamp(to.X, bot.minimum.X, bot.maximum.X), bot.home.Y, math.clamp(to.Z, bot.minimum.Z, bot.maximum.Z))
		bot.folder:SetAttribute("Position", fighter.position)
		bot.folder:SetAttribute("Blinks", (bot.folder:GetAttribute("Blinks") :: number? or 0) + 1)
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
	local health = Stats.maxHealth(session.data.stamina, session.data.top)
	local fighter: Fighter = {
		key = "p" .. player.UserId,
		arena = arena,
		team = team,
		player = player,
		bot = nil,
		position = root.Position,
		velocity = Vector3.zero,
		health = health,
		maxHealth = health,
		damage = Stats.damage(session.data.strength, session.data.top),
		charge = 0,
		tokens = 2,
		lastShot = 0,
		lastHurt = 0,
		shieldUntil = 0,
		shieldReady = 0,
		frozen = frozen,
		hits = 0,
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

function Combat.addBot(setup: BotSetup, onDown: (Fighter, Fighter?) -> ()): Fighter
	nextBot += 1
	local folder = Instance.new("Configuration")
	folder.Name = "b" .. nextBot
	folder:SetAttribute("Name", setup.name)
	folder:SetAttribute("Look", nextBot) -- picks their face, hair and clothes
	folder:SetAttribute("Team", setup.team)
	folder:SetAttribute("Arena", setup.arena)
	folder:SetAttribute("Position", setup.home)
	folder:SetAttribute("Facing", (setup.minimum + setup.maximum) * 0.5)
	folder:SetAttribute("Big", setup.big or false)
	folder:SetAttribute("Hush", setup.hush)
	folder:SetAttribute("Shots", 0)
	folder:SetAttribute("Kind", setup.kind)
	folder:SetAttribute("Ground", setup.home.Y - STAND)
	folder:SetAttribute("Boss", setup.boss)
	folder:SetAttribute("Trait", if setup.trait then setup.trait.id else nil)
	local fighter: Fighter = {
		key = folder.Name,
		arena = setup.arena,
		team = setup.team,
		player = nil,
		bot = {
			folder = folder,
			home = setup.home,
			minimum = setup.minimum,
			maximum = setup.maximum,
			sight = setup.sight or 200,
			brain = BotBrain.new(setup.skill),
			hopStarted = -10,
			still = setup.kind ~= nil,
			pace = if setup.trait then setup.trait.pace else 1,
		},
		position = setup.home,
		velocity = Vector3.zero,
		health = setup.health,
		maxHealth = setup.health,
		damage = setup.damage,
		charge = 0,
		tokens = 0,
		lastShot = 0,
		lastHurt = 0,
		shieldUntil = 0,
		shieldReady = 0,
		frozen = setup.frozen or false,
		hits = 0,
		helpers = {},
		onDown = onDown,
	}
	fighters[fighter.key] = fighter
	show(fighter)
	folder.Parent = botFolder
	return fighter
end

-- Adds health, for when more people join a fight against it
function Combat.toughen(fighter: Fighter, more: number)
	fighter.maxHealth += more
	fighter.health += more
	show(fighter)
end

function Combat.heal(fighter: Fighter, amount: number)
	fighter.health = math.min(fighter.maxHealth, fighter.health + amount)
	show(fighter)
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

local function elementOf(fighter: Fighter): string
	local player = fighter.player
	return if player then player:GetAttribute("Element") :: string? or "" else ""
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

function Combat.hurt(victim: Fighter, by: Fighter, amount: number)
	local now = os.clock()
	if fighters[victim.key] ~= victim or victim.frozen or now < victim.shieldUntil then
		return
	end
	victim.health = math.max(0, victim.health - amount)
	victim.lastHurt = now
	if by.player then
		victim.helpers[by.player] = true
	end
	-- Bots land fewer hits, so theirs charges faster.
	local hitsNeeded = if by.player then 12 else 5
	local faster = if elementOf(by) == "wind" then Elements.Charge else 1
	by.charge = math.min(100, by.charge + 100 * faster * amount / (by.damage * hitsNeeded))
	show(by)
	show(victim)
	if victim.health <= 0 then
		victim.onDown(victim, by)
	end
end

-- A blast from a player: their form makes it stronger, and their element adds something.
local function land(victim: Fighter, by: Fighter)
	local player = by.player :: Player
	local amount = by.damage * (if player:GetAttribute("FormUntil") then Config.FormDamage else 1)
	local element = elementOf(by)
	by.hits += 1
	if element == "lightning" and by.hits % Elements.BigHit == 0 then
		amount *= 2
	end
	local before = victim.health
	Combat.hurt(victim, by, amount)
	if victim.health >= before then
		return -- blocked
	end
	if element == "water" then
		by.health = math.min(by.maxHealth, by.health + amount * Elements.Heal)
		show(by)
	elseif element == "fire" then
		task.delay(1, function()
			Combat.hurt(victim, by, amount * Elements.Burn)
		end)
	end
end

local function colorOf(player: Player): Color3
	local element = Elements.find(player:GetAttribute("Element") :: string? or "")
	if element then
		return element.color
	end
	return Stats.auraColor(player:GetAttribute("Aura") :: number? or 0, player:GetAttribute("Style") :: string? or "")
end

-- Shows a player's blast to everyone else. They have already drawn it themselves.
local function showBolt(from: Vector3, to: Vector3, shooter: Player)
	local color = colorOf(shooter)
	local _, rank = Stats.auraTier(shooter:GetAttribute("Aura") :: number? or 0)
	for _, player in Players:GetPlayers() do
		if player ~= shooter then
			boltRemote:FireClient(player, from, to, 0.16, color, rank, shooter:GetAttribute("Element"))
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
			showBolt(fighter.position, target.position, player)
			land(target, fighter)
			return
		end
	end
	-- A miss is only for show. Others see it stop at the first wall, and no
	-- farther than a blast can reach, whatever the player's computer says.
	if typeof(aim) == "Vector3" then
		local offset = (aim :: Vector3) - fighter.position
		if offset.Magnitude > 0.5 and offset.Magnitude < math.huge then -- also refuses broken numbers
			offset = offset.Unit * math.min(offset.Magnitude, Config.BlastRange)
			local wall = Workspace:Raycast(fighter.position, offset, mapOnly)
			showBolt(fighter.position, if wall then wall.Position else fighter.position + offset, player)
		end
	end
end)

local function burst(fighter: Fighter, power: number, color: Color3)
	burstFxRemote:FireAllClients(fighter.position, Config.BurstRadius, color)
	for _, other in Combat.inArena(fighter.arena) do
		if other.team ~= fighter.team and (other.position - fighter.position).Magnitude <= Config.BurstRadius then
			Combat.hurt(other, fighter, power)
		end
	end
	fighter.charge = 0 -- a burst doesn't charge the next one
	show(fighter)
end

-- Hits everyone near where a player just slammed down
function Combat.slam(player: Player)
	local fighter = canAct(player)
	if not fighter then
		return
	end
	local charge = fighter.charge
	for _, other in Combat.inArena(fighter.arena) do
		if other.team ~= fighter.team and (other.position - fighter.position).Magnitude <= Config.SlamRadius then
			Combat.hurt(other, fighter, fighter.damage * Config.SlamPower)
		end
	end
	fighter.charge = charge -- it doesn't charge a burst
	show(fighter)
end

-- Leaves something for a player's rivals to shoot at instead of them
function Combat.decoy(player: Player, position: Vector3, seconds: number)
	decoys[player] = { position = position, ends = os.clock() + seconds }
	task.delay(seconds, function()
		local decoy = decoys[player]
		if decoy and os.clock() >= decoy.ends then
			decoys[player] = nil
		end
	end)
end

local function shield(fighter: Fighter)
	local now = os.clock()
	if now < fighter.shieldReady then
		return
	end
	fighter.shieldUntil = now + Config.ShieldSeconds
	fighter.shieldReady = now + Config.ShieldCooldown
	local target: Instance = if fighter.player then fighter.player else (fighter.bot :: Bot).folder
	target:SetAttribute("Shielded", true)
	task.delay(Config.ShieldSeconds, function()
		target:SetAttribute("Shielded", false)
	end)
end

burstRemote.OnServerEvent:Connect(function(player: Player)
	local fighter = canAct(player)
	if not fighter or fighter.charge < 100 then
		return
	end
	local _, rank = Stats.auraTier(player:GetAttribute("Aura") :: number? or 0)
	burst(fighter, fighter.damage * Config.BurstPower * (1 + 0.1 * (rank - 1)), colorOf(player))
end)

shieldRemote.OnServerEvent:Connect(function(player: Player)
	local fighter = canAct(player)
	if fighter then
		shield(fighter)
	end
end)

local function canSee(from: Vector3, to: Vector3): boolean
	return Workspace:Raycast(from, to - from, mapOnly) == nil
end

-- Bot blasts fly slowly enough to dodge, and cover stops them.
local function botFire(fighter: Fighter, bot: Bot, target: Vector3)
	local from = fighter.position + Vector3.new(0, 1, 0)
	local wall = Workspace:Raycast(from, target - from, mapOnly)
	if wall then
		target = wall.Position
	end
	local seconds = (target - from).Magnitude / BotBrain.BlastSpeed
	table.insert(shots, { lands = os.clock() + seconds, target = target, from = fighter, seen = {} :: { [string]: boolean } })
	bot.folder:SetAttribute("Shots", (bot.folder:GetAttribute("Shots") :: number) + 1)
	for _, player in Players:GetPlayers() do
		local friend = player:GetAttribute("Arena") == fighter.arena and player:GetAttribute("Team") == fighter.team
		boltRemote:FireClient(player, from, target, seconds, if friend then ALLY else ENEMY, 3)
	end
end

local floors: { [number]: { BotBrain.Cover } } = {}
local function nearCovers(height: number): { BotBrain.Cover }
	local list = floors[height]
	if not list then
		list = {}
		for _, cover in covers do
			if math.abs(cover.center.Y - height) < SAME_FLOOR then
				table.insert(list, cover)
			end
		end
		floors[height] = list
	end
	return list
end

local function senses(fighter: Fighter, bot: Bot): BotBrain.Senses
	local now = os.clock()
	local foes: { BotBrain.Foe }, friends: { Vector3 }, dangers: { BotBrain.Danger } = {}, {}, {}
	for _, other in fighters do
		if other.arena == fighter.arena and other ~= fighter then
			if other.team == fighter.team then
				table.insert(friends, other.position)
			elseif (other.position - fighter.position).Magnitude <= bot.sight then
				local decoy = other.player and decoys[other.player]
				if decoy and now < decoy.ends then -- they fall for the clone
					table.insert(foes, { key = other.key, position = decoy.position, velocity = Vector3.zero })
				else
					table.insert(foes, { key = other.key, position = other.position, velocity = other.velocity })
				end
			end
		end
	end
	for _, shot in shots do
		if shot.from.arena == fighter.arena and shot.from.team ~= fighter.team then
			table.insert(dangers, { target = shot.target, seconds = shot.lands - now, seen = shot.seen })
		end
	end
	return {
		key = fighter.key,
		position = fighter.position,
		health = fighter.health / fighter.maxHealth,
		charge = fighter.charge,
		canShield = now >= fighter.shieldReady,
		foes = foes,
		friends = friends,
		dangers = dangers,
		minimum = bot.minimum,
		maximum = bot.maximum,
		covers = nearCovers(bot.home.Y),
		canSee = canSee,
	}
end

local function moveBot(fighter: Fighter, bot: Bot, elapsed: number)
	local now = os.clock()
	local action = BotBrain.think(bot.brain, senses(fighter, bot), elapsed)
	if action.hop and now > bot.hopStarted + HOP_SECONDS + 0.5 then
		bot.hopStarted = now
	end

	local position = fighter.position + action.velocity * (elapsed * bot.pace)
	for _, cover in nearCovers(bot.home.Y) do
		local away = Vector3.new(position.X - cover.center.X, 0, position.Z - cover.center.Z)
		if away.Magnitude < cover.radius and away.Magnitude > 0.01 then
			position += away.Unit * (cover.radius - away.Magnitude)
		end
	end
	local air = math.clamp((now - bot.hopStarted) / HOP_SECONDS, 0, 1)
	fighter.position = Vector3.new(
		math.clamp(position.X, bot.minimum.X, bot.maximum.X),
		bot.home.Y + HOP_HEIGHT * 4 * air * (1 - air),
		math.clamp(position.Z, bot.minimum.Z, bot.maximum.Z)
	)
	bot.folder:SetAttribute("Position", fighter.position)
	bot.folder:SetAttribute("Charging", action.charging)
	if action.facing then
		bot.folder:SetAttribute("Facing", action.facing)
	end

	if action.shield then
		shield(fighter)
	end
	if action.fire then
		botFire(fighter, bot, action.fire)
	end
	if action.burst then
		burst(fighter, fighter.damage * Config.BurstPower, ENEMY)
	end
end

local function step(elapsed: number)
	local now = os.clock()
	for key, fighter in table.clone(fighters) do
		if fighters[key] ~= fighter then
			continue -- knocked out earlier in this step
		end
		local player = fighter.player
		local before = fighter.position
		if player then
			local root = Sessions.rootOf(player)
			if root then
				fighter.position = root.Position
			end
			if (fighter.arena == "Brawl" or fighter.arena == "Wilds") and fighter.health < fighter.maxHealth and now - fighter.lastHurt > 4 then
				fighter.health = math.min(fighter.maxHealth, fighter.health + fighter.maxHealth * 0.1 * elapsed)
				show(fighter)
			end
		elseif fighter.bot and not fighter.frozen and not fighter.bot.still then
			moveBot(fighter, fighter.bot, elapsed)
		end
		local velocity = (fighter.position - before) * (1 / elapsed)
		-- Nobody moves this fast, so it was a teleport.
		fighter.velocity = if velocity.Magnitude < 90 then Vector3.new(velocity.X, 0, velocity.Z) else Vector3.zero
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
					Combat.hurt(fighter, shot.from, shot.from.damage)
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
