--!strict
-- The pile of brainrots someone holds over their head. The whole pile bends when they speed up,
-- stop or turn, and swings back. A new one flies up from the ground and lands on top.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Brainrots = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Brainrots"))
local Looks = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Looks"))
local Rig = require(script.Parent.Rig)

local FLY = 0.38 -- seconds a new one is in the air
local STIFF, CALM = 95, 9 -- how fast the pile swings back, and how soon it's still again
local MOST = 0.17 -- how far each one can lean on the one below

export type Stack = {
	rigs: { Rig.Rig }, kinds: { string }, tall: number, most: number, name: string,
	flights: { { from: Vector3, time: number }? }, -- the ones still in the air
	born: { number }, -- seconds since each one landed
	leanX: number, leanZ: number, pushX: number, pushZ: number, -- the swing: where it is, and how fast it goes
	dip: number, dipping: number, -- the bounce when one lands
	last: Vector3?, speed: Vector3,
	landed: (() -> ())?,
}

local Stack = {}

-- tall is how many studs each one on the pile stands
function Stack.new(tall: number, most: number, name: string?): Stack
	return {
		rigs = {}, kinds = {}, tall = tall, most = most, name = name or "Pile", flights = {}, born = {},
		leanX = 0, leanZ = 0, pushX = 0, pushZ = 0, dip = 0, dipping = 0, last = nil, speed = Vector3.zero, landed = nil,
	}
end

-- Changes only what's different, so grabbing one more is cheap. from is where a new one comes from.
function Stack.set(stack: Stack, kinds: { string }, from: Vector3?)
	local count = math.min(#kinds, stack.most)
	for i = #stack.rigs, 1, -1 do
		if i > count or stack.kinds[i] ~= kinds[i] then
			Rig.remove(stack.rigs[i])
			table.remove(stack.rigs, i)
			table.remove(stack.kinds, i)
			table.remove(stack.born, i)
			stack.flights[i] = nil
		end
	end
	for i = #stack.rigs + 1, count do
		local shell = if Brainrots.ById[kinds[i]].rarity == "Fantastic" then kinds[i] else Looks.eggKey(kinds[i])
		stack.rigs[i] = Rig.new(Looks.get(shell), Workspace, Looks.fit(shell, stack.tall, stack.tall * 1.35))
		stack.rigs[i].folder.Name = stack.name
		stack.kinds[i] = kinds[i]
		stack.born[i] = if from then 0 else 9
		stack.flights[i] = if from then { from = from, time = 0 } else nil
	end
end

-- Sitting on the one below, legs to the front, and arms in the air when it goes fast
local function sit(time: number, fast: number, landed: number): Rig.Pose
	local wave = math.sin(time * 11) * 0.25 * fast
	local cheer = math.max(fast, 1 - landed * 1.6) * 2.1
	local kick = math.sin(time * 7) * 0.22 * (0.35 + fast)
	return {
		legL = CFrame.Angles(1.15 + kick, 0, 0), legR = CFrame.Angles(1.15 - kick, 0, 0),
		armL = CFrame.Angles(0, 0, -cheer + wave), armR = CFrame.Angles(0, 0, cheer + wave),
		body = CFrame.Angles(0, 0, math.sin(time * 3.1) * 0.03),
	}
end

-- hands is where the pile stands, turned the way they look
function Stack.place(stack: Stack, hands: CFrame, time: number, dt: number)
	dt = math.min(dt, 0.05)
	-- How hard it is pushed: the pile stays behind when they speed up, and goes on when they stop
	local here = hands.Position
	local last = stack.last or here
	stack.last = here
	local speed = if dt > 0 and (here - last).Magnitude < 20 then (here - last) / dt else Vector3.zero
	local before = stack.speed
	stack.speed = before + (speed - before) * math.min(1, dt * 12)
	local push = hands:VectorToObjectSpace((stack.speed - before) * 0.16)
	stack.pushX += math.clamp(-push.Z, -1.4, 1.4) + (-STIFF * stack.leanX - CALM * stack.pushX) * dt
	stack.pushZ += math.clamp(push.X, -1.4, 1.4) + (-STIFF * stack.leanZ - CALM * stack.pushZ) * dt
	stack.leanX = math.clamp(stack.leanX + stack.pushX * dt, -MOST, MOST)
	stack.leanZ = math.clamp(stack.leanZ + stack.pushZ * dt, -MOST, MOST)
	stack.dipping += (-260 * stack.dip - 13 * stack.dipping) * dt
	stack.dip = math.clamp(stack.dip + stack.dipping * dt, -0.7, 0.7)

	local fast = math.clamp((Vector3.new(stack.speed.X, 0, stack.speed.Z).Magnitude - 24) / 40, 0, 1)
	local running = math.clamp(stack.speed.Magnitude / 20, 0, 1)
	local at = hands * CFrame.new(0, stack.dip, 0)
	for i, rig in stack.rigs do
		local ripple = math.sin(time * 9 - i * 0.7) -- goes up through the pile
		at *= CFrame.Angles(stack.leanX * (0.55 + i * 0.12), 0, stack.leanZ * (0.55 + i * 0.12) + ripple * 0.018 * running)
		at *= CFrame.new(0, math.abs(ripple) * 0.1 * running, 0)
		local seat = at * CFrame.Angles(0, if i % 2 == 0 then 0.16 else -0.1, 0) -- not quite straight
		stack.born[i] += dt
		local flight = stack.flights[i]
		if flight then
			flight.time += dt
			local share = math.min(1, flight.time / FLY)
			local up = math.sin(share * math.pi) * (4 + i * 0.6)
			local way = flight.from:Lerp(seat.Position, share * share * (3 - 2 * share)) + Vector3.new(0, up, 0)
			seat = CFrame.new(way) * seat.Rotation * CFrame.Angles(-(1 - share) * math.pi * 2, 0, 0)
			if share >= 1 then
				stack.flights[i], stack.born[i] = nil, 0
				stack.dipping -= 6.5
				if stack.landed then
					stack.landed()
				end
			end
		end
		Rig.pose(rig, seat, sit(time + i * 1.7, fast, stack.born[i]))
		at *= CFrame.new(0, rig.height * 0.84, 0) -- they sit into each other a little
	end
end

-- How high the pile is
function Stack.height(stack: Stack): number
	local sum = 0
	for _, one in stack.rigs do
		sum += one.height * 0.84
	end
	return sum
end

function Stack.clear(stack: Stack)
	Stack.set(stack, {})
end

return Stack
