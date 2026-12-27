--!strict
-- The pop-up menus: battle, shop and rewards. Only one is open at a time.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Items = require(Shared:WaitForChild("Items"))
local Stats = require(Shared:WaitForChild("Stats"))
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local queueRemote = remotes:WaitForChild("Queue") :: RemoteEvent
local itemRemote = remotes:WaitForChild("Item") :: RemoteEvent
local buyRemote = remotes:WaitForChild("Buy") :: RemoteEvent
local giftRemote = remotes:WaitForChild("Gift") :: RemoteEvent
local codeRemote = remotes:WaitForChild("Code") :: RemoteEvent

local Menus = {}
local panels: { [string]: Frame } = {}
local refreshers: { () -> () } = {}
local joined = os.clock()

local function panel(name: string, title: string, height: number, gui: Instance): Frame
	local new = Ui.frame(name, UDim2.new(0.5, 0, 0.5, -30), UDim2.fromOffset(620, height), Vector2.new(0.5, 0.5), gui)
	new.BackgroundTransparency = 0.05
	new.ZIndex = 10
	new.Visible = false
	new.Active = true -- so taps on the panel don't also train
	Ui.label("Title", UDim2.fromOffset(20, 10), UDim2.new(1, -40, 0, 34), 26, new).Text = title
	local close = Ui.button("Close", UDim2.new(1, -10, 0, 10), UDim2.fromOffset(40, 40), Vector2.new(1, 0), Ui.Red, new)
	close.Text = "X"
	close.Activated:Connect(function()
		new.Visible = false
	end)
	panels[name] = new
	return new
end

function Menus.toggle(name: string)
	for other, frame in panels do
		frame.Visible = other == name and not frame.Visible
	end
	Menus.refresh()
end

function Menus.refresh()
	for _, refresh in refreshers do
		refresh()
	end
end

local function buildBattle(gui: Instance)
	local frame = panel("Battle", "AURA BATTLES", 270, gui)
	local about = Ui.label("About", UDim2.fromOffset(20, 50), UDim2.new(1, -40, 0, 44), 16, frame)
	about.TextWrapped = true
	about.Text = "Beat the other team with your aura powers and win cash. Bots join if there aren't enough players."
	local buttons: { [string]: TextButton } = {}
	for i, mode in { "1v1", "2v2", "3v3" } do
		local button =
			Ui.button(mode, UDim2.fromOffset(20 + (i - 1) * 197, 106), UDim2.fromOffset(186, 90), Vector2.zero, Ui.Red, frame)
		button.TextSize = 32
		button.Activated:Connect(function()
			queueRemote:FireServer(if player:GetAttribute("Queue") == mode then "" else mode)
			frame.Visible = false
		end)
		buttons[mode] = button
	end
	local prize = Ui.label("Prize", UDim2.fromOffset(20, 212), UDim2.new(1, -40, 0, 40), 16, frame)
	prize.TextColor3 = Ui.Gold
	prize.Text = `Win ${Config.WinCash}, lose ${Config.LoseCash}, +${Config.KnockoutCash} per knockout.\nMatches with only bots pay less.`
	table.insert(refreshers, function()
		for mode, button in buttons do
			button.Text = if player:GetAttribute("Queue") == mode then "LEAVE" else mode
		end
	end)
end

-- One square in the shop
local function card(parent: Instance, index: number, columns: number, top: number, color: Color3): TextButton
	local column, row = (index - 1) % columns, (index - 1) // columns
	local width = (580 - (columns - 1) * 8) / columns
	local button = Ui.button(
		"Card" .. index,
		UDim2.fromOffset(20 + column * (width + 8), top + row * 62),
		UDim2.fromOffset(width, 56),
		Vector2.zero,
		color,
		parent
	)
	button.TextSize = 14
	button.TextWrapped = true
	return button
end

