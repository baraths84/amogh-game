--!strict
-- The track is long and full of things to look at. Only the valleys near you are kept
-- in the world, so phones and older computers run smoothly. The ground, the obstacles
-- and the signs always stay; this is about the scenery beside and above the track.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Zones = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Zones"))
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local PER_FRAME = 150

type Valley = { folder: Instance, items: { Instance }, shown: boolean }

local Valleys = {}
local valleys: { Valley } = {}
local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local reach = if phone then 2 else 3 -- valleys ahead and behind
local current, busy = 1, false

local function wanted(i: number): boolean
	return math.abs(i - current) <= reach
end

-- The next valley to bring in, or if there's none, to put away
local function nextJob(): Valley?
	for _, showing in { true, false } do
		for i, valley in valleys do
			if wanted(i) == showing and valley.shown ~= showing then
				return valley
			end
		end
	end
	return nil
end

local function work()
	if busy then
		return
	end
	busy = true
	local job = nextJob()
	while job do
		job.shown = not job.shown
		for i, item in job.items do
			item.Parent = if job.shown then job.folder else nil
			if i % PER_FRAME == 0 then
				task.wait()
			end
		end
		job = nextJob()
	end
	busy = false
end

function Valleys.show(index: number)
	if index ~= current then
		current = index
		task.spawn(work)
	end
end

-- The speed at each valley is green if you have it, yellow if you get in without it, and red if it's closed
local function signs()
	local arches = Workspace:WaitForChild("Map"):WaitForChild("Track"):WaitForChild("Arches", 20)
	for i, zone in Zones.List do
		local board = arches and arches:WaitForChild(`Advice{i}`, 20)
		local words = board and board:FindFirstChild("Words", true) :: TextLabel?
		if words then
			State.watch(function(state)
				words.TextColor3 = if state.speedShown >= zone.speed then Ui.Money elseif state.speedShown >= zone.needs then Ui.Yellow else Color3.fromRGB(255, 120, 110)
			end)
		end
	end
end

function Valleys.start()
	task.spawn(signs)
	local scenery = Workspace:WaitForChild("Map"):WaitForChild("Track"):WaitForChild("Scenery", 20)
	if not scenery then
		return
	end
	for i = 1, #scenery:GetChildren() do
		local folder = scenery:WaitForChild(`Valley{i}`)
		local small = folder:FindFirstChild("Small")
		if small and phone then
			small:Destroy() -- grass blades, pebbles and the knobs on the walls
		end
		table.insert(valleys, { folder = folder, items = folder:GetChildren(), shown = true })
	end
	work()
end

return Valleys
