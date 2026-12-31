--!strict
-- What you can use at the end of the safe zone with the purple machine: the Fuse Machine, the
-- Jingle Egg, Invite a Friend and the Free Gift. And what you only see on the grass while you race.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Days = require(Shared:WaitForChild("Days"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Items = require(Shared:WaitForChild("Items"))
local Themes = require(Shared:WaitForChild("Themes"))
local Hud = require(script.Parent.Hud)
local Panels = require(script.Parent.Panels)
local State = require(script.Parent.State)

local player = Players.LocalPlayer
local PlazaView = {}

-- Something to hold E at
local function use(at: BasePart, height: number, name: string, action: string, words: string, reach: number, press: (Player) -> ()): ProximityPrompt
	local spot = Instance.new("Attachment")
	spot.Position = Vector3.new(0, height, 0)
	spot.Parent = at
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText, prompt.ObjectText = action, ""
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.35
	prompt.MaxActivationDistance = reach
	prompt.RequiresLineOfSight = false
	prompt.PromptShown:Connect(function()
		Hud.offer(prompt, words)
	end)
	prompt.PromptHidden:Connect(function()
		Hud.offer(nil)
	end)
	prompt.Triggered:Connect(press)
	prompt.Parent = spot
	return prompt
end

function PlazaView.start()
	local map = Workspace:WaitForChild("Map")
	local function label(place: Instance, name: string): TextLabel
		return (place:WaitForChild("Floating") :: any):WaitForChild("Above"):WaitForChild(name)
	end
	local fuse, egg, friend, gift = map:WaitForChild("Fuse"), map:WaitForChild("LuckyEgg"), map:WaitForChild("Invite"), map:WaitForChild("Gift")
	use(fuse:WaitForChild("Zone") :: BasePart, 0, "Fuse", "Fuse", "HOLD TO\nFUSE", 13, function()
		Panels.show("Fuse")
	end)
	use(egg:WaitForChild("Stand") :: BasePart, 5, "Lucky Block", "Look inside", "HOLD TO\nLOOK", 13, function()
		Panels.show("LuckyBlock")
	end)
	use(friend:WaitForChild("Spot") :: BasePart, 3, "Invite", "Invite", "HOLD TO\nINVITE", 11, function()
		local ok, may = pcall(function()
			return SocialService:CanSendGameInviteAsync(player)
		end)
		if not ok or not may or not pcall(function()
			SocialService:PromptGameInvite(player)
		end) then
			Hud.toast("Roblox can't send invites from here", "info")
		end
	end)
	local present = use(gift:WaitForChild("Spot") :: BasePart, 1, "Gift", "Open", "HOLD TO\nOPEN", 13, function()
		Panels.show("Prizes")
	end)
	label(friend, "Sub1").Text = `1 Friend = +{math.floor(Config.FriendBoost * 100 + 0.5)}% Money`
	label(egg,"Words").Text = "Lucky Block"
	label(egg, "Sub1").Text = `\u{E002} {Items.Products.block.robux}`
	label(egg, "Sub2").Text = "View weekly rewards"
	local week = (map:WaitForChild("Plaza"):WaitForChild("WeekBoard") :: any):WaitForChild("Sign"):WaitForChild("Words") :: TextLabel

	-- The lanes and BACK TO BASE only matter in a race
	local gate = map:WaitForChild("Gate")
	local function lanes()
		local racing = player:GetAttribute("Racing") == true
		for _, one in gate:GetChildren() do
			if one.Name == "LaneSide" or one.Name == "LaneFront" or one.Name == "ExitMat" or one.Name == "StartLine" then
				(one :: BasePart).LocalTransparencyModifier = if racing then 0 else 1
				local sign = one:FindFirstChild("Sign")
				if sign then
					(sign :: SurfaceGui).Enabled = racing
				end
			end
		end
		for _, thing in { fuse, egg, friend, gift } do -- no buttons from the plaza while you run
			for _, one in thing:GetDescendants() do
				if one:IsA("ProximityPrompt") then
					one.Enabled = not racing
				end
			end
		end
	end
	player:GetAttributeChangedSignal("Racing"):Connect(lanes)
	lanes()

	while true do
		local now = Workspace:GetServerTimeNow()
		week.Text = `NEXT THEME\nStarts In: {Themes.countdown(now)}`
		local state = State.now
		if state then
			local ready = Days.today(now) > state.prizeDay
			label(gift, "Sub1").Text = if ready then "Open it!" else "Come back tomorrow!"
			label(gift, "Sub2").Text = `Day {(if ready then state.prizes else math.max(0, state.prizes - 1)) % 7 + 1} of 7`
			present.ActionText = if ready then "Open" else "Look"
		end
		task.wait(1)
	end
end

return PlazaView
