--!strict
-- The Index: every spirit there is, a page for each element. Tap one to see
-- it up close, call it, fuse it, or find out where it lives.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Items = require(Shared:WaitForChild("Items"))
local Limited = require(Shared:WaitForChild("Limited"))
local Pets = require(Shared:WaitForChild("Pets"))
local Prizes = require(Shared:WaitForChild("Prizes"))
local Stats = require(Shared:WaitForChild("Stats"))
local Panels = require(script.Parent.Panels)
local Sale = require(script.Parent.Sale)
local Ui = require(script.Parent.Ui)

local player = game:GetService("Players").LocalPlayer
local MOST = 0 -- pets on the biggest page
for _, group in Pets.Groups do
	MOST = math.max(MOST, #Pets.of(group.id))
end
MOST = math.max(MOST, 30)

-- The pets on a page. The page of the week has the ones you can win now, then the ones
-- you've won before.
local function pageOf(group: string): { Pets.Pet }
	if group ~= "Limited" then
		return Pets.of(group)
	end
	local list = {}
	for _, board in Limited.Boards do
		table.insert(list, Pets.find(Limited.pet(board.id, Limited.week(os.time()))) :: Pets.Pet)
	end
	for id in string.gmatch(player:GetAttribute("Found") :: string? or "", "lim_[%a_]+") do
		local pet = Pets.find(id)
		if pet and not table.find(list, pet) and #list < MOST then
			table.insert(list, pet)
		end
	end
	return list
end

-- The board that gives this pet right now
local function boardOf(pet: Pets.Pet): Limited.Board?
	for _, board in Limited.Boards do
		if Limited.pet(board.id, Limited.week(os.time())) == pet.id then
			return board
		end
	end
	return nil
end
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local petRemote = remotes:WaitForChild("Pet") :: RemoteEvent
local buyRemote = remotes:WaitForChild("Buy") :: RemoteEvent
local fuseRemote = remotes:WaitForChild("Fuse") :: RemoteEvent
local radiantRemote = remotes:WaitForChild("MakeRadiant") :: RemoteEvent
local prizeRemote = remotes:WaitForChild("IndexPrize") :: RemoteEvent

local Index = {}

local function passOf(pet: Pets.Pet): Items.Pass?
	for _, one in Items.Passes do
		if one.key == pet.pass then
			return one
		end
	end
	return nil
end

-- A pet that takes Robux only shows once its pass is for sale.
local function onSale(pet: Pets.Pet): boolean
	local pass = passOf(pet)
	return not pass or pass.id ~= 0 or RunService:IsStudio()
end

local function mine(pet: Pets.Pet): boolean
	return Panels.has("Owned", Pets.key(pet)) or (pet.pass ~= nil and player:GetAttribute(pet.pass) == true)
end

local function recipeFor(pet: Pets.Pet): Pets.Recipe?
	for _, recipe in Pets.Recipes do
		if recipe.makes == pet.id then
			return recipe
		end
	end
	return nil
end

local function name(id: string): string
	return (Pets.find(id) :: Pets.Pet).name
end

-- How many on this page you've found, and how many count
local function progress(group: string): (number, number)
	local found, total = 0, 0
	for _, pet in Pets.of(group) do
		if not pet.pass then
			total += 1
			found += if Panels.has("Found", pet.id) then 1 else 0
		end
	end
	return found, total
end

-- Is a page finished, with its prize waiting?
function Index.prizeReady(): boolean
	for _, group in Pets.Groups do
		local found, total = progress(group.id)
		if not group.weekly and found == total and not Panels.has("Prizes", group.id) then
			return true
		end
	end
	return false
end

-- Is it walking with you?
local function isOut(pet: Pets.Pet): boolean
	return Pets.isOut(player:GetAttribute("Pet") :: string? or "", pet.id)
end

function Index.build(gui: Instance)
	local frame = Panels.new("Spirits", "SPIRITS", 660, 474, gui)
	local page = Pets.Groups[1]
	local chosen = Pets.List[1]
	local sure = 0 -- fusing takes two taps

	local tabs = {}
	for i, group in Pets.Groups do
		local tab = Ui.button(group.id .. "Tab", UDim2.fromOffset(18 + (i - 1) * 69.6, 56), UDim2.fromOffset(66, 34), Vector2.zero, Panels.Card, frame)
		tab.Text = group.name
		tab.TextSize = if #group.name > 7 then 10 else 13
		tab.Activated:Connect(function()
			page = group
			chosen = pageOf(group.id)[1]
			Panels.refresh()
		end)
		tabs[i] = tab
	end

	-- The page
	local cards = {}
	local shelf = Instance.new("ScrollingFrame")
	shelf.Name = "Shelf"
	shelf.Position, shelf.Size = UDim2.fromOffset(12, 104), UDim2.fromOffset(396, 304)
	shelf.BackgroundTransparency, shelf.BorderSizePixel, shelf.ScrollBarThickness = 1, 0, 6
	shelf.Parent = frame
	for i = 1, MOST do
		local column, row = (i - 1) % 3, (i - 1) // 3
		local card = Panels.card("Card" .. i, UDim2.fromOffset(6 + column * 128, 2 + row * 152), Vector2.new(120, 146), Ui.Panel, shelf)
		local draw = Panels.petView(card.picture)
		card.button.Activated:Connect(function()
			local pet = pageOf(page.id)[i]
			if pet then
				chosen, sure = pet, 0
				Panels.refresh()
			end
		end)
		cards[i] = { card = card, draw = draw }
	end
	local prize = Ui.button("Prize", UDim2.fromOffset(18, 414), UDim2.fromOffset(382, 44), Vector2.zero, Panels.Card, frame)
	prize.TextSize = 15
	prize.Activated:Connect(function()
		prizeRemote:FireServer(page.id)
	end)

	-- The one you tapped
	local side = Ui.frame("Detail", UDim2.fromOffset(410, 100), UDim2.fromOffset(232, 358), Vector2.zero, frame)
	side.BackgroundColor3 = Panels.Card
	side.BackgroundTransparency = 0
	local rim = Ui.outline(side, Panels.Rim)
	local picture = Ui.frame("Picture", UDim2.fromOffset(10, 10), UDim2.fromOffset(212, 132), Vector2.zero, side)
	picture.BackgroundTransparency = 0
	local drawBig = Panels.petView(picture)
	local title = Ui.label("Name", UDim2.fromOffset(0, 146), UDim2.new(1, 0, 0, 24), 21, side)
	local kind = Ui.label("Kind", UDim2.fromOffset(0, 170), UDim2.new(1, 0, 0, 18), 14, side)
	local about = Ui.label("About", UDim2.fromOffset(12, 192), UDim2.new(1, -24, 0, 70), 13, side)
	about.TextWrapped = true
	about.TextColor3 = Panels.Soft
	local radiant = Ui.button("Radiant", UDim2.fromOffset(12, 264), UDim2.new(1, -24, 0, 36), Vector2.zero, Ui.Purple, side)
	radiant.TextSize = 14
	radiant.Activated:Connect(function()
		radiantRemote:FireServer(chosen.id)
	end)
	local go = Ui.button("Go", UDim2.fromOffset(12, 306), UDim2.new(1, -24, 0, 42), Vector2.zero, Ui.Blue, side)
	go.TextSize = 17
	go.Activated:Connect(function()
		local recipe = recipeFor(chosen)
		if mine(chosen) or chosen.price then
			petRemote:FireServer(chosen.id)
		elseif chosen.pass then
			buyRemote:FireServer(chosen.pass)
		elseif recipe and Panels.has("Owned", "pet_" .. recipe.light) and Panels.has("Owned", "pet_" .. recipe.shadow) then
			if os.clock() < sure then
				sure = 0
				fuseRemote:FireServer(chosen.id)
			else
				sure = os.clock() + 4
			end
			Panels.refresh()
		end
	end)

	local function detail()
		local pet = chosen
		local have, found = mine(pet), Panels.has("Found", pet.id)
		local level, along = Pets.level(Panels.count("PetXp", pet.id))
		local shines = Panels.has("Radiant", pet.id)
		local spares = Panels.count("Spares", pet.id)
		local board = boardOf(pet)
		drawBig(pet, Pets.stage(level), shines, not found and not have and not board)
		picture.BackgroundColor3 = pet.accent:Lerp(Ui.Panel, 0.6)
		rim.Color = Pets.Rarities[pet.rarity]
		title.Text = if found or have or board then pet.name else "???"
		kind.Text = `{string.upper(pet.rarity)}{if found or have or board then "  •  " .. pet.animal else ""}`
		kind.TextColor3 = Pets.Rarities[pet.rarity]
		local percent = math.floor(Pets.boost(pet.id, level, shines) * 100 + 0.5)
		local recipe = recipeFor(pet)
		local lines = {}
		if board and not have then
			local left = Limited.secondsLeft(os.time())
			local place = string.match(player:GetAttribute("WeekPlaces") :: string? or "", board.id .. "=(%d+)")
			table.insert(lines, `+{percent}% to all training`)
			table.insert(lines, board.about .. ".")
			table.insert(lines, (if place then `You're number {place} now. ` else "") .. `{left // 86400}d {left % 86400 // 3600}h left`)
		elseif have then
			table.insert(lines, `Level {level}  •  +{percent}% to all training`)
			-- How to level it up, and how far it has to go
			if level < Pets.MaxLevel then
				table.insert(lines, `TO LEVEL UP: {if isOut(pet) then "" else "call it, then "}train while it's with you. {math.floor(along * 100)}% to level {level + 1}`)
			else
				table.insert(lines, "Top level!")
			end
			table.insert(lines, `{spares} {if spares == 1 then "spare" else "spares"}. {Pets.RadiantCost} make it Radiant`)
		else
			table.insert(lines, `+{percent}% to all training`)
			table.insert(lines, string.upper(string.sub(pet.where, 1, 1)) .. string.sub(pet.where, 2))
			if Prizes.Drops[pet.rarity] and string.find(pet.where, "boss", 1, true) then
				table.insert(lines, `{Prizes.Drops[pet.rarity]}% chance from each win`)
			elseif recipe then
				table.insert(lines, "Fusing uses both of them up")
			end
		end
		about.Text = table.concat(lines, "\n")
		radiant.Visible = have and not shines and Panels.has("Owned", Pets.key(pet))
		radiant.Text = `MAKE RADIANT  {math.min(spares, Pets.RadiantCost)}/{Pets.RadiantCost}`
		Panels.dim(radiant, spares < Pets.RadiantCost, Ui.Purple)

		local text, color, faint = "", Ui.Blue, false
		if isOut(pet) then
			text, color = "WITH YOU ✓", Ui.Green
		elseif have then
			text = `CALL  ({#Pets.out(player:GetAttribute("Pet") :: string? or "")}/{Pets.MaxOut} WITH YOU)`
		elseif pet.price then
			text, color = `{Stats.format(pet.price)} Ryo`, Ui.Gold
		elseif pet.pass then
			local pass = passOf(pet)
			faint = not pass or not Sale.open(pass.key)
			text, color = if pass then Sale.tag(pass.key, pass.robux) else "NOT ON SALE YET", Panels.Robux
		elseif recipe then
			local ready = Panels.has("Owned", "pet_" .. recipe.light) and Panels.has("Owned", "pet_" .. recipe.shadow)
			text = if not ready then `NEEDS {string.upper(name(recipe.light))} + {string.upper(name(recipe.shadow))}` elseif os.clock() < sure then "TAP AGAIN TO FUSE" else "FUSE"
			color, faint = Color3.fromRGB(214, 90, 170), not ready
		else
			text, color, faint = "NOT FOUND YET", Ui.Panel, true
		end
		go.Text = text
		go.TextSize = if #text > 16 then 13 else 17
		go.TextColor3 = if color == Ui.Gold and not faint then Ui.Panel else Ui.White
		Panels.dim(go, faint, color)
	end

	Panels.onRefresh(function()
		local pages = 0
		for i, group in Pets.Groups do
			tabs[i].Visible = not group.rebirths or Panels.stat("Top") >= group.rebirths
			pages += if tabs[i].Visible then 1 else 0
		end
		local across = math.ceil(pages / 2) -- two rows of tabs
		local step, nth = 626 / across, 0
		for i, group in Pets.Groups do
			tabs[i].Position = UDim2.fromOffset(18 + nth % across * step, 54 + nth // across * 24)
			tabs[i].Size = UDim2.fromOffset(step - 4, 21)
			nth += if tabs[i].Visible then 1 else 0
			local on = group == page
			tabs[i].BackgroundColor3 = if on then group.color else group.color:Lerp(Ui.Panel, 0.72)
			tabs[i].TextColor3 = if on then Ui.Panel else Ui.White
			Ui.outline(tabs[i], if on then Ui.White else Panels.Rim)
		end
		local list = pageOf(page.id)
		shelf.CanvasSize = UDim2.fromOffset(0, math.ceil(#list / 3) * 152 + 2)
		for i, slot in cards do
			local pet = list[i]
			local shown = pet ~= nil and onSale(pet)
			slot.card.button.Visible = shown
			if pet and shown then
				local card = slot.card
				local have = mine(pet)
				local found = have or Panels.has("Found", pet.id)
				local level = Pets.level(Panels.count("PetXp", pet.id))
				slot.draw(pet, Pets.stage(level), Panels.has("Radiant", pet.id), not found and not pet.costume)
				card.picture.BackgroundColor3 = pet.accent:Lerp(Ui.Panel, 0.6)
				card.name.Text = if found or pet.costume then pet.name else "???"
				card.line.Text = pet.rarity
				card.line.TextColor3 = Pets.Rarities[pet.rarity]
				local out = isOut(pet)
				local text = if out then "WITH YOU" elseif have then `LV {level}` elseif found then "FOUND" elseif pet.costume then "WIN IT" elseif pet.price then "FOR SALE" else "HIDDEN"
				Panels.setTag(card.tag, text, if out then Ui.Green elseif have then Ui.Blue elseif pet.price and not found then Ui.Gold else Ui.Panel)
				Ui.outline(card.button, if pet == chosen then Ui.White elseif out then Ui.Green else Panels.Rim)
			end
		end
		local found, total = progress(page.id)
		local paid = Panels.has("Prizes", page.id)
		prize.Text = if page.weekly
			then "New pets every Monday. They can't be traded"
			elseif paid
			then "PAGE COMPLETE ✓"
			elseif found == total then `CLAIM {Stats.format(page.prize)} RYO + 3 KEYS`
			else `{found}/{total} found  •  Prize: {Stats.format(page.prize)} Ryo + 3 keys`
		prize.BackgroundColor3 = if found == total and not paid then Ui.Red else Panels.Card
		detail()
	end)
end

return Index
