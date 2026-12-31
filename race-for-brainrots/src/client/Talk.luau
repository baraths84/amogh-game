--!strict
-- The tutorial's speech box at the bottom of the screen: Don Voltino on the left, his name on a
-- dark tag, and what he says in a light bubble. One short line at a time.
-- task is what to do now and stays until it's done. say is on top of it for a few seconds.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Hud = require(script.Parent.Hud)
local Panels = require(script.Parent.Panels)
local Rig = require(script.Parent.Rig)
local Runner = require(script.Parent.Runner)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local LETTERS = 45 -- a second
local LOW, HIGH = -16, -158 -- from the bottom: normally, and over what you carry in a race or the buttons of the court
local NAVY, LIGHT = Color3.fromRGB(22, 31, 54), Color3.fromRGB(238, 241, 250)
local DOTS = Color3.fromRGB(196, 205, 226)

local Talk = {}
local box: Frame, label: TextLabel
local rig: Rig.Rig
local job: string? = nil
local line: string?, till = nil, 0
local shown: string? = nil
local since = 0
local alone = false
local film: ScreenGui, size: UIScale

local function plain(name: string, x: number, y: number, w: number, h: number, color: Color3, round: number, parent: Instance, z: number): Frame
	local new = Instance.new("Frame")
	new.Name = name
	new.Position, new.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	new.BackgroundColor3, new.BorderSizePixel, new.ZIndex = color, 0, z
	if round > 0 then
		Ui.round(new, round)
	end
	new.Parent = parent
	return new
end

-- Shapes with straight sides, drawn as thin wedges on a small 3D stage. points are in pixels.
local function draw(name: string, x: number, y: number, w: number, h: number, z: number, shapes: { { color: Color3, points: { Vector2 } } }): ViewportFrame
	local view = Instance.new("ViewportFrame")
	view.Name = name
	view.BackgroundTransparency = 1
	view.Position, view.Size, view.ZIndex = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), z
	view.Ambient, view.LightColor = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	local unit = 10 / h -- the stage is 10 studs tall
	local function half(foot: Vector2, up: Vector2, along: Vector2, color: Color3, front: number) -- a triangle with a right angle at foot
		local one = Instance.new("WedgePart")
		one.Anchored = true
		one.Color, one.Material = color, Enum.Material.Neon -- flat, without light or shade
		one.Size = Vector3.new(0.02, (up - foot).Magnitude, (along - foot).Magnitude)
		local middle, way = (up + along) / 2, up - foot
		one.CFrame = CFrame.new(front, middle.X, middle.Y) * CFrame.Angles(math.atan2(way.Y, way.X), 0, 0)
		one.Parent = view
	end
	for n, shape in shapes do
		local spots = {}
		for _, point in shape.points do -- seen from +X: up is Y, and left is Z
			table.insert(spots, Vector2.new((h / 2 - point.Y) * unit, (w / 2 - point.X) * unit))
		end
		for i = 2, #spots - 1 do
			local a, b, c = spots[1], spots[i], spots[i + 1]
			for _ = 1, 2 do -- a is across from the longest side
				if (b - c).Magnitude < (a - b).Magnitude or (b - c).Magnitude < (a - c).Magnitude then
					a, b, c = b, c, a
				end
			end
			local side = c - b
			local along = side.Unit
			local reach = a - b
			local foot = b + along * (reach.X * along.X + reach.Y * along.Y)
			for _, corner in { b, c } do
				local u, v = a - foot, corner - foot
				if u.X * v.Y - u.Y * v.X < 0 then
					half(foot, a, corner, shape.color, n * 0.03)
				else
					half(foot, corner, a, shape.color, n * 0.03)
				end
			end
		end
	end
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(Vector3.new(5 / math.tan(math.rad(15)), 0, 0), Vector3.zero)
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = box
	return view
end

-- Everything below is measured from Barath's own picture of this box. K is how much smaller it is here.
local K = 0.86
local function p(x: number, y: number): Vector2
	return Vector2.new(x * K, y * K)
end
-- The same shape, thicker by so many pixels
local function fat(points: { Vector2 }, by: number): { Vector2 }
	local middle = Vector2.zero
	for _, one in points do
		middle += one / #points
	end
	local new = {}
	for _, one in points do
		local way = one - middle
		table.insert(new, one + way.Unit * by)
	end
	return new
