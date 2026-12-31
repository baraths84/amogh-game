-- A tiny stand-in for Roblox: enough to run the real scripts outside Studio.
-- It has a fake clock, so minutes of play take no time at all.
local clock = 100
local CLIENT = nil
local queue = {}
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		error(debug.traceback(co, tostring(err)), 0)
	end
end
local task = {}
function task.spawn(f, ...)
	resume(if type(f) == "thread" then f else coroutine.create(f), ...)
end
function task.wait(seconds)
	local started = clock
	table.insert(queue, { at = clock + math.max(seconds or 0, 1 / 60), co = coroutine.running() })
	coroutine.yield()
	return clock - started
end
function task.delay(seconds, f)
	table.insert(queue, { at = clock + seconds, co = coroutine.create(f) })
end
function task.defer(f, ...) task.delay(0, f) end
local function stopEverything() table.clear(queue) end
local function advance(seconds)
	local stop = clock + seconds
	while true do
		local index
		for i, item in queue do
			if item.at <= stop and (not index or item.at < queue[index].at) then
				index = i
			end
		end
		if not index then
			break
		end
		local item = table.remove(queue, index)
		clock = math.max(clock, item.at)
		resume(item.co)
	end
	clock = stop
end
local os = { clock = function() return clock end, time = function() return math.floor(clock) + 1000000 end, date = os.date }

