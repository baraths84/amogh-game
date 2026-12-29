--!strict
-- The brainrots you can win in the weekly top 10, turning around next to their boards, and how
-- long the week still lasts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Economy = require(Shared:WaitForChild("Economy"))
local Looks = require(Shared:WaitForChild("Looks"))
local Themes = require(Shared:WaitForChild("Themes"))
local Rig = require(script.Parent.Rig)
local Ui = require(script.Parent.Ui)

local WeekView = {}

function WeekView.start()
	local boards = Workspace:WaitForChild("Map"):WaitForChild("Boards")
	local shows: { { rig: Rig.Rig, at: CFrame, time: TextLabel } } = {}
	for key, name in { money = "WeekMoney", home = "WeekHome" } :: { [string]: string } do
		local panel = boards:WaitForChild(name .. "Prize") :: BasePart
		local kind = Brainrots.ById[Brainrots.Top[key]]
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Words"
		gui.Face = Enum.NormalId.Back
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 24
		gui.LightInfluence = 0
		local function line(id: string, words: string, y: number, tall: number, color: Color3): TextLabel
			local label = Ui.text(id, words, UDim2.fromScale(0.04, y), UDim2.fromScale(0.92, tall), 40, gui, color)
			label.TextScaled = true
			return label
		end
		line("Win", "TOP 10 WIN", 0.02, 0.11, Ui.Yellow)
		line("Name", kind.name, 0.7, 0.1, Ui.White)
		line("Income", `${Economy.rate(kind.income)}/s`, 0.79, 0.09, Ui.Money)
		local time = line("Time", "", 0.89, 0.08, Ui.White)
		gui.Parent = panel
		local rig = Rig.new(Looks.get(kind.id), Workspace, Looks.fit(kind.id, 10, 11))
		local at = panel.CFrame * CFrame.new(0, -5.2, 3) * CFrame.Angles(0, math.pi, 0)
		Rig.pose(rig, at, {})
		table.insert(shows, { rig = rig, at = at, time = time })
	end
	RunService.PreRender:Connect(function()
		local camera = Workspace.CurrentCamera
		if not camera or camera.CFrame.Position.Z < -40 then -- they can't be seen from the track
			return
		end
		local clock = os.clock()
		for _, one in shows do
			Rig.pose(one.rig, one.at * CFrame.Angles(0, math.sin(clock * 0.7) * 0.6, 0), Rig.idle(clock))
		end
	end)
	task.spawn(function()
		while true do
			local words = `Ends in {Themes.countdown(Workspace:GetServerTimeNow())}`
			for _, one in shows do
				one.time.Text = words
			end
			task.wait(1)
		end
	end)
end

return WeekView
