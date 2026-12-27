--!strict
-- Aura Crates: shrine chests in the shop. Every chance is shown before you open one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Items = require(Shared:WaitForChild("Items"))
local Lettering = require(Shared:WaitForChild("Lettering"))
local Pets = require(Shared:WaitForChild("Pets"))
local Prizes = require(Shared:WaitForChild("Prizes"))
local Stats = require(Shared:WaitForChild("Stats"))
local Icons = require(script.Parent.Icons)
local Panels = require(script.Parent.Panels)
local Sale = require(script.Parent.Sale)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local player = game:GetService("Players").LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local crateRemote = remotes:WaitForChild("Crate") :: RemoteEvent
local buyRemote = remotes:WaitForChild("Buy") :: RemoteEvent
local WOOD, GOLD = Color3.fromRGB(96, 52, 40), Color3.fromRGB(255, 206, 96)

local OPEN_SECONDS = 1.4 -- how long the chest shakes

local Crates = {}
local looking: Prizes.Crate = Prizes.Crates[1]

-- A shrine chest: a curved roof for a lid, gold corners, and a glowing seal.
-- Returns its lid and the light inside.
local function chest(size: number, color: Color3, parent: Instance): (Frame, Frame)
	local box = Ui.frame("Chest", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(size, size), Vector2.new(0.5, 0.5), parent)
	box.BackgroundTransparency = 1
	local function part(name: string, x: number, y: number, wide: number, tall: number, tint: Color3, corner: number, into: Instance): Frame
		local new = Ui.frame(name, UDim2.fromScale(x, y), UDim2.fromScale(wide, tall), Vector2.new(0.5, 0.5), into)
		new.BackgroundColor3 = tint
		new.BackgroundTransparency = 0
		Ui.round(new, corner)
		-- lit from above
		Lettering.shade(new, { { at = 0, color = Ui.White }, { at = 1, color = Color3.new(0.7, 0.68, 0.76) } })
		return new
	end
	local glow = part("Glow", 0.5, 0.44, 0.66, 0.3, color:Lerp(Ui.White, 0.6), 30, box)
	glow.BackgroundTransparency = 1
	part("Body", 0.5, 0.7, 0.78, 0.42, WOOD, 6, box)
	part("Panel", 0.5, 0.7, 0.64, 0.3, color:Lerp(WOOD, 0.35), 4, box)
	for _, x in { 0.3, 0.7 } do -- planks and rivets
		part("Seam", x, 0.7, 0.012, 0.3, WOOD, 0, box)
	end
	for _, x in { 0.15, 0.85 } do
		part("Corner", x, 0.7, 0.08, 0.46, GOLD, 3, box)
		for _, y in { 0.53, 0.86 } do
			part("Rivet", x, y, 0.035, 0.035, WOOD, 20, box)
		end
	end
	part("Foot", 0.5, 0.92, 0.9, 0.07, WOOD:Lerp(Ui.Panel, 0.4), 3, box)
	local lid = Ui.frame("Lid", UDim2.fromScale(0.5, 0.36), UDim2.fromScale(1, 0.3), Vector2.new(0.5, 0.5), box)
	lid.BackgroundTransparency = 1
	part("Roof", 0.5, 0.66, 1, 0.36, color:Lerp(Ui.Panel, 0.35), 8, lid)
	part("Top", 0.5, 0.38, 0.72, 0.42, color:Lerp(Ui.Panel, 0.2), 8, lid)
	for i = -4, 4 do -- tiles
		part("Tile", 0.5 + i * 0.105, 0.68, 0.014, 0.3, Ui.Panel, 0, lid).BackgroundTransparency = 0.6
	end
	part("Ridge", 0.5, 0.14, 0.4, 0.16, GOLD, 4, lid)
	for side = -1, 1, 2 do
		part("Tip", 0.5 + side * 0.49, 0.5, 0.12, 0.24, GOLD, 6, lid).Rotation = side * -30
	end
	part("Seal", 0.5, 0.62, 0.22, 0.22, WOOD, 60, box)
	part("Seal", 0.5, 0.62, 0.18, 0.18, GOLD, 60, box)
	part("Seal", 0.5, 0.62, 0.08, 0.08, color:Lerp(Ui.White, 0.5), 60, box)
	return lid, glow
