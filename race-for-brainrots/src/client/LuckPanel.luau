--!strict
-- The Luck window: what 2x and 4x Luck do to the chances in every valley, and the buttons to buy
-- them. The numbers come from the same place as the ones in a race.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Economy = require(Shared:WaitForChild("Economy"))
local Items = require(Shared:WaitForChild("Items"))
local Zones = require(Shared:WaitForChild("Zones"))
local Panels = require(script.Parent.Panels)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local rgb = Color3.fromRGB
local INK, LIME = rgb(27, 27, 42), rgb(123, 246, 22)
local TIMES = { 1, 2, 4 }
local ROWS = 6

local LuckPanel = {}

-- 12.3%, 1.23% and 0.012%, so tiny chances can be compared too
function LuckPanel.percent(chance: number): string
	return string.format(if chance >= 10 then "%.1f%%" elseif chance >= 1 then "%.2f%%" else "%.3f%%", chance)
end

function LuckPanel.start()
	local panel = Panels.window("Luck", "", 798, 560, Ui.Green)
	Panels.themed(panel, "Luck", rgb(30, 160, 96))
	local body = panel.body
	local label, btn, box = Panels.label, Panels.btn, Panels.box
	local zone: number? = nil -- the valley they look at. nil is the farthest one they've been to.
	local title = label(body, "", 70, 2, 622, 44, 30, Ui.Yellow)
	title.Name = "Valley"

	local heads: { Frame } = {}
	for i, times in TIMES do
		local head = box(body, 226 + (i - 1) * 180, 52, 172, 306, INK)
		head.Name = `Times{times}`
		local words = label(head, if times == 1 then "No boost" else `{times}x Luck`, 2, 2, 168, 32, 23, if times == 1 then Ui.White else Ui.Yellow)
		words.Name = "Head"
		heads[times] = head
	end
	local names: { TextLabel }, cells: { { [number]: TextLabel } } = {}, {}
	for row = 1, ROWS do
		names[row] = label(body, "", 2, 90 + (row - 1) * 44, 216, 38, 24)
		names[row].TextXAlignment = Enum.TextXAlignment.Left
		cells[row] = {}
		for _, times in TIMES do
			local one = label(heads[times], "", 2, 38 + (row - 1) * 44, 168, 38, 25)
			one.Name = `Chance{row}`
			cells[row][times] = one
		end
	end
	local note = label(body, "The chance of each egg you find on the track. Luck counts for eggs that show up while it runs.", 2, 362, 758, 24, 17)
	note.Name = "Note"

	local buttons: { [string]: TextButton }, costs: { [string]: number } = {}, {}
	for i, key in { "luck2", "luck4" } do
		local item = (Items.Products :: any)[key]
		costs[key] = item.robux
		local buy = btn(body, "", 2 + (i - 1) * 384, 392, 374, 56, LIME, 27)
		buy.Name = `Buy{item.luck}`
		buttons[key] = buy
		buy.Activated:Connect(function()
			Ask:FireServer("buy", key)
		end)
	end
	local help = label(body, "", 2, 450, 758, 26, 18, Ui.Money)
	help.Name = "Help"

	local function draw(state: State.State)
		local _, reached = Zones.at(state.best)
		local at = zone or reached
		local here = Zones.List[at]
		title.Text = here.name
		local active = Economy.boost(state.boosts)
		for _, times in TIMES do
			heads[times].BackgroundColor3 = if times == active then rgb(30, 107, 78) else INK;
			(heads[times]:FindFirstChild("Head") :: TextLabel).Text = (if times == 1 then "No boost" else `{times}x Luck`) .. (if times == active then " (now)" else "")
			local list = Economy.chances(here, Economy.luck(state.rebirths, times))
			for row = 1, ROWS do
				local one = list[row]
				cells[row][times].Text = if one then LuckPanel.percent(one.chance) else ""
				if times == 1 then
					names[row].Text = if one then one.id else ""
					names[row].TextColor3 = if one then Brainrots.RarityById[one.id].color else Ui.White
				end
			end
		end
		for key, buy in buttons do
			local item = (Items.Products :: any)[key]
			Ui.say(buy, if state.maySpin then `{item.name}   \u{E002} {costs[key]}` else "Not sold where you live")
			buy.BackgroundColor3 = if state.maySpin then LIME else Ui.Grey
		end
		help.Text = if state.boosts.luck4 > 0 then "More 4x adds 15 min. 2x waits and starts after your 4x."
			elseif state.boosts.luck2 > 0 then "Buy 4x now and your 2x turns into 4x: at least 30 min of 4x Luck!"
			else "Each one is 15 min. 2x and then 4x makes 30 min of 4x Luck!"
	end
	panel.draw = draw
	local function turn(way: number)
		local state = State.now
		if state then
			local _, reached = Zones.at(state.best)
			zone = ((zone or reached) - 1 + way) % #Zones.List + 1
			draw(state)
		end
	end
	btn(body, "<", 2, 2, 60, 44, Ui.Blue, 28).Activated:Connect(function()
		turn(-1)
	end)
	btn(body, ">", 700, 2, 60, 44, Ui.Blue, 28).Activated:Connect(function()
		turn(1)
	end)
	panel.frame:GetPropertyChangedSignal("Visible"):Connect(function()
		zone = nil -- next time it starts at their own valley again
	end)
	for key in buttons do
		local id = (Items.Products :: any)[key].id
		if id ~= 0 then
			task.spawn(function() -- what it really costs
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(id, Enum.InfoType.Product)
				end)
				if ok and info and info.PriceInRobux then
					costs[key] = info.PriceInRobux
					if State.now then
						draw(State.now)
					end
				end
			end)
		end
	end
end

return LuckPanel
