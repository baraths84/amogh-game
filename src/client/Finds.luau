--!strict
-- Five seconds of glory: what everyone nearby sees around you when you find a
-- new pet. Rarer pets get more of it. Also puts the server's news in chat.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local Workspace = game:GetService("Workspace")

local Pets = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Pets"))
local Glow = require(script.Parent.Glow)

local SECONDS = 5
local VIEW_DISTANCE = 120
local RANK = { Common = 1, Rare = 2, Epic = 3, Mythic = 4, Limited = 4 } :: { [string]: number }

local Finds = {}

local function celebrate(who: Player)
	local id, at = string.match(who:GetAttribute("NewPet") :: string? or "", "^(.-),(.+)$")
	local pet = if id then Pets.find(id) else nil
	local root = who.Character and who.Character:FindFirstChild("HumanoidRootPart")
	local camera = Workspace.CurrentCamera
	if
		not pet
		or not root
		or not root:IsA("BasePart")
		or not camera
		or Workspace:GetServerTimeNow() - (tonumber(at) or 0) > SECONDS
		or (camera.CFrame.Position - root.Position).Magnitude > VIEW_DISTANCE
	then
		return
	end
	local rank = RANK[pet.rarity]
	local folder = Instance.new("Folder")
	folder.Name = "NewPet"
	local floor = Glow.hidden("Floor", folder)
	floor.Size = Vector3.new(4, 0.4, 4)
	local motes = Glow.motes(floor, pet.accent, 8 + rank * 5)
	local ring = Glow.ring(3.4, pet.accent, folder)
	local orbs = {}
	for _ = 1, 2 + rank do
		table.insert(orbs, Glow.orb(pet.accent, folder, 0.35, 0.6))
	end
	local halo = if rank >= 3 then Glow.halo(1.8, Pets.Rarities[pet.rarity], folder) else nil
	folder.Parent = Workspace
	Glow.sparks(root.Position, pet.accent, 10 + rank * 8, 20)
	local started = os.clock()
	local running: RBXScriptConnection
	running = RunService.PreSimulation:Connect(function()
		local age = os.clock() - started
		if age >= SECONDS or not root.Parent then
			running:Disconnect()
			folder:Destroy()
			return
		end
		motes.Enabled = age < SECONDS - 1.5
		local size = math.min(1, age * 3, (SECONDS - age) * 2)
		local under = CFrame.new(root.Position - Vector3.new(0, 2.7, 0))
		floor.CFrame = under
		ring.anchor.CFrame = under * CFrame.new(0, 2.6 + math.sin(age * 2) * 2.2, 0) * CFrame.Angles(0, age * 2, 0)
		for i, orb in orbs do
			local angle = age * 2.4 + i * math.pi * 2 / #orbs
			orb.CFrame = under * CFrame.new(math.cos(angle) * 3 * size, 1 + (age * 0.9 + i) % 5, math.sin(angle) * 3 * size)
		end
		if halo then
			halo.CFrame = CFrame.new(root.Position + Vector3.new(0, 3.4, 0)) * CFrame.Angles(0, age, 0)
		end
	end)
end

function Finds.start()
	local function watch(who: Player)
		who:GetAttributeChangedSignal("NewPet"):Connect(function()
			celebrate(who)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, who in Players:GetPlayers() do
		watch(who)
	end
	local announce = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Announce") :: RemoteEvent
	announce.OnClientEvent:Connect(function(message: string)
		local channels = TextChatService:FindFirstChild("TextChannels")
		local general = channels and channels:FindFirstChild("RBXGeneral")
		if general and general:IsA("TextChannel") then
			local safe = string.gsub(string.gsub(message, "&", "&amp;"), "<", "&lt;")
			general:DisplaySystemMessage(`<font color="#FFD746">{safe}</font>`)
		end
	end)
end

return Finds
