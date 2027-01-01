--!strict
-- The windows: Rebirth, Index with your own brainrots, and the two shops.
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
local Front = require(script.Parent.Front)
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
	if name=="Rebirth" and (not State.now or State.now.speedShown < Config.RebirthSpeed) then return end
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
local openMine = function() end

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

Panels.grid, Panels.cell, Panels.clear = grid, cell, clear

local rgb = Color3.fromRGB
local at = UDim2.fromOffset
local zero = Vector2.zero
local lime, dark, ink = rgb(123,246,22),rgb(48,48,68),rgb(27,27,42)
local function label(parent:Instance,str:string,x:number,y:number,w:number,h:number,n:number,c:Color3?)
	local t = Ui.fit(Ui.text("Label",str,at(x,y),at(w,h),n,parent,c or Ui.White),n)
	local edge = t:FindFirstChildOfClass("UIStroke")
	if edge then edge.Thickness = math.clamp(n*.095,1.5,5) end
	return t
end
local function btn(p:Instance,str:string,x:number,y:number,w:number,h:number,c:Color3,n:number)
	local b = Ui.button("Action",str,at(x,y),at(w,h),zero,c,p,n)
	Ui.round(b,4)
	Ui.fit(b:FindFirstChild("Words") :: TextLabel,n)
	return b
end
local function box(p:Instance,x:number,y:number,w:number,h:number,c:Color3)
	return Ui.box("Box",at(x,y),at(w,h),zero,c,p,5)
end
local function sheen(frame:Frame,a:Color3,b:Color3)
	frame.BackgroundColor3 = Ui.White
	local gradient = Instance.new("UIGradient")
	local k = ColorSequenceKeypoint.new
	gradient.Color = ColorSequence.new({k(0,a),k(.32,b),k(.321,b:Lerp(Ui.White,.42)),k(.46,b:Lerp(Ui.White,.13)),k(.461,b),k(.62,a),k(.621,a:Lerp(Ui.White,.35)),k(.67,a),k(1,b)})
	gradient.Rotation = 27
	gradient.Parent = frame
end
local function studs(parent:Instance,w:number,h:number,step:number)
	for x=10,w-22,step do
		for y=9,h-22,step do
			local s = Instance.new("Frame")
			s.ZIndex,s.BorderSizePixel = 0,0
			s.Position,s.Size = at(x,y),at(17,17)
			s.BackgroundColor3,s.BackgroundTransparency = Ui.White,.93
			Ui.round(s,2)
			Ui.edge(s,2,Ui.Ink).Transparency = .76
			s.Parent = parent
		end
	end
end
local function themed(panel:Panel,title:string,color:Color3)
	local f = panel.frame
	local w,h = f.Size.X.Offset,f.Size.Y.Offset
	Ui.round(f,8)
	f.BackgroundColor3 = dark
	local old = f:FindFirstChildOfClass("UIGradient")
	if old then old:Destroy() end
	local caption = f:FindFirstChild("Title") :: TextLabel
	caption.Visible = false
	local close = f:FindFirstChild("Close") :: TextButton
	close.Size,close.Position,close.ZIndex = at(50,50),UDim2.new(1,-9,0,7),5
	close.BackgroundColor3 = rgb(241,18,22)
	Ui.round(close,4)
	local bar = box(f,2,1,w-4,62,color)
	bar.ZIndex=3
	sheen(bar,color,color:Lerp(Ui.White,.22))
	local text = label(bar,title,14,1,w-92,59,43)
	text.TextXAlignment = Enum.TextXAlignment.Left
	panel.studs = function() studs(f,w,h,38) studs(bar,w-4,59,34) end
	return bar
end
Panels.themed, Panels.label, Panels.btn, Panels.box = themed, label, btn, box
local function scroll(p:Instance,x:number,y:number,w:number,h:number,canvas:number)
	local s = Instance.new("ScrollingFrame")
	s.Position,s.Size = at(x,y),at(w,h)
	s.BorderSizePixel,s.BackgroundTransparency = 0,1
	s.ScrollBarThickness,s.ScrollBarImageColor3 = 10,rgb(95,204,241)
	s.CanvasSize = at(0,canvas)
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.Parent = p
	return s
