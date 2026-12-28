--!strict
-- Tells the story: a chapter's name across the screen, then a few lines from
-- Kairo. He stops as soon as you start something else.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Bosses = require(Shared:WaitForChild("Bosses"))
local List = require(Shared:WaitForChild("Story"))
local Chrome = require(script.Parent.Chrome)
local Glow = require(script.Parent.Glow)
local Guide = require(script.Parent.Guide)
local Kairo = require(script.Parent.Kairo)
local Speech = require(script.Parent.Speech)
local Panels = require(script.Parent.Panels)
local Ui = require(script.Parent.Ui)
local Waypoint = require(script.Parent.Waypoint)

local TITLE_SECONDS = 4.5
local GOAL_SECONDS = 45
local BLOOM = Color3.fromRGB(255, 176, 208)

local player = Players.LocalPlayer
local Story = {}
local goalUntil = 0
local telling = 0

local function chapter(): number
	return player:GetAttribute("Chapter") :: number? or 0
end

local function busy(): boolean
	return Guide.touring() or player:GetAttribute("Arena") ~= nil or player:GetAttribute("Station") ~= nil or player:GetAttribute("TowerFloor") ~= nil
end

-- What to do next in the story, or nil once it's over
function Story.goal(): string?
	local now = List.Chapters[chapter() + 1]
	return now and `Chapter {chapter() + 1}: {now.goal}`
end

-- Does the story need the boss that's next, or awake now?
local function wantsBoss(): Bosses.Boss?
	local boss = Bosses.find(Workspace:GetAttribute("Boss") :: string?)
	local now = chapter() + 1
	if now == 1 or now < List.Last and boss.element and Panels.count("BossWins", boss.element) == 0 then
		return boss
	end
	return nil
end

-- The goal, but only while you can do it: a boss you need is awake, or the Hush is
-- waiting in the tower. Never something you'd have to stand around for.
function Story.status(): string?
	if busy() or not List.Chapters[chapter() + 1] or Panels.stat("Level") < List.StartLevel then
		return nil
	end
	local awake = Workspace:GetAttribute("GuardianUntil") ~= nil and wantsBoss() ~= nil
	local hush = chapter() + 1 == List.Last and os.clock() < goalUntil
	return if awake or hush then Story.goal() else nil
end

-- The island of the boss that's awake, or nil
function Story.boss(): Waypoint.Goal?
	if Workspace:GetAttribute("GuardianUntil") == nil then
		return nil
	end
	local boss = Bosses.find(Workspace:GetAttribute("Boss") :: string?)
	local zone = Workspace:WaitForChild("Map"):WaitForChild("Zones"):FindFirstChild(Bosses.zone(boss))
	if not zone or not zone:IsA("BasePart") then
		return nil
	end
	return { at = Vector3.new(zone.Position.X, 0.5, zone.Position.Z), way = boss.id }
end

-- Where to walk for the story, if it needs that boss
function Story.where(): Waypoint.Goal?
	return if wantsBoss() then Story.boss() else nil
end

-- Once the Hush is beaten, the Spirit Tree blooms for you.
local function bloom()
	local tree = Workspace:WaitForChild("Map"):WaitForChild("SpiritTree")
	for _, part in tree:GetChildren() do
		if part:IsA("BasePart") and string.sub(part.Name, 1, 6) == "Leaves" then
			TweenService:Create(part, TweenInfo.new(3), { Color = part.Color:Lerp(BLOOM, 0.75) }):Play()
		end
	end
	local crown = tree:FindFirstChild("TreeCrown")
	if crown then
		Glow.motes(crown, BLOOM, 14)
	end
end

function Story.start(gui: Instance)
	local banner = Ui.frame("Chapter", UDim2.fromScale(0.5, 0.24), UDim2.fromOffset(760, 110), Vector2.new(0.5, 0.5), gui)
	banner.BackgroundTransparency = 1
	banner.Visible = false
	local small = Ui.label("Number", UDim2.fromOffset(0, 0), UDim2.fromOffset(760, 30), 22, banner)
	small.TextColor3 = Ui.Gold
	small.TextStrokeTransparency = 0.2
	local setTitle = Chrome.line("Title", UDim2.fromOffset(0, 30), UDim2.fromOffset(760, 70), 48, banner)

	local function tell(lines: { string }, next: number)
		telling += 1
		local mine = telling
		while busy() do
			task.wait(0.5)
			if telling ~= mine then
				return
			end
		end
		task.wait(1.5)
		for _, line in lines do
			if telling ~= mine or busy() then
				break
			end
			Speech.wait(Kairo.say(line) + 0.4)
		end
		local coming = List.Chapters[next]
		if coming and telling == mine and not busy() then
			small.Text = `CHAPTER {next}`
			setTitle(coming.title)
			goalUntil = os.clock() + GOAL_SECONDS
			banner.Visible = true
			task.wait(TITLE_SECONDS)
			banner.Visible = false
		end
	end

	local known: number? = nil
	local ready: boolean? = nil
	local function check()
		if not player:GetAttribute("Loaded") then
			return
		end
		local now = chapter()
		local able = player:GetAttribute("Tutorial") == 1 and (player:GetAttribute("Level") :: number? or 1) >= List.StartLevel
		if known and now > known then
			task.spawn(tell, List.Chapters[now].after, now + 1)
		elseif ready == false and able and now == 0 then
			task.spawn(tell, List.Opening, 1)
		end
		if now == List.Last and known ~= now then
			task.spawn(bloom)
		end
		known, ready = now, able
	end
	for _, attribute in { "Loaded", "Chapter", "Tutorial", "Level" } do
		player:GetAttributeChangedSignal(attribute):Connect(check)
	end
	check()
end

return Story