end
local GOLD, INK = Color3.fromRGB(246, 200, 62), Color3.fromRGB(24, 22, 28)
local function pops(x: number, y: number, shapes: { { Vector2 } })
	local all = {}
	for _, points in shapes do
		table.insert(all, { color = INK, points = fat(points, 2.6) })
	end
	for _, points in shapes do
		table.insert(all, { color = GOLD, points = points })
	end
	draw("Pops", x * K, y * K, 48 * K, 48 * K, 7, all)
end

local function build()
	local wide, tall = 752 * K, 126 * K
	box = Ui.group("Talk", UDim2.new(0.5, 24, 1, LOW), UDim2.fromOffset(wide, tall), Vector2.new(0.5, 1), Hud.gui)
	box.ZIndex = 5
	box.Visible = false
	-- The dark plate, with a lighter rim, and its shadow
	plain("Shadow", 5, 8, wide - 2, tall, Color3.new(0, 0, 0), 31, box, 1).BackgroundTransparency = 0.62
	plain("Plate", 0, 0, wide, tall, Color3.fromRGB(32, 43, 56), 31, box, 1)
	local rim = plain("Rim", 4, 4, wide - 8, tall - 8, Color3.new(1, 1, 1), 27, box, 1)
	local fade = Instance.new("UIGradient")
	fade.Color, fade.Rotation = ColorSequence.new(Color3.fromRGB(48, 62, 78), Color3.fromRGB(76, 92, 114)), 90
	fade.Parent = rim
	plain("Dark", 8, 7, wide - 18, tall - 20, Color3.fromRGB(30, 41, 56), 25, box, 1)
	for i = 0, 5 do -- faint dots behind him
		for k = 0, 4 do
			local size = 3.6 - (i + k) * 0.28
			plain("Dot", 88 + i * 8 + k % 2 * 4, 16 + k * 7, size, size, Color3.fromRGB(62, 80, 104), 4, box, 1)
		end
	end
	-- The bubble: light, a dark line, a white line, and a dark line again
	local left, right, top, low = 182 * K, 746 * K, 6 * K, 113 * K
	for i, one in { { 0, NAVY }, { 2.5, Color3.new(1, 1, 1) }, { 6, NAVY }, { 9.5, LIGHT } } do
		local off, color = one[1] :: number, one[2] :: Color3
		local new = plain(if i == 4 then "Bubble" else "Line", left + off, top + off, right - left - off * 2, low - top - off * 2, color, 26 - off, box, 2 + (if i == 4 then 2 else 0))
		if i == 4 then
			new.BackgroundColor3 = Color3.new(1, 1, 1)
			local light = Instance.new("UIGradient")
			light.Color, light.Rotation = ColorSequence.new(Color3.fromRGB(240, 242, 246), Color3.fromRGB(221, 225, 235)), 60
			light.Parent = new
		end
	end
	-- Its tail, that points at him
	local tail = {}
	for _, one in { { 0, NAVY }, { 3, Color3.new(1, 1, 1) }, { 8, NAVY }, { 13, Color3.fromRGB(238, 240, 245) } } do
		local off, color = one[1] :: number, one[2] :: Color3
		local finish = if off == 13 then 80 else 67 -- the light goes on into the bubble
		table.insert(tail, { color = color, points = { p(2 + off * 1.45, 42 + off * 0.12), p(43 + off * 0.2, 27 + off * 0.95), p(finish, 14 + off), p(finish, 92 - off * 0.8), p(58, 88 - off * 1.1) } })
	end
	draw("Tail", 124 * K, 0, 104 * K, 104 * K, 5, tail)
	local bubble = box:FindFirstChild("Bubble") :: Frame
	bubble.ClipsDescendants = true
	local bw, bh = bubble.Size.X.Offset, bubble.Size.Y.Offset
	for i = 0, 13 do -- dots that get smaller away from two corners
		for k = 0, 8 do
			local size = 4.2 - i * 0.26 - k * 0.34
			if size > 0.9 then
				plain("Dot", bw - 8 - i * 7 - (k % 2) * 3.5, bh - 6 - k * 5.4, size, size, DOTS, 3, bubble, 4)
				if i < 8 and k < 7 then
					plain("Dot", 6 + i * 7 + (k % 2) * 3.5, 5 + k * 5.4, size, size, DOTS, 3, bubble, 4)
				end
			end
		end
	end
	label = Ui.text("Words", "", UDim2.fromOffset(30 * K, 1), UDim2.fromOffset(bw - 30 * K - 14, bh - 2), 34, bubble, Color3.fromRGB(23, 24, 40))
	label.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 6;
	(label:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	Ui.fit(label, 34)
	-- His name
	local tag = plain("Tag", 184 * K, -36 * K, 234 * K, 40 * K, Color3.new(1, 1, 1), 8, box, 6)
	Ui.edge(tag, 3, INK)
	local dark = Instance.new("UIGradient")
	dark.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(102, 106, 130)), ColorSequenceKeypoint.new(0.17, Color3.fromRGB(102, 106, 130)), ColorSequenceKeypoint.new(0.175, Color3.fromRGB(40, 45, 80)),
		ColorSequenceKeypoint.new(0.9, Color3.fromRGB(27, 30, 52)), ColorSequenceKeypoint.new(0.905, INK), ColorSequenceKeypoint.new(1, INK),
	})
	dark.Rotation = 90
	dark.Parent = tag
	Ui.text("Name", "Don Voltino", UDim2.fromOffset(0, 1), UDim2.fromScale(1, 1), 27, tag).ZIndex = 7
	pops(695, -40, { { p(11, 9), p(25, 17), p(6, 39), p(0.5, 36) }, { p(31, 24), p(37, 36), p(11, 47), p(8, 42) } })
	pops(123, -21, { { p(4, 28), p(14, 15), p(19, 41), p(15.5, 45) }, { p(24, 4), p(41, 9), p(28, 39), p(22, 37) } })
	local view
	view, rig = Ui.model("voltino", UDim2.fromOffset(-60 * K, -104 * K), UDim2.fromOffset(228 * K, 228 * K), box)
	view.ZIndex = 8
	local camera = view.CurrentCamera :: Camera
	-- Closer, from the front: he is cut off at the box
	camera.CFrame = CFrame.lookAt(Vector3.new(-3.6, 6.3, -10), Vector3.new(0, 5.35, 0))
