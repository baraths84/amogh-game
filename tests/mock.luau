-- A tiny stand-in for Roblox: enough to run the real scripts outside Studio.
-- It has a fake clock, so minutes of play take no time at all.
local clock = 0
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
local os = { clock = function() return clock end, time = function() return math.floor(clock) + 1000000 end }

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
v3.__mul = function(a, n) return Vector3.new(a.X * n, a.Y * n, a.Z * n) end
Vector3.zero = Vector3.new()

local Vector2 = { new = function(x, y) return { X = x, Y = y } end }
Vector2.zero = Vector2.new(0, 0)
local UDim = { new = function(s, o) return { Scale = s, Offset = o } end }
local UDim2 = {}
function UDim2.new(xs, xo, ys, yo) return { X = UDim.new(xs, xo), Y = UDim.new(ys, yo) } end
function UDim2.fromScale(x, y) return UDim2.new(x, 0, y, 0) end
function UDim2.fromOffset(x, y) return UDim2.new(0, x, 0, y) end
local Color3 = { new = function(r, g, b) return { r, g, b } end }
function Color3.fromRGB(r, g, b) return { r / 255, g / 255, b / 255 } end
local pass = { new = function(...) return { ... } end }
local Enum = setmetatable({}, { __index = function(_, group)
	return setmetatable({}, { __index = function(_, item) return group .. "." .. item end })
end })

local function Signal()
	local handlers = {}
	local signal = {}
	function signal:Connect(f) table.insert(handlers, f) end
	signal.Once = signal.Connect
	function signal:Fire(...)
		for _, f in table.clone(handlers) do task.spawn(f, ...) end
	end
	return signal
end

local EVENTS = { "Activated", "InputBegan", "InputEnded", "AttributeChanged", "CharacterAdded", "PlayerAdded",
	"PlayerRemoving", "OnServerEvent", "OnClientEvent", "WindowFocusReleased", "Completed" }
local PARTS = { Part = true, SpawnLocation = true }
local methods = {}
local meta = {}
local Instance = {}
function Instance.new(class, name)
	local self = setmetatable({ props = { ClassName = class, Name = name or class }, kids = {}, attrs = {}, events = {} }, meta)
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
	return methods.FindFirstChild(self, key)
end
meta.__newindex = function(self, key, value)
	if key == "Parent" then
		local old = self.props.Parent
		if old then table.remove(old.kids, table.find(old.kids, self)) end
		if value then table.insert(value.kids, self) end
	end
	self.props[key] = value
end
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
function methods:WaitForChild(name, timeout)
	return self:FindFirstChild(name) or (not timeout and error(`{self.Name} never gets a child called {name}`)) or nil
end
function methods:IsA(class) return self.ClassName == class or (class == "BasePart" and PARTS[self.ClassName] == true) end
function methods:SetAttribute(key, value)
	if self.attrs[key] ~= value then
		self.attrs[key] = value
		self.AttributeChanged:Fire(key)
	end
end
function methods:GetAttribute(key) return self.attrs[key] end
function methods:GetPropertyChangedSignal() return Signal() end
function methods:FireServer(...) self.OnServerEvent:Fire(self.localPlayer, ...) end
function methods:FireClient(_, ...) self.OnClientEvent:Fire(...) end
