--!strict
-- What the limited pets wear, one costume for each week's theme. They go over any
-- of the animals in src/client/Animals.luau. Forward is -Z.
local Fur = require(script.Parent.Fur)

local rgb, v, tilt = Color3.fromRGB, Vector3.new, CFrame.Angles
local WHITE, GOLD, WOOD, INK = Color3.new(1, 1, 1), rgb(255, 206, 84), rgb(96, 62, 46), rgb(34, 28, 48)
local add, HEAD = Fur.add, Fur.Head

local function orbit(body: Fur.Body)
	body.pieces[#body.pieces].orbit = true
end

-- A band of small pieces around the neck
local function collar(body: Fur.Body, count: number, make: (i: number, at: CFrame) -> ())
	for i = 0, count - 1 do
		local angle = i * math.pi * 2 / count
		make(i, CFrame.new(math.cos(angle) * 0.6, 0.3, -0.12 + math.sin(angle) * 0.56) * tilt(0, -angle - math.pi / 2, 0))
	end
end

local Costumes: { [string]: (Fur.Body, Color3) -> () } = {
	frost = function(body, accent) -- a crown of ice and a snowy scarf
		for i = 0, 6 do
			local angle = i * math.pi * 2 / 7
			local tall = if i % 2 == 0 then 0.66 else 0.42
			add(body, v(0.15, tall, 0.15), if i % 2 == 0 then accent else WHITE, HEAD * CFrame.new(math.cos(angle) * 0.42, 0.68 + tall * 0.3, math.sin(angle) * 0.36) * tilt(math.sin(angle) * 0.3, 0.6, math.cos(angle) * -0.3), 0, i % 2 == 0)
		end
		collar(body, 12, function(i, at)
			add(body, v(0.4, 0.3, 0.26), if i % 2 == 0 then WHITE else rgb(92, 150, 214), at, 0.02)
		end)
		for i = 0, 2 do
			add(body, v(0.28, 0.34, 0.12), if i % 2 == 0 then rgb(92, 150, 214) else WHITE, CFrame.new(-0.42 - i * 0.05, 0.06 - i * 0.28, -0.7) * tilt(-0.1, 0, 0.16), 0.05 + i * 0.03)
		end
	end,
	festival = function(body) -- a fox mask pushed to one side, and a rope of bells
		local mask = HEAD * CFrame.new(0.54, 0.5, -0.2) * tilt(-0.3, -0.75, -0.3)
		add(body, v(0.7, 0.62, 0.2), WHITE, mask)
		add(body, v(0.28, 0.24, 0.3), WHITE, mask * CFrame.new(0, -0.14, -0.14))
		add(body, v(0.09, 0.08, 0.08), INK, mask * CFrame.new(0, -0.08, -0.3))
		for _, side in { -1, 1 } do
			add(body, v(0.24, 0.44, 0.12), WHITE, mask * CFrame.new(side * 0.24, 0.36, 0) * tilt(0, 0, side * -0.3))
			add(body, v(0.12, 0.26, 0.08), rgb(214, 52, 48), mask * CFrame.new(side * 0.24, 0.35, -0.06) * tilt(0, 0, side * -0.3))
			add(body, v(0.2, 0.05, 0.06), INK, mask * CFrame.new(side * 0.17, 0.06, -0.12) * tilt(0, 0, side * 0.35))
			add(body, v(0.16, 0.05, 0.06), rgb(214, 52, 48), mask * CFrame.new(side * 0.25, -0.1, -0.11) * tilt(0, 0, side * -0.3))
		end
		collar(body, 14, function(i, at)
			add(body, v(0.3, 0.16, 0.18), if i % 2 == 0 then rgb(214, 52, 48) else WHITE, at * tilt(0, 0, 0.5), 0.01)
		end)
		for i = -1, 1 do
			add(body, v(0.24, 0.24, 0.24), GOLD, CFrame.new(i * 0.26, 0.1 - (1 - math.abs(i)) * 0.06, -0.74), 0.05)
			add(body, v(0.05, 0.12, 0.05), INK, CFrame.new(i * 0.26, 0.03 - (1 - math.abs(i)) * 0.06, -0.85), 0.05)
		end
	end,
	midnight = function(body, accent) -- a crescent moon behind the head, and drifting stars
		for i = 0, 12 do
			local angle = -0.35 + i * (math.pi + 0.7) / 12
			local wide = 0.1 + math.sin(i / 12 * math.pi) * 0.2
			add(body, v(0.32, wide, 0.12), rgb(255, 240, 196), HEAD * CFrame.new(math.cos(angle) * 1.05, 0.3 - math.sin(angle) * -0.95, 0.42) * tilt(0, 0, angle + math.pi / 2), 0, true)
		end
		for i = 0, 6 do
			local angle = i * math.pi * 2 / 7
			add(body, v(0.13, 0.13, 0.13), if i % 2 == 0 then accent else GOLD, CFrame.new(math.cos(angle) * 1.6, 0.3 + math.sin(i * 2.2) * 0.6, math.sin(angle) * 1.6) * tilt(0.6, 0.6, 0), 0, true)
			orbit(body)
		end
		for _, side in { -1, 1 } do -- a night-blue cape
			add(body, v(0.7, 1, 0.12), rgb(34, 38, 86), CFrame.new(side * 0.32, -0.1, 0.78) * tilt(-0.35, side * 0.25, side * 0.12), 0.06)
		end
		add(body, v(0.26, 0.26, 0.12), GOLD, CFrame.new(0, 0.2, -0.66))
	end,
	blossom = function(body, accent) -- a wreath of flowers, with a branch behind one ear
		for i = 0, 8 do
			local angle = i * math.pi * 2 / 9
			local at = HEAD * CFrame.new(math.cos(angle) * 0.6, 0.6, math.sin(angle) * 0.52 - 0.02) * tilt(0, -angle, 0)
			add(body, v(0.3, 0.12, 0.3), rgb(104, 160, 84), at * tilt(0, 0.6, 0.3))
			for petal = 0, 3 do
				add(body, v(0.17, 0.12, 0.17), if i % 2 == 0 then accent else WHITE, at * tilt(0, petal * math.pi / 2, 0) * CFrame.new(0.12, 0.09, 0))
			end
			add(body, v(0.11, 0.11, 0.11), GOLD, at * CFrame.new(0, 0.14, 0))
		end
		for i = 0, 4 do
			add(body, v(0.09, 0.36, 0.09), WOOD, HEAD * CFrame.new(-0.62 - i * 0.07, 0.62 + i * 0.24, 0.1) * tilt(0, 0, 0.24))
			add(body, v(0.24, 0.16, 0.24), if i % 2 == 0 then accent else rgb(255, 214, 228), HEAD * CFrame.new(-0.62 - i * 0.07 + (i % 2 - 0.5) * 0.3, 0.72 + i * 0.24, 0.1), 0.03)
		end
	end,
	ember = function(body, accent) -- a mane of flame over cracked coal
		for i = 0, 8 do
			local side = (i - 4) / 4
			local tall = 0.95 - math.abs(side) * 0.35
			local at = HEAD * CFrame.new(side * 0.72, 0.62 - math.abs(side) * 0.4, 0.22) * tilt(0.35, 0, side * -0.75)
			add(body, v(0.3, tall, 0.24), accent, at * CFrame.new(0, tall * 0.35, 0), 0.08, true)
			add(body, v(0.17, tall * 0.62, 0.17), rgb(255, 224, 120), at * CFrame.new(0, tall * 0.24, -0.08), 0.08, true)
		end
		for i = 0, 7 do -- glowing cracks
			local side = if i % 2 == 0 then 1 else -1
			add(body, v(0.07, 0.3, 0.07), accent, CFrame.new(side * (0.54 + i % 3 * 0.02), -0.05 - i * 0.07, -0.1 + i * 0.09) * tilt(0.5, 0, side * (0.3 + i % 3 * 0.4)), 0, true)
		end
	end,
	thunder = function(body, accent) -- bolts for horns, and a drum on its back
		for _, side in { -1, 1 } do
			local at = HEAD * CFrame.new(side * 0.44, 0.7, -0.06) * tilt(0, 0, side * -0.5)
			for i = 0, 3 do
				add(body, v(0.17 - i * 0.03, 0.42, 0.12), accent, at * CFrame.new(0, 0.12, 0) * tilt(0, 0, (i % 2 - 0.5) * side * 1.1), 0, true)
				at = at * CFrame.new((i % 2 - 0.5) * side * -0.12, 0.3, 0)
			end
		end
		for i = 0, 11 do -- the drum's rim
			local angle = i * math.pi / 6
			add(body, v(0.32, 0.16, 0.34), if i % 3 == 0 then GOLD else rgb(196, 54, 52), CFrame.new(math.cos(angle) * 0.52, 0.5 + math.sin(angle) * 0.52, 0.86) * tilt(0, 0, angle + math.pi / 2))
		end
		add(body, v(0.96, 0.96, 0.16), rgb(250, 238, 212), CFrame.new(0, 0.5, 0.94))
		for i = 0, 2 do -- three commas on it
			local angle = i * math.pi * 2 / 3
			add(body, v(0.22, 0.22, 0.06), INK, CFrame.new(math.cos(angle) * 0.2, 0.5 + math.sin(angle) * 0.2, 1.02))
			add(body, v(0.24, 0.09, 0.06), INK, CFrame.new(math.cos(angle + 0.7) * 0.3, 0.5 + math.sin(angle + 0.7) * 0.3, 1.02) * tilt(0, 0, angle + 2.2))
		end
	end,
	laurel = function(body, accent) -- a golden wreath, a red cape and a medal
		for _, side in { -1, 1 } do
			for i = 0, 6 do
				local angle = -0.5 + i * 0.36
				for leaf = -1, 1, 2 do
					add(body, v(0.13, 0.34, 0.07), if leaf == 1 then accent else rgb(236, 164, 44), HEAD * CFrame.new(side * math.cos(angle) * 0.7, 0.62 + i * 0.035, -math.sin(angle) * -0.5) * tilt(leaf * 0.5, side * -angle, side * -0.5))
				end
			end
			for i = 0, 2 do
				add(body, v(0.52, 0.5, 0.12), rgb(186, 34, 48), CFrame.new(side * 0.3, 0.2 - i * 0.36, 0.74 + i * 0.16) * tilt(-0.4, side * 0.3, 0), 0.04 + i * 0.03)
			end
			add(body, v(0.12, 0.5, 0.08), rgb(70, 110, 200), CFrame.new(side * 0.15, 0.12, -0.72) * tilt(0, 0, side * -0.45))
		end
		add(body, v(0.4, 0.4, 0.12), accent, CFrame.new(0, -0.18, -0.82))
		add(body, v(0.09, 0.24, 0.06), rgb(150, 84, 26), CFrame.new(0, -0.18, -0.9))
	end,
	jade = function(body, accent) -- carved rings that turn around it, and a tassel
		for i = 0, 15 do
			local angle = i * math.pi / 8
			add(body, v(0.52, 0.2, 0.14), if i % 4 == 0 then GOLD else rgb(64, 150, 112), CFrame.new(math.cos(angle) * 1.35, 0.05, math.sin(angle) * 1.35) * tilt(0, -angle + math.pi / 2, 0))
			orbit(body)
		end
		collar(body, 16, function(i, at)
			add(body, v(0.2, 0.2, 0.2), if i % 4 == 0 then GOLD else accent, at, 0.01)
		end)
		for i = 0, 7 do
			local angle = i * math.pi / 4
			add(body, v(0.2, 0.13, 0.1), rgb(64, 150, 112), CFrame.new(math.cos(angle) * 0.2, -0.04 + math.sin(angle) * 0.2, -0.82) * tilt(0, 0, angle + math.pi / 2))
		end
		for i = -1, 1 do
			add(body, v(0.08, 0.42, 0.08), rgb(204, 48, 52), CFrame.new(i * 0.08, -0.44, -0.84) * tilt(0, 0, i * 0.15), 0.05)
		end
		add(body, v(0.34, 0.34, 0.34), accent, HEAD * CFrame.new(0, 0.86, 0), 0.03)
		add(body, v(0.52, 0.12, 0.52), GOLD, HEAD * CFrame.new(0, 0.68, 0))
	end,
}

return Costumes