end

local function productOf(crate: Prizes.Crate): Items.Product?
	for _, product in Items.Products do
		if product.key == crate.product then
			return product
		end
	end
	return nil
end

-- What it costs, and why you can't open it right now, if you can't
local function price(crate: Prizes.Crate): (string, Color3, string?)
	if crate.keys then
		local have = Panels.stat("Keys")
		return if crate.keys == 1 then "1 KEY" else `{crate.keys} KEYS`, Ui.Blue, if have < crate.keys then "Missions and bosses give keys" else nil
	elseif player:GetAttribute("MayBuyRandom") ~= true then
		return "NOT IN YOUR REGION", Ui.Panel, "Island Crates are for everyone"
	elseif crate.price then
		return `{Stats.format(crate.price)} Ryo`, Ui.Gold, if Panels.stat("Cash") < crate.price then "Win aura battles to get more Ryo" else nil
	end
	local product = productOf(crate)
	if not product or not Sale.open(product.key) then
		return "NOT ON SALE YET", Ui.Panel, "Come back for this one soon"
	end
	return Sale.tag(product.key, product.robux), Panels.Robux, nil
end

-- What you have to spend on it
local function purse(crate: Prizes.Crate): string
	if crate.keys then
		local have = Panels.stat("Keys")
		return `You have {have} {if have == 1 then "key" else "keys"}`
	elseif crate.price then
		return `You have {Stats.format(Panels.stat("Cash"))} Ryo`
	end
	return "Roblox asks before you pay"
end

function Crates.canOpenFree(): boolean
	return Panels.stat("Keys") > 0
end

-- The page in the shop
function Crates.page(page: Frame)
	local column = 0
	for _, crate in Prizes.Crates do
		local product = productOf(crate)
		if product and product.id == 0 and not RunService:IsStudio() then
			continue -- hidden until it's for sale
		end
		column += 1
		local card = Panels.card(crate.id, UDim2.fromOffset(20 + (column - 1) * 197, 6), Vector2.new(186, 268), crate.color, page)
		card.picture.Size = UDim2.new(1, -12, 0, 146)
		chest(128, crate.color, card.picture)
		card.name.Position = UDim2.fromOffset(4, 156)
		card.name.TextSize = 18
		card.name.Text = string.upper(crate.name)
		card.line.Position, card.line.Size = UDim2.fromOffset(10, 178), UDim2.new(1, -20, 0, 48)
		card.line.TextWrapped = true
		card.line.Text = crate.about
		card.tag.Position, card.tag.Size, card.tag.TextSize = UDim2.fromOffset(12, 230), UDim2.new(1, -24, 0, 28), 15
		card.button.Activated:Connect(function()
			looking = crate
			Panels.open("Crate")
		end)
		Panels.onRefresh(function()
			local text, color = price(crate)
			Panels.setTag(card.tag, text, color)
		end)
	end
	local note = Ui.label("Note", UDim2.fromOffset(20, 288), UDim2.new(1, -40, 0, 40), 14, page)
	note.TextColor3 = Panels.Soft
	note.TextWrapped = true
	note.Text = "Tap a crate to see what's inside and every chance. A pet you already have becomes a spare."
end

