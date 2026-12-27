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
local Panels = require(script.Parent.Panels)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local player = game:GetService("Players").LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local crateRemote = remotes:WaitForChild("Crate") :: RemoteEvent
local buyRemote = remotes:WaitForChild("Buy") :: RemoteEvent
local WOOD, GOLD = Color3.fromRGB(96, 52, 40), Color3.fromRGB(255, 206, 96)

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
		return `{have}/{crate.keys} KEY`, Ui.Blue, if have < crate.keys then "Earn keys from missions, bosses and lanterns" else nil
	elseif player:GetAttribute("MayBuyRandom") ~= true then
		return "NOT IN YOUR REGION", Ui.Panel, "Island Crates are for everyone"
	elseif crate.price then
		return `{Stats.format(crate.price)} Ryo`, Ui.Gold, if Panels.stat("Cash") < crate.price then "Win aura battles to get more Ryo" else nil
	end
	local product = productOf(crate)
	return `R$ {if product then product.robux else 0}`, Panels.Robux, nil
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

-- One crate: every prize with its chance, and the button to open it
local function buildCrate(gui: Instance)
	local frame = Panels.new("Crate", "CRATE INFO", 520, 494, gui)
	local name = Ui.label("Name", UDim2.fromOffset(20, 50), UDim2.new(1, -40, 0, 24), 18, frame)
	local rows = {}
	for i = 1, 15 do
		local column, row = (i - 1) // 8, (i - 1) % 8
		local line = Ui.frame("Row" .. i, UDim2.fromOffset(20 + column * 246, 84 + row * 38), UDim2.fromOffset(234, 33), Vector2.zero, frame)
		line.BackgroundColor3 = Panels.Card
		local text = Ui.label("Text", UDim2.fromOffset(10, 0), UDim2.new(1, -70, 1, 0), 14, line)
		text.TextXAlignment = Enum.TextXAlignment.Left
		local chance = Ui.label("Chance", UDim2.new(1, -60, 0, 0), UDim2.new(0, 52, 1, 0), 14, line)
		chance.TextXAlignment = Enum.TextXAlignment.Right
		rows[i] = { line = line, text = text, chance = chance }
	end
	local go = Ui.button("Open", UDim2.new(0.5, 0, 1, -34), UDim2.fromOffset(300, 50), Vector2.new(0.5, 1), Ui.Orange, frame)
	local note = Ui.label("Note", UDim2.new(0, 20, 1, -30), UDim2.new(1, -40, 0, 20), 13, frame)
	note.TextColor3 = Panels.Soft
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
	Panels.onRefresh(function()
		name.Text = `{looking.name}: what's inside`
		for i, row in rows do
			local prize = looking.prizes[i]
			row.line.Visible = prize ~= nil
			if prize then
				local pet = prize.pet and Pets.find(prize.pet)
				row.text.Text = if pet then `{pet.name} ({pet.rarity})` else Prizes.name(prize)
				row.text.TextColor3 = if pet then Pets.Rarities[pet.rarity] else Ui.White
				row.chance.Text = Prizes.chance(looking.prizes, prize)
			end
		end
		local text, color, why = price(looking)
		go.Text = "OPEN   " .. text
		go.BackgroundColor3 = color
		go.TextColor3 = if color == Ui.Gold then Ui.Panel else Ui.White
		go.BackgroundTransparency = if why then 0.6 else 0
		note.Text = why or "A new pet has a 2% chance to be Radiant."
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
	local hit, deep = Sounds.phonkHit(frame), Sounds.phonk("Deep", frame)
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
			for beat = 1, 3 do
				hit()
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
			deep()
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
				local big = Ui.label("Big", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 26, card)
				big.Text = Prizes.name(prize)
				big.TextWrapped = true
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
