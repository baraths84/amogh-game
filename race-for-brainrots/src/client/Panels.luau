--!strict
-- The windows: Rebirth, Trade, Index with your own brainrots, and the two shops.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Auras = require(Shared:WaitForChild("Auras"))
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Days = require(Shared:WaitForChild("Days"))
local Economy = require(Shared:WaitForChild("Economy"))
local Items = require(Shared:WaitForChild("Items"))
local Zones = require(Shared:WaitForChild("Zones"))
local Hud = require(script.Parent.Hud)
local Storms = require(Shared:WaitForChild("Storms"))
local Skins = require(Shared:WaitForChild("Skins"))
local Stock = require(Shared:WaitForChild("Stock"))
local Themes = require(Shared:WaitForChild("Themes"))
local Runner = require(script.Parent.Runner)
local Rig = require(script.Parent.Rig)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ask = Remotes:WaitForChild("Ask") :: RemoteEvent

local MIDDLE, TOPMID, BOTMID = Vector2.new(0.5, 0.5), Vector2.new(0.5, 0), Vector2.new(0.5, 1)

type Panel = { frame: Frame, body: Frame, draw: ((State.State) -> ())?, studs: (() -> ())? }
local panels: { [string]: Panel } = {}
local open: string? = nil

local Panels = {}

function Panels.close()
	if open then
		panels[open].frame.Visible = false
		open = nil
		Hud.window(false)
	end
end

function Panels.opened(): string?
	return open
end

function Panels.show(name: string)
	if open == name then
		return
	end
	Panels.close()
	local panel = panels[name]
	open = name
	if panel.studs then -- only once someone opens it
		panel.studs()
		panel.studs = nil
	end
	panel.frame.Visible = true
	Hud.window(true)
	Ui.bounce(panel.frame)
	local state = State.now
	if panel.draw and state then
		panel.draw(state)
	end
end

local function toggle(name: string)
	if open == name then
		Panels.close()
	else
		Panels.show(name)
	end
end

