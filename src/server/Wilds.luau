--!strict
-- The hunters of the Under: they wander, notice you, wind up and lunge. Each has
-- one shared body on the server, and src/client/Terrors.luau draws it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local List = require(Shared:WaitForChild("Wilds"))
local Combat = require(script.Parent.Combat)
local Sessions = require(script.Parent.Sessions)
local Strikes = require(script.Parent.Strikes)

local STEP = 0.1
local WINDUP, LUNGE, REST = 0.8, 0.42, 1.5
local BIG_WINDUP = 1.1
local LUNGE_REACH = 24
local BACK_AFTER = 25 -- seconds until a beaten one is back
local CALM_AFTER = 4 -- seconds with nothing near before the fight is over

export type World = {
	players: () -> { Player },
	lit: (number) -> boolean,
	down: (Player, List.Kind?) -> (), -- and what it was that beat them
}
type Beast = {
	kind: List.Kind,
	den: Vector3,
	fighter: Combat.Fighter?,
	backAt: number,
	doing: string, -- "roam", "windup", "lunge" or "rest"
	untilTime: number,
	to: Vector3, -- where it's wandering or lunging
	bit: boolean, -- this lunge has already hit someone
	turns: number, -- attacks so far
	leash: number,
	sent: ((helpers: { [Player]: boolean }?) -> ())?, -- for one that was sent: called when it's beaten, or gives up
	leaveAt: number,
}

local Wilds = {}
local beasts: { Beast } = {}
local calm: { [Player]: number } = {} -- since when nothing has been near
local running = false

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function wander(beast: Beast): Vector3
	local angle, far = math.random() * math.pi * 2, math.sqrt(math.random()) * List.Roam
	return beast.den + Vector3.new(math.cos(angle) * far, 0, math.sin(angle) * far)
end

-- One that was sent goes for good
local function retire(beast: Beast, helpers: { [Player]: boolean }?)
	local i = table.find(beasts, beast)
	if i then
		table.remove(beasts, i)
	end
	if beast.fighter then
		Combat.remove(beast.fighter)
		beast.fighter = nil
	end
	if beast.sent then
		beast.sent(helpers)
	end
end

local function spawn(beast: Beast)
	local kind = beast.kind
	local reach = Vector3.new(beast.leash, 0, beast.leash)
	beast.doing, beast.to = "roam", wander(beast)
	local new = Combat.addBot({
		arena = List.Arena,
		team = 2,
		name = kind.name,
		kind = "Wild",
		home = beast.den,
		minimum = beast.den - reach,
		maximum = beast.den + reach,
		health = 100,
		damage = 1,
		skill = 0,
	}, function(down)
		local helpers = table.clone(down.helpers)
		Combat.remove(down) -- and that's all. They pay nothing
		beast.fighter = nil
		if beast.sent then
			retire(beast, helpers)
			return
		end
		beast.backAt = os.clock() + BACK_AFTER
	end)
	local folder = (new.bot :: Combat.Bot).folder
	folder:SetAttribute("Beast", kind.id)
	beast.fighter = new
end

-- Puts it somewhere new, facing that way
local function place(fighter: Combat.Fighter, to: Vector3, facing: Vector3?)
	local folder = (fighter.bot :: Combat.Bot).folder
	fighter.position = to
	folder:SetAttribute("Position", to)
	if facing then
		folder:SetAttribute("Facing", facing)
	end
end

local function charging(fighter: Combat.Fighter, on: boolean)
	(fighter.bot :: Combat.Bot).folder:SetAttribute("Charging", on)
end

-- It's as strong as whoever wakes it, so it's a fair fight at any level.
local function match(fighter: Combat.Fighter, kind: List.Kind, me: Combat.Fighter)
	if fighter.health >= fighter.maxHealth then
		fighter.maxHealth, fighter.health = 1, 1
		Combat.toughen(fighter, me.damage * kind.hits - 1)
		fighter.damage = me.maxHealth * kind.hurt
	end
end

local function prey(beast: Beast, from: Vector3): (Combat.Fighter?, number)
	local best: Combat.Fighter?, distance = nil, List.LoseSight
	for _, one in Combat.inArena(List.Arena) do
		if one.player then
			local gap = flat(one.position - from).Magnitude
			if gap < distance and flat(one.position - beast.den).Magnitude < beast.leash then
				best, distance = one, gap
			end
		end
	end
	return best, distance
end

