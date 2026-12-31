--!strict
-- How the bot racers think. Each one has its own speed, strength and greed, runs
-- around what's in the way, goes for brainrots, gets slower with more of them, and
-- sometimes trips. The screens show them as the player's own Roblox friends.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Trucks = require(Shared:WaitForChild("Trucks"))
local Course = require(script.Parent.Course)

export type Racer = {
	index: number,
	d: number, -- studs past the start line
	x: number,
	speed: number, -- with empty hands
	strength: number,
	room: number, -- how many brainrots it dares to carry
	greed: number, -- 0 grabs what's in the way, 1 goes far out of its way
	carry: { string },
	best: number, -- farthest so far, in studs
	bestAt: number, -- when it got there, to settle ties
	state: string, -- run, trip, flung, home
	busyUntil: number,
	safeUntil: number,
	aim: number, -- which way across the track it's heading
	want: number?, -- the pickup it's after
	thinkAt: number,
	tripAt: number,
	pace: number, -- builds up while running
	homeAt: number, -- when it turns around and runs home with what it has
	backUntil: number, -- until when it walks back from a closed valley
	told: boolean, -- the player knows it is home
	fromD: number, fromX: number, toD: number, toX: number, -- while being flung
}
export type Pickup = { id: number, d: number, x: number, kind: string, gone: number, mine: boolean?, dropped: boolean? } -- dropped: someone lost it, and the bots leave it. gone is when it leaves. mine: only the player can take it

local Racers = {}

-- Someone always finishes near the player: some slower, some faster
local PACES = { 0.76, 0.87, 0.95, 1.03, 1.12, 0.82, 1.07, 0.9 }

function Racers.new(index: number, playerSpeed: number, strength: number, room: number, roll: () -> number): Racer
	local lane = Config.Lanes[(index - 1) % #Config.Lanes + 1]
	return {
		index = index, d = Config.StartD, x = lane,
		speed = playerSpeed * PACES[(index - 1) % #PACES + 1] * (0.96 + roll() * 0.08),
		strength = math.max(0, strength + math.floor(roll() * 5) - 2),
		room = math.clamp(math.floor(1.5 + roll() * room), 1, 8),
		greed = 0.25 + roll() * 0.75,
		carry = {}, best = 0, bestAt = 0, state = "run", busyUntil = 0, safeUntil = 0,
		aim = lane, want = nil, thinkAt = 0, tripAt = 12 + roll() * 25, pace = 0.3,
		-- The first one always goes home, so there is always someone to beat
		homeAt = if index == 1 or roll() < Config.BotsHome.share then Config.BotsHome.from + roll() * (Config.BotsHome.to - Config.BotsHome.from) else math.huge,
		backUntil = 0, told = false, fromD = 0, fromX = 0, toD = 0, toX = 0,
	}
end

-- Picks the brainrot most worth the trip
-- way is 1 on the way out and -1 on the way home
local function choose(racer: Racer, pickups: { [number]: Pickup }, way: number): number?
	local best, bestScore = nil, 0
	for id, pickup in pickups do
		local ahead = (pickup.d - racer.d) * way
		if ahead > 3 and ahead < 90 and not pickup.mine and not pickup.dropped then
			local across = math.abs(pickup.x - racer.x)
			if across < ahead * (0.35 + racer.greed * 0.5) then
				local order = Brainrots.RarityById[Brainrots.ById[pickup.kind].rarity].order
				local score = (1 + order) / (12 + ahead + across * 1.5)
				if score > bestScore then
					best, bestScore = id, score
				end
			end
		end
	end
	return best
end

-- Moves one racer by dt. grab is called when it reaches a brainrot. chased is
-- true while the Husatron is after this one and close.
function Racers.step(racer: Racer, now: number, dt: number, pickups: { [number]: Pickup }, chased: boolean, roll: () -> number, wall: number, grab: (Racer, Pickup) -> ())
	if racer.state == "home" then
		return
	elseif racer.state == "flung" then
		local share = 1 - math.clamp((racer.busyUntil - now) / Config.Husatron.FlingSeconds, 0, 1)
		racer.d = racer.fromD + (racer.toD - racer.fromD) * share
		racer.x = racer.fromX + (racer.toX - racer.fromX) * share
		if now >= racer.busyUntil then
			racer.state, racer.busyUntil, racer.pace = "trip", now + 0.7, 0.2 -- sits there for a moment
		end
		return
	elseif racer.state == "trip" then
		if now < racer.busyUntil then
			return
		end
		racer.state = "run"
	end
	-- The valley they can't get into is closed for the bots too. They turn back there and look around.
	if racer.d > wall - 14 and wall > 0 and now >= racer.backUntil then
		racer.backUntil = now + 2 + roll() * 6
	end
	local way = if (now >= racer.homeAt and #racer.carry > 0) or now < racer.backUntil then -1 else 1
	local finish = Config.TrackMeters * Config.StudsPerMeter - 24
	if racer.d >= finish and way == 1 then
		return -- made it to the end, and enjoys the view
	end
	if now >= racer.tripAt then
		racer.tripAt = now + 18 + roll() * 30
		racer.state, racer.busyUntil, racer.pace = "trip", now + 0.9, 0.2
		return
	end
	if Trucks.wait(racer.d, racer.x, way, racer.speed, now) then -- lets the truck pass
		racer.pace = 0.4
		return
	end
	if now >= racer.thinkAt then
		racer.thinkAt = now + 0.25 + roll() * 0.35
		racer.want = if #racer.carry < racer.room then choose(racer, pickups, way) else nil
		if chased then
			racer.aim = math.clamp(racer.x + (if roll() < 0.5 then -16 else 16), -54, 54) -- zigzags in a panic
		elseif roll() < 0.12 then
			racer.aim = math.clamp(racer.x + (roll() - 0.5) * 30, -54, 54)
		end
	end
	local want = racer.want and pickups[racer.want]
	if want then
		racer.aim = want.x
	end
	local target = Course.dodge(racer.x, if way == 1 then racer.d else racer.d - 27) or racer.aim
	racer.pace = math.min(1, racer.pace + dt * 0.8)
	local speed = racer.speed * racer.pace * Economy.weightShare(Economy.weights(racer.carry), racer.strength) * (if chased then 1.06 else 1)
	local side = math.clamp(target - racer.x, -speed * dt * 0.7, speed * dt * 0.7)
	racer.x = math.clamp(racer.x + side, -58, 58)
	racer.d = math.min(finish, racer.d + way * math.sqrt(math.max(0, (speed * dt) ^ 2 - side ^ 2)))
	if way == -1 and now >= racer.homeAt and #racer.carry > 0 and racer.d < Config.StartD - 7 then
		racer.state = "home"
		racer.safeUntil = math.huge
		return
	end
	if racer.d > racer.best then
		racer.best, racer.bestAt = racer.d, now
	end
	if want and math.abs(want.x - racer.x) < 3.5 and math.abs(want.d - racer.d) < 4 then
		racer.want = nil
		racer.pace = math.min(racer.pace, 0.4) -- slows down to pick it up, like you
		grab(racer, want)
	elseif want and (want.d - racer.d) * way < -3 then
		racer.want = nil
	end
end

return Racers
