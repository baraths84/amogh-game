--!strict
-- The Under's story, as you see it: the echoes and what they say, Suri's
-- letters, tall lights to walk to, and rivers that shine again as you free people.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local List = require(Shared:WaitForChild("Deep"))
local Worlds = require(Shared:WaitForChild("Worlds"))
local Chrome = require(script.Parent.Chrome)
local Faces = require(script.Parent.Faces)
local Finale = require(script.Parent.Finale)
local Glow = require(script.Parent.Glow)
local Kairo = require(script.Parent.Kairo)
local Panels = require(script.Parent.Panels)
local People = require(script.Parent.People)
local Sounds = require(script.Parent.Sounds)
local Speech = require(script.Parent.Speech)
local Sunset = require(script.Parent.Sunset)
local Ui = require(script.Parent.Ui)

local rgb = Color3.fromRGB
local GHOST, PAPER = rgb(150, 226, 230), rgb(255, 236, 196)
local TALK_REACH = 17
local SURI = 5 -- the chapter where you choose where she goes
local AGAIN = 45 -- seconds before someone repeats themselves

type Figure = { person: People.Person, at: Vector3, tag: TextLabel, seed: number, solid: boolean? }

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("World") :: RemoteEvent
local Deep = {}
local folder: Folder
local figures: { [string]: Figure } = {}
local beams: { [string]: BasePart } = {}
local pages: { [number]: { anchor: BasePart, sheet: BasePart } } = {}
local spoke: { [string]: number } = {}
local telling = 0
local choice: Frame

local function rootOf(): BasePart?
	local character = player.Character
	local part = character and character:FindFirstChild("HumanoidRootPart")
	return if part and part:IsA("BasePart") then part else nil
end

local function under(): boolean
	return player:GetAttribute("World") == "Under"
end

local function busy(): boolean
	return player:GetAttribute("Arena") ~= nil or player:GetAttribute("Trial") ~= nil
end

local function chapter(): number
	return Panels.stat("Deep")
end

local function free(id: string): boolean
	return Panels.count("Echoes", id) > 0
end

-- Says a few lines, and stops if you start something
local function tell(who: string, lines: { string }, after: (() -> ())?)
	telling += 1
	local mine = telling
	task.spawn(function()
		for _, line in lines do
			while busy() and telling == mine do
				task.wait(0.4)
			end
			if telling ~= mine then
				return
			end
			if who == Kairo.name() then
				Speech.wait(Kairo.say(line) + 0.4)
			else
				local seconds = Speech.readingTime(line)
				Speech.say(who, line, seconds)
				Speech.wait(seconds + 0.4)
			end
		end
		if after and telling == mine then
			after()
		end
	end)
end

-- An echo is see-through until you set them free.
local function ghostly(figure: Figure, solid: boolean)
	if figure.solid == solid then
		return
	end
	figure.solid = solid
	for _, part in figure.person.parts do
		local own = part:GetAttribute("Own")
		if not own then
			part:SetAttribute("Own", part.Color)
			own = part.Color
		end
		part.Color = if solid then own :: Color3 else (own :: Color3):Lerp(GHOST, 0.6)
		part.Transparency = if solid then 0 else 0.4
	end
end

