--!strict
-- Challenging other players: a button when you stand near someone, a list in
-- the Battle menu, and the card that asks whether you accept.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Icons = require(script.Parent.Icons)
local Panels = require(script.Parent.Panels)
local Ui = require(script.Parent.Ui)

local MOST = 8 -- players in the list

local player = Players.LocalPlayer
local duelRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Duel") :: RemoteEvent

local Duels = {}
local nearButton: TextButton
local near: Player? = nil
local card: Frame
local ends = 0

local function rootOf(who: Player): BasePart?
	local character = who.Character
	local part = character and character:FindFirstChild("HumanoidRootPart")
	return if part and part:IsA("BasePart") then part else nil
end

local function mayAsk(who: Player): boolean
	return who ~= player
		and who:GetAttribute("Loaded") == true
		and who:GetAttribute("NoDuels") ~= 1
		and who:GetAttribute("Tutorial") == 1
		and who:GetAttribute("Arena") == nil
		and who:GetAttribute("Station") == nil
end

local function ask(who: Player)
	duelRemote:FireServer("Ask", who.UserId)
end

local function closest(): Player?
	local mine = rootOf(player)
	if not mine then
		return nil
	end
	local best, reach = nil :: Player?, Config.DuelReach
	for _, who in Players:GetPlayers() do
		local root = if mayAsk(who) then rootOf(who) else nil
		if root and (root.Position - mine.Position).Magnitude < reach then
			best, reach = who, (root.Position - mine.Position).Magnitude
		end
	end
	return best
end

-- Runs a few times a second. free is false in fights, workouts and the tutorial.
function Duels.update(free: boolean)
	near = if free and not Panels.isOpen() and not card.Visible then closest() else nil
	nearButton.Visible = near ~= nil
	if near then
		nearButton.Text = `      DUEL {string.upper(near.DisplayName)}`
	end
	if card.Visible then
		local left = ends - os.clock()
		card.Visible = left > 0;
		(card:FindFirstChild("Time") :: Frame).Size = UDim2.new(math.clamp(left / Config.DuelSeconds, 0, 1), -28, 0, 5)
	end
end

local function buildCard(gui: Instance)
	card = Ui.frame("DuelCard", UDim2.new(0.5, 0, 0, 100), UDim2.fromOffset(400, 132), Vector2.new(0.5, 0), gui)
	card.BackgroundColor3 = Color3.fromRGB(32, 30, 70)
	card.BackgroundTransparency = 0.04
	card.Visible = false
	card.ZIndex = 12
	Ui.outline(card, Ui.Orange).Thickness = 3
	Icons.draw("Slam", UDim2.fromOffset(38, 38), 46, card)
	local text = Ui.label("Text", UDim2.fromOffset(72, 10), UDim2.new(1, -84, 0, 26), 19, card)
	local level = Ui.label("Level", UDim2.fromOffset(72, 36), UDim2.new(1, -84, 0, 18), 14, card)
	level.TextColor3 = Ui.Gold
	text.TextXAlignment, level.TextXAlignment = Enum.TextXAlignment.Left, Enum.TextXAlignment.Left
	text.TextTruncate = Enum.TextTruncate.AtEnd
	for i, answer in { "Yes", "No" } do
		local yes = answer == "Yes"
		local button = Ui.button(answer, UDim2.fromOffset(14 + (i - 1) * 190, 66), UDim2.fromOffset(182, 46), Vector2.zero, if yes then Ui.Green else Ui.Panel, card)
		button.Text = if yes then "ACCEPT" else "NOT NOW"
		button.TextSize = 18
		button.Activated:Connect(function()
			card.Visible = false
			duelRemote:FireServer(answer)
		end)
	end
	local time = Ui.frame("Time", UDim2.new(0, 14, 1, -11), UDim2.new(1, -28, 0, 5), Vector2.zero, card)
	time.BackgroundColor3 = Ui.Orange
	time.BackgroundTransparency = 0
	duelRemote.OnClientEvent:Connect(function(name: string?, theirLevel: number?, seconds: number?)
		if not name then
			card.Visible = false
			return
		end
		text.Text = `{name} challenges you!`
		level.Text = `Level {theirLevel}  •  1v1  •  Winner gets {Config.WinCash} Ryo`
		ends = os.clock() + (seconds or Config.DuelSeconds)
		card.Visible = true
		card.Position = UDim2.new(0.5, 0, 0, 60)
		TweenService:Create(card, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 100) }):Play()
	end)
end

local function buildList(gui: Instance)
	local frame = Panels.new("Duel", "DUEL", 460, 470, gui)
	local about = Ui.label("About", UDim2.fromOffset(20, 52), UDim2.new(1, -40, 0, 20), 15, frame)
	about.TextColor3 = Panels.Soft
	local rows = {}
	for i = 1, MOST do
		local row = Ui.button("Player" .. i, UDim2.fromOffset(20, 82 + (i - 1) * 46), UDim2.new(1, -40, 0, 40), Vector2.zero, Panels.Card, frame)
		row.TextSize = 16
		local who: Player? = nil
		row.Activated:Connect(function()
			if who then
				ask(who)
				frame.Visible = false
			end
		end)
		rows[i] = function(now: Player?)
			who = now
			row.Visible = now ~= nil
			if now then
				row.Text = `{now.DisplayName}   •   Level {now:GetAttribute("Level") or 1}`
			end
		end
	end
	Panels.onRefresh(function()
		local list: { Player? } = {}
		for _, who in Players:GetPlayers() do
			if mayAsk(who) then
				table.insert(list, who)
			end
		end
		for i, set in rows do
			set(list[i])
		end
		about.Text = if #list > 0 then "Pick someone. The loser loses nothing." else "Nobody is free right now. Invite a friend!"
	end)
end

function Duels.build(gui: Instance)
	buildCard(gui)
	buildList(gui)
	nearButton = Ui.button("NearDuel", UDim2.new(0.5, 0, 1, -112), UDim2.fromOffset(250, 44), Vector2.new(0.5, 1), Ui.Orange, gui)
	nearButton.TextSize = 17
	nearButton.TextTruncate = Enum.TextTruncate.AtEnd
	nearButton.Visible = false
	Icons.draw("Slam", UDim2.new(0, 26, 0.5, 0), 30, nearButton)
	nearButton.Activated:Connect(function()
		if near then
			ask(near)
		end
	end)
end

return Duels
