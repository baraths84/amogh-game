--!strict
-- The wall in front of the first valley that is closed for you, only on your own screen. The server
-- checks it too (Race.luau); this one is there to see it and to bump into.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Zones = require(Shared:WaitForChild("Zones"))
local Hud = require(script.Parent.Hud)
local Runner = require(script.Parent.Runner)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local HIGH, RED = 44, Color3.fromRGB(214, 44, 62)
local WallView = {}
local model: Model? = nil
local at, toldAt, open, words = 0, 0, true, ""

local function clear()
	if model then
		model:Destroy()
		model = nil
	end
	at = 0
end

local function block(name: string, size: Vector3, position: Vector3, color: Color3, see: number, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false
	part.CanCollide = name == "Wall"
	part.Material = Enum.Material.SmoothPlastic
	part.Size, part.Position, part.Color, part.Transparency = size, position, color, see
	part.Parent = parent
	return part
end

local function build(zone: Zones.Zone, tell: string)
	clear()
	local new = Instance.new("Model")
	new.Name = "SpeedWall"
	local z, wide = -zone.from * Config.StudsPerMeter, Config.TrackHalfWidth * 2 + 60 -- also past the V.I.P rooms
	at, words = zone.from * Config.StudsPerMeter, tell
	block("Wall", Vector3.new(wide, HIGH, 2), Vector3.new(0, HIGH / 2, z - 1), RED, 0.62, new)
	for i = -4, 4 do -- bars, so it reads as a gate from far away
		block("Bar", Vector3.new(1.6, HIGH, 1.6), Vector3.new(i * 14, HIGH / 2, z), RED:Lerp(Ui.Ink, 0.35), 0, new)
	end
	block("Beam", Vector3.new(wide, 3, 3), Vector3.new(0, 1.5, z), RED:Lerp(Ui.Ink, 0.5), 0, new)
	local board = block("Board", Vector3.new(64, 20, 1.4), Vector3.new(0, 20, z + 1.8), Color3.fromRGB(40, 30, 52), 0, new)
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Back -- towards the start line
	face.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	face.PixelsPerStud = 16
	face.LightInfluence = 0
	face.Parent = board
	Ui.fit(Ui.text("Name", string.upper(zone.name), UDim2.fromScale(0.04, 0.04), UDim2.fromScale(0.92, 0.32), 90, face), 90)
	Ui.fit(Ui.text("Needs", string.upper(tell), UDim2.fromScale(0.04, 0.38), UDim2.fromScale(0.92, 0.56), 120, face, Ui.Yellow), 120)
	new.Parent = Workspace
	model = new
end

local function look()
	local state = State.now
	if open or not state then
		return
	end
	local zone = Zones.closed(state.speedShown, state.best)
	if not zone then
		clear()
	elseif zone.from * Config.StudsPerMeter > at then -- it only ever moves farther away
		local before = Zones.at(zone.from - 50)
		build(zone, if state.speedShown < zone.needs then `You need {Economy.short(zone.needs)} speed` else `Visit {before.name} first`)
	end
end

function WallView.begin()
	clear()
	open = false
	look()
end

-- In the far valley of the opening, and after a race, nothing is closed
function WallView.stop()
	open = true
	clear()
end

function WallView.start()
	State.watch(look)
	RunService.Heartbeat:Connect(function()
		if at == 0 or not Runner.racing then
			return
		end
		local root, now = Runner.body(), os.clock()
		if root and -root.Position.Z > at - 12 and now > toldAt + 5 then
			toldAt = now
			Sounds.play("Pop")
			Hud.toast(`{words}!`, "bad")
		end
	end)
end

return WallView