-- A prize as a picture, name and chance, in the color of how rare it is
local function prizeCard(name: string, parent: Instance)
	local card = Ui.frame(name, UDim2.fromOffset(0, 0), UDim2.fromOffset(80, 116), Vector2.zero, parent)
	card.BackgroundColor3 = Panels.Card
	card.BackgroundTransparency = 0
	Ui.round(card, 12)
	local rim = Ui.outline(card, Panels.Rim)
	local picture = Ui.frame("Picture", UDim2.fromOffset(5, 5), UDim2.new(1, -10, 1, -50), Vector2.zero, card)
	picture.BackgroundTransparency = 0
	Ui.round(picture, 9)
	local draw = Panels.petView(picture)
	local pets = picture:FindFirstChild("View") :: ViewportFrame
	local holder, show = Icons.new(UDim2.fromScale(0.5, 0.5), 50, picture)
	local text = Ui.label("Text", UDim2.new(0, 2, 1, -44), UDim2.new(1, -4, 0, 18), 13, card)
	local chance = Ui.label("Chance", UDim2.new(0.5, -30, 1, -24), UDim2.fromOffset(60, 19), 14, card)
	chance.BackgroundTransparency = 0
	Ui.round(chance, 10)
	return function(crate: Prizes.Crate, prize: Prizes.Prize, position: UDim2, wide: number)
		card.Position, card.Size = position, UDim2.fromOffset(wide, 116)
		local pet = prize.pet and Pets.find(prize.pet)
		local color = if pet then Pets.Rarities[pet.rarity] else crate.color:Lerp(Ui.White, 0.35)
		rim.Color = color
		picture.BackgroundColor3 = (if pet then pet.accent else crate.color):Lerp(Ui.Panel, 0.55)
		pets.Visible, holder.Visible = pet ~= nil, pet == nil
		if pet then
			draw(pet, 1)
		else
			show(Icons.prize(prize))
		end
		text.Text = if pet then pet.name else Prizes.name(prize)
		chance.Text = Prizes.chance(crate.prizes, prize)
		chance.BackgroundColor3 = color
		chance.TextColor3 = Ui.Panel
	end,
		card
end

