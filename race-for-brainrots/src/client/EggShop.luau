--!strict
-- The window of the Jingle Egg, laid out like Barath's picture: the egg on the left, the six animals
-- with their chances getting bigger to the right, ODDS in the corner, and four buttons under it.
-- Also shows what came out, and draws the egg that stands in the safe zone.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Items = require(Shared:WaitForChild("Items"))
local Looks = require(Shared:WaitForChild("Looks"))
local Hud = require(script.Parent.Hud)
local Panels = require(script.Parent.Panels)
local Rig = require(script.Parent.Rig)
local Runner = require(script.Parent.Runner)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ask = Remotes:WaitForChild("Ask") :: RemoteEvent
local WIDE, TALL = 1000, 394
local INK, ZERO, MIDDLE = Color3.fromRGB(14, 14, 26), Vector2.zero, Vector2.new(0.5, 0.5)
local GOLD = ColorSequence.new(Color3.fromRGB(255, 226, 112), Color3.fromRGB(240, 160, 50))
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(226, 60, 246)), ColorSequenceKeypoint.new(0.2, Color3.fromRGB(246, 92, 60)), ColorSequenceKeypoint.new(0.36, Color3.fromRGB(255, 226, 70)),
	ColorSequenceKeypoint.new(0.52, Color3.fromRGB(90, 236, 110)), ColorSequenceKeypoint.new(0.68, Color3.fromRGB(70, 200, 255)), ColorSequenceKeypoint.new(0.84, Color3.fromRGB(70, 70, 246)), ColorSequenceKeypoint.new(1, Color3.fromRGB(226, 60, 246)),
})
-- x, y, wide and tall of the six cards
local CARDS = { { 277, 166, 86, 116 }, { 367, 152, 98, 130 }, { 470, 140, 109, 142 }, { 583, 126, 120, 156 }, { 707, 114, 131, 168 }, { 842, 100, 145, 183 } }

local EggShop = {}

local function shade(what: Instance, colors: ColorSequence, turn: number)
	local old = what:FindFirstChildOfClass("UIGradient") -- only one of them counts
	if old then
		old:Destroy()
	end
	local new = Instance.new("UIGradient")
	new.Color, new.Rotation = colors, turn
	new.Parent = what
end
local function blob(name: string, x: number, y: number, w: number, h: number, color: Color3, clear: number, parent: Instance, round: number?, turn: number?): Frame
	local new = Ui.group(name, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), MIDDLE, parent)
	new.BackgroundColor3, new.BackgroundTransparency, new.Rotation = color, clear, turn or 0
	Ui.round(new, round or math.ceil(math.max(w, h)))
	return new
end

-- The night behind it: a big moon, stars, and lanterns hanging from a branch
local function night(parent: Instance)
	blob("Halo", 509, 122, 300, 300, Color3.fromRGB(150, 130, 255), 0.72, parent)
	blob("Moon", 509, 122, 212, 212, Color3.fromRGB(255, 250, 214), 0, parent)
	blob("Crater", 470, 90, 40, 34, Color3.fromRGB(246, 236, 186), 0, parent)
	blob("Crater", 552, 150, 54, 46, Color3.fromRGB(246, 236, 186), 0, parent)
	for i, star in { { 330, 40 }, { 385, 128 }, { 676, 56 }, { 740, 24 }, { 832, 82 }, { 300, 96 }, { 640, 100 }, { 28, 120 }, { 262, 60 } } do
		blob("Star", star[1], star[2], 4 + i % 3 * 2, 4 + i % 3 * 2, Color3.fromRGB(255, 240, 160), 0.1, parent)
	end
	for i, cloud in { { 30, 236, 90 }, { 74, 250, 80 }, { 236, 246, 70 }, { 980, 240, 60 } } do
		blob("Cloud", cloud[1], cloud[2], cloud[3], 30 + i % 2 * 8, Color3.fromRGB(150, 110, 240), 0.45, parent)
	end
	local BARK, LEAF = Color3.fromRGB(104, 58, 40), { Color3.fromRGB(70, 176, 70), Color3.fromRGB(46, 138, 62) }
	for _, side in { { 16, 1 }, { 984, -1 } } do
		for i = 0, 4 do
			blob("Branch", side[1] + side[2] * i * 58, 8 + i % 2 * 7, 70, 11, BARK, 0, parent, 6, side[2] * (if i % 2 == 0 then 10 else -10))
			for k = 0, 1 do
				blob("Leaf", side[1] + side[2] * (i * 58 + k * 26 - 10), 20 + (i + k) % 2 * 10, 34, 18, LEAF[1 + (i + k) % 2], 0, parent, 10, side[2] * (30 + k * 50))
			end
		end
	end
	for _, at in { { 86, 60, 1.25 }, { 290, 46, 0.85 }, { 748, 48, 1 }, { 930, 74, 1.15 } } do
		local s = at[3]
		blob("Rope", at[1], at[2] - 32 * s, 3, 30 * s, BARK, 0, parent, 1)
		blob("Glow", at[1], at[2], 84 * s, 84 * s, Color3.fromRGB(255, 190, 70), 0.78, parent)
		blob("Lamp", at[1], at[2], 34 * s, 40 * s, Color3.fromRGB(255, 214, 96), 0, parent, 10)
		for _, x in { -9, 9 } do
			blob("Bar", at[1] + x * s, at[2], 3 * s, 38 * s, Color3.fromRGB(176, 104, 34), 0, parent, 1)
		end
		blob("Roof", at[1], at[2] - 21 * s, 40 * s, 9 * s, Color3.fromRGB(196, 122, 40), 0, parent, 4)
		blob("Foot", at[1], at[2] + 21 * s, 36 * s, 8 * s, Color3.fromRGB(196, 122, 40), 0, parent, 4)
	end