local function think(beast: Beast, lit: (number) -> boolean)
	local now, fighter, kind = os.clock(), beast.fighter, beast.kind
	if beast.sent and now > beast.leaveAt then
		retire(beast)
		return
	elseif not fighter then
		if now >= beast.backAt then
			spawn(beast)
		end
		return
	end
	local at = fighter.position
	if beast.doing == "windup" then
		local target = prey(beast, at)
		if target then
			(fighter.bot :: Combat.Bot).folder:SetAttribute("Facing", target.position)
		end
		if now >= beast.untilTime then
			charging(fighter, false)
			local aim = if target then flat(target.position - at) else flat(beast.to - at)
			local way = if aim.Magnitude > 0.5 then aim.Unit else Vector3.zAxis
			beast.doing, beast.untilTime, beast.bit = "lunge", now + LUNGE, false
			beast.to = at + way * math.min(LUNGE_REACH, aim.Magnitude + 5)
		end
		return
	elseif beast.doing == "lunge" then
		local gap = beast.to - at
		local left = math.max(STEP, beast.untilTime - now)
		local new = at + gap * math.min(1, STEP / left)
		if not List.safe(new, lit) then
			place(fighter, new, beast.to + gap)
		end
		if not beast.bit then
			for _, one in Combat.inArena(List.Arena) do
				local off = one.position - fighter.position
				if one.player and flat(off).Magnitude < kind.reach and math.abs(off.Y) < 7 * kind.size then
					beast.bit = true
					Combat.hurt(one, fighter, fighter.damage)
				end
			end
		end
		if now >= beast.untilTime then
			beast.doing, beast.untilTime = "rest", now + REST
		end
		return
	end

	local target, distance = prey(beast, at)
	local want: Vector3? = nil
	local speed = kind.speed
	if target then
		match(fighter, kind, target)
		if beast.doing == "rest" and now < beast.untilTime then
			want = at - flat(target.position - at) -- backs off, watching you
			speed *= 0.45
		elseif distance < LUNGE_REACH * 0.8 then
			beast.turns += 1
			local player = target.player
			if kind.big and beast.turns % 3 == 0 and player then -- the big ones also call things up from below
				beast.doing, beast.untilTime = "rest", now + REST
				Strikes.at(player, target, fighter, Vector3.new(target.position.X, 0.9, target.position.Z), 16, 3)
			else
				beast.doing, beast.untilTime = "windup", now + (if kind.big then BIG_WINDUP else WINDUP)
				charging(fighter, true)
			end
			return
		else
			want = target.position
		end
	else
		beast.doing = "roam"
		if fighter.health < fighter.maxHealth then
			Combat.heal(fighter, fighter.maxHealth * 0.04)
		end
		if flat(beast.to - at).Magnitude < 3 or List.safe(beast.to, lit) then
			beast.to = wander(beast)
		end
		want = beast.to
		speed *= 0.4
	end
	local gap = flat((want :: Vector3) - at)
	if gap.Magnitude > 0.5 then
		local new = at + gap.Unit * math.min(gap.Magnitude, speed * STEP)
		new = Vector3.new(new.X, beast.den.Y, new.Z)
		if List.safe(new, lit) then
			beast.to = wander(beast)
		else
			place(fighter, new, if target then target.position else new + gap)
		end
	end
end

-- Anyone close to one is in a fight, until they get away or reach a light.
local function watch(player: Player, world: World)
	local root = Sessions.rootOf(player)
	local me = Combat.fighterOf(player)
	local mine = me and me.arena == List.Arena
	if not root or (me and not mine) then
		return
	end
	local near = math.huge
	for _, beast in beasts do
		if beast.fighter then
			near = math.min(near, (beast.fighter.position - root.Position).Magnitude)
		end
	end
	local safe = List.safe(root.Position, world.lit)
	if not me then
		if near < List.Notice and not safe and not Sessions.flying(player) and player:GetAttribute("Trial") == nil and not root.Anchored then
			calm[player] = nil
			Combat.join(player, List.Arena, 1, false, function(down, by)
				local kind: List.Kind? = nil
				for _, beast in beasts do
					if by and beast.fighter == by then
						kind = beast.kind
					end
				end
				Combat.remove(down)
				world.down(player, kind)
			end)
		end
		return
	end
	if safe then
		Combat.remove(me)
	elseif near > List.LoseSight then
		local since = calm[player] or os.clock()
		calm[player] = since
		if os.clock() - since > CALM_AFTER then
			Combat.remove(me)
		end
	else
		calm[player] = nil
	end
end

local function clear()
	for _, beast in table.clone(beasts) do
		if beast.sent then
			retire(beast)
		end
	end
	for _, beast in beasts do
		if beast.fighter then
			Combat.remove(beast.fighter)
			beast.fighter = nil
		end
		beast.backAt = 0
	end
	table.clear(calm)
end

function Wilds.forget(player: Player)
	calm[player] = nil
	local me = Combat.fighterOf(player)
	if me and me.arena == List.Arena then
		Combat.remove(me)
	end
end

-- Sends one after somebody. It comes up out of the water a little way off, and
-- stays until it's beaten or its time is up.
function Wilds.send(kind: string, near: Vector3, seconds: number, lit: (number) -> boolean, over: (helpers: { [Player]: boolean }?) -> ())
	local den = Vector3.new(near.X, 4.7, near.Z)
	for try = 0, 23 do
		local angle, far = try * 2.4 + math.random(), 30 + try * 2.5
		local at = Vector3.new(near.X + math.cos(angle) * far, 4.7, near.Z + math.sin(angle) * far)
		if not List.safe(at, lit) then
			den = at
			break
		end
	end
	local beast: Beast = { kind = List.Kinds[kind], den = den, fighter = nil, backAt = 0, doing = "roam", untilTime = 0, to = den, bit = false, turns = 0, leash = List.HuntLeash, sent = over, leaveAt = os.clock() + seconds }
	table.insert(beasts, beast)
	spawn(beast)
	beast.to = Vector3.new(near.X, 4.7, near.Z)
end

-- Runs for as long as someone is down there
function Wilds.start(world: World)
	if running then
		return
	end
	running = true
	if #beasts == 0 then
		for _, den in List.Dens do
			table.insert(beasts, { kind = List.Kinds[den.kind], den = den.at, fighter = nil, backAt = 0, doing = "roam", untilTime = 0, to = den.at, bit = false, turns = 0, leash = List.Leash, sent = nil, leaveAt = 0 })
		end
	end
	task.spawn(function()
		while #world.players() > 0 do
			for _, beast in table.clone(beasts) do
				think(beast, world.lit)
			end
			for _, player in world.players() do
				watch(player, world)
			end
			task.wait(STEP)
		end
		clear()
		running = false
	end)
end

return Wilds