end
local function buildIndex()
	local panel = window("Index","",982,542,Ui.Blue)
	local head = themed(panel,"Pet Index",rgb(45,204,251))
	btn(head,"My Brainrots",676,10,216,42,Ui.Blue,23).Activated:Connect(function() Panels.show("Plot") end)
	local p = panel.body
	local left = box(p,0,13,653,365,ink)
	local valleys = scroll(left,6,6,145,350,#Zones.List*120+8)
	local cards = Ui.group("Cards",at(158,7),at(488,265),zero,left)
	local detail = box(p,667,13,275,258,ink)
	local rewards = box(p,667,285,275,193,rgb(14,62,36))
	label(rewards,"Rewards",6,4,260,31,22)
	Ui.icon("shoe",at(159,38),at(60,56),rewards)
	Ui.model("gift",at(48,37),at(64,60),rewards)
	local money = label(rewards,"",15,92,125,28,20,Ui.Money)
	label(rewards,"+1 level",144,92,116,28,19)
	local claim = btn(rewards,"Claim",16,128,243,51,lime,26)
	local all = btn(p,"Claim All",2,407,650,69,Ui.Blue,35)
	Ui.icon("book",at(10,2),at(62,62),all)
	local bat = btn(left,"Equip Bat!",158,286,480,64,lime,35)
	Ui.model("woodbat",at(398,-7),at(78,78),bat).Rotation=30
	local home,pick,last = 1,1,""
	local tabs = {}
	local function draw(state:State.State)
		local n,signature = 0,`{home}/{pick}`
		for i,zone in Zones.List do
			local complete = Brainrots.complete(state.found,i)
			local got = state.claimed["zone"..i]
			if complete and not got then n+=1 end
			tabs[i].BackgroundColor3 = if i==home then zone.color else zone.color:Lerp(ink,.55)
			local score = 0
			for _,pet in Brainrots.ByHome[i] do if state.found[pet.id] then score+=1 end end
			Ui.say(tabs[i],zone.name.."\n"..(if got then "✓" else `{score}/{#Brainrots.ByHome[i]}`))
		end
		Ui.say(all,`CLAIM ALL ({n})!`)
		local got = state.claimed["zone"..home]
		local ready = Brainrots.complete(state.found,home)
		claim.BackgroundColor3 = if ready and not got then lime else Ui.Grey
		Ui.say(claim,if got then "CLAIMED!" elseif ready then "CLAIM!" else "Finish valley")
		money.Text = `${Economy.short(10000*home)}`
		local group = Brainrots.ByHome[home]
		for _,one in group do signature ..= (if state.found[one.id] then "y" else "n") end
		if signature==last then return end
		last=signature
		clear(cards)
		clear(detail)
		for i,one in group do
			local has = state.found[one.id]==true
			local c = Brainrots.RarityById[one.rarity].color
			local card = btn(cards,"",4+(i-1)%4*121,4+(i-1)//4*134,111,124,c,14)
			local line = card:FindFirstChildOfClass("UIStroke")
			if line and pick==i then line.Color = Ui.White end
			Ui.model(one.id,at(6,28),at(99,93),card,not has)
			label(card,if has then one.name else "???",2,2,107,30,16)
			card.Activated:Connect(function() pick=i if State.now then draw(State.now) end end)
		end
		local one = group[pick]
		local has = state.found[one.id]==true
		local c = Brainrots.RarityById[one.rarity].color
		detail.BackgroundColor3=c:Lerp(ink,.69)
		Ui.model(one.id,at(39,5),at(196,149),detail,not has)
		label(detail,if has then one.name else "Undiscovered",4,155,267,38,27)
		label(detail,one.rarity,4,193,267,30,24,c)
		label(detail,if has then `${Economy.rate(one.income)}/s` else "???",4,223,267,32,26,Ui.Money)
	end
	for i,zone in Zones.List do
		local b=btn(valleys,zone.name,4,4+(i-1)*120,123,110,zone.color,20)
		local words = b:FindFirstChild("Words") :: TextLabel
		words.Position,words.Size,words.ZIndex = at(1,1),at(121,51),3
		local hill = Ui.group("Landscape",at(0,48),at(123,62),zero,b)
		hill.ClipsDescendants = true
		for j=0,2 do
			local tree=box(hill,7+j*44,22+j%2*11,7,39,rgb(105,62,29))
			tree.Rotation = 3-j*4
			local leaves=box(hill,-10+j*44,2+j%2*9,43,32,zone.color:Lerp(rgb(15,110,47),.5))
			Ui.round(leaves,10)
		end
		box(hill,-3,49,133,26,zone.color:Lerp(rgb(30,88,38),.58))
		tabs[i]=b
		b.Activated:Connect(function() home,pick=i,1 if State.now then draw(State.now) end end)
	end
	claim.Activated:Connect(function() Ask:FireServer("indexClaim",home) end)
	all.Activated:Connect(function() Ask:FireServer("indexClaim",0) end)
	bat.Activated:Connect(function()
		local player = Players.LocalPlayer
		local body,bag = player.Character,player:FindFirstChildOfClass("Backpack")
		local human = body and body:FindFirstChildOfClass("Humanoid")
		local tool = bag and bag:FindFirstChild("Bat")
		if human and tool and tool:IsA("Tool") then human:EquipTool(tool) end
		Panels.close()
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
	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.Position, list.Size = UDim2.fromOffset(0, 42), UDim2.new(1, 0, 1, -42)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 8
	list.CanvasSize = UDim2.fromOffset(0, math.ceil(#Auras.List / 3) * 244)
	list.Parent = field
	for i, aura in Auras.List do
		local box = card(aura.id, string.upper(aura.name), aura.main:Lerp(Ui.Ink, 0.45), UDim2.fromOffset(10 + (i - 1) % 3 * 197, (i - 1) // 3 * 244), UDim2.fromOffset(186, 232), list)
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
		if state.speedShown < Config.RebirthSpeed then Panels.close() return end
		local price = Economy.rebirthPrice(state.rebirths)
		local share = math.clamp(state.money / price, 0, 1)
		local function nice(value: number): string
			return if value >= 1000 then Economy.short(value) else (string.gsub(string.format("%.2f", value), "%.?0+$", ""))
		end
		times.Text = `x{state.rebirths}`
		more.Text = `{nice(Config.Rebirth.money ^ (state.rebirths + 1))}x MONEY`
		local lines = {"KEEP PLOT UPGRADES"}
		if state.rebirths < 10 then table.insert(lines, "+3% SPEED • +5% LUCK") end
		get.Text = table.concat(lines, "\n")
		fill.Size = UDim2.fromScale(share, 1)
		fill.Visible = share > 0.06
		progress.Text = `${Economy.short(state.money)} / ${Economy.short(price)}`
		button.BackgroundColor3 = if share >= 1 then Ui.Green else Ui.Grey
	end
end

-- THE SHOPS
local SHOP_REACH = 11 -- studs from the middle of its circle
local function buildUpgrades()
	local panel=window("Upgrades","",966,581,Ui.Blue)
	local head=themed(panel,"Upgrades",rgb(4,147,247))
	local title=head:FindFirstChild("Label") :: TextLabel
	title.Position=at(87,1)
	Ui.icon("shoe",at(11,1),at(68,58),head)
	local list=scroll(panel.body,0,7,930,510,885)
	local draws={}
	local specs = {
		{"speed",1,"Speed","shoe",rgb(25,187,255)},
		{"speed",10,"Speed","shoe",rgb(25,187,255)},
		{"strength",1,"Strength","dumbbell",rgb(255,164,39)},
		{"backpack",1,"Carry","backpack",rgb(58,248,157)},
		{"strength",10,"Strength","dumbbell",rgb(255,164,39)},
		{"speed",5,"Speed","shoe",rgb(25,187,255)},
		{"strength",5,"Strength","dumbbell",rgb(255,164,39)},
	} :: { {any} }
	for i,spec in specs do
		local key,count,name,icon,color=spec[1],spec[2],spec[3],spec[4],spec[5]
		local row=box(list,6,6+(i-1)*125,904,114,ink)
		local tile=box(row,12,10,95,94,color:Lerp(ink,.74))
		Ui.icon(icon,at(6,4),at(80,80),tile)
		label(tile,`+{count}`,44,60,50,30,22)
		label(row,`+{count}\n{name}`,111,8,157,96,31,color)
		local function value(x:number,c:Color3)
			local field=box(row,x,27,159,61,rgb(10,15,27))
			Ui.icon(icon,at(4,7),at(46,46),field)
			return label(field,"",51,3,105,54,25,c)
		end
		local before=value(274,Ui.White)
		label(row,">",434,25,51,62,39)
		local after=value(487,color)
		local buy=btn(row,"",667,if count==10 then 9 else 26,223,if count==10 then 44 else 62,lime,26)
		buy.Activated:Connect(function() Ask:FireServer("upgrade",key,count) end)
		if count==10 then
			local product=(Items.Products :: any)[key.."10"]
			local robux=btn(row,`\u{E002} {product.robux}`,667,61,223,43,rgb(187,31,243),23)
			robux.Activated:Connect(function() Ask:FireServer("buy",key.."10") end)
			task.spawn(function()
				local ok,info=pcall(function() return MarketplaceService:GetProductInfoAsync(product.id,Enum.InfoType.Product) end)
				if ok and info and info.PriceInRobux then Ui.say(robux,`\u{E002} {info.PriceInRobux}`) end
			end)
		end
		table.insert(draws,function(state:State.State)
			local level=(state :: any)[key]
			local price=Economy.upgradesPrice(key,level,count)
			local function show(n:number)
				if key=="backpack" then return tostring(state.capacity+n-level) end
				local amount=if key=="strength" then Economy.might(n) else Economy.shown(Economy.speed(n,state.rebirths)*state.speedFactor)
				return Economy.short(math.floor(amount+.5))
			end
			before.Text=show(level)
			after.Text=if price then show(level+count) else "MAX"
			Ui.say(buy,if price then `${Economy.short(price)}` else "MAX")
			buy.BackgroundColor3=if price and price<=state.money then lime else Ui.Grey
			buy.Active=price~=nil
		end)
	end
	panel.draw=function(state)
		for _,draw in draws do draw(state) end
	end
	panel.frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if not panel.frame.Visible then list.CanvasPosition=zero end
	end)
end

-- A window that looks like the shop in Barath's other game (see Front.luau)
local function shopfront(name: string, title: string, icon: string): (Panel, ScrollingFrame, TextLabel)
	local panel = window(name, title, Front.Wide, Front.Tall - 24, Ui.Red)
	panel.studs = nil
	return panel, Front.dress(panel.frame, title, icon, panel.frame:FindFirstChild("Close") :: TextButton)
end

-- THE ROBUX SHOP: everything on one page. The lucky block is on top, with all its chances.
local STORE = {
	{ "juice", "Boost" }, { "helmet", "Boost" }, { "helm", "Boost" }, { "bat", "Boost" }, { "pack", "Bundle" }, { "money", "Forever" }, { "speed", "Forever" }, { "bag", "Forever" },
	{ "vip", "Forever" }, { "cash", "Money" }, { "speed10", "Upgrade" }, { "strength10", "Upgrade" }, -- the limited brainrot is only sold where it stands in the safe zone
}
local function buildFeatured()
	local Eggs = require(Shared:WaitForChild("Eggs"))
	local panel = window("Shop","",1010,592,lime)
	local head=themed(panel,"Shop",rgb(112,239,32))
	local list=scroll(panel.body,0,3,974,524,1510)
	local function jump(str:string,i:number,y:number)
		btn(head,str,207+i*142,12,133,38,ink,19).Activated:Connect(function() 
			-- Roblox counts this in pixels on the real screen, and the whole screen is scaled to fit
			local fit=Hud.gui:FindFirstChildOfClass("UIScale")
			list.CanvasPosition=Vector2.new(0,y*(if fit then fit.Scale else 1))
		end)
	end
	jump("Featured",0,0)
	jump("Luck",1,385)
	jump("Skins",2,597)
	jump("Codes",3,970)
	btn(head,"More",775,12,128,38,Ui.Blue,19).Activated:Connect(function() Panels.show("MoreShop") end)
	local function heading(text:string,y:number)
		label(list,"—  "..text.."  —",0,y,954,55,37,Ui.Yellow)
	end
	heading("FEATURED",0)
	local hero=box(list,9,59,940,318,rgb(10,89,52))
	sheen(hero,rgb(5,56,42),rgb(19,141,71))
	local border=hero:FindFirstChildOfClass("UIStroke")
	if border then border.Color=Ui.Yellow border.Thickness=4 end
	for i=0,29 do
		local x=i*32
		local y=8+14*math.abs(math.sin(math.pi*i/10))
		local bulb=box(hero,x,y,11,11,({Ui.Red,Ui.Yellow,Ui.Money})[1+i%3])
		Ui.round(bulb,7)
	end
	Ui.model("jingleegg",at(1,30),at(209,199),hero)
	label(hero,"JINGLE EGG",195,24,355,54,44,Ui.Yellow)
	label(hero,"Christmas collection",544,31,378,42,25)
	for i,one in Eggs.List do
		local card=box(hero,209+(i-1)*121,95-(i-1)*4,112,123+(i-1)*4,ink)
		card.BackgroundTransparency=.38
		Ui.model(one.id,at(2,1),at(108,92+(i-1)*4),card)
		label(card,`{one.chance}%`,0,91+(i-1)*4,112,31,24,if i==6 then Ui.Yellow else Ui.White)
	end
	local buttons = {}
	for i,key in Eggs.Packs do
		local item = (Items.Products :: any)[key]
		local x=12+231*(i-1)
		local buy = btn(hero,"",x,235,220,55,if i==1 then Ui.Orange else lime,30)
		label(hero,if item.eggs==1 then "1 Egg" else `{item.eggs} Eggs`,x,289,220,28,20)
		local cost = item.robux
		local function price()
			local allowed = State.now and State.now.maySpin
			Ui.say(buy,if allowed then `\u{E002} {cost}` else "Unavailable")
			buy.Active = allowed==true
		end
		table.insert(buttons,price)
		buy.Activated:Connect(function()
			if State.now and State.now.maySpin then Ask:FireServer("buy",key) end
		end)
		task.spawn(function()
			local ok,info=pcall(function() return MarketplaceService:GetProductInfoAsync(item.id,Enum.InfoType.Product) end)
			if ok and info and info.PriceInRobux then cost=info.PriceInRobux price() end
		end)
	end
	heading("LUCK",389)
	for i,key in {"luck2","luck4"} do
		local item=(Items.Products :: any)[key]
		local row=box(list,10+(i-1)*477,451,461,133,if i==1 then rgb(30,107,78) else rgb(107,54,171))
		Ui.model(item.icon,at(4,6),at(106,118),row)
		label(row,item.name,110,7,178,42,31,Ui.Yellow)
		label(row,"15 min",290,6,157,42,22)
		label(row,item.about,102,52,352,31,19)
		btn(row,"SEE CHANCES & BUY",112,85,334,42,lime,21).Activated:Connect(function() Panels.show("Luck") end)
	end
	heading("BASE SKINS",600)
	local rack=scroll(list,5,660,950,249,0)
	rack.ScrollingDirection=Enum.ScrollingDirection.X
	rack.CanvasSize=at(#Skins.List*201+10,0)
	local skins={}
	for i,skin in Skins.List do
		local row=box(rack,6+(i-1)*201,5,190,220,skin.wall:Lerp(ink,.4))
		label(row,skin.name,5,4,180,34,25)
		Ui.icon("skin_"..skin.id,at(23,35),at(144,103),row)
		label(row,`{skin.bonus}× Money`,3,138,184,28,19,Ui.Money)
		local equip=btn(row,"",9,171,172,40,lime,21)
		table.insert(skins,function(state:State.State)
			local owned = state.skins[skin.id]
			local active = state.skin==skin.id
			local locked=skin.limited and not owned
			equip.BackgroundColor3=if active or locked then Ui.Grey elseif owned then Ui.Blue else lime
			Ui.say(equip,if active then "In use" elseif owned then "Equip" elseif locked then "Locked" else `${Economy.short(skin.price)}`)
		end)
		equip.Activated:Connect(function()
			if State.now and State.now.skin~=skin.id then Ask:FireServer("skin",skin.id) end
		end)
	end
	btn(list,"All skins",9,918,299,52,Ui.Blue,24).Activated:Connect(function() Panels.show("Skins") end)
	btn(list,"Item shop",324,918,299,52,Ui.Orange,24).Activated:Connect(function() Panels.show("ItemShop") end)
	btn(list,"Passes & boosts",639,918,310,52,Ui.Purple,24).Activated:Connect(function() Panels.show("MoreShop") end)
	heading("CODES",993)
	local code=box(list,9,1057,940,340,Ui.Purple)
	sheen(code,rgb(126,37,201),rgb(224,104,254))
	Ui.model("gift",at(16,29),at(284,278),code)
	label(code,"Know a secret code?",289,23,647,72,46,Ui.Yellow)
	label(code,"Type it in for free gifts!",290,93,638,55,34,lime)
	local input=Instance.new("TextBox")
	input.Name="Code"
	input.PlaceholderText="Type code here"
	input.PlaceholderColor3=rgb(78,74,97)
	input.TextColor3=ink
	input.BackgroundColor3=rgb(228,224,248)
	input.FontFace=Ui.Font
	input.TextSize=26
	input.Text=""
	input.ClearTextOnFocus=false
	input.Position,input.Size=at(320,179),at(373,63)
	input.Parent=code
	Ui.round(input,7)
	Ui.edge(input,5).ApplyStrokeMode=Enum.ApplyStrokeMode.Border
	local redeem=btn(code,"Redeem",710,179,206,63,lime,30)
	local status=label(code,"One use per player!",311,262,602,52,24)
	local function submit()
		if input.Text~="" then Ask:FireServer("redeem",input.Text) end
	end
	redeem.Activated:Connect(submit)
	input.FocusLost:Connect(function(enter) if enter then submit() end end)
	btn(list,"View all egg rewards",227,1420,500,56,Ui.Blue,26).Activated:Connect(function() Panels.show("Eggs") end)
	panel.draw=function(state)
		for _,f in buttons do f() end
		for _,f in skins do f(state) end
		status.Text=if state.claimed.HUSSMAS then "HUSSMAS redeemed • +$25,000" else "One use per player!"
	end
end

local function buildStore(stand: boolean)
	local keyName = if stand then "LuckyBlock" else "MoreShop"
	local panel, list, money = shopfront(keyName, if stand then "Lucky Block" else "Shop", if stand then "luckyblock" else "basket")
	local draws: { (State.State) -> () } = {}
	local y = 4
	-- A card whose button knows Roblox's own price
	local function sells(key: string, tier: string, more: number?): Front.Row
		local pass = (Items.Passes :: any)[key]
		local item = pass or (Items.Products :: any)[key]
		local row = Front.card({ id = key, name = item.name, about = item.about, icon = item.icon, tier = tier, more = more }, list)
		row.place(y)
		y += row.tall + Front.Step - 159
		row.stock(item.about, Ui.White); -- here the pill says what it does
		(row.face:FindFirstChild("Info") :: TextButton).Visible = false
		for _, one in row.face:GetChildren() do -- the foot of the i too
			if one.Name == "Foot" and (one :: Frame).Size.X.Offset == 27 then
				(one :: Frame).Visible = false
			end
		end
		row.buy.Activated:Connect(function()
			Ask:FireServer("buy", key)
		end)
		local price = item.robux
		table.insert(draws, function(state: State.State)
			if pass ~= nil and state.passes[key] == true then
				row.price("YOURS", Front.Silver)
			elseif item.random and item.id ~= 0 and not state.maySpin then
				row.price("NOT SOLD HERE", Front.Silver)
			else
				row.price(tostring(price), Front.Green, "robux")
			end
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
		return row
	end

	if not stand then
		for _, one in STORE do sells(one[1],one[2]) end
		list.CanvasSize = UDim2.fromOffset(0,y)
		panel.draw = function(state)
			money.Text = `${Economy.short(state.money)}`
			for _, action in draws do action(state) end
		end
		return
	end
	-- What can be in the block this week, with every chance, right under the price
	local block = sells("block", "Random", 124)
	local odds = Ui.group("Odds", UDim2.fromOffset(9, 160), UDim2.fromOffset(573, 112), Vector2.zero, block.face)
	local shown = ""
	local function chances()
		local now = Workspace:GetServerTimeNow()
		local theme = Themes.at(now)
		block.stock(`New in {Themes.countdown(now)}`, Ui.Yellow)
		if shown == theme.id then
			return
		end
		shown = theme.id
		odds:ClearAllChildren()
		for n, prize in theme.block do
			local kind = Brainrots.ById[Themes.kind(theme, n)]
			local one = Ui.box(kind.id, UDim2.fromOffset((n - 1) * 115.5, 0), UDim2.fromOffset(110, 110), Vector2.zero, Color3.fromRGB(66, 26, 74), odds, 8)
			Ui.model(kind.id, UDim2.fromOffset(4, 0), UDim2.fromOffset(102, 62), one, false, 1.34)
			Ui.fit(Ui.text("Name", prize.name, UDim2.fromOffset(3, 58), UDim2.fromOffset(104, 26), 13, one), 13)
			Ui.fit(Ui.text("Income", `{Economy.rate(kind.income)}/s`, UDim2.fromOffset(4, 86), UDim2.fromOffset(54, 20), 14, one, Ui.Money), 14)
			Ui.text("Chance", `{prize.chance}%`, UDim2.fromOffset(56, 84), UDim2.fromOffset(52, 24), 20, one, Ui.Yellow)
		end
	end
	list.CanvasSize = UDim2.fromOffset(0, y)
	panel.draw = function(state)
		chances()
		money.Text = `${Economy.short(state.money)}`
		for _, act in draws do
			act(state)
		end
	end
	RunService.Heartbeat:Connect(function()
		if open == "LuckyBlock" then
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
	local panel, list, money = shopfront("ItemShop", "Shop", "bat")
	local timer = Front.timer(panel.frame)
	local refill = Items.Products.restock
	local restock, robux = Front.restock(panel.frame, refill.robux)
	restock.Activated:Connect(function()
		Ask:FireServer("buy", "restock")
	end)
	if refill.id ~= 0 then
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(refill.id, Enum.InfoType.Product)
			end)
			if ok and info and info.PriceInRobux then
				robux.Text = `\u{E002} {info.PriceInRobux}`
			end
		end)
	end
	local luckRows: {Front.Row} = {}
	for _, key in {"luck2","luck4"} do
		local item = (Items.Products :: any)[key]
		local row = Front.card({id=key,name=item.name,about=item.about,icon=item.icon,tier="Boost"},list)
		row.stock("Better race eggs",Front.In)
		row.price("OPEN",Front.Green)
		row.buy.Activated:Connect(function() Panels.show("Luck") end)
		table.insert(luckRows,row)
	end
	local rows: { [string]: Front.Row } = {}
	for _, goods in { Stock.Daily, Stock.Rare, Stock.Prizes } do
		for _, good in goods do
			local row = Front.card({ id = good.id, name = good.name, about = good.about, icon = good.icon, tier = good.tier }, list)
			row.buy.Activated:Connect(function()
				Ask:FireServer("coin", good.id)
			end)
			rows[good.id] = row
		end
	end
	local skins = Front.card({ id = "BaseSkins", name = "Base Skins", about = "New looks for your base", icon = "skin_gold", tier = "Legendary" }, list)
	skins.stock("Always in Stock", Front.In)
	skins.price("OPEN", Front.Green)
	skins.buy.Activated:Connect(function()
		Panels.show("Skins")
	end)

	local function draw(state: State.State)
		local today = Stock.day(Workspace:GetServerTimeNow())
		money.Text = `${Economy.short(state.money)}`
		local y = 4
		local function put(row: Front.Row)
			row.place(y)
			y += Front.Step
		end
		local function deal(good: Stock.Good, wait: number)
			local row = rows[good.id]
			local bought = if state.stock.day == today then state.stock.bought[good.id] or 0 else 0
			local count = if wait > 0 then 0 else good.aDay - bought
			local price = Stock.price(good, state.peak)
			put(row)
			if state.trails[good.id] then
				row.stock("YOURS", Front.In)
				row.price(if state.trail == good.id then "Take Off" else "Put On", Front.Green)
			elseif good.skin and state.skins[good.skin] then
				row.stock("YOURS", Front.In)
				row.price(if state.skin == good.skin then "In Use" else "Use", if state.skin == good.skin then Front.Silver else Front.Green)
			elseif count <= 0 then
				row.stock(if wait > 1 then `Back in {wait} days` elseif wait == 1 then "Back tomorrow" else "NO STOCK", Front.Out)
				row.price("No Stock", Front.Silver)
			else
				row.stock(`x{count} in Stock`, Front.In)
				row.price(`${Economy.short(price)}`, if state.money >= price then Front.Green else Front.Silver, "cash")
			end
		end
		for _, boost in luckRows do put(boost) end
		for _, good in Stock.Daily do
			deal(good, 0)
		end
		put(skins)
		-- The rare ones, the one that comes next first
		for _, one in Stock.next(today) do
			deal(one.good, one.wait)
		end
		for _, good in Stock.Prizes do -- only the ones they have
			local have = state.trails[good.id] == true
			rows[good.id].box.Visible = have
			if have then
				deal(good, 0)
			end
		end
		list.CanvasSize = UDim2.fromOffset(0, y)
	end
	panel.draw = draw
	local day, shown = 0, -1
	RunService.Heartbeat:Connect(function()
		if open ~= "ItemShop" then
			return
		end
		local now = Workspace:GetServerTimeNow()
		local left = math.ceil(Stock.left(now))
		if shown ~= left then
			shown = left
			timer(string.format("Restock %d:%02d:%02d", left // 3600, left // 60 % 60, left % 60), left / 86400)
			if Stock.day(now) ~= day and State.now then
				day = Stock.day(now)
				draw(State.now)
			end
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
	Ui.text("StrengthWords","Strength",UDim2.fromOffset(8,76),UDim2.fromOffset(220,52),28,panel.body).TextXAlignment = Enum.TextXAlignment.Left
	Ui.button("Strength","OPEN",UDim2.new(1,-6,0,80),UDim2.fromOffset(94,44),Vector2.new(1,0),Ui.Orange,panel.body,23).Activated:Connect(function()
		Hud.onButton.Strength()
	end)
	Ui.text("PrizesWords", "7-Day Prizes", UDim2.fromOffset(8, 144), UDim2.fromOffset(220, 52), 28, panel.body).TextXAlignment = Enum.TextXAlignment.Left
	Ui.button("Prizes", "OPEN", UDim2.new(1, -6, 0, 148), UDim2.fromOffset(94, 44), Vector2.new(1, 0), Ui.Green, panel.body, 23).Activated:Connect(function()
		Panels.show("Prizes")
	end)
end

local function buildPlot()
	local panel=window("Plot","",440,420,Ui.Orange)
	local head=themed(panel,"Active",rgb(209,154,93))
	panel.frame.AnchorPoint=Vector2.new(1,.5)
	panel.frame.Position=UDim2.new(1,-112,.5,0)
	local summary=head:FindFirstChild("Label") :: TextLabel
	summary.Size=at(151,58)
	local more=btn(head,"+1 EQUIP",169,10,198,42,Ui.Red,21)
	local price=more:FindFirstChild("Words") :: TextLabel
	more.Activated:Connect(function()
		local state=State.now
		if state and Config.BasePrices[state.baseLevel+1] then Ask:FireServer("expandPlot",state.baseLevel) end
	end)
	local list=scroll(panel.body,0,6,404,302,0)
	btn(panel.body,"Unequip All",3,318,161,42,Ui.Orange,19).Activated:Connect(function() Ask:FireServer("storeAll") end)
	btn(panel.body,"Equip Best",178,316,224,46,Ui.Green,27).Activated:Connect(function() Ask:FireServer("best") end)
	local last=""
	panel.draw=function(state)
		local owned=table.clone(state.items)
		local signature={tostring(state.bonus),tostring(state.baseLevel)}
		local total=0
		for _,item in owned do
			if item.slot then total+=1 end
			table.insert(signature,`{item.id}/{item.slot}/{item.level}/{item.kind}/{item.pays}`)
		end
		summary.Text=`{total}/{Economy.slots(state.baseLevel)} Active`
		local cost=Config.BasePrices[state.baseLevel+1]
		price.Text=if cost then `+1 EQUIP [${Economy.short(cost)}]` else "MAX EQUIPPED"
		local stamp=table.concat(signature,";")
		if stamp==last then return end
		last=stamp
		local pos=list.CanvasPosition
		clear(list)
		table.sort(owned,function(a,b)
			if (a.slot~=nil)~=(b.slot~=nil) then return a.slot~=nil end
			return a.id<b.id
		end)
		if #owned==0 then label(list,"Hatch an egg to meet your first brainrot!",6,6,376,92,19) end
		list.CanvasSize=at(0,#owned*100+6)
		for i,item in owned do
			local info=Brainrots.ById[item.kind]
			local row=box(list,5,5+(i-1)*100,382,90,rgb(49,48,59))
			Ui.model(item.kind,at(0,4),at(79,82),row)
			local rate=item.pays or Economy.earns(item.kind,item.level)
			label(row,info.name,80,8,169,34,21,Ui.Yellow)
			label(row,`(${Economy.rate(rate*state.bonus)}/s)`,80,44,169,32,21,Ui.Yellow)
			local manual=item.slot and not info.best
			local equip=btn(row,if item.slot then "Unequip" else "Equip",255,if manual then 7 else 23,119,42,if item.slot then Ui.Red else Ui.Green,20)
			equip.Activated:Connect(function() Ask:FireServer("place",item.id) end)
			if manual then
				btn(row,`Lv {item.level} ↑ ${Economy.short(Economy.levelPrice(item.kind,item.level))}`,255,55,119,28,Ui.Orange,14).Activated:Connect(function()
					Ask:FireServer("level",item.slot,item.id)
				end)
			end
		end
		list.CanvasPosition=pos
	end
	Hud.onButton.Plot=function() toggle("Plot") end
end

local function buildEggBag()
	local panel = window("EggBag","",450,374,Ui.Orange)
	local head = themed(panel,"Growing Eggs",rgb(201,145,88))
	panel.frame.AnchorPoint=Vector2.new(1,.5)
	panel.frame.Position=UDim2.new(1,-112,.5,0)
	btn(panel.frame,">",-49,169,43,57,Ui.Red,27).Activated:Connect(Panels.close)
	local title = head:FindFirstChild("Label") :: TextLabel
	title.Size = at(228,59)
	local grow = btn(head,"Grow All",247,10,134,42,Ui.Yellow,24)
	local body = panel.body
	local rows = scroll(body,0,6,414,270,0)
	local hint = label(body,"",0,283,414,36,17,Ui.Yellow)
	local last = ""
	local clocks = {}
	local function update()
		local now = Workspace:GetServerTimeNow()
		local count = 0
		for _,entry in clocks do
			local left = math.max(0,math.ceil(entry.ready-now))
			local active = left==0 and not entry.locked
			if active then count += 1 end
			entry.timer.Text = if left>=3600 then `{left//3600}h {(left//60)%60}m` elseif left>=60 then `{left//60}m {left%60}s` elseif left>0 then `{left}s` elseif entry.locked then "Locked" else "Ready!"
			entry.play.BackgroundColor3 = if active then lime else Ui.Grey
		end
		grow.BackgroundColor3 = if count>0 then Ui.Yellow else Ui.Grey
	end
	grow.Activated:Connect(function()
		for _,entry in clocks do
			if not entry.locked and entry.ready<=Workspace:GetServerTimeNow() then
				Panels.close()
				Ask:FireServer("openEgg",0)
				return
			end
		end
		Hud.toast("Grow All hatches ready, unlocked eggs.","info")
	end)
	panel.draw = function(state)
		hint.Text = if #state.holding>0 then `{#state.holding} in your inventory. Tap one to hold it!` elseif state.instantUsed<10 then `{10-state.instantUsed} instant eggs left • Grow All opens ready eggs` else "Timers run offline • Grow All opens ready eggs"
		local parts = {}
		for _,egg in state.shells do table.insert(parts,`{egg.id}/{egg.locked}`) end
		local key = "eggs"..table.concat(parts,";")
		if key==last then return end
		last = key
		clear(rows)
		table.clear(clocks)
		rows.CanvasSize = at(0,#state.shells*83+8)
		if #state.shells==0 then label(rows,"Bring home a mystery egg to grow it!",4,90,394,60,21) end
		for i,egg in state.shells do
			local row = box(rows,5,5+(i-1)*83,391,74,ink)
			local art = if egg.rarity=="Fantastic" then "goldx_egg" elseif egg.rarity=="Secret" then "silvr_egg" else ({"shell_egg","shell_star","shell_diamond"})[1+egg.id%3]
			Ui.model(art,at(3,4),at(68,66),row)
			label(row,egg.rarity.." Mystery Egg",68,4,201,22,16,Brainrots.RarityById[egg.rarity].color)
			local timer = label(box(row,74,31,192,36,Ui.Ink),"",0,0,192,36,24)
			local play = btn(row,"Open",274,16,52,44,lime,16)
			local lock = btn(row,if egg.locked then "Unlock" else "Lock",330,16,56,44,if egg.locked then Ui.Orange else Ui.Grey,14)
			table.insert(clocks,{ready=egg.ready,timer=timer,play=play,locked=egg.locked})
			lock.Activated:Connect(function() Ask:FireServer("lockEgg",egg.id) end)
			play.Activated:Connect(function()
				if egg.locked then Hud.toast("Unlock this egg first.","info") return end
				if egg.ready>Workspace:GetServerTimeNow() then Hud.toast("Still growing!","info") return end
				Panels.close()
				Ask:FireServer("openEgg",egg.id)
			end)
		end
		update()
	end
	local goals = window("Goals","GOALS",570,368,Ui.Purple)
	local text = Ui.fit(Ui.text("Goal","",UDim2.fromOffset(0,3),UDim2.new(1,0,0,52),26,goals.body,Ui.Yellow),26)
	local dailyLine = Ui.fit(Ui.text("Daily","",UDim2.fromOffset(0,65),UDim2.new(1,0,0,40),22,goals.body),22)
	local bonus = Ui.fit(Ui.text("Friends","",UDim2.fromOffset(0,110),UDim2.new(1,0,0,36),20,goals.body,Ui.Money),20)
	Ui.button("Prizes","7-DAY PRIZES",UDim2.fromOffset(6,175),UDim2.fromOffset(248,62),Vector2.zero,Ui.Green,goals.body,23).Activated:Connect(function() Panels.show("Prizes") end)
	Ui.button("Strength","STRENGTH",UDim2.fromOffset(272,175),UDim2.fromOffset(248,62),Vector2.zero,Ui.Orange,goals.body,23).Activated:Connect(function() Hud.onButton.Strength() end)
	Hud.onButton.Goals = function() toggle("Goals") end
	Hud.onButton.EggBag = function() toggle("EggBag") end
	task.spawn(function()
		while goals.frame.Parent do
			task.wait(.2)
			if open=="EggBag" then update() end
			local state = State.now
			if not state or open~="Goals" then continue end
			local daily = if state.dailyDate==Days.today(Workspace:GetServerTimeNow()) then state.dailyEggs else 0
			if state.journey==0 then text.Text = "1/3   Bring home a race egg   +$25K"
			elseif state.journey==1 then text.Text = "2/3   Upgrade Speed   +$75K"
			elseif state.journey==2 then text.Text = `3/3   Bring home {math.min(5,state.instantUsed)}/5 eggs   +$150K`
			else text.Text = "All 3 starter goals complete!" end
			dailyLine.Text = if daily<3 then `Daily • Bring home {daily}/3 eggs for a helmet` else "Daily complete! New goal tomorrow"
			bonus.Text = `Friend boost +{math.floor(state.friendBoost*100+.5)}%  •  Strength {Economy.short(Economy.might(state.strength))}`
		end
	end)
end

local function buildSale()
	local lime = Color3.fromRGB(111,228,28)
	local dark = Color3.fromRGB(30,31,44)
	local panel = window("SellShop","SELL BRAINROTS",920,592,lime)
	local body = panel.body
	Ui.box("Backdrop",UDim2.fromOffset(-10,0),UDim2.new(1,20,1,6),Vector2.zero,dark,body,9)
	local list = grid("Stored",UDim2.fromOffset(181,8),UDim2.new(1,-184,1,-100),158,body)
	local empty = Ui.fit(Ui.text("Empty","Unequip a brainrot in Plot to sell it here.",UDim2.fromOffset(185,120),UDim2.fromOffset(670,80),23,body),23)
	local function action(label:string,y:number,color:Color3)
		return Ui.button(label,label,UDim2.fromOffset(6,y),UDim2.fromOffset(158,46),Vector2.zero,color,body,20)
	end
	Ui.text("Sort","Sort by",UDim2.fromOffset(0,14),UDim2.fromOffset(170,30),23,body)
	local weight = action("Weight",56,Ui.Cell)
	local value = action("Value",113,lime)
	local all = action("Select All",183,Ui.Green)
	local plot = action("Unequip",260,Ui.Orange)
	local eggs = action("Eggs",318,Ui.Blue)
	Ui.fit(Ui.text("Help","Only stored brainrots can be sold.",UDim2.fromOffset(7,373),UDim2.fromOffset(155,56),16,body,Ui.Yellow),16)
	local total = Ui.fit(Ui.text("Total","",UDim2.new(0,8,1,-74),UDim2.fromOffset(596,66),27,body,Ui.Money),27)
	local sell = Ui.button("Sell","Sell",UDim2.new(1,-12,1,-12),UDim2.fromOffset(238,56),Vector2.new(1,1),Ui.Grey,body,24)
	local selected: {[number]:boolean} = {}
	local cards = {}
	local byWeight, last, confirm, quote = false,"",false,0
	local ids = {}
	local function update()
		quote = 0
		table.clear(ids)
		for _,row in cards do
			local on = selected[row.id]
			row.box.BackgroundColor3 = if on then Color3.fromRGB(43,107,53) else Ui.Ink
			row.check.Visible = on==true
			if on then
				table.insert(ids,row.id)
				quote += row.price
			end
		end
		total.Text = `{#ids} selected    •    Total value   ${Economy.short(quote)}`
		sell.BackgroundColor3 = if #ids==0 then Ui.Grey elseif confirm then Ui.Red else lime
		Ui.say(sell,if confirm then "Confirm sale?" else "Sell")
		Ui.say(all,if #ids>0 and #ids==#cards then "Clear All" else "Select All")
	end
	local function draw(state: State.State)
		local items, stamp = {}, {tostring(byWeight),tostring(state.bonus)}
		for _,item in state.items do
			local kind = Brainrots.ById[item.kind]
			if item.slot or kind.limited or kind.bound then continue end
			local pay = item.pays or Economy.earns(item.kind,item.level)
			table.insert(items,{id=item.id,kind=item.kind,pay=pay,kg=Economy.kilos({item.kind})})
			table.insert(stamp,`{item.id}-{item.kind}-{pay}`)
		end
		local key = table.concat(stamp,"/")
		if key==last then return end
		last,confirm = key,false
		table.clear(cards)
		clear(list)
		empty.Visible = #items==0
		weight.BackgroundColor3 = if byWeight then lime else Ui.Cell
		value.BackgroundColor3 = if byWeight then Ui.Cell else lime
		table.sort(items,function(a,b)
			local x,y = if byWeight then a.kg else a.pay, if byWeight then b.kg else b.pay
			return if x==y then a.id<b.id else x>y
		end)
		for i,item in items do
			local price = math.floor(item.pay*Config.SellSeconds)
			local box = Ui.button("Card","",UDim2.new(),UDim2.fromOffset(158,194),Vector2.zero,Ui.Ink,list)
			box.LayoutOrder = i
			Ui.model(item.kind,UDim2.fromOffset(9,25),UDim2.fromOffset(140,100),box)
			local function line(str:string,y:number,color:Color3)
				return Ui.fit(Ui.text("Line",str,UDim2.fromOffset(4,y),UDim2.fromOffset(150,22),18,box,color),18)
			end
			line(`{Economy.short(item.kg)} kg`,3,Ui.White)
			line(Brainrots.ById[item.kind].name,123,Ui.White)
			line(`${Economy.rate(item.pay*state.bonus)}/s`,146,Ui.Money)
			line(`${Economy.short(price)}`,170,Ui.Yellow)
			local check = Ui.text("Chosen","✓",UDim2.fromOffset(120,24),UDim2.fromOffset(34,32),28,box,Ui.Money)
			table.insert(cards,{id=item.id,box=box,price=price,check=check})
			box.Activated:Connect(function()
				confirm = false
				selected[item.id] = not selected[item.id]
				update()
			end)
		end
		update()
	end
	panel.draw = draw
	panel.frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if not panel.frame.Visible then
			table.clear(selected)
			confirm = false
			update()
		end
	end)
	weight.Activated:Connect(function() byWeight = true if State.now then draw(State.now) end end)
	value.Activated:Connect(function() byWeight = false if State.now then draw(State.now) end end)
	all.Activated:Connect(function()
		confirm = false
		local on = #ids<#cards
		for _,row in cards do selected[row.id] = on end
		update()
	end)
	plot.Activated:Connect(function() Panels.show("Plot") end)
	eggs.Activated:Connect(function() Panels.show("EggBag") end)
	sell.Activated:Connect(function()
		if #ids==0 then return end
		if not confirm then confirm = true update() return end
		Ask:FireServer("sell",table.clone(ids),quote)
		confirm = false
		table.clear(selected)
		update()
	end)
end

function Panels.start()
	buildSale()
	buildEggBag()
	buildPlot()
	buildIndex()
	buildAuras()
	buildRebirth()

	buildUpgrades()
	-- Everything for Robux
	buildFeatured()
	buildStore(false)
	buildStore(true)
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
	for _, name in { "Rebirth", "Index" } do
		Hud.onButton[name] = function()
			toggle(name)
		end
	end
	for _, button in { "Speed", "Strength", "Upgrades" } do
		Hud.onButton[button] = function()
			Ask:FireServer("go","Upgrades")
			Panels.show("Upgrades")
		end
	end
	State.watch(function(state)
		if open then
			if Runner.racing and open=="Upgrades" then Panels.close() return end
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
	local shops: { [string]: string } = { Upgrades = "Upgrades", ItemShop = "Item shop", SellShop = "Sell brainrots" }
	local function panelOf(name: string): string -- you sell in MY BRAINROTS
		return name
	end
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
		prompt.MaxActivationDistance = if name=="Upgrades" then 9 else 14
		prompt.RequiresLineOfSight = false
		prompt.PromptShown:Connect(function()
			Hud.offer(prompt, if name=="Upgrades" then "HOLD TO\nUPGRADE" elseif name == "SellShop" then "HOLD TO\nSELL" else "HOLD TO\nSHOP")
		end)
		prompt.PromptHidden:Connect(function()
			Hud.offer(nil)
		end)
		prompt.Triggered:Connect(function()
			Panels.show(panelOf(name))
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
			prompts[name].Enabled = open ~= panelOf(name) and not Runner.racing
			if root and not Runner.racing then
				local gap = root.Position - zone.Position
				if gap.X * gap.X + gap.Z * gap.Z < SHOP_REACH ^ 2 and math.abs(gap.Y) < zone.Size.Y then
					now = name
				end
			end
		end
		if now ~= inside then
			if inside and open == panelOf(inside) then
				Panels.close()
			end
			inside = now
		end
	end)
end

return Panels
