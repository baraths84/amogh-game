--!strict
-- The season track screen: a trail of lanterns, one for each prize.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Pets = require(Shared:WaitForChild("Pets"))
local Prizes = require(Shared:WaitForChild("Prizes"))
local Stats = require(Shared:WaitForChild("Stats"))
local Track = require(Shared:WaitForChild("Season"))
local Chrome = require(script.Parent.Chrome)
local Icons = require(script.Parent.Icons)
local Panels = require(script.Parent.Panels)
local Ui = require(script.Parent.Ui)

local WIDE, GAP = 104, 12

local claimRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SeasonClaim") :: RemoteEvent
local stat = Panels.stat
local Season = {}

function Season.ready(): boolean
	return Track.level(stat("SeasonPoints")) > stat("SeasonPaid")
end

function Season.build(gui: Instance)
	local frame = Panels.new("Season", "SEASON", 640, 380, gui)
	local about = Ui.label("About", UDim2.fromOffset(20, 50), UDim2.new(1, -40, 0, 22), 15, frame)
	about.TextColor3 = Ui.Gold
	local fill, text = Chrome.bar("Progress", UDim2.fromOffset(20, 80), UDim2.fromOffset(600, 34), Ui.Orange, Color3.fromRGB(196, 74, 20), frame)

	local trail = Instance.new("ScrollingFrame")
	trail.Name = "Trail"
	trail.Position = UDim2.fromOffset(20, 126)
	trail.Size = UDim2.fromOffset(600, 172)
	trail.BackgroundTransparency = 1
	trail.BorderSizePixel = 0
	trail.ScrollBarThickness = 6
	trail.ScrollingDirection = Enum.ScrollingDirection.X
	trail.CanvasSize = UDim2.fromOffset(Track.Levels * (WIDE + GAP) - GAP, 0)
	trail.Parent = frame
	local cards = {}
	for level = 1, Track.Levels do
		local prize = Track.prize(level)
		local card = Ui.frame("Level" .. level, UDim2.fromOffset((level - 1) * (WIDE + GAP), 2), UDim2.fromOffset(WIDE, 152), Vector2.zero, trail)
		card.BackgroundTransparency = 0
		Ui.round(card, 14)
		local rim = Ui.outline(card, Panels.Rim)
		local number = Ui.label("Number", UDim2.fromOffset(0, 6), UDim2.new(1, 0, 0, 22), 17, card)
		number.Text = tostring(level)
		local pet = prize.pet and Pets.find(prize.pet)
		if pet then
			local spot = Ui.frame("Pet", UDim2.new(0.5, 0, 0, 62), UDim2.fromOffset(74, 66), Vector2.new(0.5, 0.5), card)
			spot.BackgroundTransparency = 1
			Panels.petView(spot)(pet, 1)
		else
			Icons.draw(Icons.prize(prize), UDim2.new(0.5, 0, 0, 62), 56, card)
		end
		local name = Ui.label("Prize", UDim2.fromOffset(4, 96), UDim2.new(1, -8, 0, 30), 14, card)
		name.TextWrapped = true
		name.Text = Prizes.name(prize)
		local state = Ui.label("State", UDim2.fromOffset(0, 128), UDim2.new(1, 0, 0, 18), 13, card)
		cards[level] = function(open: number, paid: number)
			local taken, ready = level <= paid, level <= open
			card.BackgroundColor3 = if taken then Ui.Green:Lerp(Ui.Panel, 0.7) elseif ready then Ui.Orange:Lerp(Ui.Panel, 0.35) else Panels.Card
			rim.Color = if ready and not taken then Ui.Gold else Panels.Rim
			state.Text = if taken then "✓" elseif ready then "READY" else ""
			state.TextColor3 = if taken then Ui.Green else Ui.Gold
		end
	end

	local claim = Ui.button("Claim", UDim2.new(0.5, 0, 1, -16), UDim2.fromOffset(360, 50), Vector2.new(0.5, 1), Ui.Orange, frame)
	claim.TextSize = 20
	claim.Activated:Connect(function()
		claimRemote:FireServer()
	end)
	local shown = 0
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then -- opens where you are on the trail
			trail.CanvasPosition = Vector2.new(math.max(0, Track.level(stat("SeasonPoints")) - 2) * (WIDE + GAP), 0)
		end
	end)
	Panels.onRefresh(function()
		local points, paid = stat("SeasonPoints"), stat("SeasonPaid")
		local open = Track.level(points)
		local left = math.max(0, Track.ends(stat("Season")) - os.time())
		about.Text = `{Track.name(stat("Season"))}  •  free for everyone  •  ends in {if left >= 86400 then `{left // 86400} days` else `{left // 3600}h {left % 3600 // 60}m`}`
		if open >= Track.Levels then
			fill.Size, text.Text = UDim2.fromScale(1, 1), "ALL 30 DONE! SEE YOU NEXT SEASON"
		else
			local into, need = points - Track.total(open), Track.need(open + 1)
			fill.Size = UDim2.fromScale(math.clamp(into / need, 0, 1), 1)
			text.Text = `LEVEL {open}   {Stats.format(into)} / {Stats.format(need)}`
		end
		local waiting = open - paid
		claim.Text = if waiting > 0 then `CLAIM {waiting} {if waiting == 1 then "PRIZE" else "PRIZES"}` else "PLAY TO OPEN THE NEXT ONE"
		claim.BackgroundTransparency = if waiting > 0 then 0 else 0.6
		if shown ~= open * 100 + paid + 1 then
			shown = open * 100 + paid + 1
			for _, set in cards do
				set(open, paid)
			end
		end
	end)
end

return Season
