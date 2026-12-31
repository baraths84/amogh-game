--!strict
-- The window of the Fuse Machine: tap three of your brainrots, see what can come out and how likely it is, and fuse.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Hud = require(script.Parent.Hud)
local Panels = require(script.Parent.Panels)
local Runner = require(script.Parent.Runner)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ask = Remotes:WaitForChild("Ask") :: RemoteEvent
local PURPLE = Color3.fromRGB(112, 52, 208)
local ZERO = Vector2.zero
local WAYS = { Color3.fromRGB(255, 120, 110), Color3.fromRGB(141, 242, 90), Color3.fromRGB(110, 205, 255), Color3.fromRGB(255, 214, 64) }

local FusePanel = {}
local chosen: { number } = {}

function FusePanel.start()
	local panel = Panels.window("Fuse", "FUSE MACHINE", 820, 540, PURPLE, function()
		table.clear(chosen)
	end)
	local body = panel.body
	local hint = Ui.text("Hint", `Put in {Config.Fuse.needs} brainrots. What comes out can be better or worse!`, UDim2.fromOffset(0, -2), UDim2.new(1, 0, 0, 28), 21, body, Color3.fromRGB(255, 240, 170))
	local spots: { Frame } = {}
	for i = 1, Config.Fuse.needs do
		spots[i] = Ui.box(`Spot{i}`, UDim2.fromOffset((i - 1) * 140, 34), UDim2.fromOffset(118, 146), ZERO, PURPLE:Lerp(Ui.Ink, 0.45), body, 14)
		if i < Config.Fuse.needs then
			Ui.text("Plus", "+", UDim2.fromOffset((i - 1) * 140 + 116, 80), UDim2.fromOffset(26, 50), 36, body)
		end
	end
	Ui.text("Equals", "=", UDim2.fromOffset(398, 54), UDim2.fromOffset(36, 54), 46, body)
	-- Everything that can come out, with its chance above it
	local outs: { { box: Frame, chance: TextLabel, name: TextLabel } } = {}
	for i, way in Config.Fuse.ways do
		local x = 438 + (i - 1) * 85
		local color = WAYS[i]
		outs[i] = {
			chance = Ui.text(`Chance{i}`, `{way.chance}%`, UDim2.fromOffset(x, 28), UDim2.fromOffset(80, 24), 21, body, color),
			box = Ui.box(`Result{i}`, UDim2.fromOffset(x, 52), UDim2.fromOffset(80, 88), ZERO, color:Lerp(Ui.Ink, 0.4), body, 12),
			name = Ui.text(`Way{i}`, way.name, UDim2.fromOffset(x - 3, 53), UDim2.fromOffset(86, 16), 13, body, color),
		}
		outs[i].name.ZIndex = 3
	end
	local fuse = Ui.button("Fuse", "FUSE", UDim2.fromOffset(438, 145), UDim2.fromOffset(335, 44), ZERO, Ui.Green, body, 25)
	local bag = Panels.grid("Bag", UDim2.fromOffset(0, 194), UDim2.new(1, 0, 1, -194), 112, body)
	local drawn = ""

	local function draw(state: State.State)
		-- Forget the ones that are gone
		for i = #chosen, 1, -1 do
			local here = false
			for _, item in state.items do
				here = here or item.id == chosen[i]
			end
			if not here then
				table.remove(chosen, i)
			end
		end
		local may = state.maySpin -- where Roblox doesn't allow chances, it's always the BETTER one
		local look = `{table.concat(chosen, ",")}/{may}`
		for _, item in state.items do
			look ..= `{item.id}:{item.level} `
		end
		local kinds = {}
		for _, id in chosen do
			for _, item in state.items do
				if item.id == id then
					table.insert(kinds, item.kind)
				end
			end
		end
		local ways, price = Economy.fuse(kinds)
		Ui.say(fuse, if #kinds < Config.Fuse.needs then `PICK {Config.Fuse.needs - #kinds}` elseif ways then `FUSE ${Economy.short(price)}` else "NO BETTER ONE")
		fuse.BackgroundColor3 = if ways and state.money >= price then Ui.Green else Ui.Grey
		if look == drawn then
			return
		end
		drawn = look
		for i, spot in spots do
			Panels.clear(spot)
			local kind = kinds[i]
			if kind then
				local one = Panels.cell(kind, 1, spot, `${Economy.rate(Brainrots.ById[kind].income)}/s`)
				one.Size = UDim2.fromScale(1, 1)
				one.Activated:Connect(function()
					table.remove(chosen, i)
					draw(State.now :: State.State)
				end)
			else
				Ui.text("Empty", "?", UDim2.new(), UDim2.fromScale(1, 1), 60, spot, PURPLE:Lerp(Ui.White, 0.4))
			end
		end
		hint.Text = if may then `Put in {Config.Fuse.needs} brainrots. It can come out better or worse, and you can't trade it!` else `Put in {Config.Fuse.needs} brainrots. You get one that earns more than all of them!`
		for i, one in outs do
			Panels.clear(one.box)
			local shown = may or i == 2
			one.box.Visible, one.chance.Visible, one.name.Visible = shown, shown, shown
			one.chance.Text = if may then `{Config.Fuse.ways[i].chance}%` else "100%"
			if ways then
				Panels.cell(ways[i], 1, one.box, `${Economy.rate(Brainrots.ById[ways[i]].income)}/s`).Size = UDim2.fromScale(1, 1)
			else
				Ui.text("Empty", "?", UDim2.fromScale(0, 0.1), UDim2.fromScale(1, 0.9), 44, one.box)
			end
		end
		Panels.clear(bag)
		local any = false
		for _, item in state.items do
			local one = Brainrots.ById[item.kind]
			if one.limited or one.bound or table.find(chosen, item.id) then
				continue
			end
			any = true
			Panels.cell(item.kind, math.floor(math.log10(Economy.earns(item.kind, item.level)) * 1000), bag, `Lv {item.level}  ${Economy.rate(Economy.earns(item.kind, item.level))}/s`).Activated:Connect(function()
				if #chosen < Config.Fuse.needs then
					table.insert(chosen, item.id)
					Sounds.play("Pop")
					draw(State.now :: State.State)
				end
			end)
		end
		if not any and #chosen == 0 then
			local cell = Ui.group("None", UDim2.new(), UDim2.fromScale(1, 1), ZERO, bag)
			Ui.text("Words", "Race for brainrots first!", UDim2.new(), UDim2.fromOffset(420, 60), 26, cell).TextXAlignment = Enum.TextXAlignment.Left
		end
	end
	panel.draw = draw
	fuse.Activated:Connect(function()
		if #chosen == Config.Fuse.needs then
			Ask:FireServer("fuse", chosen)
		end
	end);
	(Remotes:WaitForChild("Race") :: RemoteEvent).OnClientEvent:Connect(function(what: string, kind: any, way: any)
		if what == "fused" then
			table.clear(chosen)
			Panels.close()
			local one = Brainrots.ById[kind]
			Sounds.play(if way == 1 then "Pop" else "Win", 1, 0.8)
			Hud.alert(`{if way == 1 then "OH NO, WORSE!" else `{Config.Fuse.ways[way].name}!`}\n{string.upper(one.name)}\n${Economy.rate(one.income)} A SECOND`, Brainrots.RarityById[one.rarity].color)
			task.delay(3, function()
				Hud.alert(nil)
			end)
		end
	end)
	-- Walking away closes it
	local zone = Workspace:WaitForChild("Map"):WaitForChild("Fuse"):WaitForChild("Zone") :: BasePart
	RunService.Heartbeat:Connect(function()
		if Panels.opened() == "Fuse" then
			local root = Runner.body()
			if Runner.racing or (root and (root.Position - zone.Position).Magnitude > 26) then
				table.clear(chosen)
				Panels.close()
			end
		end
	end)
end

return FusePanel