local function buildShop(gui: Instance)
	-- Robux items stay hidden until their ids are set, except in Studio.
	local robux: { { key: string, text: string, pass: boolean } } = {}
	for _, pass in Items.Passes do
		if pass.id ~= 0 or RunService:IsStudio() then
			table.insert(robux, { key = pass.key, text = `{pass.name}\n{pass.about}\nR$ {pass.robux}`, pass = true })
		end
	end
	for _, product in Items.Products do
		if product.id ~= 0 or RunService:IsStudio() then
			table.insert(robux, { key = product.key, text = `{product.name}\n{product.about}\nR$ {product.robux}`, pass = false })
		end
	end

	local frame = panel("Shop", "SHOP", if #robux > 0 then 490 else 290, gui)
	local heading = Ui.label("CashTitle", UDim2.fromOffset(20, 48), UDim2.new(1, -40, 0, 24), 16, frame)
	heading.Text = "Buy with cash you win in aura battles. Tap an owned item to wear it."
	for i, item in Items.Cash do
		local button = card(frame, i, 3, 78, Ui.Panel)
		button.TextColor3 = item.color
		local outline = Instance.new("UIStroke")
		outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		outline.Color = item.color
		outline.Thickness = 2
		outline.Parent = button
		button.Activated:Connect(function()
			itemRemote:FireServer(item.id)
		end)
		table.insert(refreshers, function()
			local owned = table.find(string.split(player:GetAttribute("Owned") :: string? or "", ","), item.id) ~= nil
			local wearing = player:GetAttribute(item.kind) == item.id
			button.Text = `{item.name}\n{if wearing then "WEARING" elseif owned then "WEAR" else "$" .. Stats.format(item.price)}`
		end)
	end
	if #robux > 0 then
		Ui.label("RobuxTitle", UDim2.fromOffset(20, 268), UDim2.new(1, -40, 0, 22), 16, frame).Text = "Support the game with Robux"
		for i, item in robux do
			local button = card(frame, i, 4, 296, Ui.Green)
			button.TextSize = 12
			button.Size = UDim2.fromOffset(button.Size.X.Offset, 86)
			button.Position = UDim2.fromOffset(button.Position.X.Offset, 296 + (i - 1) // 4 * 92)
			button.Activated:Connect(function()
				buyRemote:FireServer(item.key)
			end)
			table.insert(refreshers, function()
				local owned = item.pass and player:GetAttribute(item.key) == true
				button.Text = if owned then item.text .. " (OWNED)" else item.text
			end)
		end
	end
end

local function buildRewards(gui: Instance)
	local frame = panel("Rewards", "REWARDS", 300, gui)
	Ui.label("GiftTitle", UDim2.fromOffset(20, 48), UDim2.new(1, -40, 0, 24), 16, frame).Text = "Keep playing to open gifts"
	for i, gift in Config.Gifts do
		local button = Ui.button(
			"Gift" .. i,
			UDim2.fromOffset(20 + (i - 1) * 147, 80),
			UDim2.fromOffset(139, 84),
			Vector2.zero,
			Ui.Gold,
			frame
		)
		button.TextColor3 = Ui.Panel
		button.TextSize = 18
		button.Activated:Connect(function()
			giftRemote:FireServer()
		end)
		table.insert(refreshers, function()
			local opened = player:GetAttribute("Gifts") :: number? or 0
			local left = math.max(0, gift.minutes * 60 - (os.clock() - joined))
			local ready = i == opened + 1 and left == 0
			button.BackgroundTransparency = if ready then 0 else 0.5
			button.Text = if i <= opened
				then "OPENED"
				elseif left == 0 then `OPEN\n${gift.cash}`
				else string.format("%d:%02d\n$%d", left // 60, left % 60, gift.cash)
		end)
	end
	Ui.label("CodeTitle", UDim2.fromOffset(20, 180), UDim2.new(1, -40, 0, 24), 16, frame).Text = "Have a code?"
	local box = Instance.new("TextBox")
	box.Name = "Code"
	box.Position = UDim2.fromOffset(20, 212)
	box.Size = UDim2.fromOffset(400, 56)
	box.BackgroundColor3 = Color3.fromRGB(48, 52, 72)
	box.TextColor3 = Ui.White
	box.Font = Enum.Font.GothamBold
	box.TextSize = 22
	box.PlaceholderText = "Type it here"
	box.Text = ""
	box.Parent = frame
	Ui.round(box, 10)
	local redeem = Ui.button("Redeem", UDim2.fromOffset(432, 212), UDim2.fromOffset(168, 56), Vector2.zero, Ui.Green, frame)
	redeem.Text = "REDEEM"
	redeem.Activated:Connect(function()
		if box.Text ~= "" then
			codeRemote:FireServer(box.Text)
			box.Text = ""
		end
	end)
end

-- Is there a playtime gift waiting?
function Menus.giftReady(): boolean
	local gift = Config.Gifts[(player:GetAttribute("Gifts") :: number? or 0) + 1]
	return gift ~= nil and os.clock() - joined >= gift.minutes * 60
end

function Menus.invite()
	local ok, allowed = pcall(function()
		return SocialService:CanSendGameInviteAsync(player)
	end)
	if ok and allowed then
		pcall(function()
			SocialService:PromptGameInvite(player)
		end)
	end
end

function Menus.build(gui: Instance)
	buildBattle(gui)
	buildShop(gui)
	buildRewards(gui)
	Menus.refresh()
end

return Menus