end

-- What to do now, or nil. It stays.
function Talk.task(words: string?)
	job = words
end

-- Something to know, for so many seconds. 0 takes away what was there.
-- film: it also shows while everything else is hidden for a scene
function Talk.say(words: string, seconds: number, film: boolean?)
	alone = film == true
	line, till = if seconds > 0 then words else nil, os.clock() + seconds
end

function Talk.talking(): boolean
	return job ~= nil or line ~= nil
end

function Talk.start()
	build()
	film = Instance.new("ScreenGui")
	film.Name, film.ResetOnSpawn, film.DisplayOrder = "Film", false, 2
	size = Instance.new("UIScale")
	size.Parent = film
	film.Parent = Hud.gui.Parent
	local moves = 0
	RunService.PreRender:Connect(function()
		local now = os.clock()
		if line and now > till then
			line = nil
		end
		local words = if Panels.opened() then nil else line or job
		local place = if alone and line and not Hud.gui.Enabled then film else Hud.gui
		if box.Parent ~= place then
			size.Scale = (Hud.gui:FindFirstChildOfClass("UIScale") :: UIScale).Scale
			box.Parent = place
		end
		if words ~= shown then
			if words then
				label.Text = words
				since = now
				if not shown then
					Ui.bounce(box)
				end
			end
			shown = words
			box.Visible = words ~= nil
		end
		local high = Runner.racing or player:GetAttribute("Trained") ~= nil
		Hud.lift(if not words then -170 elseif high then -352 else -208)
		if not words then
			return
		end
		box.Position = UDim2.new(0.5, 40, 1, if high then HIGH else LOW)
		local letters = math.floor((now - since) * LETTERS)
		local busy = letters < #words
		label.MaxVisibleGraphemes = if busy then letters else -1
		local wave = math.sin(now * (if busy then 13 else 2.5))
		if now < moves then -- a picture inside the screen is a lot of work for a phone, and 30 times a second looks the same
			return
		end
		moves = now + 0.028
		Rig.pose(rig, CFrame.new(), {
			body = CFrame.new(0, if busy then math.abs(wave) * 0.12 else 0, 0) * CFrame.Angles(0, 0, wave * (if busy then 0.03 else 0.015)),
			armL = if busy then CFrame.Angles(1 + wave * 0.12, 0, -0.35 - wave * 0.12) else nil, -- one hand talks along
		})
	end)
end

return Talk
