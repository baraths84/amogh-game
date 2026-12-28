--!strict
-- The leaderboard screen: everyone in this server, best first. The world's best
-- are on the boards by the start.
local Players = game:GetService("Players")

local Stats = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Stats"))
local Panels = require(script.Parent.Panels)
local Ui = require(script.Parent.Ui)

local MOST = 8
local TABS = {
	{ text = "AURA", stat = "Aura" },
	{ text = "STRENGTH", stat = "Strength" },
	{ text = "REBIRTHS", stat = "Rebirths" },
	{ text = "TOWER", stat = "TowerBest" },
}
local MEDALS = { Color3.fromRGB(255, 208, 92), Color3.fromRGB(206, 216, 232), Color3.fromRGB(226, 152, 104) }

local player = Players.LocalPlayer
local Ranks = {}

function Ranks.build(gui: Instance)
	local frame = Panels.new("Ranks", "LEADERBOARD", 520, 500, gui)
	local on = TABS[1]
	local tabs = {}
	for i, tab in TABS do
		local button = Ui.button(tab.text .. "Tab", UDim2.fromOffset(20 + (i - 1) * 121, 58), UDim2.fromOffset(115, 36), Vector2.zero, Panels.Card, frame)
		button.Text = tab.text
		button.TextSize = 14
		button.Activated:Connect(function()
			on = tab
			Panels.refresh()
		end)
		tabs[i] = button
	end
	local rows = {}
	for i = 1, MOST do
		local row = Ui.frame("Row" .. i, UDim2.fromOffset(20, 102 + (i - 1) * 43), UDim2.fromOffset(480, 38), Vector2.zero, frame)
		row.BackgroundTransparency = 0
		Ui.round(row, 10)
		local place = Ui.label("Place", UDim2.fromOffset(6, 0), UDim2.new(0, 36, 1, 0), 18, row)
		place.Text = tostring(i)
		place.TextColor3 = MEDALS[i] or Ui.White
		local name = Ui.label("Name", UDim2.fromOffset(48, 0), UDim2.new(1, -190, 1, 0), 17, row)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextTruncate = Enum.TextTruncate.AtEnd
		local value = Ui.label("Value", UDim2.new(1, -140, 0, 0), UDim2.new(0, 128, 1, 0), 17, row)
		value.TextXAlignment = Enum.TextXAlignment.Right
		value.TextColor3 = Ui.Gold
		rows[i] = { row = row, name = name, value = value }
	end
	local foot = Ui.label("Foot", UDim2.new(0, 20, 1, -50), UDim2.new(1, -40, 0, 40), 14, frame)
	foot.TextColor3 = Panels.Soft
	foot.Text = "This server. The world's best are on the boards by the start. Each week's top 50 win a limited pet: see SPIRITS > THIS WEEK."
	foot.TextWrapped = true
	Panels.onRefresh(function()
		local list: { { who: Player, value: number } } = {}
		for _, who in Players:GetPlayers() do
			table.insert(list, { who = who, value = (who:GetAttribute(on.stat) :: number? or 0) + (if on.stat == "Rebirths" then (who:GetAttribute("Ultimates") :: number? or 0) * 1000 else 0) } :: { who: Player, value: number })
		end
		table.sort(list, function(a: { who: Player, value: number }, b: { who: Player, value: number }): boolean
			return a.value > b.value
		end)
		for i, button in tabs do
			button.BackgroundColor3 = if TABS[i] == on then Ui.Orange else Panels.Card
		end
		for i, slot in rows do
			local one = list[i]
			slot.row.Visible = one ~= nil
			if one then
				slot.row.BackgroundColor3 = if one.who == player then Ui.Orange:Lerp(Ui.Panel, 0.55) else Panels.Card
				slot.name.Text = one.who.DisplayName
				slot.value.Text = if on.stat == "Rebirths" and one.value >= 1000 then `★{one.value // 1000}  {one.value % 1000}` else Stats.format(one.value)
			end
		end
	end)
end

return Ranks
