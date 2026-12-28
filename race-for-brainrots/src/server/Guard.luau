--!strict
-- Watches where a racer really is, and pulls back anyone who moves faster than
-- they can run. A little slack is saved up, so lag is fine.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

export type Guard = { d: number, x: number, slack: number, trustUntil: number, holdUntil: number, strikes: number }

local Guard = {}

function Guard.new(d: number, x: number): Guard
	return { d = d, x = x, slack = 40, trustUntil = 0, holdUntil = 0, strikes = 0 }
end

-- The server moved them itself, so the next jump in position is fine
function Guard.moved(guard: Guard, d: number, x: number, trustUntil: number)
	guard.d, guard.x, guard.trustUntil, guard.slack = d, x, trustUntil, 40
end

-- Pulled back for being too fast. That earns no new slack, and there's a moment before the next pull.
function Guard.pulled(guard: Guard, holdUntil: number)
	guard.holdUntil, guard.slack = holdUntil, 0
end

-- They used one of their husses, so they shoot sideways
function Guard.huss(guard: Guard)
	guard.slack += Config.DashStuds * 1.5
end

-- True if this move is possible. speed is the most they can run right now.
function Guard.allow(guard: Guard, now: number, dt: number, d: number, x: number, speed: number): boolean
	local most = 45 + speed * 0.6
	guard.slack = math.min(math.max(most, guard.slack), guard.slack + speed * 1.2 * dt)
	local moved = math.sqrt((d - guard.d) ^ 2 + (x - guard.x) ^ 2)
	if now >= guard.trustUntil and moved > guard.slack then
		guard.strikes += 1
		return false
	end
	guard.slack = math.max(0, guard.slack - moved)
	guard.d, guard.x = d, x
	return true
end

return Guard