-- One crate: the chest itself, and every prize as a card with its chance
local function buildCrate(gui: Instance)
	local frame = Panels.new("Crate", "CRATE INFO", 720, 452, gui)
	local left = Ui.frame("Left", UDim2.fromOffset(18, 62), UDim2.fromOffset(222, 372), Vector2.zero, frame)
	left.BackgroundTransparency = 0
	left.BackgroundColor3 = Panels.Card
	Ui.round(left, 16)
	local rim = Ui.outline(left, Panels.Rim)
	local name = Ui.label("Name", UDim2.fromOffset(4, 10), UDim2.new(1, -8, 0, 28), 24, left)
	local stage = Ui.frame("Stage", UDim2.new(0.5, 0, 0, 42), UDim2.fromOffset(196, 180), Vector2.new(0.5, 0), left)
	stage.BackgroundTransparency = 0
	Ui.round(stage, 14)
	local about = Ui.label("About", UDim2.fromOffset(12, 226), UDim2.new(1, -24, 0, 38), 13, left)
	about.TextWrapped = true
	about.TextColor3 = Panels.Soft
	local have = Ui.label("Have", UDim2.fromOffset(8, 266), UDim2.new(1, -16, 0, 22), 16, left)
	have.TextColor3 = Ui.Gold
	local go = Ui.button("Open", UDim2.new(0.5, 0, 1, -28), UDim2.fromOffset(202, 50), Vector2.new(0.5, 1), Ui.Orange, left)
	local note = Ui.label("Note", UDim2.new(0, 6, 1, -25), UDim2.new(1, -12, 0, 18), 12, left)
	note.TextColor3 = Panels.Soft
	local cards = {}
	for i = 1, 15 do
		local draw, card = prizeCard("Prize" .. i, frame)
		cards[i] = { draw = draw, card = card }
	end
	go.Activated:Connect(function()
		local _, _, why = price(looking)
		if why then
			return
		elseif looking.product then
			buyRemote:FireServer(looking.product) -- Roblox asks you to confirm
		else
			crateRemote:FireServer(looking.id)
		end
	end)
	local shown: Prizes.Crate? = nil
	Panels.onRefresh(function()
		if shown ~= looking then
			shown = looking
			name.Text = string.upper(looking.name)
			name.TextColor3 = looking.color:Lerp(Ui.White, 0.55)
			rim.Color = looking.color
			about.Text = looking.about
			stage.BackgroundColor3 = looking.color:Lerp(Ui.Panel, 0.7)
			stage:ClearAllChildren()
			Ui.round(stage, 14)
			chest(168, looking.color, stage)
			-- The rarest first, in three even rows
			local order = table.clone(looking.prizes)
			table.sort(order, function(a: Prizes.Prize, b: Prizes.Prize): boolean
				if a.weight ~= b.weight then
					return a.weight < b.weight
				end
				return (a.pet or "") < (b.pet or "")
			end)
			local columns = math.ceil(#order / 3)
			local wide = (452 - 8 * (columns - 1)) / columns
			for i, slot in cards do
				local prize = order[i]
				slot.card.Visible = prize ~= nil
				if prize then
					slot.draw(looking, prize, UDim2.fromOffset(250 + (i - 1) % columns * (wide + 8), 62 + (i - 1) // columns * 128), wide)
				end
			end
		end
		local text, color, why = price(looking)
		have.Text = purse(looking)
		go.Text = if why and looking.keys == nil and looking.price == nil then text else "OPEN: " .. text
		go.TextSize = if #go.Text > 16 then 15 else 20
		Panels.dim(go, why ~= nil, color)
		go.TextColor3 = if color == Ui.Gold and not why then Ui.Panel else Ui.White
		note.Text = why or "New pets: 2% chance to be Radiant"
	end)
end

-- The chest shakes, the lid lifts, and your prize rises out of the light.
local function buildOpening(gui: Instance)
	local frame = Panels.new("Opening", "AURA CRATE", 400, 420, gui)
	local stage = Ui.frame("Stage", UDim2.fromOffset(20, 56), UDim2.fromOffset(360, 276), Vector2.zero, frame)
	stage.BackgroundTransparency = 1
	local text = Ui.label("Text", UDim2.fromOffset(16, 336), UDim2.new(1, -32, 0, 40), 16, frame)
	text.TextWrapped = true
	local done = Ui.button("Done", UDim2.new(0.5, 0, 1, -8), UDim2.fromOffset(160, 32), Vector2.new(0.5, 1), Ui.Orange, frame)
	done.Text = "NICE!"
	done.TextSize = 16
	done.Activated:Connect(function()
		Panels.open("Shop")
	end)
	local knock, drop, rise = Sounds.phonk("Knock", frame), Sounds.phonk("Drop", frame), Sounds.rise(frame)
	local turn = 0
	crateRemote.OnClientEvent:Connect(function(id: string, index: number, message: string)
		local crate = Prizes.crate(id)
		if not crate then
			return
		end
		turn += 1
		local mine = turn
		stage:ClearAllChildren()
		text.Text, done.Visible = "", false
		Panels.open("Opening")
		local lid, glow = chest(190, crate.color, stage)
		local box = lid.Parent :: Frame
		task.spawn(function()
			rise(OPEN_SECONDS)
			for beat = 1, 3 do
				knock()
				for step = 0, 5 do
					box.Rotation = math.sin(step * 1.9) * (2 + beat * 2)
					task.wait(0.05)
				end
				box.Rotation = 0
				task.wait(0.16)
			end
			if mine ~= turn then
				return
			end
			drop()
			TweenService:Create(lid, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.06), Rotation = -14 }):Play()
			TweenService:Create(glow, TweenInfo.new(0.5), { BackgroundTransparency = 0.25 }):Play()
			task.wait(0.35)
			local prize = crate.prizes[index]
			local pet = prize.pet and Pets.find(prize.pet)
			local card = Ui.frame("Prize", UDim2.fromScale(0.5, 0.42), UDim2.fromOffset(150, 150), Vector2.new(0.5, 0.5), stage)
			card.BackgroundColor3 = if pet then pet.accent:Lerp(Ui.Panel, 0.45) else crate.color:Lerp(Ui.Panel, 0.45)
			card.BackgroundTransparency = 0
			card.ZIndex = 6
			Ui.outline(card, if pet then Pets.Rarities[pet.rarity] else GOLD).Thickness = 4
			if pet then
				Panels.petView(card)(pet, 1, Panels.has("Radiant", pet.id))
			else
				Icons.draw(Icons.prize(prize), UDim2.fromScale(0.5, 0.42), 88, card)
				local big = Ui.label("Big", UDim2.fromScale(0, 0.76), UDim2.fromScale(1, 0.2), 20, card)
				big.Text = Prizes.name(prize)
				big.ZIndex = 7
			end
			local grow = Instance.new("UIScale")
			grow.Scale = 0.2
			grow.Parent = card
			TweenService:Create(grow, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			text.Text = message
			done.Visible = true
		end)
	end)
end

function Crates.build(gui: Instance)
	buildCrate(gui)
	buildOpening(gui)
end

return Crates