-- Roblox refuses a sequence that doesn't go from exactly 0 to exactly 1 in order, or has over 20 points
local seq = {}
local function sequence(name, one)
	return { new = function(first, last)
		local points = first
		if type(first) ~= "table" or getmetatable(first) or one(first) then points = { { 0, first }, { 1, if last == nil then first else last } } end
		if #points < 2 or #points > 20 then error(`{name}: needs 2 to 20 keypoints, not {#points}`) end
		if points[1][1] ~= 0 or math.abs(points[#points][1] - 1) > 1e-6 then error(`{name} must start at 0 and end at 1`) end
		for i, point in points do
			if not (point[1] == point[1]) or (i > 1 and point[1] < points[i - 1][1]) then error(`{name}: all keypoints must be ordered by time`) end
			if point[2] == nil then error(`{name}: a keypoint has no value`) end
		end
		return setmetatable({ kind = name, points = points, table.unpack(if type(first) == "table" and not getmetatable(first) then { first } else { first, last }) }, seq)
	end }
end
local NumberSequenceKeypoint = { new = function(...) return { ... } end }
local Vector3 = {}
local v3 = {}
function Vector3.new(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, v3)
end
v3.__index = function(self, key)
	local m = math.sqrt(self.X ^ 2 + self.Y ^ 2 + self.Z ^ 2)
	if key == "Magnitude" then return m end
	if key == "Unit" then return Vector3.new(self.X / m, self.Y / m, self.Z / m) end
	error("Vector3 has no " .. key)
end
v3.__add = function(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
v3.__sub = function(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
v3.__mul = function(a, n) if type(a) == "number" then a, n = n, a end if type(n) ~= "number" then return Vector3.new(a.X * n.X, a.Y * n.Y, a.Z * n.Z) end return Vector3.new(a.X * n, a.Y * n, a.Z * n) end
Vector3.zero = Vector3.new()
Vector3.xAxis, Vector3.zAxis = Vector3.new(1, 0, 0), Vector3.new(0, 0, 1)
Vector3.one = Vector3.new(1, 1, 1)

v3.__unm = function(a) return Vector3.new(-a.X, -a.Y, -a.Z) end
v3.__div = function(a, n) return a * (1 / n) end
v3.__index = (function(old) return function(self, key)
	if key == "Dot" then return function(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end end
	if key == "Lerp" then return function(a, b, t) return a + (b - a) * t end end
	return old(self, key)
end end)(v3.__index)

-- Position plus a 3x3 rotation, stored row by row
local CFrame = {}
local cf = {}
local function cframe(p, r) return setmetatable({ Position = p, r = r }, cf) end
local IDENTITY = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
local function rotate(r, v)
	return Vector3.new(r[1] * v.X + r[2] * v.Y + r[3] * v.Z, r[4] * v.X + r[5] * v.Y + r[6] * v.Z, r[7] * v.X + r[8] * v.Y + r[9] * v.Z)
end
local function times(a, b)
	local out = {}
	for row = 0, 2 do for col = 1, 3 do
		out[row * 3 + col] = a[row * 3 + 1] * b[col] + a[row * 3 + 2] * b[col + 3] + a[row * 3 + 3] * b[col + 6]
	end end
	return out
end
function CFrame.new(x, y, z, ...)
	if ... then return cframe(Vector3.new(x, y, z), { ... }) end
	return cframe(if type(x) == "table" then x else Vector3.new(x, y, z), IDENTITY)
end
function CFrame.Angles(x, y, z)
	local cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
	return cframe(Vector3.zero, times(times({ 1, 0, 0, 0, cx, -sx, 0, sx, cx }, { cy, 0, sy, 0, 1, 0, -sy, 0, cy }), { cz, -sz, 0, sz, cz, 0, 0, 0, 1 }))
end
function CFrame.lookAt(from, to)
	local f = (to - from).Unit
	local flat = math.sqrt(f.X ^ 2 + f.Z ^ 2)
	local rx, rz = -f.Z / flat, f.X / flat
	return cframe(from, { rx, -rz * f.Y, -f.X, 0, rz * f.X - rx * f.Z, -f.Y, rz, rx * f.Y, -f.Z })
end
cf.__sub = function(a, v) return cframe(a.Position - v, a.r) end
CFrame.identity = CFrame.new()
cf.__mul = function(a, b) if not rawget(b, "r") then return a.Position + rotate(a.r, b) end return cframe(a.Position + rotate(a.r, b.Position), times(a.r, b.r)) end
cf.__add = function(a, v) return cframe(a.Position + v, a.r) end
cf.__index = function(self, key)
	if key == "UpVector" then return Vector3.new(self.r[2], self.r[5], self.r[8]) end
	if key == "RightVector" then return Vector3.new(self.r[1], self.r[4], self.r[7]) end
	if key == "LookVector" then return Vector3.new(-self.r[3], -self.r[6], -self.r[9]) end
	if key == "Rotation" then return cframe(Vector3.zero, self.r) end
	if key == "VectorToWorldSpace" then return function(a, v) return rotate(a.r, v) end end
	if key == "VectorToObjectSpace" then return function(a, v) return rotate(a:Inverse().r, v) end end
	if key == "PointToObjectSpace" then return function(a, v) return (a:Inverse() * CFrame.new(v)).Position end end
	if key == "PointToWorldSpace" then return function(a, v) return (a * CFrame.new(v)).Position end end
	if key == "Inverse" then
		return function(a)
			local r = a.r
			local back = { r[1], r[4], r[7], r[2], r[5], r[8], r[3], r[6], r[9] }
			return cframe(rotate(back, a.Position) * -1, back)
		end
	end
	-- Good enough here: poses are only checked once fully blended.
	if key == "Lerp" then return function(a, b, t) return if t >= 0.999 then b else a end end
	if key == "ToEulerAnglesXYZ" then return function(a) local r = a.r return math.atan2(-r[6], r[9]), math.asin(math.clamp(r[3], -1, 1)), math.atan2(-r[2], r[1]) end end
	error("CFrame has no " .. key)
end

local Vector2, v2 = {}, {}
function Vector2.new(x, y) return setmetatable({ X = x or 0, Y = y or 0 }, v2) end
v2.__index = function(self, key) local m = math.sqrt(self.X ^ 2 + self.Y ^ 2) return if key == "Magnitude" then m elseif key == "Unit" then Vector2.new(self.X / m, self.Y / m) else nil end
v2.__add = function(a, b) return Vector2.new(a.X + b.X, a.Y + b.Y) end
v2.__sub = function(a, b) return Vector2.new(a.X - b.X, a.Y - b.Y) end
v2.__mul = function(a, n) if type(a) == "number" then a, n = n, a end return Vector2.new(a.X * n, a.Y * n) end
v2.__div = function(a, n) return Vector2.new(a.X / n, a.Y / n) end
v2.__unm = function(a) return Vector2.new(-a.X, -a.Y) end
v2.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
Vector2.zero = Vector2.new(0, 0)
local UDim = { new = function(s, o) return { Scale = s, Offset = o } end }
local UDim2 = {}
local ud = {}
function UDim2.new(xs, xo, ys, yo) return setmetatable({ X = UDim.new(xs, xo), Y = UDim.new(ys, yo) }, ud) end
ud.__sub = function(a, b) return UDim2.new(a.X.Scale - b.X.Scale, a.X.Offset - b.X.Offset, a.Y.Scale - b.Y.Scale, a.Y.Offset - b.Y.Offset) end
ud.__add = function(a, b) return UDim2.new(a.X.Scale + b.X.Scale, a.X.Offset + b.X.Offset, a.Y.Scale + b.Y.Scale, a.Y.Offset + b.Y.Offset) end
function UDim2.fromScale(x, y) return UDim2.new(x, 0, y, 0) end
function UDim2.fromOffset(x, y) return UDim2.new(0, x, 0, y) end
local Color3 = {}
local color = {}
color.__index = function(self, key)
	if key == "Lerp" then return function(a, b, t)
		return Color3.new(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t)
	end end
	return if key == "R" then self[1] elseif key == "G" then self[2] elseif key == "B" then self[3] else nil
end
function Color3.new(r, g, b) return setmetatable({ r, g, b }, color) end
function Color3.fromHSV(h, s, v) return Color3.new(h, s, v) end
function Color3.fromRGB(r, g, b) return Color3.new(r / 255, g / 255, b / 255) end
function Color3.fromHex(h) return Color3.fromRGB(tonumber(string.sub(h,1,2),16), tonumber(string.sub(h,3,4),16), tonumber(string.sub(h,5,6),16)) end
local pass = { new = function(...) return { ... } end }
local Enum = setmetatable({}, { __index = function(_, group)
	if not ENUMS[group] then error(`Roblox has no Enum.{group}`) end
	return setmetatable({}, { __index = function(_, item)
		if not ENUMS[group][item] and item ~= "Unknown" then error(`Roblox has no Enum.{group}.{item}`) end
		return group .. "." .. item
	end })
end })

local Font, ColorSequenceKeypoint = pass, { new = function(at, color) return { at, color } end }

local Random = { new = function(seed)
	local state = (seed or 5) % 2147483646 + 1
	local self = {}
	function self:NextNumber() state = state * 48271 % 2147483647; return state / 2147483647 end
	function self:NextInteger(low, high) return low + math.floor(self:NextNumber() * (high - low + 1)) end
	return self
end }

local function Signal()
	local handlers = {}
	local signal = {}
	function signal:Connect(f)
		table.insert(handlers, f)
		return { Disconnect = function() local i = table.find(handlers, f) if i then table.remove(handlers, i) end end }
	end
	signal.Once = signal.Connect
	function signal:Fire(...)
		for _, f in table.clone(handlers) do task.spawn(f, ...) end
	end
	return signal
end

local EVENTS = { "FocusLost", "Focused", "Equipped", "Unequipped", "ChildAdded", "ChildRemoved", "Activated", "MouseClick", "InputBegan", "InputEnded", "AttributeChanged", "CharacterAdded", "PlayerAdded",
	"PlayerRemoving", "OnServerEvent", "OnClientEvent", "WindowFocusReleased", "Completed", "PreSimulation", "PreRender",
	"PromptGamePassPurchaseFinished", "PromptProductPurchaseFinished", "JumpRequest", "Triggered", "PromptShown", "PromptHidden", "PromptButtonHoldBegan", "PromptButtonHoldEnded", "MouseEnter", "MouseLeave", "Idled", "MenuClosed", "Destroying", "DescendantAdded", "ChildAdded", "ChildRemoved", "Heartbeat" }
local function typeof(value) return if getmetatable(value) == v3 then "Vector3" else type(value) end
local RaycastParams = { new = function() return {} end }
local PARTS = { Part = true, SpawnLocation = true, WedgePart = true, MeshPart = true }
local methods = {}
local meta = {}
-- What Roblox knows about a class, from api.luau. nil if it has no such member.
local function member(class, key)
	while class and API[class] do
		local one = API[class].has[key]
		if one then return one end
		class = API[class].up
	end
	return nil
end
local OURS = { source = true, bagOf = true, state = true, stops = true, plays = true, localPlayer = true, kicked = true, zero = true, ClassName = true, Name = true, Parent = true }
local KINDS = { number = "number", boolean = "boolean", string = "string", Vector3 = v3, Vector2 = v2, UDim2 = ud, Color3 = color, CFrame = cf, ColorSequence = "ColorSequence", NumberSequence = "NumberSequence" }
local function verify(class, key, value)
	if OURS[key] or not API[class] then return end
	local kind = member(class, key)
	if not kind then error(`{key} is not a valid member of {class}`, 3) end
	local want = KINDS[kind]
	local fine = true
	if want == nil then
		local group = string.match(kind, "^Enum(%w+)$")
		if group and ENUMS[group] then fine = type(value) == "string" and string.sub(value, 1, #group + 1) == group .. "." end
	elseif want == "ColorSequence" or want == "NumberSequence" then
		fine = type(value) == "table" and value.kind == want
	elseif type(want) == "string" then
		fine = type(value) == want and value == value or (want == "string" and type(value) == "number")
	else
		fine = getmetatable(value) == want
	end
	if not fine then error(`{class}.{key} needs a {kind}, not {type(value)} {tostring(value)}`, 3) end
end
local Instance = {}
local SCREEN = { size = Vector2.new(1280, 720) }
function Instance.new(class, name)
	local self = setmetatable({ props = { ClassName = class, Name = name or class }, kids = {}, attrs = {}, events = {} }, meta)
	if PARTS[class] then self.props.Position, self.props.CFrame, self.props.Size = Vector3.zero, CFrame.new(0, 0, 0), Vector3.new(4, 1, 2) end
	if class == "ScrollingFrame" then self.props.CanvasPosition = Vector2.zero end
	if class == "ScreenGui" then self.props.AbsoluteSize = SCREEN.size end
	if class == "UIStroke" then self.props.Enabled = true end
	if string.find(class, "^Text") or class == "Frame" or class == "ScrollingFrame" then self.props.Visible, self.props.Text = true, "" end
	if class == "Sound" then self.props.PlaybackLoudness, self.props.IsLoaded, self.props.IsPlaying, self.props.TimeLength = 200, true, true, 120 end
	if class == "AudioTextToSpeech" then self.props.TimeLength, self.props.Speed = 0.5, 1 end
	return self
end
meta.__index = function(self, key)
	if methods[key] then return methods[key] end
	local props = rawget(self, "props")
	if props[key] ~= nil then return props[key] end
	if table.find(EVENTS, key) then
		self.events[key] = self.events[key] or Signal()
		return self.events[key]
	end
	local kid = methods.FindFirstChild(self, key)
	if kid == nil and not OURS[key] and API[props.ClassName] and not member(props.ClassName, key) then
		error(`{key} is not a valid member of {props.ClassName} "{props.Name}"`, 2)
	end
	return kid
end
meta.__newindex = function(self, key, value)
	verify(self.props.ClassName, key, value)
	if key == "TextWrapped" and value == false then self.props.TextScaled = false end -- as in real Studio
	if key == "WorldPosition" and type(value) ~= "table" then error("bad WorldPosition") end
	if key == "Parent" then
		local old = self.props.Parent
		if old then table.remove(old.kids, table.find(old.kids, self)) end
		if value then
			table.insert(value.kids, self)
			if value.events.ChildAdded then value.events.ChildAdded:Fire(self) end
		end
	end
	local had = self.props[key]
	self.props[key] = value
	local watch = rawget(self, "watch")
	if watch and watch[key] and had ~= value then watch[key]:Fire() end
	if PARTS[self.props.ClassName] then -- where it is and how it's turned go together
		if key == "CFrame" then self.props.Position = value.Position end
		if key == "Position" then self.props.CFrame = cframe(value, self.props.CFrame.r) end
	end
end
function methods:SetStateEnabled(state, on) end
function methods:Clone()
	local copy = Instance.new(self.ClassName, self.Name)
	for key, value in self.props do copy.props[key] = value end
	for _, kid in self.kids do kid:Clone().Parent = copy end
	copy.props.Parent = nil
	return copy
end
function methods:ClearAllChildren() for _, kid in table.clone(self.kids) do kid.Parent = nil end end
function methods:GetChildren() return table.clone(self.kids) end
function methods:FindFirstChild(name, deep)
	for _, kid in self.kids do
		if kid.props.Name == name then return kid end
		local found = deep and methods.FindFirstChild(kid, name, true)
		if found then return found end
	end
	return nil
end
function methods:FindFirstChildOfClass(class)
	for _, kid in self.kids do
		if kid.props.ClassName == class then return kid end
	end
	return nil
end
function methods:FindFirstChildWhichIsA(class, deep)
	for _, kid in self.kids do
		if kid:IsA(class) then return kid end
		local found = deep and methods.FindFirstChildWhichIsA(kid, class, true)
		if found then return found end
	end
	return nil
end
function methods:WaitForChild(name, timeout)
	return self:FindFirstChild(name) or (not timeout and error(`{self.Name} never gets a child called {name}`)) or nil
end
function methods:IsA(class) return self.ClassName == class or (class == "BasePart" and PARTS[self.ClassName] == true)
	or (class == "GuiObject" and (self.ClassName == "Frame" or self.ClassName == "ViewportFrame" or self.ClassName == "ScrollingFrame" or string.find(self.ClassName, "^Text") ~= nil)) end
function methods:SetAttribute(key, value)
	if self.attrs[key] ~= value then
		self.attrs[key] = value
		self.AttributeChanged:Fire(key)
	end
end
function methods:GetAttribute(key) return self.attrs[key] end
function methods:InputHoldBegin() self.PromptButtonHoldBegan:Fire() end
function methods:InputHoldEnd() self.PromptButtonHoldEnded:Fire() end
function methods:GetPropertyChangedSignal(name)
	local watch = rawget(self, "watch") or {}
	rawset(self, "watch", watch)
	watch[name] = watch[name] or Signal()
	return watch[name]
end
function methods:EquipTool(tool) self:UnequipTools() tool.Parent = self.Parent end
function methods:UnequipTools()
	for _, one in self.Parent:GetChildren() do if one.ClassName == "Tool" then one.Parent = self.Parent.bagOf end end
end
function methods:GetAttributeChangedSignal(name)
	local signal = Signal()
	self.AttributeChanged:Connect(function(key) if key == name then signal:Fire() end end)
	return signal
end
function methods:Clear() end
function methods:Destroy() if self.props.Parent and self.events.Destroying then self.events.Destroying:Fire() end self.Parent = nil end
function methods:RemoveDefaultLoadingScreen() end
function methods:IsLoaded() return true end
function methods:GetDescendants()
	local all = {}
	for _, kid in self.kids do
		table.insert(all, kid)
		for _, deeper in kid:GetDescendants() do table.insert(all, deeper) end
	end
	return all
end
function methods:IsDescendantOf(other)
	local at = self.Parent
	while at do
		if at == other then return true end
		at = at.Parent
	end
	return false
end
function methods:FireServer(...) self.OnServerEvent:Fire(self.localPlayer, ...) end
function methods:FireClient(player, ...)
	-- There is one simulated screen, belonging to CLIENT.
	if player == CLIENT then self.OnClientEvent:Fire(...) end
end
function methods:FireAllClients(...) self.OnClientEvent:Fire(...) end
function methods:Stop() self.stops = (rawget(self, "stops") or 0) + 1 end
function methods:Play()
	if self.ClassName == "Tween" then self.Completed:Fire() return end
	self.plays = (rawget(self, "props").plays or 0) + 1
end
function methods:Emit() end
function methods:LoadAsync() if NO_VOICE then error("speech is down") end return "AssetFetchStatus.Success" end
function methods:GetState() return self.state or "HumanoidStateType.Running" end
function methods:IsKeyDown() return false end
function methods:PreloadAsync(list, done) done(list[1].SoundId, "AssetFetchStatus.Success") end
function methods:GetSunDirection() return Vector3.new(-0.95, 0.2, 0.2) end
function methods:GetServerTimeNow() return clock + 1000000 end
-- Where a point is on screen, for a camera with a 70 degree view
function methods:WorldToViewportPoint(point)
	local d, r, view = point - self.CFrame.Position, self.CFrame.r, self.ViewportSize
	local x, y, z = d.X * r[1] + d.Y * r[4] + d.Z * r[7], d.X * r[2] + d.Y * r[5] + d.Z * r[8], -(d.X * r[3] + d.Y * r[6] + d.Z * r[9])
	local scale = view.Y / 2 / math.tan(math.rad(35)) / math.max(z, 0.01)
	local px, py = view.X / 2 + x * scale, view.Y / 2 - y * scale
	return Vector3.new(px, py, z), z > 0 and px > 0 and px < view.X and py > 0 and py < view.Y
end
function methods:BulkMoveTo(parts, places)
	assert(#parts == #places, "BulkMoveTo needs one place for each part")
	for i, part in parts do part.CFrame = places[i] end
end
function methods:Raycast() return nil end
function methods:GetPivot() return self.zero or self.CFrame end
function methods:PivotTo(where)
	self.HumanoidRootPart.CFrame = where
end