local function make(id: string, name: string, title: string, at: Vector3, color: Color3): Figure
	local person = People.build("Echo" .. name, Faces[id])
	local tag = Instance.new("BillboardGui")
	tag.Name = "Tag"
	tag.Size = UDim2.fromScale(7, 1.7)
	tag.StudsOffset = Vector3.new(0, 1.9, 0)
	tag.LightInfluence = 0
	tag.MaxDistance = 80
	local text = Ui.label("Text", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 20, tag)
	text.Text = `{string.upper(name)}\n{title}`
	text.TextScaled = true
	text.TextColor3 = color
	text.TextStrokeTransparency = 0.3
	tag.Parent = person.head
	local parts, places: { CFrame } = {}, {}
	People.place(person, CFrame.new(at), People.idle(0), parts, places)
	for i, part in parts do
		part.CFrame = places[i]
	end
	Speech.face(name, person.folder, person.head)
	local new: Figure = { person = person, at = at, tag = text, seed = #name * 1.7, solid = nil }
	figures[id] = new
	return new
end

-- Everyone breathes, and turns to look at you.
local function move()
	local root = rootOf()
	if not root then
		return
	end
	for _, figure in figures do
		local gap = root.Position - figure.at
		if gap.Magnitude < 90 then
			local flat = Vector3.new(gap.X, 0, gap.Z)
			local facing = if flat.Magnitude > 0.5 then flat.Unit else Vector3.zAxis
			local lift = if figure.solid then 0 else 0.5 + math.sin(os.clock() * 1.3 + figure.seed) * 0.25
			local base = figure.at + Vector3.new(0, lift, 0)
			local parts, places = {}, {}
			People.place(figure.person, CFrame.lookAt(base, base + facing), People.idle(figure.seed), parts, places)
			People.move(parts, places)
		end
	end
	for number, page in pages do
		local up = List.Memories[number].at + Vector3.new(0, 1.9 + math.sin(os.clock() * 1.6 + number) * 0.3, 0)
		page.sheet.CFrame = CFrame.new(up) * CFrame.Angles(0.15, os.clock() * 0.9 + number, 0.1)
	end
end

local function beam(name: string, at: Vector3, color: Color3): BasePart
	local new = Glow.solid(name, Vector3.new(160, 2.4, 2.4), color, folder, false)
	new.Shape = Enum.PartType.Cylinder
	new.Material = Enum.Material.Neon
	new.Transparency = 0.72
	new.Anchored, new.CanCollide = true, false
	new.CFrame = CFrame.new(at + Vector3.new(0, 80, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	return new
end

-- From 0 to 1: how much of the Under shines again
function Deep.light(): number
	return math.min(1, #string.split(player:GetAttribute("Echoes") :: string? or "", ",") * 0.15 * (if player:GetAttribute("Echoes") == "" then 0 else 1) + chapter() * 0.08)
end

-- What shines, and how bright the whole place is, depends on who's free.
local function shine()
	local map = Workspace:FindFirstChild("Map")
	local place = map and map:FindFirstChild("Under")
	if not place then
		return
	end
	local slow = TweenInfo.new(4, Enum.EasingStyle.Sine)
	Sunset.under(true, Deep.light())
	TweenService:Create(Lighting, slow, { Brightness = 1.2 + Deep.light() * 0.9, ExposureCompensation = 0.35 + Deep.light() * 0.2 }):Play()
	for i, echo in List.Echoes do
		local on = free(echo.id)
		for _, part in place:GetChildren() do
			if part:IsA("BasePart") then
				if part.Name == "River" .. i then
					TweenService:Create(part, slow, { Transparency = if on then 0.15 else 0.86 }):Play()
				elseif part.Name == "RiverEdge" .. i then
					TweenService:Create(part, slow, { Transparency = if on then 0.5 else 0.93 }):Play()
				elseif part.Name == "GateLight" .. i then
					part.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
					part.Color = if on then echo.color else rgb(60, 66, 88)
				end
			end
		end
	end
end

local function letters()
	for number, letter in List.Memories do
		local have = Panels.count("Letters", tostring(number)) > 0
		local page = pages[number]
		if have and page then
			page.anchor:Destroy()
			page.sheet:Destroy()
			pages[number] = nil
		elseif not have and not page then
			local sheet = Glow.solid("Letter", Vector3.new(1.5, 2, 0.08), PAPER, folder, false)
			sheet.Anchored, sheet.CanCollide = true, false
			for line = 1, 4 do -- a little writing on it
				local ink = Instance.new("SurfaceGui")
				ink.Name = "Ink" .. line
				ink.Face = if line % 2 == 0 then Enum.NormalId.Front else Enum.NormalId.Back
				ink.Parent = sheet
				local row = Ui.frame("Row", UDim2.fromScale(0.14, 0.12 + line * 0.15), UDim2.fromScale(0.72 - line % 3 * 0.12, 0.05), Vector2.zero, ink)
				row.BackgroundColor3, row.BackgroundTransparency = rgb(96, 70, 90), 0
			end
			local anchor = Glow.hidden("LetterGlow", folder)
			anchor.CFrame = CFrame.new(letter.at + Vector3.new(0, 1.6, 0))
			Glow.motes(anchor, PAPER, 6)
			pages[number] = { anchor = anchor, sheet = sheet }
		end
	end
end

local function dress()
	for _, echo in List.Echoes do
		local on = free(echo.id)
		local figure = figures[echo.id] or make(echo.id, echo.name, echo.who, echo.at, echo.color)
		ghostly(figure, on)
		local light = beams[echo.id]
		if not on and not light then
			beams[echo.id] = beam("TallLight", echo.at + Vector3.new(0, 0, 0), echo.color)
		elseif on and light then
			light:Destroy()
			beams[echo.id] = nil
		end
	end
	local waiting = chapter() == SURI - 1
	local ending = player:GetAttribute("DeepEnd")
	if waiting or ending == "light" then
		local figure = figures.suri or make("suri", "Suri", if waiting then "she remembers" else "the light keeper", List.SuriAt, rgb(255, 214, 150))
		ghostly(figure, true)
	end
	if waiting and not beams.suri then
		beams.suri = beam("TallLight", List.SuriAt, rgb(255, 214, 150))
	elseif not waiting and beams.suri :: BasePart? then
		(beams.suri :: BasePart):Destroy()
		beams.suri = nil
	end
	letters()
	shine()
end

local function clear()
	telling += 1
	for id, figure in figures do
		if id ~= "home" then
			figure.person.folder:Destroy()
			figures[id] = nil
		end
	end
	folder:ClearAllChildren()
	table.clear(beams)
	table.clear(pages)
end

-- Up on the islands, if you brought her home
local function home()
	if player:GetAttribute("DeepEnd") == "home" and not figures.home then
		local figure = make("suri", "Suri", "home at last", List.SuriHome, rgb(255, 214, 150))
		figures.suri = nil
		figures.home = figure
		ghostly(figure, true)
	end
end

local HOME = {
	"The big tree got bigger. So did you.",
	"He sings every morning. I pretend to hate it.",
	"I walked to the edge and looked down. It's quiet there now. Good quiet.",
	"I still wake up reaching for a door. Then I hear him snoring.",
}

-- Someone near you has something to say
local function meet()
	local root = rootOf()
	if not root or busy() or Speech.busy() or Panels.isOpen() then
		return
	end
	if not under() then
		local figure = figures.home
		if figure and (root.Position - figure.at).Magnitude < 11 and os.clock() > (spoke.home or 0) then
			spoke.home = os.clock() + AGAIN
			tell("Suri", { HOME[math.random(#HOME)] })
		end
		return
	end
	for _, echo in List.Echoes do
		local on = free(echo.id)
		local key = echo.id .. (if on then "1" else "0")
		if (root.Position - echo.at).Magnitude < TALK_REACH and os.clock() > (spoke[key] or 0) then
			local first = spoke[key] == nil
			spoke[key] = os.clock() + AGAIN * (if on then 1 else 2)
			tell(echo.name, if not on then (if first then echo.meet else { echo.meet[#echo.meet] }) else { echo.later[math.random(#echo.later)] })
			return
		end
	end
	if figures.suri and (root.Position - List.SuriAt).Magnitude < 14 and os.clock() > (spoke.suri or 0) then
		spoke.suri = os.clock() + AGAIN
		if chapter() == SURI - 1 then
			tell("Suri", { "...Suri. You said Suri. That's me, isn't it?", "I was holding a door. I think I can let go of it now.", "What happens now? Nobody's asked me that in a hundred years." }, function()
				choice.Visible = true
				spoke.suri = os.clock() + 12
			end)
		else
			tell("Suri", { ({ "Mind the third pad. It wobbles.", "Somebody fell in yesterday. I had tea ready.", "He visited! He sang. I'd like to report a monster." })[math.random(3)] })
		end
	end
end

-- The next thing to do in the story, or nil once it's told
function Deep.goal(): string?
	local now = List.Chapters[chapter() + 1]
	if not now then
		return nil
	end
	local number = chapter() + 1
	local more = if number == 2 then `  {#string.split(player:GetAttribute("Echoes") :: string? or "", ",")}/{#List.Echoes}`
		elseif number == 3 then `  {math.min(List.Enough, #string.split(player:GetAttribute("Letters") :: string? or "", ","))}/{List.Enough}`
		else ""
	return now.goal .. more
end

-- Where that is, for the arrow. here is where you are.
function Deep.where(here: Vector3): Vector3?
	local spots: { Vector3 } = {}
	local now = chapter() + 1
	if now <= 2 then
		for _, echo in List.Echoes do
			if not free(echo.id) then
				table.insert(spots, echo.at)
			end
		end
	elseif now == 3 then
		for number, letter in List.Memories do
			if Panels.count("Letters", tostring(number)) == 0 then
				table.insert(spots, letter.at)
			end
		end
	elseif now == 5 then
		return List.SuriAt
	elseif now == 6 or Workspace:GetAttribute("HollowUntil") then
		return Worlds.Heart
	elseif (Workspace:GetAttribute("UnderRestUntil") :: number? or 0) > Workspace:GetServerTimeNow() then
		return nil -- they can't be lit yet
	else
		local lit = "," .. (Workspace:GetAttribute("UnderLit") :: string? or "") .. ","
		for number, at in Worlds.Lanterns do
			if not string.find(lit, `,{number},`, 1, true) then
				table.insert(spots, at)
			end
		end
	end
	local best: Vector3?, distance = nil, math.huge
	for _, at in spots do
		if (at - here).Magnitude < distance then
			best, distance = at, (at - here).Magnitude
		end
	end
	return best
end

local function buildChoice(gui: Instance)
	choice = Ui.frame("SuriChoice", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(620, 250), Vector2.new(0.5, 0.5), gui)
	choice.BackgroundColor3, choice.BackgroundTransparency = Ui.Paper, 0
	choice.Visible, choice.Active, choice.ZIndex = false, true, 12
	Ui.outline(choice, Ui.Ink)
	Chrome.line("Title", UDim2.fromOffset(20, 10), UDim2.new(1, -40, 0, 44), 32, choice)("WHERE SHOULD SURI GO?")
	for i, id in { "home", "light" } do
		local ending = List.Endings[id]
		local pick = Ui.button(id, UDim2.fromOffset(20 + (i - 1) * 295, 70), UDim2.fromOffset(285, 160), Vector2.zero, if i == 1 then Ui.Red else Ui.Purple, choice)
		pick.Text = ""
		local name = Ui.label("Name", UDim2.fromOffset(10, 18), UDim2.new(1, -20, 0, 34), 25, pick)
		name.Text = ending.name
		local about = Ui.label("About", UDim2.fromOffset(18, 62), UDim2.new(1, -36, 0, 80), 18, pick)
		about.Text = ending.about
		about.TextWrapped = true
		pick.Activated:Connect(function()
			choice.Visible = false
			tell("Suri", ending.lines, function()
				remote:FireServer(id)
			end)
		end)
	end
end

function Deep.start(gui: Instance)
	folder = Instance.new("Folder")
	folder.Name = "Echoes"
	folder.Parent = Workspace
	buildChoice(gui)
	local banner = Ui.frame("DeepChapter", UDim2.fromScale(0.5, 0.26), UDim2.fromOffset(760, 110), Vector2.new(0.5, 0.5), gui)
	banner.BackgroundTransparency, banner.Visible = 1, false
	local small = Ui.label("Number", UDim2.fromOffset(0, 0), UDim2.fromOffset(760, 30), 22, banner)
	small.TextColor3, small.TextStrokeTransparency = GHOST, 0.2
	local setTitle = Chrome.line("Title", UDim2.fromOffset(0, 30), UDim2.fromOffset(760, 70), 48, banner)
	local bell, deep = Sounds.phonk("Bell", player:WaitForChild("PlayerGui"), 0.8), Sounds.phonk("Deep", player:WaitForChild("PlayerGui"))

	local function announce(number: number)
		local now = List.Chapters[number]
		if now and under() then
			small.Text = `THE UNDER, CHAPTER {number}`
			setTitle(now.title)
			banner.Visible = true
			task.delay(4.5, function()
				banner.Visible = false
			end)
		end
	end

	player:GetAttributeChangedSignal("World"):Connect(function()
		if under() then
			task.wait(0.4) -- the place is still arriving
			dress()
			task.wait(3.6)
			if chapter() == 0 then
				tell(Kairo.name(), List.Arrival, function()
					announce(1)
				end)
			else
				announce(chapter() + 1)
			end
		else
			choice.Visible = false
			clear()
			home()
		end
	end)

	local known: number? = nil
	local freed = 0
	local function changed()
		if not player:GetAttribute("Loaded") then
			return
		end
		local now, echoes = chapter(), if player:GetAttribute("Echoes") == "" then 0 else #string.split(player:GetAttribute("Echoes") :: string? or "", ",")
		if under() then
			dress()
			if echoes > freed then
				bell()
				for _, echo in List.Echoes do
					if free(echo.id) and not spoke[echo.id .. "1"] and spoke[echo.id .. "0"] then
						spoke[echo.id .. "1"] = os.clock() + AGAIN
						Glow.sparks(echo.at + Vector3.new(0, 4, 0), echo.color, 40, 22)
						Glow.ripple(echo.at + Vector3.new(0, 0.4, 0), echo.color, 26, 1.8)
						tell(echo.name, echo.free)
					end
				end
			end
		end
		if known and now > known then
			local lines = List.Chapters[now].after
			if now == SURI then
				local ending = List.Endings[player:GetAttribute("DeepEnd") :: string? or ""] or List.Endings.home
				lines = table.clone(ending.kairo)
				table.move(List.Stirring, 1, #List.Stirring, #lines + 1, lines)
			end
			task.spawn(function()
				task.wait(0.5)
				while Speech.busy() or busy() do -- let the echo finish
					task.wait(0.3)
				end
				tell(Kairo.name(), lines, function()
					announce(now + 1)
				end)
			end)
		end
		known, freed = now, echoes
	end
	for _, name in { "Loaded", "Deep", "Echoes", "Letters", "DeepEnd" } do
		player:GetAttributeChangedSignal(name):Connect(changed)
	end
	task.spawn(function()
		changed()
		if not under() then
			home()
		end
	end)

	remote.OnClientEvent:Connect(function(what: string, number: any)
		local letter = what == "Letter" and List.Memories[number]
		if letter then
			bell()
			tell("Suri's letter", { letter.text })
		elseif what == "Together" then -- the four of them, one after another
			telling += 1
			bell()
			task.spawn(function()
				for _, echo in List.Echoes do
					Speech.say(echo.name, List.Together[echo.id], 1.5)
					local root = rootOf()
					if root then
						Glow.ripple(root.Position - Vector3.new(0, 2.6, 0), echo.color, 16, 0.9, nil, 0.4)
					end
					Speech.wait(1.6)
				end
			end)
		elseif what == "Finale" then
			telling += 1
			task.wait(1.6)
			Finale.play()
			tell(Kairo.name(), { "That's everyone. Every single one. I don't know how to thank you.", "Keep gaining aura, champion. Just in case." })
		end
	end)
	Workspace:GetAttributeChangedSignal("HollowPhase"):Connect(function()
		local final = Workspace:GetAttribute("LastFight") == true
		local line = (if final then List.LastWords else List.Phases)[Workspace:GetAttribute("HollowPhase") :: number? or 1]
		if line and player:GetAttribute("Arena") == "Under" then
			deep()
			Speech.say(if final then "Echo of the Hush" else "The Hollow", line, 3.4)
		end
	end)

	RunService.PreSimulation:Connect(move)
	task.spawn(function()
		while true do
			task.wait(0.5)
			meet()
		end
	end)
end

return Deep
