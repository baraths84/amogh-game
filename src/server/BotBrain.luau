--!strict
-- How bots decide what to do. They play like people: they take a moment to
-- react, move around, miss sometimes, block, dodge, and hide when hurt.
-- Combat tells them what they can see, and carries out what they decide.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

export type Cover = { center: Vector3, radius: number }
export type Foe = { key: string, position: Vector3, velocity: Vector3 }
export type Danger = { target: Vector3, seconds: number, seen: { [string]: boolean } } -- a blast in the air
export type Senses = {
	key: string,
	position: Vector3,
	health: number, -- 0 to 1
	charge: number,
	canShield: boolean,
	foes: { Foe },
	friends: { Vector3 },
	dangers: { Danger },
	minimum: Vector3,
	maximum: Vector3,
	covers: { Cover },
	canSee: (Vector3, Vector3) -> boolean,
}
export type Action = {
	velocity: Vector3,
	facing: Vector3?,
	fire: Vector3?,
	shield: boolean,
	hop: boolean,
	charging: boolean, -- winding up a burst, so players can see it coming
	burst: boolean,
}
export type Brain = {
	skill: number, -- 0 is a beginner, 1 is an expert
	range: number, -- how far away they like to fight
	nerve: number, -- brave bots hide less and block less
	velocity: Vector3,
	foe: string?,
	lookAgain: number,
	readyAt: number, -- can shoot after this
	volley: number,
	side: number, -- strafing left, right, or standing
	sideUntil: number,
	dodgeUntil: number,
	hideAt: Vector3?,
	hideUntil: number,
	hideAgain: number,
	burstAt: number?,
	wanderTo: Vector3?,
	restUntil: number,
	health: number,
}

local WALK, DODGE, RUN = 14, 26, 21
local BLAST_SPEED = 55
local BURST_SKILL = 0.2 -- beginners don't know how to burst yet
local NAMES = {
	"Kai", "Maya", "Leo", "Zara", "Finn", "Nova", "Omar", "Ivy", "Theo", "Luna", "Dex", "Rosa",
	"Milo", "Suki", "Ravi", "Jade", "Hugo", "Nia", "Axel", "Wren", "Tariq", "Esme", "Bo", "Yuki",
}

local BotBrain = {}
BotBrain.BlastSpeed = BLAST_SPEED

