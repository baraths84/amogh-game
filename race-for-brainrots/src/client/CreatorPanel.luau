--!strict
-- The creator's own window. The button only shows for the creator, and the server checks every
-- single thing that is asked for here (see Creator.luau there).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Storms = require(Shared:WaitForChild("Storms"))
local Hud = require(script.Parent.Hud)
local Panels = require(script.Parent.Panels)
local Ui = require(script.Parent.Ui)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local player = Players.LocalPlayer
local ZERO, LEFT = Vector2.zero, Enum.TextXAlignment.Left

local CreatorPanel = {}

local function input(name: string, hint: string, position: UDim2, size: UDim2, parent: Instance): TextBox
	local back = Ui.box(name .. "Back", position, size, ZERO, Color3.fromRGB(24, 26, 38), parent, 12)
	local box = Instance.new("TextBox")
	box.Name = name
	box.Position, box.Size = UDim2.fromOffset(12, 4), UDim2.new(1, -24, 1, -8)
	box.BackgroundTransparency = 1
	box.ClearTextOnFocus = false
	box.Text, box.PlaceholderText = "", hint
	box.PlaceholderColor3, box.TextColor3 = Color3.fromRGB(150, 156, 176), Ui.White
	box.FontFace, box.TextSize = Ui.Font, 22
	box.TextXAlignment, box.TextWrapped = LEFT, true
	box.Parent = back
	return box
end