end

local function line(what: GuiObject, thick: number)
	local edge = what:FindFirstChildOfClass("UIStroke")
	if edge then
		edge.Thickness, edge.Color = thick, INK
	end
end

function EggShop.start()
	local panel = Panels.window("Eggs", "", WIDE - 6, TALL - 24, Color3.fromRGB(40, 30, 190))
	panel.studs = nil -- it has its own picture
	local frame = panel.frame
	for _, old in frame:GetChildren() do
		if old:IsA("GuiObject") and old.Name ~= "Close" and old ~= panel.body then
			old:Destroy()
		end
	end
	frame.Size = UDim2.fromOffset(WIDE, TALL)
	frame.BackgroundColor3 = Ui.White
	shade(frame, ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(16, 20, 122)), ColorSequenceKeypoint.new(0.55, Color3.fromRGB(38, 40, 214)), ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 44, 240)) }), 90)
	local close = frame:FindFirstChild("Close") :: TextButton
	close.ZIndex = 6
	local sky = Instance.new("CanvasGroup") -- cuts the branches off at the round corners
	sky.Name = "Night"
	sky.Size, sky.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	Ui.round(sky, 22)
	sky.Parent = frame
	night(sky)
	local body = panel.body
	body.Position, body.Size = UDim2.new(), UDim2.fromScale(1, 1)
	body.ZIndex = 2

	local shop = Ui.group("Shop", UDim2.new(), UDim2.fromScale(1, 1), ZERO, body)
	Ui.model("jingleegg", UDim2.fromOffset(8, 14), UDim2.fromOffset(268, 268), shop, false, 1)
	local title = Ui.text("Title", string.upper(Eggs.Name), UDim2.fromOffset(276, 12), UDim2.fromOffset(300, 66), 50, shop)
	title.TextXAlignment = Enum.TextXAlignment.Left
	Ui.fit(title, 50)
	shade(title, GOLD, 90)
	line(title, 5)
	local views: { Rig.Rig } = {}
	for i, one in Eggs.List do
		local at = CARDS[i]
		local card = Ui.box(one.id, UDim2.fromOffset(at[1], at[2]), UDim2.fromOffset(at[3], at[4]), ZERO, Color3.fromRGB(126, 124, 232), shop, 14)
		line(card, 4)
		if i == #Eggs.List then
			card.BackgroundColor3 = Ui.White
			shade(card, RAINBOW, 35)
		end
		local _, rig = Ui.model(one.id, UDim2.fromScale(-0.13, -0.04), UDim2.fromScale(1.26, 1.06), card, false, at[3] / at[4])
		table.insert(views, rig)
		local best = Ui.box("Best", UDim2.new(0.5, 0, 0, 2), UDim2.new(1, -8, 0, 20 + i * 1.6), MIDDLE, Color3.fromRGB(38, 36, 48), card, 9);
		(best:FindFirstChildOfClass("UIStroke") :: UIStroke):Destroy()
		Ui.icon("cash1", UDim2.new(0, 2, 0.5, -9), UDim2.fromOffset(18, 18), best)
		Ui.fit(Ui.text("Words", `Best +{math.floor((Eggs.Best - 1) * 100 + 0.5)}%`, UDim2.fromOffset(if i == 1 then 20 else 24, 0), UDim2.new(1, if i == 1 then -20 else -27, 1, 0), 9 + i, best), 9 + i)
		local chance = Ui.text("Chance", `{one.chance}%`, UDim2.new(0, 0, 1, -40), UDim2.new(1, -7, 0, 38), 25 + i, card)
		chance.TextXAlignment = Enum.TextXAlignment.Right
		if i >= 5 then
			shade(chance, GOLD, 90)
		end
	end

	-- ODDS: the same chances with the names, in plain words
	local odds = Ui.button("Odds", "ODDS", UDim2.fromOffset(823, 9), UDim2.fromOffset(168, 56), ZERO, Color3.fromRGB(62, 60, 76), body, 27)
	line(odds, 4)
	local list = Ui.box("OddsList", UDim2.fromOffset(300, 14), UDim2.fromOffset(510, 270), ZERO, Color3.fromRGB(34, 32, 60), body, 16)
	list.Visible, list.ZIndex = false, 5
	Ui.text("Heading", "Chances for every single egg", UDim2.fromOffset(10, 6), UDim2.new(1, -20, 0, 32), 23, list, Ui.Yellow)
	for i, one in Eggs.List do
		local name = Ui.text(one.id, `{one.name} ({one.rarity})`, UDim2.fromOffset(20, 8 + i * 32), UDim2.fromOffset(380, 30), 20, list, Brainrots.RarityById[one.rarity].color)
		name.TextXAlignment = Enum.TextXAlignment.Left
		Ui.fit(name, 20)
		Ui.text("Chance", `{one.chance}%`, UDim2.fromOffset(410, 8 + i * 32), UDim2.fromOffset(84, 30), 22, list)
	end
	Ui.fit(Ui.text("Rule", "Each earns 10% more than your best other brainrot. They can't be traded.", UDim2.fromOffset(12, 236), UDim2.new(1, -24, 0, 28), 16, list), 16)
	odds.Activated:Connect(function()
		list.Visible = not list.Visible
	end)

	-- The four buttons
	local single = Items.Products.eggs1
	local draws: { () -> () } = {}
	for i, key in Eggs.Packs do
		local item = (Items.Products :: any)[key]
		local buy = Ui.button(key, "", UDim2.fromOffset(({ 26, 266, 507, 748 })[i], 302), UDim2.fromOffset(({ 232, 233, 232, 244 })[i], 75), ZERO, Ui.White, shop, 30)
		line(buy, 4)
		Ui.round(buy, 14)
		if i == 1 then
			shade(buy, RAINBOW, 20)
		else
			shade(buy, ColorSequence.new(Color3.fromRGB(190, 250, 96), Color3.fromRGB(94, 206, 66)), 90)
		end
		local price = Ui.text("Price", "", UDim2.fromOffset(4, 6), UDim2.new(1, -8, 0, 46), 36, buy)
		line(price, 4)
		Ui.text("Many", if item.eggs == 1 then "1 Egg" else `{item.eggs} Eggs`, UDim2.new(0, 0, 1, -18), UDim2.new(1, 0, 0, 32), 23, buy)
		local cost = item.robux
		local was: TextLabel? = nil
		if i == 1 then -- what they would cost one by one
			was = Ui.text("Was", "", UDim2.new(0.5, -60, 0, -20), UDim2.fromOffset(120, 24), 19, buy, Color3.fromRGB(255, 92, 92))
			blob("Strike", 60, 13, 88, 3, Color3.fromRGB(255, 92, 92), 0, was :: TextLabel, 1)
		end
		local function comma(number: number): string
			return (string.gsub(string.gsub(string.reverse(tostring(number)), "(%d%d%d)", "%1,"):reverse(), "^,", ""))
		end
		table.insert(draws, function()
			local state = State.now
			local may = item.id == 0 or (state ~= nil and state.maySpin)
			price.Text = if may then `\u{E002} {comma(cost)}` else "NOT SOLD HERE"
			price.TextSize = if may then 36 else 22
			if was then
				was.Text = `\u{E002} {comma(single.robux * item.eggs)}`
			end
		end)
		buy.Activated:Connect(function()
			Ask:FireServer("buy", key)
		end)
		if item.id ~= 0 then
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(item.id, Enum.InfoType.Product)
				end)
				if ok and info and info.PriceInRobux then
					cost = info.PriceInRobux
					if i == 1 and cost >= single.robux * item.eggs and was then
						was.Visible = false -- no pretend discount
					end
					for _, act in draws do
						act()
					end
				end
			end)
		end
	end

	-- What came out of them
	local won = Ui.group("Won", UDim2.new(), UDim2.fromScale(1, 1), ZERO, body)
	won.Visible = false
	local heading = Ui.text("Title", "YOU GOT", UDim2.fromOffset(0, 14), UDim2.new(1, 0, 0, 60), 48, won)
	line(heading, 5)
	shade(heading, GOLD, 90)
	local row = Ui.group("Row", UDim2.fromScale(0.5, 0.52), UDim2.fromOffset(960, 200), MIDDLE, won)
	local flow = Instance.new("UIListLayout")
	flow.FillDirection, flow.HorizontalAlignment, flow.VerticalAlignment = Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center
	flow.Padding, flow.SortOrder = UDim.new(0, 12), Enum.SortOrder.LayoutOrder
	flow.Parent = row
	local fine = Ui.button("Fine", "NICE!", UDim2.new(0.5, 0, 1, -18), UDim2.fromOffset(240, 62), Vector2.new(0.5, 1), Ui.Green, won, 32)
	local function back()
		won.Visible, shop.Visible, odds.Visible, list.Visible = false, true, true, false
	end
	fine.Activated:Connect(back)
	local round = 0
	local function show(kinds: { string })
		if Runner.racing then
			Hud.toast(`{#kinds} new {if #kinds == 1 then "animal is" else "animals are"} in your base!`, "good")
			return
		end
		round += 1
		local mine = round
		Panels.show("Eggs")
		shop.Visible, odds.Visible, list.Visible, won.Visible = false, false, false, true
		for _, old in row:GetChildren() do
			if old:IsA("GuiObject") then
				old:Destroy()
			end
		end
		local many: { [string]: number } = {}
		for _, kind in kinds do
			many[kind] = (many[kind] or 0) + 1
		end
		task.spawn(function()
			for i, one in Eggs.List do -- the rarest comes last
				local count = many[one.id]
				if count then
					task.wait(0.35)
					if mine ~= round or not won.Visible then
						return
					end
					local card = Panels.cell(one.id, i, row, one.rarity)
					card.Size = UDim2.fromOffset(148, 184)
					if count > 1 then
						Ui.text("Count", `x{count}`, UDim2.new(1, -66, 0, 2), UDim2.fromOffset(62, 34), 28, card, Ui.Yellow)
					end
					Ui.bounce(card)
					Sounds.play(if i >= 5 then "Win" else "Pop")
				end
			end
		end)
	end;
	(Remotes:WaitForChild("Race") :: RemoteEvent).OnClientEvent:Connect(function(what: string, kinds: any)
		if what == "eggs" then
			show(kinds)
		end
	end)
	local wasOpen = false
	panel.draw = function()
		for _, act in draws do
			act()
		end
	end

	-- The egg in the safe zone, and walking away from it closes the window
	local stand = Workspace:WaitForChild("Map"):WaitForChild("LuckyEgg"):WaitForChild("Stand") :: BasePart
	local egg = Rig.new(Looks.get("jingleegg"), Workspace, 1.75)
	egg.folder.Name = "JingleEgg"
	local place = stand.CFrame * CFrame.new(0, 2, 0) * CFrame.Angles(0, math.pi, 0)
	Rig.pose(egg, place, {})
	RunService.Heartbeat:Connect(function()
		local open = Panels.opened() == "Eggs"
		if wasOpen and not open then
			back()
		end
		wasOpen = open
		local root = Runner.body()
		local far = if root then (root.Position - stand.Position).Magnitude else 999
		if open and (Runner.racing or (far > 34 and not won.Visible)) then
			Panels.close()
		end
		local time = os.clock()
		if far < 150 then
			local flap = math.sin(time * 2.4) * 0.14
			Rig.pose(egg, place * CFrame.new(0, 0.25 + math.sin(time * 1.6) * 0.25, 0), { armL = CFrame.Angles(0, 0, -flap), armR = CFrame.Angles(0, 0, flap) })
		end
		if open and shop.Visible then
			for i, rig in views do
				Rig.pose(rig, CFrame.Angles(0, math.sin(time * 1.1 + i) * 0.16, 0), {})
			end
		end
	end)
end

return EggShop