local lastName = math.random(#NAMES)
-- Used when a bot can't be one of your friends. A robot icon marks every bot.
function BotBrain.name(): string
	lastName = lastName % #NAMES + 1
	return NAMES[lastName]
end

local function between(low: number, high: number): number
	return low + math.random() * (high - low)
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function BotBrain.new(skill: number): Brain
	local now = os.clock()
	return {
		skill = skill,
		range = between(13, 26),
		nerve = math.random(),
		velocity = Vector3.zero,
		foe = nil,
		lookAgain = 0,
		readyAt = now + between(0.6, 1.8),
		volley = 0,
		side = if math.random() < 0.5 then 1 else -1,
		sideUntil = 0,
		dodgeUntil = 0,
		hideAt = nil,
		hideUntil = 0,
		hideAgain = 0,
		burstAt = nil,
		wanderTo = nil,
		restUntil = 0,
		health = 1,
	}
end

-- Sticks with one opponent for a while, like a person would.
local function chooseFoe(brain: Brain, senses: Senses, now: number): Foe?
	local best: Foe? = nil
	local bestDistance = math.huge
	for _, foe in senses.foes do
		if foe.key == brain.foe and now < brain.lookAgain then
			return foe
		end
		local distance = (foe.position - senses.position).Magnitude
		if distance < bestDistance then
			best, bestDistance = foe, distance
		end
	end
	local key = if best then best.key else nil
	if key ~= brain.foe then
		brain.foe = key
		brain.readyAt = math.max(brain.readyAt, now + between(0.3, 0.9 - 0.4 * brain.skill))
	end
	brain.lookAgain = now + between(2, 4)
	return best
end

-- The far side of the nearest cover, out of a foe's sight
local function hidingPlace(senses: Senses, foe: Foe): Vector3?
	local best: Vector3? = nil
	local bestDistance = 34
	for _, cover in senses.covers do
		local away = flat(cover.center - foe.position)
		if away.Magnitude > 1 then
			local place = flat(cover.center) + away.Unit * (cover.radius + 1.5)
			local distance = flat(place - senses.position).Magnitude
			local inside = place.X > senses.minimum.X and place.X < senses.maximum.X and place.Z > senses.minimum.Z and place.Z < senses.maximum.Z
			if inside and distance < bestDistance then
				best, bestDistance = place, distance
			end
		end
	end
	return best
end

local function wander(brain: Brain, senses: Senses, now: number): Vector3
	local to = brain.wanderTo
	if not to or flat(to - senses.position).Magnitude < 3 or now > brain.restUntil + 9 then
		brain.wanderTo = Vector3.new(between(senses.minimum.X, senses.maximum.X), 0, between(senses.minimum.Z, senses.maximum.Z))
		brain.restUntil = now + between(0.5, 3)
	end
	if now < brain.restUntil then
		return Vector3.zero
	end
	return flat((brain.wanderTo :: Vector3) - senses.position).Unit * 8
end

function BotBrain.think(brain: Brain, senses: Senses, elapsed: number): Action
	local now = os.clock()
	local action: Action = { velocity = Vector3.zero, facing = nil, fire = nil, shield = false, hop = false, charging = false, burst = false }
	local foe = chooseFoe(brain, senses, now)

	-- Notice being hit, or a blast about to land here, and maybe do something.
	local alarmed = senses.health < brain.health - 0.001 and math.random() < 0.25 + 0.5 * brain.skill
	brain.health = senses.health
	for _, danger in senses.dangers do
		if not danger.seen[senses.key] and danger.seconds < 0.5 and (danger.target - senses.position).Magnitude < 5 then
			danger.seen[senses.key] = true
			alarmed = alarmed or math.random() < 0.2 + 0.6 * brain.skill
		end
	end
	if alarmed and now > brain.dodgeUntil + 0.6 then
		if senses.canShield and math.random() < 0.55 - 0.3 * brain.nerve then
			action.shield = true
		else
			brain.dodgeUntil = now + between(0.25, 0.45)
			brain.side = if math.random() < 0.5 then 1 else -1
			brain.sideUntil = brain.dodgeUntil
			action.hop = math.random() < 0.35
		end
	end

	local want: Vector3
	if foe then
		local offset = flat(foe.position - senses.position)
		local distance = offset.Magnitude
		local forward = if distance > 0.1 then offset.Unit else Vector3.new(0, 0, 1)
		local sideways = Vector3.new(-forward.Z, 0, forward.X)
		local visible = senses.canSee(senses.position, foe.position)
		action.facing = foe.position

		if senses.health < 0.35 and now > brain.hideAgain and brain.nerve < 0.75 then
			brain.hideAt = hidingPlace(senses, foe)
			brain.hideUntil = now + between(1.8, 3.2)
			brain.hideAgain = now + between(8, 13)
		end
		if now > brain.sideUntil then
			-- Change direction, and now and then stand still for a moment.
			brain.side = if math.random() < 0.15 then 0 elseif brain.side == 0 then (if math.random() < 0.5 then 1 else -1) else -brain.side
			brain.sideUntil = now + between(0.5, 2)
			action.hop = action.hop or math.random() < 0.08
		end

		local full = senses.charge >= 100 and brain.skill > BURST_SKILL
		local range = if full then 6 else brain.range
		local hideAt = brain.hideAt
		if brain.burstAt then
			action.charging = true
			want = forward * 6
			if now >= brain.burstAt then
				brain.burstAt = nil
				action.charging = false
				action.burst = true
			end
		elseif now < brain.dodgeUntil then
			want = sideways * (brain.side * DODGE)
		elseif hideAt and now < brain.hideUntil then
			local to = flat(hideAt - senses.position)
			want = if to.Magnitude > 1.5 then to.Unit * RUN else Vector3.zero
		else
			-- Step round whatever is in the way, or keep a comfortable distance.
			local approach = if visible then math.clamp((distance - range) / 6, -1, 1) else 0.7
			local strafe = if visible then brain.side * 0.75 elseif brain.side == 0 then 1 else brain.side
			want = forward * approach + sideways * strafe
			want = want * ((if distance > range + 18 then RUN else WALK) / math.max(1, want.Magnitude))
			if full and distance < Config.BurstRadius * 0.7 then
				brain.burstAt = now + 0.7
			end
		end

		if visible and distance < 65 and now >= brain.readyAt and not action.charging and not action.burst then
			-- A few quick blasts, then a breather
			if brain.volley <= 0 then
				brain.volley = math.random(1, 3)
			end
			brain.volley -= 1
			brain.readyAt = now + (if brain.volley > 0 then between(0.4, 0.65) else between(1.5, 2.8) * (1.7 - 1.1 * brain.skill))
			-- Better bots aim where you're going. Everyone's aim is a bit off.
			local lead = math.clamp(math.random() * brain.skill * 1.4, 0, 1)
			local off = distance * 0.08 * (1.25 - brain.skill) * (if math.random() < 0.1 then 3 else 1)
			local angle = math.random() * math.pi * 2
			action.fire = foe.position
				+ foe.velocity * (distance / BLAST_SPEED * lead)
				+ Vector3.new(math.cos(angle), 0, math.sin(angle)) * (off * math.random())
		end
	else
		brain.burstAt = nil
		want = wander(brain, senses, now)
		if want.Magnitude > 0.1 then
			action.facing = senses.position + want
		end
	end

	-- Don't crowd each other.
	for _, friend in senses.friends do
		local gap = flat(senses.position - friend)
		if gap.Magnitude < 6 and gap.Magnitude > 0.01 then
			want += gap.Unit * ((6 - gap.Magnitude) * 2)
		end
	end
	-- People take a moment to change direction.
	brain.velocity = brain.velocity:Lerp(want, math.min(1, elapsed * 6))
	action.velocity = brain.velocity
	return action
end

return BotBrain