local function build()
	local panel = Panels.window("Creator", "CREATOR PANEL", 720, 520, Color3.fromRGB(206, 142, 22))
	local pages: { [string]: Frame } = {}
	local tabs: { [string]: TextButton } = {}
	local function open(name: string)
		for id, page in pages do
			page.Visible = id == name
			tabs[id].BackgroundColor3 = if id == name then Ui.Green else Ui.Panel
		end
	end
	for i, name in { "GIVE", "EVENTS", "MESSAGE" } do
		pages[name] = Ui.group(name, UDim2.fromOffset(0, 58), UDim2.new(1, 0, 1, -58), ZERO, panel.body)
		tabs[name] = Ui.button("Tab" .. name, name, UDim2.fromOffset((i - 1) * 230, 0), UDim2.fromOffset(222, 44), ZERO, Ui.Panel, panel.body, 25)
		tabs[name].Activated:Connect(function()
			open(name)
		end)
	end

	-- GIVE: who on the left, what on the right
	local give = pages.GIVE
	local to = 0 -- 0 is everyone in this server
	local list = Instance.new("ScrollingFrame")
	list.Name = "Who"
	list.Position, list.Size = UDim2.fromOffset(0, 0), UDim2.new(0, 222, 1, -4)
	list.BackgroundTransparency, list.BorderSizePixel, list.ScrollBarThickness = 1, 0, 6
	list.CanvasSize, list.AutomaticCanvasSize = UDim2.new(), Enum.AutomaticSize.Y
	list.Parent = give
	local function people()
		for _, old in list:GetChildren() do
			if old:IsA("GuiObject") then
				old:Destroy()
			end
		end
		local all: { { id: number, name: string } } = { { id = 0, name = "EVERYONE HERE" } }
		local here = to == 0
		for _, one in Players:GetPlayers() do
			table.insert(all, { id = one.UserId, name = one.DisplayName })
			here = here or one.UserId == to
		end
		if not here then
			to = 0 -- they left
		end
		for i, one in all do
			local row = Ui.button("Player", one.name, UDim2.fromOffset(4, 4 + (i - 1) * 50), UDim2.fromOffset(202, 40), ZERO, if one.id == to then Ui.Green else Ui.Panel, list, 19)
			Ui.fit(row:FindFirstChild("Words") :: TextLabel, 19)
			row.Activated:Connect(function()
				to = one.id
				people()
			end)
		end
	end
	Players.PlayerAdded:Connect(people)
	Players.PlayerRemoving:Connect(function()
		task.defer(people)
	end)
	local amount = input("Amount", "How much? 10, 5k, 2m", UDim2.fromOffset(236, 4), UDim2.fromOffset(446, 46), give)
	local function send(gift: string, what: any)
		Ask:FireServer("creator", "give", { to = to, gift = gift, amount = what })
	end
	for i, one: any in {
		{ "speed", "SPEED", Ui.Blue }, { "strength", "STRENGTH", Ui.Orange }, { "money", "MONEY", Ui.Green },
		{ "huss", "HUSSES", Ui.Red }, { "block", "LUCKY BLOCK", Ui.Purple }, { "pack", "HUSS PACK", Ui.Blue },
	} do
		Ui.button(one[1], one[2], UDim2.fromOffset(236 + (i - 1) % 3 * 151, 64 + (i - 1) // 3 * 66), UDim2.fromOffset(143, 56), ZERO, one[3], give, 20).Activated:Connect(function()
			send(one[1], if amount.Text == "" then 1 else Economy.long(amount.Text))
		end)
	end
	local kind = input("Kind", "Brainrot name, or Secret, Fantastic...", UDim2.fromOffset(236, 212), UDim2.fromOffset(446, 46), give)
	Ui.button("brainrot", "GIVE BRAINROT", UDim2.fromOffset(236, 270), UDim2.fromOffset(446, 58), ZERO, Ui.Green, give, 26).Activated:Connect(function()
		send("brainrot", kind.Text)
	end)

	-- EVENTS
	local events = pages.EVENTS
	local all = false
	local where = Ui.button("Where", "ONLY THIS SERVER", UDim2.fromOffset(0, 0), UDim2.fromOffset(682, 46), ZERO, Ui.Panel, events, 24)
	where.Activated:Connect(function()
		all = not all
		Ui.say(where, if all then "ALL SERVERS" else "ONLY THIS SERVER")
		where.BackgroundColor3 = if all then Ui.Red else Ui.Panel
	end)
	local list2: { { string | Color3 } } = {
		{ "money", "", "2X MONEY, 10 MIN", Ui.Green },
		{ "rare", "Secret", "SECRET SPAWN", Ui.Grey },
		{ "rare", "Fantastic", "FANTASTIC SPAWN", Ui.Purple },
	}
	for _, one in Config.Special.List do
		table.insert(list2, { "special", one.id, one.name, one.color:Lerp(Ui.Ink, 0.3) })
	end
	local storms: { [string]: TextButton }, on: { [string]: number } = {}, {}
	for _, storm in Storms.List do
		table.insert(list2, { "storm", storm.id, storm.storm, storm.color:Lerp(Ui.Ink, 0.3) })
	end
	local grid = Instance.new("ScrollingFrame") -- there are more than fit
	grid.Name = "List"
	grid.Position, grid.Size = UDim2.fromOffset(0, 58), UDim2.fromOffset(690, 246)
	grid.BackgroundTransparency, grid.BorderSizePixel, grid.ScrollBarThickness = 1, 0, 8
	grid.CanvasSize = UDim2.fromOffset(0, math.ceil(#list2 / 3) * 72 + 6)
	grid.Parent = events
	for i, one: any in list2 do
		local button = Ui.button(one[1] .. one[2], one[3], UDim2.fromOffset(4 + (i - 1) % 3 * 226, 4 + (i - 1) // 3 * 72), UDim2.fromOffset(216, 60), ZERO, one[4], grid, 20)
		if one[1] == "storm" then
			storms[one[2]] = button
		end
		button.Activated:Connect(function()
			local stop = one[1] == "storm" and on[one[2]] ~= nil
			Ask:FireServer("creator", "event", { event = if stop then "calm" else one[1], id = one[2], all = all })
		end)
	end
	-- As many at once as you like. One that's on shows its time, and pressing it again stops it.
	local calm = Ui.button("Calm", "STOP ALL DISASTERS", UDim2.fromOffset(0, 312), UDim2.fromOffset(682, 56), ZERO, Ui.Red, events, 26)
	calm.Activated:Connect(function()
		Ask:FireServer("creator", "event", { event = "calm", id = "", all = all })
	end)
	local function light()
		table.clear(on)
		for _, one in Storms.read(Workspace:GetAttribute("Storms")) do
			on[one.storm.id] = one.ends
		end
		local now = Workspace:GetServerTimeNow()
		for id, button in storms do
			local storm, ends = Storms.ById[id], on[id]
			Ui.say(button, if ends then `{storm.storm}\nTAP TO STOP: {math.max(0, math.ceil(ends - now))}s` else storm.storm)
			button.BackgroundColor3 = if ends then Ui.Green else storm.color:Lerp(Ui.Ink, 0.3)
		end
		calm.Visible = next(on) ~= nil
	end
	Workspace:GetAttributeChangedSignal("Storms"):Connect(light)
	light()
	task.spawn(function()
		while true do
			task.wait(1)
			if panel.frame.Visible and events.Visible and next(on) then
				light()
			end
		end
	end)

	-- MESSAGE
	local message = pages.MESSAGE
	local words = input("Message", "Write to everyone in every server", UDim2.fromOffset(0, 4), UDim2.fromOffset(682, 170), message)
	words.TextYAlignment = Enum.TextYAlignment.Top
	Ui.button("Send", "SEND TO ALL SERVERS", UDim2.fromOffset(0, 192), UDim2.fromOffset(682, 66), ZERO, Ui.Green, message, 30).Activated:Connect(function()
		if words.Text ~= "" then
			Ask:FireServer("creator", "say", { words = words.Text })
			words.Text = ""
		end
	end)
	panel.draw = nil
	open("GIVE")
	people()
end

function CreatorPanel.start()
	-- A badge in front of the creator's name in the chat, for everyone
	TextChatService.OnIncomingMessage = function(message: TextChatMessage)
		local source = message.TextSource
		local from = source and Players:GetPlayerByUserId(source.UserId)
		if from and from:GetAttribute("Creator") then
			local new = Instance.new("TextChatMessageProperties")
			new.PrefixText = `<font color="#FFC83C"><b>[CREATOR]</b></font> {message.PrefixText}`
			return new
		end
		return nil :: any
	end
	local made = false
	local function check()
		if player:GetAttribute("Creator") and not made then
			made = true
			build()
			Hud.creator(function()
				if Panels.opened() == "Creator" then
					Panels.close()
				else
					Panels.show("Creator")
				end
			end)
		end
	end
	player:GetAttributeChangedSignal("Creator"):Connect(check)
	check()
end

return CreatorPanel
