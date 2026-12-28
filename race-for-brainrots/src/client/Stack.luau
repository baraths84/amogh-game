--!strict
-- A wobbly pile of brainrots on top of someone's head.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Looks = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Looks"))
local Rig = require(script.Parent.Rig)

export type Stack = { rigs: { Rig.Rig }, kinds: { string }, scale: number, most: number, name: string }

local Stack = {}

function Stack.new(scale: number, most: number, name: string?): Stack
	return { rigs = {}, kinds = {}, scale = scale, most = most, name = name or "Pile" }
end

-- Changes only what's different, so grabbing one more is cheap
function Stack.set(stack: Stack, kinds: { string })
	local count = math.min(#kinds, stack.most)
	for i = #stack.rigs, 1, -1 do
		if i > count or stack.kinds[i] ~= kinds[i] then
			Rig.remove(stack.rigs[i])
			table.remove(stack.rigs, i)
			table.remove(stack.kinds, i)
		end
	end
	for i = #stack.rigs + 1, count do
		stack.rigs[i] = Rig.new(Looks.get(kinds[i]), Workspace, stack.scale)
		stack.rigs[i].folder.Name = stack.name
		stack.kinds[i] = kinds[i]
	end
end

-- head is the top of the head
function Stack.place(stack: Stack, head: CFrame, time: number, sway: number)
	local at = head
	for i, rig in stack.rigs do
		at *= CFrame.Angles(math.sin(time * 5 + i) * 0.03 * sway, 0, math.sin(time * 6.5 + i * 0.8) * 0.055 * sway)
		Rig.pose(rig, at, Rig.idle(time + i))
		at *= CFrame.new(0, rig.height * 0.9, 0)
	end
end

function Stack.clear(stack: Stack)
	Stack.set(stack, {})
end

return Stack