local function window(name: string, title: string, wide: number, tall: number, color: Color3, onClose: (() -> ())?): Panel
	local paint = Ui.bright(color)
	local height = tall + 24
	local frame = Ui.box(name, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(wide, height), MIDDLE, paint, Hud.gui, 22);
	(frame:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 6
	Ui.solid(frame, 7, height)
	frame.Visible = false
	frame.ZIndex = 5
	Ui.fit(Ui.text("Title", title, UDim2.fromOffset(22, 10), UDim2.new(1, -90, 0, 50), 42, frame), 42).TextXAlignment = Enum.TextXAlignment.Left
	local close = Ui.button("Close", "X", UDim2.new(1, 14, 0, -16), UDim2.fromOffset(58, 58), Vector2.new(1, 0), Ui.Red, frame, 32)
	Ui.round(close, 16)
	close.Activated:Connect(function()
		if onClose then
			onClose()
		end
		Panels.close()
	end)
	local body = Ui.group("Body", UDim2.fromOffset(18, 66), UDim2.new(1, -36, 1, -82), Vector2.zero, frame)
	local panel: Panel = { frame = frame, body = body, draw = nil, studs = function()
		Ui.studs(frame, paint, wide, height, 46)
	end }
	panels[name] = panel
	return panel
end

Panels.window = window

local function grid(name: string, position: UDim2, size: UDim2, cell: number, parent: Instance): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.Name = name
	list.Position, list.Size = position, size
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 8
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(cell, cell * 1.24)
	layout.CellPadding = UDim2.fromOffset(10, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingLeft = UDim.new(0, 5), UDim.new(0, 5)
	pad.Parent = list
	list.Parent = parent
	return list
end

-- A colored card with a name on top
local function card(name: string, title: string, color: Color3, position: UDim2, size: UDim2, parent: Instance): Frame
	local paint = Ui.bright(color)
	local box = Ui.box(name, position, size, Vector2.zero, paint, parent, 16);
	(box:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 5
	Ui.solid(box, 5, if size.Y.Offset > 0 then size.Y.Offset else 140)
	if size.X.Scale == 0 then
		Ui.studs(box, paint, size.X.Offset, size.Y.Offset, 38)
	end
	Ui.fit(Ui.text("Heading", title, UDim2.fromOffset(8, 8), UDim2.new(1, -16, 0, 30), 24, box), 24)
	return box
end

-- One brainrot on a card
local function cell(kind: string, order: number, parent: Instance, line: string): TextButton
	local one = Brainrots.ById[kind]
	local color = Brainrots.RarityById[one.rarity].color
	local new = Instance.new("TextButton")
	new.Name = "Cell"
	new.Text = ""
	new.LayoutOrder = order
	new.BackgroundColor3 = color:Lerp(Ui.Ink, 0.12)
	Ui.round(new, 14)
	Ui.solid(new, 5, 140)
	local edge = Ui.edge(new, 4)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	Ui.model(kind, UDim2.fromScale(0.06, 0.02), UDim2.fromScale(0.88, 0.62), new)
	local _, mutation = Storms.split(kind)
	local name = Ui.text("Name", one.name, UDim2.new(0, 3, 0.62, 0), UDim2.new(1, -6, 0.22, 0), 14, new, if mutation then Storms.ById[mutation].color else nil)
	name.LineHeight = 0.9
	name.TextScaled = true
	local most = Instance.new("UITextSizeConstraint")
	most.MaxTextSize = 14
	most.Parent = name
	Ui.fit(Ui.text("Line", line, UDim2.new(0, 2, 0.84, 0), UDim2.new(1, -4, 0.14, 0), 14, new, Color3.fromRGB(255, 246, 150)), 14)
	new.Parent = parent
	return new
end

local function clear(list: Instance)
	for _, old in list:GetChildren() do
		if old:IsA("GuiObject") then
			old:Destroy()
		end
	end
end

-- INDEX: a page for every valley. And MY BRAINROTS.
local SPOTS = { -- where the cards go, by how many live in the valley
	[3] = { { 0, 0 }, { 1, 0 }, { 2, 0 } },
	[4] = { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } },
	[5] = { { 0, 0 }, { 1, 0 }, { 2, 0 }, { 0.5, 1 }, { 1.5, 1 } },
}
local function buildIndex()
	local panel = window("Index", "INDEX", 860, 560, Ui.Purple)
	local body = panel.body
	local tabs: { [string]: TextButton } = {}
	local tab = "All"
	local count = Ui.fit(Ui.text("Count", "", UDim2.new(1, -190, 0, 0), UDim2.fromOffset(190, 40), 26, body, Ui.Yellow), 26)
	local all = Ui.group("All", UDim2.fromOffset(0, 50), UDim2.new(1, 0, 1, -50), Vector2.zero, body)
	local mine = grid("Mine", UDim2.fromOffset(0, 50), UDim2.new(1, 0, 1, -118), 124, body)
	local foot = Ui.group("Foot", UDim2.new(0, 0, 1, 0), UDim2.new(1, 0, 0, 58), Vector2.new(0, 1), body)
	local place = Ui.button("Place", "", UDim2.fromOffset(0, 6), UDim2.fromOffset(210, 50), Vector2.zero, Ui.Green, foot, 22)
	local sell = Ui.button("Sell", "", UDim2.fromOffset(222, 6), UDim2.fromOffset(210, 50), Vector2.zero, Ui.Red, foot, 22)
	local best = Ui.button("Best", "PLACE BEST", UDim2.new(1, 0, 0, 6), UDim2.fromOffset(220, 50), Vector2.new(1, 0), Ui.Yellow, foot, 22)
	local chosen: number? = nil
	local sure = false
	local drawnAll, drawnMine = "", ""

	-- The valleys down the left side
	local valley = 1
	local list = Instance.new("ScrollingFrame")
	list.Name = "Valleys"
	list.Size = UDim2.new(0, 222, 1, 0)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 8
	list.CanvasSize = UDim2.fromOffset(0, #Zones.List * 54)
	list.Parent = all
	local rows: { { button: TextButton, edge: UIStroke, count: TextLabel, dot: Frame } } = {}
	local page = Ui.group("Page", UDim2.new(1, 0, 0, 0), UDim2.new(1, -234, 1, 0), Vector2.new(1, 0), all)
	-- Everything on the page that moves
	type Actor = { rig: Rig.Rig, spin: number, seed: number }
	local actors: { Actor } = {}
	-- What you had when you last looked, for the NEW! badges
	local known: { [string]: boolean } = {}
	local opened = false

	local function footer(state: State.State)
		local item: State.Item? = nil
		for _, one in state.items do
			if one.id == chosen then
				item = one
			end
		end
		place.Visible, sell.Visible = item ~= nil, item ~= nil
		if item then
			Ui.say(place, if item.slot then "STORE" else "PUT IN BASE")
			Ui.say(sell, if sure then "ARE YOU SURE?" else `SELL ${Economy.short(Economy.earns(item.kind, item.level) * Config.SellSeconds)}`)
		end
	end

	local function foundIn(state: State.State, home: number): (number, number)
		local got = 0
		for _, one in Brainrots.ByHome[home] do
			got += if state.found[one.id] then 1 else 0
		end
		return got, #Brainrots.ByHome[home]
	end

	-- One big card. The brainrot on it dances, and jumps around when you tap it.
	local function card(one: Brainrots.Kind, at: { number }, size: Vector2, has: boolean, new: boolean, order: number)
		local color = Brainrots.RarityById[one.rarity].color
		local box = Instance.new("TextButton")
		box.Name = `Card_{one.id}`
		box.Text = ""
		box.AutoButtonColor = false
		box.Position = UDim2.fromOffset(at[1] * (size.X + 10), 88 + at[2] * (size.Y + 10))
		box.Size = UDim2.fromOffset(size.X, size.Y)
		box.BackgroundColor3 = if has then color:Lerp(Ui.Ink, 0.1) else Ui.Cell
		Ui.round(box, 16)
		Ui.edge(box, 5).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		Ui.solid(box, 6, size.Y)
		local _, rig = Ui.model(one.id, UDim2.fromOffset(6, 6), UDim2.new(1, -12, 1, -66), box, not has, (size.X - 12) / (size.Y - 66))
		local actor: Actor = { rig = rig, spin = 0, seed = order }
		if has then
			table.insert(actors, actor)
		else
			Ui.text("Question", "?", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 1, -60), 84, box, color)
		end
		local name = Ui.text("Name", if has then one.name else "???", UDim2.new(0, 6, 1, -60), UDim2.new(1, -12, 0, 30), 20, box)
		name.TextScaled = true
		local most = Instance.new("UITextSizeConstraint")
		most.MaxTextSize = 21
		most.Parent = name
		local line = Ui.text("Line", if has then `{one.rarity}  ${Economy.short(one.income)}/s` else one.rarity, UDim2.new(0, 6, 1, -30), UDim2.new(1, -12, 0, 24), 17, box, if has then Ui.White else color)
		line.TextScaled = true
		local small = Instance.new("UITextSizeConstraint")
		small.MaxTextSize = 17
		small.Parent = line
		if has then -- a dot for every mutation, filled in once you had it
			for i, storm in Storms.List do
				local state = State.now
				local got = state ~= nil and state.found[`{one.id}+{storm.id}`] == true
				local dot = Ui.box(`Dot_{storm.id}`, UDim2.fromOffset(10, 10 + (i - 1) * 20), UDim2.fromOffset(14, 14), Vector2.zero, if got then storm.color else Ui.Ink, box, 7)
				dot.BackgroundTransparency = if got then 0 else 0.55
			end
		end
		if new then
			local badge = Ui.box("New", UDim2.new(1, 8, 0, -8), UDim2.fromOffset(70, 30), Vector2.new(1, 0), Ui.Red, box, 10)
			badge.Rotation = 8
			badge.ZIndex = 3
			Ui.text("Words", "NEW!", UDim2.new(), UDim2.fromScale(1, 1), 20, badge).ZIndex = 3
		end
		box.Activated:Connect(function()
			Ui.bounce(box)
			if Ui.click then
				Ui.click()
			end
			actor.spin = 1
		end)
		box.Parent = page
	end

	local function drawPage(state: State.State)
		table.clear(actors)
		clear(page)
		local zone = Zones.List[valley]
		local got, of = foundIn(state, valley)
		-- The top of the page, in the valley's own color
		local top = Ui.box("Top", UDim2.new(), UDim2.new(1, 0, 0, 78), Vector2.zero, zone.color, page, 16)
		local title = Ui.text("Title", string.upper(zone.name), UDim2.fromOffset(16, 6), UDim2.new(1, -190, 0, 40), 34, top)
		title.TextScaled = true
		title.TextXAlignment = Enum.TextXAlignment.Left
		local done = got == of
		Ui.fit(Ui.text("Got", if done then "COMPLETE!" else `{got} of {of}`, UDim2.new(1, -170, 0, 6), UDim2.fromOffset(160, 40), 27, top, if done then Ui.Yellow else Ui.White), 27)
		local track = Ui.box("Track", UDim2.fromOffset(14, 50), UDim2.new(1, -28, 0, 18), Vector2.zero, Ui.Ink, top, 9)
		if got > 0 then
			local fill = Instance.new("Frame")
			fill.Name = "Fill"
			fill.BorderSizePixel = 0
			fill.BackgroundColor3 = if done then Ui.Yellow else Ui.Green
			fill.Size = UDim2.fromScale(got / of, 1)
			Ui.round(fill, 9)
			fill.Parent = track
		end
		local kinds = Brainrots.ByHome[valley]
		local across, down = if #kinds == 4 then 2 else 3, if #kinds == 3 then 1 else 2
		local size = Vector2.new((590 - (across - 1) * 10) // across, (366 - (down - 1) * 10) // down)
		for i, one in kinds do
			local has = state.found[one.id] == true
			card(one, SPOTS[#kinds][i], size, has, has and not known[one.id], i)
		end
	end

	local function draw(state: State.State)
		for name, button in tabs do
			button.BackgroundColor3 = if name == tab then Ui.Orange else Ui.Cell
		end
		all.Visible, mine.Visible, foot.Visible = tab == "All", tab == "Mine", tab == "Mine"
		local found, marks = 0, 0
		for _ in state.found do
			marks += 1
		end
		for _, one in Brainrots.List do
			if state.found[one.id] then
				found += 1
			end
		end
		if not opened then
			opened, known = true, table.clone(state.found)
		end
		count.Text = if tab == "All" then `{found}/{#Brainrots.List} found` else `{#state.items}/{Economy.room(state.rebirths)}`
		if tab == "All" and drawnAll ~= `{marks} {valley}` then
			drawnAll = `{marks} {valley}`
			for i, row in rows do
				local got, of = foundIn(state, i)
				row.count.Text = `{got}/{of}`
				row.count.TextColor3 = if got == of then Ui.Yellow else Ui.White
				row.edge.Color = if i == valley then Ui.White else Ui.Ink
				row.button.BackgroundColor3 = if got > 0 or i == valley then Zones.List[i].color else Zones.List[i].color:Lerp(Ui.Ink, 0.55)
				local new = false
				for _, one in Brainrots.ByHome[i] do
					new = new or (state.found[one.id] == true and not known[one.id])
				end
				row.dot.Visible = new
			end
			drawPage(state)
		elseif tab == "Mine" then
			local parts = {}
			for _, item in state.items do
				table.insert(parts, `{item.id}{item.slot or "-"}L{item.level}`)
			end
			local now = table.concat(parts, ",") .. tostring(chosen)
			if now ~= drawnMine then
				drawnMine = now
				clear(mine)
				local sorted = table.clone(state.items)
				table.sort(sorted, function(a, b)
					local x, y = Economy.earns(a.kind, a.level), Economy.earns(b.kind, b.level)
					return if x ~= y then x > y else a.id < b.id
				end)
				for i, item in sorted do
					local new = cell(item.kind, i, mine, `Lv {item.level}  {if item.slot then "IN BASE" else "stored"}`)
					if item.id == chosen then
						(new:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = Ui.White
					end
					new.Activated:Connect(function()
						chosen, sure = item.id, false
						if State.now then
							draw(State.now)
						end
					end)
				end
			end
			footer(state)
		end
	end

	for i, zone in Zones.List do
		local button = Ui.button(`Valley{i}`, "", UDim2.fromOffset(4, (i - 1) * 54 + 4), UDim2.fromOffset(202, 46), Vector2.zero, zone.color, list)
		local name = Ui.text("Name", (string.gsub(zone.name, " Valley", "")), UDim2.fromOffset(12, 0), UDim2.new(1, -70, 1, 0), 22, button)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local got = Ui.text("Got", "", UDim2.new(1, -58, 0, 0), UDim2.new(0, 50, 1, 0), 20, button)
		local dot = Ui.box("Dot", UDim2.new(1, 2, 0, -2), UDim2.fromOffset(18, 18), Vector2.new(1, 0), Ui.Red, button, 9)
		rows[i] = { button = button, edge = button:FindFirstChildOfClass("UIStroke") :: UIStroke, count = got, dot = dot }
		button.Activated:Connect(function()
			local state = State.now
			if not state then
				return
			end
			-- Leaving a page means you saw what was new on it
			for _, one in Brainrots.ByHome[valley] do
				if state.found[one.id] then
					known[one.id] = true
				end
			end
			valley = i
			drawnAll = ""
			draw(state)
		end)
	end
	RunService.Heartbeat:Connect(function(dt)
		if not (panel.frame.Visible and all.Visible) then
			return
		end
		local time = os.clock()
		for _, actor in actors do
			actor.spin = math.max(0, actor.spin - dt * 1.4)
			local jump = math.sin(actor.spin * math.pi) * 1.1
			local turn = math.sin(time * 1.3 + actor.seed) * 0.35 + actor.spin * math.pi * 2
			Rig.pose(actor.rig, CFrame.new(0, jump, 0) * CFrame.Angles(0, turn, 0), Rig.idle(time * 1.5 + actor.seed))
		end
	end)
	for i, one in { { "All", "VALLEYS" }, { "Mine", "MY BRAINROTS" } } do
		local button = Ui.button(one[1], one[2], UDim2.fromOffset((i - 1) * 172, 0), UDim2.fromOffset(if i == 1 then 162 else 236, 40), Vector2.zero, Ui.Cell, body, 21)
		tabs[one[1]] = button
		button.Activated:Connect(function()
			tab = one[1]
			if State.now then
				draw(State.now)
			end
		end)
	end
	place.Activated:Connect(function()
		Ask:FireServer("place", chosen)
	end)
	sell.Activated:Connect(function()
		if sure then
			Ask:FireServer("sell", chosen)
			chosen = nil
		end
		sure = not sure and chosen ~= nil
		if State.now then
			draw(State.now)
		end
	end)
	best.Activated:Connect(function()
		Ask:FireServer("best")
	end)
	panel.draw = draw
end

-- The same with room for a picture next to the title
local function tabbed(name: string, title: string, icon: string, wide: number, tall: number, color: Color3, onClose: (() -> ())?): Panel
	local panel = window(name, title, wide, tall - 24, color, onClose)
	local frame = panel.frame
	panel.body:Destroy()
	Ui.icon(icon, UDim2.fromOffset(18, 8), UDim2.fromOffset(74, 74), frame)
	local words = frame:FindFirstChild("Title") :: TextLabel
	words.Position, words.Size = UDim2.fromOffset(102, 14), UDim2.new(1, -170, 0, 62);
	(words:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MaxTextSize = 50
	panel.body = Ui.group("Field", UDim2.new(0.5, 0, 0, 88), UDim2.new(1, -28, 1, -102), TOPMID, frame)
	return panel
end

-- AURA SPARKS, from Don Voltino
local function buildAuras()
	local panel = tabbed("Auras", "AURA SPARKS", "voltino", 640, 640, Color3.fromRGB(84, 40, 200))
	local field = panel.body
	local says = Ui.text("Says", "", UDim2.fromOffset(12, 0), UDim2.new(1, -24, 0, 34), 23, field, Ui.Yellow)
	Ui.fit(says, 23)
	local draws: { (State.State) -> () } = {}
	for i, aura in Auras.List do
		local box = card(aura.id, string.upper(aura.name), aura.main:Lerp(Ui.Ink, 0.45), UDim2.fromOffset(12 + (i - 1) % 3 * 199, 42 + (i - 1) // 3 * 244), UDim2.fromOffset(188, 232), field)
		Ui.icon("aura_" .. aura.id, UDim2.new(0.5, -56, 0, 36), UDim2.fromOffset(112, 112), box)
		Ui.text("Times", `{aura.times}x SPEED`, UDim2.fromOffset(6, 148), UDim2.new(1, -12, 0, 28), 23, box, Ui.Yellow)
		local buy = Ui.button("Buy", "", UDim2.new(0.5, 0, 1, -8), UDim2.new(1, -22, 0, 42), BOTMID, Ui.Green, box, 25)
		buy.Activated:Connect(function()
			Ask:FireServer("aura", aura.id)
		end)
		table.insert(draws, function(state: State.State)
			if state.auras[aura.id] then
				local on = state.aura == aura.id
				Ui.say(buy, if on then "TAKE OFF" else "WEAR")
				buy.BackgroundColor3 = if on then Ui.Grey else Ui.Blue
			elseif aura.price == 0 then
				Ui.say(buy, "FREE")
				buy.BackgroundColor3 = Ui.Green
			else
				Ui.say(buy, `${Economy.short(aura.price)}`)
				buy.BackgroundColor3 = if state.money >= aura.price then Ui.Green else Ui.Grey
			end
		end)
	end
	panel.draw = function(state)
		local more = 0
		for _, aura in Auras.List do
			if not state.auras[aura.id] then
				more += 1
			end
		end
		says.Text = if more == 0 then "You have them all! You're the king!" elseif more >= #Auras.List - 1 then "Ciao! The first spark is a gift. Now run!" else "Ciao! Want something stronger?"
		for _, act in draws do
			act(state)
		end
	end
end

-- REBIRTH
local function buildRebirth()
	local panel = tabbed("Rebirth", "REBIRTH", "rebirth", 520, 560, Color3.fromRGB(122, 26, 206))
	local body = panel.body
	local times = Ui.text("Times", "", UDim2.new(1, -196, 0, -62), UDim2.fromOffset(120, 44), 34, body, Ui.Yellow)
	local prize = card("Prize", "YOU GET", Color3.fromRGB(30, 170, 80), UDim2.fromOffset(12, 6), UDim2.fromOffset(468, 214), body)
	Ui.icon("cash3", UDim2.fromOffset(10, 44), UDim2.fromOffset(156, 156), prize)
	local more = Ui.fit(Ui.text("More", "", UDim2.fromOffset(172, 46), UDim2.fromOffset(284, 54), 42, prize, Ui.Yellow), 42)
	local get = Ui.text("Get", "", UDim2.fromOffset(172, 102), UDim2.fromOffset(284, 96), 25, prize)
	local track = Ui.box("Track", UDim2.fromOffset(12, 238), UDim2.fromOffset(468, 52), Vector2.zero, Ui.Panel, body, 14)
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = Ui.Green
	fill.BorderSizePixel = 0
	Ui.round(fill, 14)
	fill.Parent = track
	local progress = Ui.text("Progress", "", UDim2.new(), UDim2.fromScale(1, 1), 27, track)
	local button = Ui.button("Go", "REBIRTH", UDim2.fromOffset(12, 306), UDim2.fromOffset(468, 74), Vector2.zero, Ui.Grey, body, 42)
	Ui.text("Lose", "Resets money and upgrades", UDim2.fromOffset(12, 390), UDim2.fromOffset(468, 32), 21, body)
	button.Activated:Connect(function()
		Ask:FireServer("rebirth")
	end)
	panel.draw = function(state)
		local price = Economy.rebirthPrice(state.rebirths)
		local share = math.clamp(state.money / price, 0, 1)
		local function nice(value: number): string
			return if value >= 1000 then Economy.short(value) else (string.gsub(string.format("%.2f", value), "%.?0+$", ""))
		end
		times.Text = `x{state.rebirths}`
		more.Text = `{nice(Config.Rebirth.money ^ (state.rebirths + 1))}x MONEY`
		local slots = Economy.slots(state.rebirths + 1) - Economy.slots(state.rebirths)
		local floors = #Economy.floors(state.rebirths + 1) - #Economy.floors(state.rebirths)
		local lines = {}
		if floors > 0 then
			table.insert(lines, "NEW FLOOR")
		end
		if slots > 0 then
			table.insert(lines, `+{slots} SLOT{if slots == 1 then "" else "S"}`)
		end
		if state.rebirths < 10 then
			table.insert(lines, "MORE SPEED + LUCK")
		end
		get.Text = table.concat(lines, "\n")
		fill.Size = UDim2.fromScale(share, 1)
		fill.Visible = share > 0.06
		progress.Text = `${Economy.short(state.money)} / ${Economy.short(price)}`
		button.BackgroundColor3 = if share >= 1 then Ui.Green else Ui.Grey
	end
end

-- THE SHOPS
local SHOP_REACH = 11 -- studs from the middle of its circle
local ROW = 116
type Row = { key: string, title: string, count: number, icon: string?, now: (State.State, number) -> number }
local function buildShop(name: string, title: string, icon: string, rows: { Row })
	local panel = window(name, title, 600, 52 + #rows * ROW, Ui.Blue)
	local frame, body = panel.frame, panel.body
	frame.BackgroundColor3 = Color3.fromRGB(96, 226, 255)
	frame.Size = UDim2.fromOffset(600, 52 + #rows * ROW)
	body.Position, body.Size = UDim2.fromOffset(18, 42), UDim2.new(1, -36, 1, -58)
	panel.studs = nil;
	(frame:FindFirstChild("Title") :: Instance):Destroy()
	-- A big title over the edge, with a light blue copy behind it
	for i, shade in { Color3.fromRGB(96, 226, 255), Ui.White } do
		local words = Ui.text(`Title{i}`, title, UDim2.fromOffset(20, -66 + i * 13), UDim2.new(1, -96, 0, 64), 60, frame, shade)
		words.TextScaled = true
	end
	local draws = {}
	for i, row in rows do
		local box = Ui.box(row.key .. row.count, UDim2.fromOffset(0, (i - 1) * ROW), UDim2.new(1, 0, 0, ROW - 12), Vector2.zero, Ui.White, body, 8)
		local fade = Instance.new("UIGradient")
		fade.Color = ColorSequence.new(Color3.fromRGB(84, 214, 255), Color3.fromRGB(24, 84, 250))
		fade.Rotation = 90
		fade.Parent = box
		-- One, two or three of the picture
		local spots = if row.count == 1 then { { 24, 4, 92 } } elseif row.count == 5 then { { 2, 16, 72 }, { 64, 16, 72 } } else { { 34, -4, 62 }, { 2, 38, 62 }, { 66, 38, 62 } }
		for _, spot in spots do
			Ui.icon(row.icon or icon, UDim2.fromOffset(spot[1], spot[2]), UDim2.fromOffset(spot[3], spot[3]), box)
		end
		local heading = Ui.text("Heading", `+{row.count} {row.title}`, UDim2.fromOffset(134, 4), UDim2.fromOffset(218, 32), 25, box)
		local from = Ui.text("From", "", UDim2.fromOffset(130, 40), UDim2.fromOffset(86, 50), 40, box)
		local arrow = Ui.group("Arrow", UDim2.fromOffset(242, 66), UDim2.fromOffset(44, 34), MIDDLE, box)
		for k, bar in { { 0.36, 0.5, 0.72, 0.34, 0 }, { 0.76, 0.32, 0.52, 0.28, 45 }, { 0.76, 0.68, 0.52, 0.28, -45 } } do
			local piece = Instance.new("Frame")
			piece.Name = `Bar{k}`
			piece.AnchorPoint = MIDDLE
			piece.Position, piece.Size, piece.Rotation = UDim2.fromScale(bar[1], bar[2]), UDim2.fromScale(bar[3], bar[4]), bar[5]
			piece.BackgroundColor3 = Ui.White
			piece.BorderSizePixel = 0
			piece.Parent = arrow
		end
		local to = Ui.text("To", "", UDim2.fromOffset(268, 40), UDim2.fromOffset(86, 50), 40, box)
		local product = (Items.Products :: any)[row.key .. "10"]
		local robux = product ~= nil
		local plus: TextLabel? = nil
		local buy = Ui.button("Buy", "", UDim2.new(1, -14, 0, if robux then 7 else 21), UDim2.fromOffset(188, if robux then 42 else 58), Vector2.new(1, 0), Ui.Green, box, if robux then 28 else 32)
		buy.Activated:Connect(function()
			Ask:FireServer("upgrade", row.key, row.count)
		end)
		if robux then
			local new = Ui.button("Robux", `\u{E002} {product.robux}`, UDim2.new(1, -14, 1, -7), UDim2.fromOffset(188, 42), Vector2.new(1, 1), Color3.fromRGB(255, 84, 214), box, 28)
			plus = Ui.text("Plus", "+10", UDim2.new(1, -40, 0, -10), UDim2.fromOffset(56, 26), 21, new)
			new.Activated:Connect(function()
				Ask:FireServer("buy", row.key .. "10")
			end)
			task.spawn(function() -- Roblox knows the real price
				if product.id == 0 then
					return
				end
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(product.id, Enum.InfoType.Product)
				end)
				if ok and info and info.PriceInRobux then
					Ui.say(new, `\u{E002} {info.PriceInRobux}`)
				end
			end)
		end
		table.insert(draws, function(state: State.State)
			local level = (state :: any)[row.key]
			local price = Economy.upgradesPrice(row.key, level, row.count)
			local function show(at: number): string
				local value = row.now(state, at)
				return if value >= 10000 then Economy.short(value) else tostring(value)
			end
			from.Text = show(level)
			to.Text = show(if price then level + row.count else level)
			if row.key == "speed" then -- each level adds more than the one before
				heading.Text = `+{Economy.short(row.now(state, level + row.count) - row.now(state, level))} Speed`
				if plus then
					plus.Text = `+{Economy.short(row.now(state, level + 10) - row.now(state, level))}`
				end
			end
			Ui.say(buy, if price then `${Economy.short(price)}` else "MAX")
			buy.BackgroundColor3 = if price and state.money >= price then Ui.Green else Ui.Grey
		end)
	end
	panel.draw = function(state)
		for _, f in draws do
			f(state)
		end
	end
end

-- THE ROBUX SHOP: everything on one page. The lucky block is on top, with all its chances.
local STORE = {
	{ keys = { "juice", "helmet", "bat", "pack" }, across = 2 },
	{ keys = { "money", "speed", "bag", "cash", "speed10", "strength10" }, across = 3 },
	{ keys = { "vip" }, across = 1 }, -- the limited brainrot is only sold on its pedestal
}
local function buildStore()
	local GREEN = Color3.fromRGB(58, 172, 28)
	local panel = tabbed("Shop", "SHOP", "basket", 620, 640, GREEN)
	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.Position, list.Size = UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1)
	list.BackgroundTransparency, list.BorderSizePixel = 1, 0
	list.ScrollBarThickness, list.ScrollBarImageColor3 = 10, Ui.Ink
	list.Parent = panel.body
	local draws: { (State.State) -> () } = {}
	-- A buy button that knows Roblox's own price
	local function sells(key: string, box: Frame, buy: TextButton, words: (string) -> string)
		local pass = (Items.Passes :: any)[key]
		local item = pass or (Items.Products :: any)[key]
		buy.Activated:Connect(function()
			Ask:FireServer("buy", key)
		end)
		local price = item.robux
		table.insert(draws, function(state: State.State)
			local yours = pass ~= nil and state.passes[key] == true
			local banned = item.random and item.id ~= 0 and not state.maySpin
			Ui.say(buy, if yours then "YOURS" elseif banned then "NOT SOLD HERE" else words(`\u{E002} {price}`))
			buy.BackgroundColor3 = if yours or banned then Ui.Grey else Ui.Green
		end)
		if item.id ~= 0 then
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(item.id, if pass then Enum.InfoType.GamePass else Enum.InfoType.Product)
				end)
				if ok and info and info.PriceInRobux then
					price = info.PriceInRobux
					if State.now and panel.draw then
						panel.draw(State.now)
					end
				end
			end)
		end
	end
	local WIDE, GAP, y = 562, 14, 5

	-- What can be in the block this week, with every chance, right above the price
	local block = card("block", "LUCKY BLOCK", Items.Products.block.color, UDim2.fromOffset(6, y), UDim2.fromOffset(WIDE, 262), list)
	local heading = block:FindFirstChild("Heading") :: TextLabel
	heading.Size = UDim2.fromOffset(200, 34)
	Ui.icon("lucky", UDim2.fromOffset(44, 40), UDim2.fromOffset(128, 128), block)
	local week = Ui.text("Week", "", UDim2.fromOffset(8, 170), UDim2.fromOffset(200, 24), 17, block, Ui.Yellow)
	sells("block", block, Ui.button("Buy", "", UDim2.fromOffset(14, 198), UDim2.fromOffset(188, 52), Vector2.zero, Ui.Green, block, 28), function(price)
		return price
	end)
	local odds = Ui.group("Odds", UDim2.fromOffset(216, 12), UDim2.fromOffset(334, 238), Vector2.zero, block)
	local shown = ""
	local function chances()
		local now = Workspace:GetServerTimeNow()
		local theme = Themes.at(now)
		week.Text = `New ones in {Themes.countdown(now)}`
		if shown == theme.id then
			return
		end
		shown = theme.id
		odds:ClearAllChildren()
		for n, prize in theme.block do
			local kind = Brainrots.ById[Themes.kind(theme, n)]
			local row = Ui.box(kind.id, UDim2.fromOffset(0, (n - 1) * 48), UDim2.fromOffset(334, 43), Vector2.zero, theme.colors[1]:Lerp(Color3.fromRGB(20, 24, 40), 0.25), odds, 10)
			Ui.model(kind.id, UDim2.fromOffset(4, 2), UDim2.fromOffset(52, 39), row, false, 1.34)
			Ui.fit(Ui.text("Name", prize.name, UDim2.fromOffset(60, 1), UDim2.fromOffset(180, 24), 18, row), 18).TextXAlignment = Enum.TextXAlignment.Left
			Ui.text("Income", `${Economy.rate(kind.income)}/s`, UDim2.fromOffset(60, 22), UDim2.fromOffset(180, 20), 16, row, Ui.Money).TextXAlignment = Enum.TextXAlignment.Left
			Ui.text("Chance", `{prize.chance}%`, UDim2.fromOffset(248, 0), UDim2.fromOffset(76, 43), 26, row, Ui.Yellow).TextXAlignment = Enum.TextXAlignment.Right
		end
	end
	y += 262 + GAP

	for _, part in STORE do
		local wide = (WIDE - GAP * (part.across - 1)) / part.across
		local tall = if part.across == 1 then 126 else 206
		for i, key in part.keys do
			local item = (Items.Passes :: any)[key] or (Items.Products :: any)[key]
			local box = card(key, string.upper(item.name), item.color, UDim2.fromOffset(6 + (i - 1) % part.across * (wide + GAP), y + (i - 1) // part.across * (tall + GAP)), UDim2.fromOffset(wide, tall), list)
			local about = Ui.fit(Ui.text("About", item.about, UDim2.new(0, 8, 1, -80), UDim2.new(1, -16, 0, 24), 17, box), 17)
			local buy: TextButton
			if part.across == 1 then
				Ui.icon(item.icon, UDim2.fromOffset(16, 6), UDim2.fromOffset(114, 114), box)
				local title = box:FindFirstChild("Heading") :: TextLabel
				title.Position, title.Size, title.TextXAlignment = UDim2.fromOffset(146, 22), UDim2.fromOffset(210, 40), Enum.TextXAlignment.Left;
				(title:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MaxTextSize = 34
				about.Position, about.Size, about.TextXAlignment = UDim2.fromOffset(146, 66), UDim2.fromOffset(210, 28), Enum.TextXAlignment.Left
				buy = Ui.button("Buy", "", UDim2.new(1, -16, 0.5, 0), UDim2.fromOffset(170, 58), Vector2.new(1, 0.5), Ui.Green, box, 28)
			else
				Ui.icon(item.icon, UDim2.new(0.5, -44, 0, 37), UDim2.fromOffset(88, 88), box)
				buy = Ui.button("Buy", "", UDim2.new(0.5, 0, 1, -8), UDim2.new(1, -24, 0, 44), BOTMID, Ui.Green, box, 28)
			end
			sells(key, box, buy, function(price)
				return price
			end)
		end
		y += math.ceil(#part.keys / part.across) * (tall + GAP)
	end
	list.CanvasSize = UDim2.fromOffset(0, y)
	panel.draw = function(state)
		chances()
		for _, act in draws do
			act(state)
		end
	end
	RunService.Heartbeat:Connect(function()
		if open == "Shop" then
			chances()
		end
	end)
end

-- BASE SKINS, from the sign outside your base
local function buildSkins()
	local BLUE = Color3.fromRGB(28, 110, 220)
	local panel = tabbed("Skins", "BASE SKINS", "skin_gold", 900, 620, BLUE)
	local field = panel.body
	local best = Ui.text("Best", "", UDim2.fromOffset(16, 4), UDim2.new(1, -220, 0, 34), 24, field, Ui.Yellow)
	best.TextXAlignment = Enum.TextXAlignment.Left
	Ui.button("Items", "ITEMS", UDim2.new(1, -14, 0, 0), UDim2.fromOffset(160, 38), Vector2.new(1, 0), Ui.Orange, field, 22).Activated:Connect(function()
		Panels.show("ItemShop")
	end)
	local draws: { (State.State) -> () } = {}
	for i, skin in Skins.List do
		local box = card(skin.id, string.upper(skin.name), skin.wall, UDim2.fromOffset(16 + (i - 1) % 5 * 169, 44 + (i - 1) // 5 * 226), UDim2.fromOffset(160, 214), field)
		Ui.icon("skin_" .. skin.id, UDim2.new(0.5, -52, 0, 34), UDim2.fromOffset(104, 104), box)
		Ui.text("Earns", `{skin.bonus}x money`, UDim2.fromOffset(6, 138), UDim2.new(1, -12, 0, 24), 19, box, Ui.Money)
		if skin.needs then
			Ui.text("Rarest", "RAREST", UDim2.new(1, -78, 0, 32), UDim2.fromOffset(72, 22), 17, box, Ui.Yellow)
		end
		local buy = Ui.button("Buy", "", UDim2.new(0.5, 0, 1, -8), UDim2.new(1, -22, 0, 40), BOTMID, Ui.Green, box, 21)
		buy.Activated:Connect(function()
			Ask:FireServer("skin", skin.id)
		end)
		table.insert(draws, function(state: State.State)
			local yours = state.skins[skin.id] == true
			box.Visible = yours or not skin.limited -- the rare one shows up here once you have it
			if state.skin == skin.id then
				Ui.say(buy, "IN USE")
				buy.BackgroundColor3 = Ui.Grey
			elseif yours then
				Ui.say(buy, "USE")
				buy.BackgroundColor3 = Ui.Blue
			elseif skin.needs and state.best < skin.needs then
				Ui.say(buy, `VALLEY {math.floor(skin.needs / 100) + 1}`)
				buy.BackgroundColor3 = Ui.Grey
			else
				Ui.say(buy, `${Economy.short(skin.price)}`)
				buy.BackgroundColor3 = if state.money >= skin.price then Ui.Green else Ui.Grey
			end
		end)
	end
	panel.draw = function(state)
		best.Text = `YOUR BEST: {Skins.best(state.skins)}x MONEY`
		for _, act in draws do
			act(state)
		end
	end
end

-- ITEM SHOP: things for game money, only a few a day
local function buildItems()
	local ORANGE = Color3.fromRGB(236, 122, 20)
	local panel = tabbed("ItemShop", "ITEM SHOP", "bat", 660, 650, ORANGE)
	local field = panel.body
	local timer = Ui.text("Timer", "", UDim2.fromOffset(16, 2), UDim2.new(1, -240, 0, 40), 23, field, Ui.White)
	timer.TextXAlignment = Enum.TextXAlignment.Left
	local skins = Ui.button("BaseSkins", "BASE SKINS", UDim2.new(1, -16, 0, -2), UDim2.fromOffset(204, 44), Vector2.new(1, 0), Ui.Blue, field, 22)
	skins.Activated:Connect(function()
		Panels.show("Skins")
	end)
	local function deal(good: Stock.Good, box: Frame, buy: TextButton, left: TextLabel, state: State.State)
		local bought = if state.stock.day == Stock.day(Workspace:GetServerTimeNow()) then state.stock.bought[good.id] or 0 else 0
		local have = state.trails[good.id] == true or (good.skin ~= nil and state.skins[good.skin] == true)
		local price = Stock.price(good, state.peak)
		left.Text = if have then "" else `{good.aDay - bought} LEFT`
		if have then
			Ui.say(buy, "YOURS")
			buy.BackgroundColor3 = Ui.Grey
		elseif bought >= good.aDay then
			Ui.say(buy, "SOLD OUT")
			buy.BackgroundColor3 = Ui.Grey
		else
			Ui.say(buy, `${Economy.short(price)}`)
			buy.BackgroundColor3 = if state.money >= price then Ui.Green else Ui.Grey
		end
	end
	local draws: { (State.State) -> () } = {}
	for i, good in Stock.Daily do
		local box = card(good.id, string.upper(good.name), good.color, UDim2.fromOffset(16 + (i - 1) * 204, 52), UDim2.fromOffset(190, 206), field)
		Ui.icon(good.icon, UDim2.new(0.5, -46, 0, 34), UDim2.fromOffset(92, 92), box)
		Ui.fit(Ui.text("About", good.about, UDim2.fromOffset(8, 128), UDim2.new(1, -16, 0, 24), 16, box), 16)
		local left = Ui.text("Left", "", UDim2.fromOffset(-10, 34), UDim2.fromOffset(72, 22), 16, box, Ui.Yellow)
		left.Rotation = -10
		local buy = Ui.button("Buy", "", UDim2.new(0.5, 0, 1, -8), UDim2.new(1, -22, 0, 42), BOTMID, Ui.Green, box, 25)
		buy.Activated:Connect(function()
			Ask:FireServer("coin", good.id)
		end)
		table.insert(draws, function(state)
			deal(good, box, buy, left, state)
		end)
	end
	-- Today's rare one, or the next one coming
	local holder = Ui.group("Rare", UDim2.fromOffset(16, 272), UDim2.fromOffset(598, 128), Vector2.zero, field)
	local shownRare = ""
	local rareDraw: ((State.State) -> ())? = nil
	local function rare()
		local good, wait = Stock.rare(Stock.day(Workspace:GetServerTimeNow()))
		local key = `{good.id}{wait}`
		if key == shownRare then
			return
		end
		shownRare = key
		clear(holder)
		local box = card("Today", string.upper(good.name), if wait == 0 then good.color else Color3.fromRGB(70, 74, 96), UDim2.new(), UDim2.fromOffset(598, 128), holder)
		local heading = box:FindFirstChild("Heading") :: TextLabel
		heading.Position, heading.Size, heading.TextXAlignment = UDim2.fromOffset(150, 14), UDim2.fromOffset(if wait == 0 then 260 else 420, 34), Enum.TextXAlignment.Left
		Ui.icon(good.icon, UDim2.fromOffset(18, 6), UDim2.fromOffset(116, 116), box, wait > 0)
		Ui.fit(Ui.text("When", if wait == 0 then "RARE! TODAY ONLY" elseif wait == 1 then "RARE! TOMORROW" else `RARE! IN {wait} DAYS`, UDim2.fromOffset(150, 58), UDim2.fromOffset(if wait == 0 then 260 else 420, 34), 26, box, Ui.Yellow), 26).TextXAlignment = Enum.TextXAlignment.Left
		rareDraw = nil
		if wait == 0 then
			local left = Ui.text("Left", "", UDim2.new(1, -170, 0, 26), UDim2.fromOffset(156, 24), 18, box, Ui.Yellow)
			local buy = Ui.button("Buy", "", UDim2.new(1, -14, 1, -14), UDim2.fromOffset(156, 54), Vector2.new(1, 1), Ui.Green, box, 29)
			buy.Activated:Connect(function()
				Ask:FireServer("coin", good.id)
			end)
			rareDraw = function(state)
				deal(good, box, buy, left, state)
			end
		end
	end
	-- Trails they have, to put on or take off
	Ui.text("TrailWords", "YOUR TRAILS", UDim2.fromOffset(16, 406), UDim2.new(1, -32, 0, 30), 24, field).TextXAlignment = Enum.TextXAlignment.Left
	local none = Ui.text("None", "No trails yet", UDim2.fromOffset(16, 460), UDim2.new(1, -32, 0, 34), 24, field, Color3.fromRGB(255, 236, 200))
	local n = 0
	local trails = table.clone(Stock.Rare)
	table.move(Stock.Prizes, 1, #Stock.Prizes, #trails + 1, trails)
	for _, good in trails do
		if good.trail then
			local chip = Ui.button("Trail_" .. good.id, "", UDim2.fromOffset(16, 440), UDim2.fromOffset(92, 92), Vector2.zero, Ui.bright(good.color), field, 18)
			Ui.icon(good.icon, UDim2.fromOffset(13, 0), UDim2.fromOffset(66, 66), chip)
			local words = Ui.text("On", "", UDim2.fromOffset(0, 60), UDim2.new(1, 0, 0, 26), 19, chip)
			chip.Activated:Connect(function()
				Ask:FireServer("coin", good.id)
			end)
			table.insert(draws, function(state)
				chip.Visible = state.trails[good.id] == true
				if chip.Visible then -- side by side, only the ones you have
					chip.Position = UDim2.fromOffset(16 + n * 101, 440)
					n += 1
				end
				words.Text = if state.trail == good.id then "ON" else "OFF"
			end)
		end
	end
	local function draw(state: State.State)
		rare()
		if rareDraw then
			rareDraw(state)
		end
		none.Visible = next(state.trails) == nil
		n = 0
		for _, act in draws do
			act(state)
		end
	end
	panel.draw = draw
	local day = 0
	RunService.Heartbeat:Connect(function()
		if open ~= "ItemShop" then
			return
		end
		local now = Workspace:GetServerTimeNow()
		local left = math.ceil(Stock.left(now))
		local words = string.format("NEW STOCK IN %02d:%02d:%02d", left // 3600, left // 60 % 60, left % 60)
		if timer.Text ~= words then
			timer.Text = words
			if Stock.day(now) ~= day and State.now then
				day = Stock.day(now)
				draw(State.now)
			end
		end
	end)
end

-- TRADE: first who, then what
local function buildTrade()
	local trading = false
	local panel = tabbed("Trade", "TRADE", "trade", 900, 640, Color3.fromRGB(16, 92, 206), function()
		if trading then
			Ask:FireServer("trade", "stop")
		end
	end)
	local body = panel.body
	local people = Ui.group("People", UDim2.new(), UDim2.fromScale(1, 1), Vector2.zero, body)
	local deal = Ui.group("Deal", UDim2.new(), UDim2.fromScale(1, 1), Vector2.zero, body)
	deal.Visible = false
	local names = Instance.new("ScrollingFrame")
	names.Position, names.Size = UDim2.fromOffset(12, 12), UDim2.new(1, -24, 1, -24)
	names.BackgroundTransparency = 1
	names.BorderSizePixel = 0
	names.CanvasSize = UDim2.new()
	names.AutomaticCanvasSize = Enum.AutomaticSize.Y
	names.Parent = people
	local function who()
		clear(names)
		local row = 0
		for _, player in Players:GetPlayers() do
			if player ~= Players.LocalPlayer then
				local box = Ui.box("Player", UDim2.fromOffset(4, 4 + row * 70), UDim2.new(1, -20, 0, 60), Vector2.zero, Ui.White:Lerp(Ui.Blue, 0.55), names, 14)
				Ui.text("Name", player.DisplayName, UDim2.fromOffset(16, 0), UDim2.new(1, -200, 1, 0), 26, box).TextXAlignment = Enum.TextXAlignment.Left
				Ui.button("Ask", "ASK", UDim2.new(1, -10, 0.5, 0), UDim2.fromOffset(140, 44), Vector2.new(1, 0.5), Ui.Green, box, 24).Activated:Connect(function()
					Ask:FireServer("tradeAsk", player.UserId)
				end)
				row += 1
			end
		end
		if row == 0 then
			Ui.text("Empty", "Nobody here yet!", UDim2.fromScale(0, 0.3), UDim2.fromScale(1, 0.2), 40, names)
		end
	end
	panel.draw = function()
		if not trading then
			who()
		end
	end

	local lists: { [string]: ScrollingFrame } = {}
	local titles: { [string]: TextLabel } = {}
	local BLUE, SOFT = Color3.fromRGB(16, 92, 206), Ui.Yellow
	local hints: { [string]: TextLabel } = {}
	for i, key in { "mine", "theirs" } do
		local half = Ui.box("Half", UDim2.fromOffset(14, 14 + (i - 1) * 212), UDim2.fromOffset(594, 202), Vector2.zero, BLUE:Lerp(Ui.Ink, 0.35), deal, 16)
		titles[key] = Ui.text("Title", "", UDim2.fromOffset(0, 4), UDim2.new(1, 0, 0, 28), 23, half)
		lists[key] = grid(key, UDim2.fromOffset(6, 38), UDim2.new(1, -6, 0, 122), 86, half)
		hints[key] = Ui.text("Hint", "", UDim2.fromOffset(0, 168), UDim2.new(1, 0, 0, 26), 19, half, SOFT)
	end
	Ui.icon("trade", UDim2.fromOffset(500, 190), UDim2.fromOffset(66, 62), deal).ZIndex = 3
	Ui.text("Pick", "YOUR BRAINROTS", UDim2.fromOffset(616, 14), UDim2.fromOffset(250, 28), 23, deal, SOFT)
	local bag = grid("Bag", UDim2.fromOffset(614, 46), UDim2.new(1, -618, 1, -146), 112, deal)
	local ready = Ui.button("Ready", "READY", UDim2.new(0.5, 0, 1, -34), UDim2.new(1, -28, 0, 50), BOTMID, Ui.Green, deal, 32);
	Ui.text("Final", "TRADES ARE FINAL!", UDim2.new(0, 0, 1, -30), UDim2.new(1, 0, 0, 24), 18, deal, SOFT)
	ready.Activated:Connect(function()
		Ask:FireServer("trade", "ready")
	end)

	local ask = Ui.box("Asked", UDim2.new(0.5, 0, 0, 80), UDim2.fromOffset(420, 120), TOPMID, Ui.Blue, Hud.gui, 16)
	ask.Visible = false
	local askWords = Ui.text("Words", "", UDim2.fromOffset(10, 8), UDim2.new(1, -20, 0, 44), 23, ask)
	local asker = 0
	Ui.button("Yes", "YES", UDim2.new(0, 20, 1, -12), UDim2.fromOffset(180, 48), Vector2.new(0, 1), Ui.Green, ask, 26).Activated:Connect(function()
		ask.Visible = false
		Ask:FireServer("tradeAsk", asker)
	end)
	Ui.button("No", "NO", UDim2.new(1, -20, 1, -12), UDim2.fromOffset(180, 48), Vector2.new(1, 1), Ui.Red, ask, 26).Activated:Connect(function()
		ask.Visible = false
	end);

	(Remotes:WaitForChild("Trade") :: RemoteEvent).OnClientEvent:Connect(function(what: string, a: any, b: any)
		if what == "asked" then
			asker = a
			askWords.Text = `{b} wants to trade!`
			ask.Visible = true
			Sounds.play("Win")
			task.delay(25, function()
				if asker == a then
					ask.Visible = false
				end
			end)
		elseif what == "end" then
			trading = false
			deal.Visible, people.Visible = false, true
			if open == "Trade" then
				Panels.close()
			end
			Hud.toast(a, if a == "Trade done!" then "big" else "info")
		elseif what == "show" then
			trading = true
			ask.Visible = false
			deal.Visible, people.Visible = true, false
			Panels.show("Trade")
			titles.mine.Text = if a.ready then "YOU ARE READY" else "YOUR OFFER"
			titles.theirs.Text = if a.theirReady then `{a.name} IS READY` else `{string.upper(a.name)}'S OFFER`
			titles.mine.TextColor3 = if a.ready then Ui.Money else Ui.White
			titles.theirs.TextColor3 = if a.theirReady then Ui.Money else Ui.White
			hints.mine.Text = if #a.mine == 0 then "TAP TO ADD" else "TAP TO TAKE BACK"
			hints.theirs.Text = if #a.theirs == 0 then "WAITING..." elseif a.theirReady then "READY!" else "PICKING..."
			local offered = {}
			for _, key in { "mine", "theirs" } do
				clear(lists[key])
				for i = #a[key] + 1, Config.TradeSlots do -- empty places
					local hole = Ui.box("Empty", UDim2.new(), UDim2.new(), Vector2.zero, BLUE:Lerp(Ui.Ink, 0.55), lists[key], 12)
					hole.LayoutOrder = i
				end
				for i, item in a[key] do
					local card = cell(item.kind, i, lists[key], `Lv {item.level}  ${Economy.rate(Economy.earns(item.kind, item.level))}/s`, true)
					if key == "mine" then
						offered[item.id] = true
						card.Activated:Connect(function()
							Ask:FireServer("trade", "offer", item.id)
						end)
					end
				end
			end
			clear(bag)
			local state = State.now
			if state then
				for _, item in state.items do
					if not offered[item.id] then
						cell(item.kind, -math.floor(math.log10(Economy.earns(item.kind, item.level)) * 1000), bag, `Lv {item.level}  ${Economy.rate(Economy.earns(item.kind, item.level))}/s`, true).Activated:Connect(function()
							Ask:FireServer("trade", "offer", item.id)
						end)
					end
				end
			end
			Ui.say(ready, if a.swapping then `SWAPPING IN {Config.TradeSeconds}s...` elseif a.ready then "NOT READY" else "READY")
			ready.BackgroundColor3 = if a.swapping then Ui.Yellow elseif a.ready then Ui.Grey else Ui.Green
		end
	end)
end

-- 7-DAY PRIZES: six days on the left, and the big one on the right
local function buildPrizes()
	local panel = window("Prizes", "7-DAY PRIZES", 804, 616, Ui.Orange)
	local field = panel.body
	Ui.text("Note", "Miss a day? It waits for you!", UDim2.fromOffset(6, -6), UDim2.new(1, -12, 0, 26), 19, field, Color3.fromRGB(255, 243, 196)).TextXAlignment = Enum.TextXAlignment.Left
	local claim = Ui.button("Claim", "", UDim2.new(0.5, 0, 1, 0), UDim2.new(1, -8, 0, 74), BOTMID, Ui.Green, field, 36)
	Ui.round(claim, 18)
	local COLORS = { Ui.Green, Color3.fromRGB(47, 141, 240), Ui.Green, Color3.fromRGB(240, 88, 159), Color3.fromRGB(233, 192, 42), Ui.Green, Color3.fromRGB(138, 69, 234) }
	local draws: { (State.State, number, boolean) -> () } = {}
	for i, day in Days.List do
		local big = i == 7
		local wide, tall = if big then 202 else 160, if big then 418 else 199
		local x, y = if big then 3 else (i - 1) % 3, if big then 0 else (i - 1) // 3
		local box = Ui.box(`Day{i}`, UDim2.fromOffset(6 + x * 182, 30 + y * 219), UDim2.fromOffset(wide, tall), Vector2.zero, COLORS[i], field, 18)
		local edge = box:FindFirstChildOfClass("UIStroke") :: UIStroke
		edge.Thickness = 5
		Ui.solid(box, 5, tall)
		Ui.studs(box, COLORS[i], wide, tall, 36)
		Ui.text("Heading", `DAY {i}`, UDim2.fromOffset(4, if big then 16 else 10), UDim2.new(1, -8, 0, 30), if big then 34 else 23, box)
		-- The picture is wider than the card, a little
		local size = if big then 226 else 134
		local picture = Ui.icon(day.icon, UDim2.new(0.5, -size / 2, if big then 0.48 else 0.53, -size / 2), UDim2.fromOffset(size, size), box)
		picture.Rotation = if big then 0 elseif i % 2 == 0 then 3 else -3
		local words = Ui.fit(Ui.text("Prize", day.name, UDim2.new(0, 5, 1, if big then -66 else -37), UDim2.new(1, -10, 0, if big then 40 else 28), if big then 30 else 21, box), if big then 30 else 21)
		local veil = Instance.new("Frame")
		veil.Name = "Got"
		veil.Size = UDim2.fromScale(1, 1)
		veil.BackgroundColor3, veil.BackgroundTransparency = Color3.fromRGB(12, 16, 24), 0.5
		veil.BorderSizePixel = 0
		veil.ZIndex = 3
		Ui.round(veil, 18)
		veil.Parent = box
		Ui.icon("check", UDim2.new(0.5, -48, 0.5, -48), UDim2.fromOffset(96, 96), veil)
		local lock = Ui.icon("lock", UDim2.new(1, -36, 0, -18), UDim2.fromOffset(52, 52), box)
		lock.ZIndex = 4
		local today = Ui.box("Today", UDim2.new(1, 18, 0, -20), UDim2.fromOffset(84, 32), Vector2.new(1, 0), Ui.Red, box, 10)
		today.Rotation, today.ZIndex = 7, 4
		Ui.text("Words", "TODAY", UDim2.new(), UDim2.fromScale(1, 1), 18, today)
		table.insert(draws, function(state, had, ready)
			local next = if i == had + 1 then ready else false
			veil.Visible = i <= had
			lock.Visible = i > had and not next
			today.Visible = next
			edge.Color = if next then Color3.fromRGB(255, 240, 90) else Ui.Ink
			edge.Thickness = if next then 8 else 5
			if day.coins and i > had and ((not day.trail and not day.skin) or Days.had(day, state.trails, state.skins)) then
				words.Text = `${Economy.short(Days.coins(day, state.peak))}`
			else
				words.Text = day.name
			end
		end)
	end
	claim.Activated:Connect(function()
		local state = State.now
		if state and Days.today(Workspace:GetServerTimeNow()) > state.prizeDay then
			Ask:FireServer("prize")
		end
	end)
	local seen: number? = nil
	panel.draw = function(state)
		local ready = Days.today(Workspace:GetServerTimeNow()) > state.prizeDay
		-- After day 7 the week stays full until the next prize is ready
		local had = if not ready and state.prizes > 0 then (state.prizes - 1) % 7 + 1 else state.prizes % 7
		for _, act in draws do
			act(state, had, ready)
		end
		claim.BackgroundColor3 = if ready then Ui.Green else Ui.Grey
		if ready then
			Ui.say(claim, `CLAIM DAY {had + 1}!`)
		end
		if seen and state.prizes > seen then -- just got one: look at it, and on with the game
			Sounds.play("Win")
			task.delay(1.8, function()
				if open == "Prizes" then
					Panels.close()
				end
			end)
		end
		seen = state.prizes
	end
	local was = false
	RunService.Heartbeat:Connect(function()
		local state = State.now
		if open ~= "Prizes" or not state then
			return
		end
		local now = Workspace:GetServerTimeNow()
		local ready = Days.today(now) > state.prizeDay
		if not ready then
			local left = math.ceil(Stock.left(now))
			Ui.say(claim, string.format("NEXT PRIZE IN %02d:%02d:%02d", left // 3600, left // 60 % 60, left % 60))
		elseif not was and panel.draw then
			panel.draw(state)
		end
		was = ready
	end)
end

-- SETTINGS: the gear next to Roblox's chat button
local function buildSettings()
	local panel = window("Settings", "SETTINGS", 400, 288, Ui.Blue)
	local function row(name: string, words: string, y: number, on: boolean, change: (boolean) -> ())
		local label = Ui.text(name .. "Words", words, UDim2.fromOffset(8, y), UDim2.fromOffset(220, 52), 28, panel.body)
		label.TextXAlignment = Enum.TextXAlignment.Left
		local switch = Ui.button(name, "", UDim2.new(1, -6, 0, y + 4), UDim2.fromOffset(94, 44), Vector2.new(1, 0), if on then Ui.Green else Ui.Grey, panel.body)
		Ui.round(switch, 22)
		local knob = Ui.box("Knob", UDim2.fromOffset(if on then 54 else 4, 4), UDim2.fromOffset(36, 36), Vector2.zero, Ui.White, switch, 18)
		switch.Activated:Connect(function()
			on = not on
			change(on)
			switch.BackgroundColor3 = if on then Ui.Green else Ui.Grey
			TweenService:Create(knob, TweenInfo.new(0.15), { Position = UDim2.fromOffset(if on then 54 else 4, 4) }):Play()
		end)
	end
	row("Sound", "Sound", 8, true, function()
		Sounds.toggle()
	end)
	row("SlowMode", "Slow Mode", 76, false, function(on)
		Runner.slow = on
	end)
	Ui.text("PrizesWords", "7-Day Prizes", UDim2.fromOffset(8, 144), UDim2.fromOffset(220, 52), 28, panel.body).TextXAlignment = Enum.TextXAlignment.Left
	Ui.button("Prizes", "OPEN", UDim2.new(1, -6, 0, 148), UDim2.fromOffset(94, 44), Vector2.new(1, 0), Ui.Green, panel.body, 23).Activated:Connect(function()
		Panels.show("Prizes")
	end)
end

function Panels.start()
	buildIndex()
	buildAuras()
	buildRebirth()
	buildTrade()
	local speed: { Row }, strength: { Row } = {}, {}
	for _, count in { 1, 5, 10 } do
		table.insert(speed, { key = "speed", title = "Speed", count = count, now = function(state: State.State, level: number)
			return math.floor(Economy.speed(level, state.rebirths) + 0.5)
		end })
		table.insert(strength, { key = "strength", title = "Strength", count = count, now = function(_state: State.State, level: number)
			return level
		end })
	end
	table.insert(strength, { key = "backpack", title = "Backpack", count = 1, icon = "backpack", now = function(state: State.State, level: number)
		return state.capacity + level - state.backpack
	end })
	buildShop("SpeedShop", "SPEED UPGRADES", "shoe", speed)
	buildShop("StrengthShop", "STRENGTH UPGRADES", "dumbbell", strength)
	-- Everything for Robux
	buildStore()
	-- And everything for game money
	buildItems()
	buildSkins()
	buildSettings()
	buildPrizes()
	Hud.onButton.Settings = function()
		toggle("Settings")
	end
	Hud.onButton.Shop = function()
		toggle("Shop")
	end
	for _, name in { "Rebirth", "Trade", "Index" } do
		Hud.onButton[name] = function()
			toggle(name)
		end
	end
	for _, button in { "Speed", "Strength" } do
		local shop = button .. "Shop"
		Hud.onButton[button] = function() -- to the shop, and open it
			Ask:FireServer("go", shop)
			Panels.show(shop)
		end
	end
	State.watch(function(state)
		if open then
			local draw = panels[open].draw
			if draw then
				draw(state)
			end
		end
	end)
	-- Hold E at a shop's counter to open it, walk off to close it
	local map = Workspace:WaitForChild("Map")
	local zones: { [string]: BasePart } = {}
	local prompts: { [string]: ProximityPrompt } = {}
	local shops: { [string]: string } = { SpeedShop = "Buy speed", StrengthShop = "Buy strength", ItemShop = "Item shop" }
	for name, words in shops do
		local zone = map:WaitForChild(name):WaitForChild("Zone") :: BasePart
		-- The E floats by the shopkeeper, and works from the other side of the counter
		local spot = Instance.new("Attachment")
		spot.Position = Vector3.new(0, 5, 0)
		spot.Parent = map:WaitForChild(name):WaitForChild("Keeper")
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "Open"
		prompt.ActionText, prompt.ObjectText = words, ""
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = 0.35
		prompt.MaxActivationDistance = 14
		prompt.RequiresLineOfSight = false
		prompt.PromptShown:Connect(function()
			Hud.offer(prompt, "HOLD TO\nSHOP")
		end)
		prompt.PromptHidden:Connect(function()
			Hud.offer(nil)
		end)
		prompt.Triggered:Connect(function()
			Panels.show(name)
		end)
		prompt.Parent = spot
		zones[name], prompts[name] = zone, prompt
	end
	local inside: string? = nil
	local waited = 0
	RunService.Heartbeat:Connect(function(dt)
		waited += dt
		if waited < 0.15 then
			return
		end
		waited = 0
		local root = Runner.body()
		local now: string? = nil
		for name, zone in zones do
			prompts[name].Enabled = open ~= name and not Runner.racing
			if root and not Runner.racing then
				local gap = root.Position - zone.Position
				if gap.X * gap.X + gap.Z * gap.Z < SHOP_REACH ^ 2 and math.abs(gap.Y) < zone.Size.Y then
					now = name
				end
			end
		end
		if now ~= inside then
			if inside and open == inside then
				Panels.close()
			end
			inside = now
		end
	end)
end

return Panels
