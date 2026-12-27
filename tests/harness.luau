-- Headless Roblox stand-in for Lune: loads src/ through default.project.json rules and runs the
-- REAL server/client code with virtual time. Property names and value types are checked against
-- Lune's reflection database, so a typo in a property fails the test like it would in Studio.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local realTask = require("@lune/task")

local H = { now = 0, epoch = 1767225600, logs = {}, warnings = {}, errors = {}, analytics = {}, remoteLog = {} }

---------------------------------------------------------------- scheduler (virtual time)
local queue, side, clientOf = {}, setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local seq = 0
local function currentSide()
	return side[coroutine.running()] or "server"
end
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		table.insert(H.errors, tostring(err) .. "\n" .. debug.traceback(co))
	end
end
local function newThread(fn)
	local co = if type(fn) == "thread" then fn else coroutine.create(fn)
	side[co] = side[co] or currentSide()
	clientOf[co] = clientOf[co] or clientOf[coroutine.running()]
	return co
end
local function schedule(at, co, ...)
	seq += 1
	table.insert(queue, { at = at, seq = seq, co = co, args = table.pack(...) })
end
local cancelled = setmetatable({}, { __mode = "k" })
local task = {}
function task.spawn(fn, ...)
	local co = newThread(fn)
	resume(co, ...)
	return co
end
function task.defer(fn, ...)
	local co = newThread(fn)
	schedule(H.now, co, ...)
	return co
end
function task.delay(t, fn, ...)
	local co = newThread(fn)
	schedule(H.now + (t or 0), co, ...)
	return co
end
function task.wait(t)
	local start = H.now
	schedule(H.now + math.max(t or 0, 1 / 60), coroutine.running())
	coroutine.yield()
	return H.now - start
end
function task.cancel(co)
	cancelled[co] = true
end
H.task = task

local stepSignals = {}
-- Advance virtual time. dt = frame length used for Heartbeat / RenderStepped.
function H.step(seconds, dt)
	dt = dt or 0.1
	local target = H.now + seconds
	while H.now < target - 1e-9 do
		H.now = math.min(H.now + dt, target)
		for _ = 1, 10000 do
			local best
			for i, e in queue do
				if e.at <= H.now + 1e-9 and (not best or e.at < queue[best].at or (e.at == queue[best].at and e.seq < queue[best].seq)) then
					best = i
				end
			end
			if not best then
				break
			end
			local e = table.remove(queue, best)
			if not cancelled[e.co] and coroutine.status(e.co) == "suspended" then
				resume(e.co, table.unpack(e.args, 1, e.args.n))
			end
		end
		for _, name in { "PreRender", "RenderStepped", "Stepped", "PreSimulation", "PostSimulation", "Heartbeat" } do
			if stepSignals[name] then
				if name == "Stepped" then
					stepSignals[name]:Fire(H.now, dt)
				else
					stepSignals[name]:Fire(dt)
				end
			end
		end
	end
end

---------------------------------------------------------------- signals
local Signal = {}
Signal.__index = Signal
Signal.__type = "RBXScriptSignal"
local function newSignal()
	return setmetatable({ list = {} }, Signal)
end
function Signal:Connect(fn)
	assert(type(fn) == "function", "Connect expects a function")
	local c = { Connected = true, fn = fn, side = currentSide(), client = clientOf[coroutine.running()] }
	function c.Disconnect()
		c.Connected = false
		local i = table.find(self.list, c)
		if i then
			table.remove(self.list, i)
		end
	end
	table.insert(self.list, c)
	-- Like Roblox, events sent before the client listens wait for its first connection.
	local waiting = self.queued and self.queued[c.client]
	if waiting then
		self.queued[c.client] = nil
		for _, args in waiting do
			local co = coroutine.create(fn)
			side[co], clientOf[co] = c.side, c.client
			schedule(H.now, co, table.unpack(args, 1, args.n))
		end
	end
	return setmetatable(c, { __type = "RBXScriptConnection" })
end
function Signal:Once(fn)
	local c
	c = self:Connect(function(...)
		c:Disconnect()
		fn(...)
	end)
	return c
end
function Signal:Wait()
	local co = coroutine.running()
	self:Once(function(...)
		task.spawn(co, ...)
	end)
	return coroutine.yield()
end
function Signal:Fire(...)
	for _, c in table.clone(self.list) do
		if c.Connected then
			local co = coroutine.create(c.fn)
			side[co], clientOf[co] = c.side, c.client
			resume(co, ...)
		end
	end
end
H.newSignal = newSignal

---------------------------------------------------------------- instances
local protos, Instance = {}, {}
local META = { __type = "Instance" }
local raw = setmetatable({}, { __mode = "k" }) -- proxy -> data
local METHODS, CLASS_METHODS, CLASS_INIT = {}, {}, {}
local EVENTS = {}
for name in string.gmatch([[Changed ChildAdded ChildRemoved DescendantAdded DescendantRemoving AncestryChanged Destroying AttributeChanged
	Touched TouchEnded PlayerAdded PlayerRemoving CharacterAdded CharacterRemoving Chatted Idled Died HealthChanged Running Jumping StateChanged MoveToFinished Seated
	Triggered TriggerEnded PromptShown PromptHidden PromptButtonHoldBegan PromptButtonHoldEnded PromptTriggered
	Activated MouseButton1Click MouseButton1Down MouseButton1Up MouseButton2Click MouseEnter MouseLeave MouseMoved MouseWheelForward MouseWheelBackward InputBegan InputEnded InputChanged SelectionGained SelectionLost TouchTap
	FocusLost Focused Completed Ended Loaded Played Stopped Paused DidLoop PromptGamePassPurchaseFinished PromptProductPurchaseFinished PromptPurchaseFinished
	OnServerEvent OnClientEvent Event Equipped Unequipped LastInputTypeChanged WindowFocused WindowFocusReleased JumpRequest TouchStarted TouchEnded DeviceRotationChanged MenuOpened MenuClosed
	Heartbeat RenderStepped Stepped PreRender PreSimulation PostSimulation PreAnimation]], "%S+") do
	EVENTS[name] = true
end

local function proto(class)
	if protos[class] == nil then
		local ok, inst = pcall(roblox.Instance.new, class)
		protos[class] = if ok then inst else false
	end
	return protos[class]
end
-- Writes are type-checked on a second copy, so the prototype keeps answering with real defaults.
local scratch = setmetatable({}, { __index = function(t, class)
	t[class] = roblox.Instance.new(class)
	return t[class]
end })
local function wrap(class)
	assert(proto(class), `Unable to create an Instance of type "{class}"`)
	local self = setmetatable({}, META)
	raw[self] = { class = class, props = { Name = class }, kids = {}, attrs = {}, tags = {}, signals = {}, attrSignals = {}, propSignals = {} }
	if CLASS_INIT[class] then
		CLASS_INIT[class](self, raw[self])
	end
	return self
end
local function signalOf(self, name)
	local d = raw[self]
	if d.class == "RunService" then
		stepSignals[name] = stepSignals[name] or newSignal()
		return stepSignals[name]
	end
	d.signals[name] = d.signals[name] or newSignal()
	return d.signals[name]
end
H.signal = signalOf
local function isA(self, class)
	local p = proto(raw[self].class)
	return raw[self].class == class or p:IsA(class)
end
local tagSignals = {}
local function fireTag(kind, tag, inst)
	local s = tagSignals[kind .. tag]
	if s then
		s:Fire(inst)
	end
end
local function inGame(self)
	while self do
		if self == H.game then
			return true
		end
		self = raw[self].parent
	end
	return false
end
local function eachDesc(self, fn)
	for _, k in table.clone(raw[self].kids) do
		fn(k)
		eachDesc(k, fn)
	end
end
local function setParent(self, parent)
	local d = raw[self]
	if d.parent == parent then
		return
	end
	assert(not d.locked, `The Parent property of {d.props.Name} is locked`)
	assert(parent == nil or typeof(parent) == "Instance" or raw[parent], "Parent must be an Instance")
	local was = inGame(self)
	if d.parent then
		local kids = raw[d.parent].kids
		table.remove(kids, table.find(kids, self))
		signalOf(d.parent, "ChildRemoved"):Fire(self)
	end
	if was and not (parent and inGame(parent)) then
		local function off(i)
			for t in raw[i].tags do
				fireTag("-", t, i)
			end
		end
		off(self)
		eachDesc(self, off)
	end
	d.parent = parent
	if parent then
		table.insert(raw[parent].kids, self)
		signalOf(parent, "ChildAdded"):Fire(self)
		local up = parent
		while up do
			local s = raw[up].signals.DescendantAdded
			if s then
				s:Fire(self)
				eachDesc(self, function(i)
					s:Fire(i)
				end)
			end
			up = raw[up].parent
		end
		if not was and inGame(parent) then
			local function on(i)
				for t in raw[i].tags do
					fireTag("+", t, i)
				end
			end
			on(self)
			eachDesc(self, on)
		end
	end
	signalOf(self, "AncestryChanged"):Fire(self, parent)
end

local REF = {} -- "Class.Prop" that hold Instances (reflection cannot check these by assignment)
function META.__index(self, key)
	local d = raw[self]
	if key == "Parent" then
		return d.parent
	elseif key == "ClassName" then
		return d.class
	end
	local v = d.props[key]
	if v ~= nil then
		return v
	end
	local m = (CLASS_METHODS[d.class] and CLASS_METHODS[d.class][key]) or METHODS[key]
	if m then
		return m
	end
	for class, methods in CLASS_METHODS do
		if methods[key] and isA(self, class) then
			return methods[key]
		end
	end
	for _, k in d.kids do
		if raw[k].props.Name == key then
			return k
		end
	end
	if EVENTS[key] then
		return signalOf(self, key)
	end
	if key == "AbsoluteSize" then
		return roblox.Vector2.new(1280, 720)
	elseif key == "AbsolutePosition" then
		return roblox.Vector2.new(0, 0)
	elseif key == "Position" and isA(self, "BasePart") then
		return self.CFrame.Position
	elseif key == "WorldPosition" then
		return if d.parent and isA(d.parent, "BasePart") then (d.parent.CFrame * self.CFrame).Position else roblox.Vector3.zero
	end
	local ok, val = pcall(function()
		return proto(d.class)[key]
	end)
	if ok then
		return val
	end
	if string.find(tostring(val), "not a valid member", 1, true) then
		error(`{key} is not a valid member of {d.class} "{METHODS.GetFullName(self)}"`, 2)
	end
	return nil
end
function META.__newindex(self, key, value)
	local d = raw[self]
	if key == "Parent" then
		return setParent(self, value)
	end
	if type(value) == "function" then -- callbacks: OnServerInvoke, ProcessReceipt...
		d.props[key] = value
		return
	end
	if key == "Position" and isA(self, "BasePart") then
		key, value = "CFrame", roblox.CFrame.new(value) * self.CFrame.Rotation
	end
	if type(value) ~= "table" and value ~= nil then
		local ok, err = pcall(function()
			scratch[d.class][key] = value
		end)
		if not ok and not string.find(tostring(err), "read%-only") and d.class ~= "Player" and d.class ~= "Humanoid" then
			error(`{d.class}.{key} = {tostring(value)}: {tostring(err)}`, 2)
		end
	end
	local old = d.props[key]
	d.props[key] = value
	if old ~= value then
		if d.propSignals[key] then
			d.propSignals[key]:Fire()
		end
		if d.signals.Changed then
			d.signals.Changed:Fire(if d.class:sub(-5) == "Value" then value else key)
		end
	end
end
function META.__tostring(self)
	return raw[self].props.Name
end

function METHODS.IsA(self, c) return isA(self, c) end
function METHODS.GetChildren(self) return table.clone(raw[self].kids) end
function METHODS.GetDescendants(self)
	local out = {}
	eachDesc(self, function(i) table.insert(out, i) end)
	return out
end
function METHODS.FindFirstChild(self, name, rec)
	for _, k in raw[self].kids do
		if raw[k].props.Name == name then return k end
	end
	if rec then
		for _, k in raw[self].kids do
			local r = METHODS.FindFirstChild(k, name, true)
			if r then return r end
		end
	end
	return nil
end
function METHODS.FindFirstChildOfClass(self, c)
	for _, k in raw[self].kids do if raw[k].class == c then return k end end
	return nil
end
function METHODS.FindFirstChildWhichIsA(self, c, rec)
	for _, k in raw[self].kids do if isA(k, c) then return k end end
	if rec then
		for _, k in raw[self].kids do
			local r = METHODS.FindFirstChildWhichIsA(k, c, true)
			if r then return r end
		end
	end
	return nil
end
function METHODS.FindFirstAncestor(self, name)
	local p = raw[self].parent
	while p and raw[p].props.Name ~= name do p = raw[p].parent end
	return p
end
function METHODS.FindFirstAncestorOfClass(self, c)
	local p = raw[self].parent
	while p and raw[p].class ~= c do p = raw[p].parent end
	return p
end
METHODS.FindFirstAncestorWhichIsA = function(self, c)
	local p = raw[self].parent
	while p and not isA(p, c) do p = raw[p].parent end
	return p
end
function METHODS.WaitForChild(self, name, timeout)
	local start = H.now
	while true do
		local k = METHODS.FindFirstChild(self, name)
		if k then return k end
		if H.now - start > (timeout or 30) then
			if timeout then return nil end
			error(`Infinite yield possible on '{METHODS.GetFullName(self)}:WaitForChild("{name}")'`, 2)
		end
		task.wait(0.1)
	end
end
function METHODS.GetFullName(self)
	local s, p = raw[self].props.Name, raw[self].parent
	while p and p ~= H.game do s, p = raw[p].props.Name .. "." .. s, raw[p].parent end
	return s
end
function METHODS.IsDescendantOf(self, other)
	local p = raw[self].parent
	while p do
		if p == other then return true end
		p = raw[p].parent
	end
	return false
end
function METHODS.IsAncestorOf(self, other) return METHODS.IsDescendantOf(other, self) end
function METHODS.Destroy(self)
	signalOf(self, "Destroying"):Fire()
	for _, k in table.clone(raw[self].kids) do METHODS.Destroy(k) end
	setParent(self, nil)
	raw[self].locked = true
	for _, s in raw[self].signals do s.list = {} end
end
function METHODS.ClearAllChildren(self)
	for _, k in table.clone(raw[self].kids) do METHODS.Destroy(k) end
end
function METHODS.Clone(self)
	local map = {}
	local function copy(i)
		local n, d = wrap(raw[i].class), raw[i]
		map[i] = n
		raw[n].props, raw[n].attrs, raw[n].tags = table.clone(d.props), table.clone(d.attrs), table.clone(d.tags)
		for _, k in d.kids do setParent(copy(k), n) end
		return n
	end
	local root = copy(self)
	for _, n in map do
		for k, v in raw[n].props do
			if map[v] then raw[n].props[k] = map[v] end
		end
	end
	return root
end
function METHODS.GetAttribute(self, k) return raw[self].attrs[k] end
function METHODS.GetAttributes(self) return table.clone(raw[self].attrs) end
function METHODS.SetAttribute(self, k, v)
	assert(type(v) ~= "table" and type(v) ~= "function", `Attribute {k}: tables are not supported`)
	local d = raw[self]
	if d.attrs[k] ~= v then
		d.attrs[k] = v
		if d.attrSignals[k] then d.attrSignals[k]:Fire() end
		if d.signals.AttributeChanged then d.signals.AttributeChanged:Fire(k) end
	end
end
function METHODS.GetAttributeChangedSignal(self, k)
	local s = raw[self].attrSignals
	s[k] = s[k] or newSignal()
	return s[k]
end
function METHODS.GetPropertyChangedSignal(self, k)
	local s = raw[self].propSignals
	s[k] = s[k] or newSignal()
	return s[k]
end
function METHODS.HasTag(self, t) return raw[self].tags[t] == true end
function METHODS.GetTags(self)
	local out = {}
	for t in raw[self].tags do table.insert(out, t) end
	return out
end
function METHODS.AddTag(self, t)
	if not raw[self].tags[t] then
		raw[self].tags[t] = true
		if inGame(self) then fireTag("+", t, self) end
	end
end
function METHODS.RemoveTag(self, t)
	if raw[self].tags[t] then
		raw[self].tags[t] = nil
		fireTag("-", t, self)
	end
end

local function noop() end
local function class(name, methods)
	CLASS_METHODS[name] = methods
end
local function modelParts(self)
	local out = {}
	eachDesc(self, function(i) if isA(i, "BasePart") then table.insert(out, i) end end)
	return out
end
class("Model", {
	GetPivot = function(self)
		local pp = raw[self].props.PrimaryPart
		if pp then return pp.CFrame end
		if raw[self].props.WorldPivot then return raw[self].props.WorldPivot end
		local parts = modelParts(self)
		return if parts[1] then parts[1].CFrame else roblox.CFrame.new()
	end,
	PivotTo = function(self, cf)
		local from = self:GetPivot():Inverse()
		for _, p in modelParts(self) do p.CFrame = cf * (from * p.CFrame) end
		raw[self].props.WorldPivot = cf
	end,
	GetExtentsSize = function(self) return select(2, self:GetBoundingBox()) end,
	GetBoundingBox = function(self)
		local lo, hi = Vector3 or roblox.Vector3.new(1e9, 1e9, 1e9), roblox.Vector3.new(-1e9, -1e9, -1e9)
		lo = roblox.Vector3.new(1e9, 1e9, 1e9)
		for _, p in modelParts(self) do
			lo, hi = lo:Min(p.CFrame.Position - p.Size / 2), hi:Max(p.CFrame.Position + p.Size / 2)
		end
		return roblox.CFrame.new((lo + hi) / 2), hi - lo
	end,
	ScaleTo = function(self, s)
		local f = s / (raw[self].scale or 1)
		local o = self:GetPivot()
		for _, p in modelParts(self) do
			local r = o:Inverse() * p.CFrame
			p.Size *= f
			p.CFrame = o * (roblox.CFrame.new(r.Position * f) * r.Rotation)
		end
		raw[self].scale = s
	end,
	GetScale = function(self) return raw[self].scale or 1 end,
	MoveTo = function(self, pos) self:PivotTo(roblox.CFrame.new(pos)) end,
})
class("BasePart", { SetNetworkOwner = noop, SetNetworkOwnershipAuto = noop, ApplyImpulse = noop, GetMass = function() return 1 end, GetTouchingParts = function() return {} end })
class("Humanoid", {
	MoveTo = noop, ChangeState = noop, EquipTool = noop, UnequipTools = noop, SetStateEnabled = noop,
	GetState = function() return roblox.Enum.HumanoidStateType.Running end,
	LoadAnimation = function() return wrap("AnimationTrack") end,
	TakeDamage = function(self, n) self.Health -= n end,
})
class("AnimationTrack", { Play = noop, Stop = noop, AdjustSpeed = noop, AdjustWeight = noop })
class("Animator", { LoadAnimation = function() return wrap("AnimationTrack") end })
class("Sound", {
	Play = function(self) raw[self].props.playing = true; table.insert(H.logs, "sound:" .. tostring(self.SoundId)) end,
	Stop = noop, Pause = noop, Resume = noop,
})
class("ParticleEmitter", { Emit = noop, Clear = noop })
class("GuiObject", { TweenPosition = noop, TweenSize = noop })
class("TextBox", { CaptureFocus = noop, ReleaseFocus = noop })
class("GuiButton", {})
class("Player", {
	IsFriendsWith = function(self, id) return (raw[self].friends or {})[id] == true end,
	IsFriendsWithAsync = function(self, id) return (raw[self].friends or {})[id] == true end,
	Kick = function(self, msg) raw[self].kicked = msg or true; H.removePlayer(self) end,
	LoadCharacter = function(self) H.spawnCharacter(self) end,
	RequestStreamAroundAsync = noop, GetNetworkPing = function() return 0.05 end,
	GetMouse = function() return {} end, DistanceFromCharacter = function() return 0 end,
})

---------------------------------------------------------------- remotes
local function pack(v, path)
	local t = typeof(v)
	if type(v) == "function" or t == "thread" then
		error("Remote argument cannot be a " .. t .. " at " .. path)
	elseif type(v) == "table" and getmetatable(v) == nil then
		local out, hasNum, hasStr = {}, false, false
		for k, x in v do
			if type(k) == "number" then hasNum = true elseif type(k) == "string" then hasStr = true else error("Remote table key must be string/number at " .. path) end
			out[k] = pack(x, path .. "." .. tostring(k))
		end
		assert(not (hasNum and hasStr), "Mixed table sent through a remote at " .. path)
		return out
	end
	return v
end
local function packAll(...)
	local a = table.pack(...)
	for i = 1, a.n do a[i] = pack(a[i], "arg" .. i) end
	return table.unpack(a, 1, a.n)
end
class("RemoteEvent", {
	FireServer = function(self, ...) signalOf(self, "OnServerEvent"):Fire(clientOf[coroutine.running()] or H.localPlayer, packAll(...)) end,
	FireClient = function(self, player, ...)
		assert(isA(player, "Player"), "FireClient needs a Player")
		H.remoteLog[player] = H.remoteLog[player] or {}
		table.insert(H.remoteLog[player], { name = self.Name, args = table.pack(packAll(...)) })
		local signal, heard = signalOf(self, "OnClientEvent"), false
		for _, c in table.clone(signal.list) do
			if c.client == player then
				heard = true
				local co = coroutine.create(c.fn)
				side[co], clientOf[co] = "client", player
				resume(co, packAll(...))
			end
		end
		if not heard then
			signal.queued = signal.queued or {}
			signal.queued[player] = signal.queued[player] or {}
			table.insert(signal.queued[player], table.pack(packAll(...)))
		end
	end,
	FireAllClients = function(self, ...) for _, p in H.players() do self:FireClient(p, ...) end end,
})
protos.UnreliableRemoteEvent = proto("UnreliableRemoteEvent")
class("UnreliableRemoteEvent", CLASS_METHODS.RemoteEvent)
class("RemoteFunction", {
	InvokeServer = function(self, ...)
		local fn = raw[self].props.OnServerInvoke
		assert(fn, self.Name .. " has no OnServerInvoke")
		return H.asServer(fn, clientOf[coroutine.running()] or H.localPlayer, packAll(...))
	end,
})
class("BindableEvent", { Fire = function(self, ...) signalOf(self, "Event"):Fire(...) end })
class("BindableFunction", { Invoke = function(self, ...) return raw[self].props.OnInvoke(...) end })

local function runAs(which, player, fn, ...)
	local done, res, caller = false, nil, coroutine.running()
	local waiting = false
	local co = coroutine.create(function(...)
		res = table.pack(pcall(fn, ...))
		done = true
		if waiting then task.spawn(caller) end
	end)
	side[co], clientOf[co] = which, player
	resume(co, ...)
	if not done then
		if coroutine.isyieldable() and side[caller] then
			waiting = true
			coroutine.yield()
		else
			local limit = H.now + 60
			while not done and H.now < limit do H.step(0.1) end
			assert(done, "runAs: thread never finished")
		end
	end
	if not res[1] then error(res[2], 0) end
	return table.unpack(res, 2, res.n)
end
function H.asServer(fn, ...) return runAs("server", nil, fn, ...) end
function H.asClient(player, fn, ...) return runAs("client", player, fn, ...) end
-- Call an action like a client would: H.call(player, "Feed", 1, "berry", 3) -> reply table
function H.call(player, action, ...)
	local remote = H.game:GetService("ReplicatedStorage").Remotes[action]
	return H.asServer(raw[remote].props.OnServerInvoke, player, packAll(...))
end

---------------------------------------------------------------- services
local services = {}
class("DataModel", {
	GetService = function(_, name)
		if not services[name] then
			services[name] = wrap(name)
			setParent(services[name], H.game)
		end
		return services[name]
	end,
	BindToClose = function(_, fn) table.insert(H.closers, fn) end,
	IsLoaded = function() return true end,
})
class("Players", {
	GetPlayers = function() return H.players() end,
	GetPlayerByUserId = function(_, id) for _, p in H.players() do if p.UserId == id then return p end end return nil end,
	GetPlayerFromCharacter = function(_, ch) for _, p in H.players() do if p.Character == ch then return p end end return nil end,
	GetNameFromUserIdAsync = function(_, id) return "User" .. id end,
	GetUserThumbnailAsync = function() return "rbxasset://textures/ui/GuiImagePlaceholder.png", true end,
	GetFriendsAsync = function() return {} end,
})
class("RunService", {
	IsServer = function() return currentSide() == "server" end,
	IsClient = function() return currentSide() == "client" end,
	IsStudio = function() return H.studio == true end,
	IsRunning = function() return true end,
	BindToRenderStep = function(_, name, _, fn) stepSignals.RenderStepped = stepSignals.RenderStepped or newSignal(); H.bound = H.bound or {}; H.bound[name] = stepSignals.RenderStepped:Connect(fn) end,
	UnbindFromRenderStep = function(_, name) if H.bound and H.bound[name] then H.bound[name]:Disconnect() end end,
})
class("HttpService", {
	JSONEncode = function(_, v) return serde.encode("json", v) end,
	JSONDecode = function(_, v) return serde.decode("json", v) end,
	GenerateGUID = function(_, braces)
		H.guid = (H.guid or 0) + 1
		local s = string.format("%08X-0000-4000-8000-%012X", H.guid, H.guid)
		return if braces == false then s else "{" .. s .. "}"
	end,
})
class("TweenService", {
	Create = function(_, inst, info, goal)
		local t = wrap("Tween")
		raw[t].goal = { inst = inst, info = info, props = goal }
		for k in goal do local _ = inst[k] end -- validates the property names
		return t
	end,
	GetValue = function(_, a) return a end,
})
class("Tween", {
	Play = function(self)
		local g = raw[self].goal
		task.delay(g.info.Time, function()
			if raw[self].stop then return end
			for k, v in g.props do g.inst[k] = v end
			signalOf(self, "Completed"):Fire(roblox.Enum.PlaybackState.Completed)
		end)
	end,
	Cancel = function(self) raw[self].stop = true end, Pause = noop,
})
class("CollectionService", {
	GetTagged = function(_, t)
		local out = {}
		eachDesc(H.game, function(i) if raw[i].tags[t] then table.insert(out, i) end end)
		return out
	end,
	GetInstanceAddedSignal = function(_, t) tagSignals["+" .. t] = tagSignals["+" .. t] or newSignal(); return tagSignals["+" .. t] end,
	GetInstanceRemovedSignal = function(_, t) tagSignals["-" .. t] = tagSignals["-" .. t] or newSignal(); return tagSignals["-" .. t] end,
	HasTag = function(_, i, t) return i:HasTag(t) end, AddTag = function(_, i, t) i:AddTag(t) end, RemoveTag = function(_, i, t) i:RemoveTag(t) end,
})
class("Debris", { AddItem = function(_, i, t) task.delay(t or 10, function() if raw[i].parent then i:Destroy() end end) end })
-- EditableMesh as its documentation describes it: ids, errors on unknown ids, unusable once destroyed. H.noMeshes = refused by the game settings.
local function editable(self)
	local m = raw[self].mesh
	assert(m and not m.dead, "EditableMesh was destroyed")
	return m
end
local function newId(m, kind, v)
	m.n += 1
	m[kind][m.n] = v
	return m.n
end
class("EditableMesh", {
	AddVertex = function(self, p) assert(typeof(p) == "Vector3") return newId(editable(self), "vertices", p) end,
	AddColor = function(self, c, a) assert(typeof(c) == "Color3" and type(a) == "number") return newId(editable(self), "colors", c) end,
	AddTriangle = function(self, a, b, c)
		local m = editable(self)
		assert(m.vertices[a] and m.vertices[b] and m.vertices[c], "unknown vertex id")
		m.count += 1
		assert(m.count <= 20000, "too many triangles")
		return newId(m, "faces", { a, b, c })
	end,
	SetFaceColors = function(self, f, ids)
		local m = editable(self)
		assert(m.faces[f] and #ids == 3 and m.colors[ids[1]] and m.colors[ids[2]] and m.colors[ids[3]], "bad face colours")
	end,
	Destroy = function(self) raw[self].mesh.dead = true end,
})
class("AssetService", {
	CreateEditableMesh = function()
		assert(not H.noMeshes, "EditableMesh is not enabled for this experience")
		local m = wrap("EditableMesh")
		raw[m].mesh = { n = 0, count = 0, vertices = {}, colors = {}, faces = {} }
		return m
	end,
	CreateDataModelContentAsync = function(_, content)
		task.wait()
		return "Success", { frozen = table.clone(editable(content.object)) }
	end,
	CreateMeshPartAsync = function(_, content)
		task.wait()
		local p = wrap("MeshPart")
		raw[p].mesh = content.frozen or editable(content.object)
		return p
	end,
})
class("Workspace", { BulkMoveTo = function(_, parts, frames) assert(#parts == #frames, "BulkMoveTo: list sizes differ"); for i, p in parts do p.CFrame = frames[i] end end, GetServerTimeNow = function() return H.epoch + H.now end, Raycast = function() return nil end, GetPartBoundsInRadius = function() return {} end, GetPartBoundsInBox = function() return {} end })
class("Camera", { WorldToViewportPoint = function() return roblox.Vector3.new(640, 360, 10), true end, WorldToScreenPoint = function() return roblox.Vector3.new(640, 360, 10), true end })
class("SoundService", { PlayLocalSound = noop })
class("ContentProvider", { PreloadAsync = noop })
class("StarterGui", { SetCore = noop, SetCoreGuiEnabled = noop, GetCore = noop })
class("GuiService", { GetGuiInset = function() return roblox.Vector2.new(0, 58), roblox.Vector2.zero end, IsTenFootInterface = function() return false end })
class("UserInputService", { GetLastInputType = function() return roblox.Enum.UserInputType.Keyboard end, IsKeyDown = function() return false end, GetMouseLocation = function() return roblox.Vector2.zero end })
class("ContextActionService", { BindAction = noop, UnbindAction = noop })
class("TextService", {
	FilterStringAsync = function(_, s) return { GetNonChatStringForBroadcastAsync = function() return s end } end,
	GetTextSize = function(_, s, size) return roblox.Vector2.new(#s * size * 0.5, size) end,
})
class("PhysicsService", { RegisterCollisionGroup = noop, CollisionGroupSetCollidable = noop })
class("PolicyService", { GetPolicyInfoForPlayerAsync = function() return { ArePaidRandomItemsRestricted = false, IsPaidItemTradingAllowed = true, AllowedExternalLinkReferences = {} } end })
class("AnalyticsService", setmetatable({}, { __index = function(_, k)
	if string.sub(k, 1, 3) == "Log" then
		return function(_, ...) table.insert(H.analytics, { k, ... }) end
	end
	return nil
end }))
class("MarketplaceService", {
	UserOwnsGamePassAsync = function(_, uid, id) return (H.ownedPasses[uid] or {})[id] == true end,
	PromptGamePassPurchase = function(_, p, id) table.insert(H.logs, "promptpass:" .. id) end,
	PromptProductPurchase = function(_, p, id) table.insert(H.logs, "promptproduct:" .. id) end,
	GetProductInfo = function() return { PriceInRobux = 100 } end,
	GetProductInfoAsync = function() return { PriceInRobux = 100 } end,
})
-- DataStores: JSON round trip on every write, optional failure injection through H.dataFail.
local function storeCall(op)
	if H.dataDelay > 0 then task.wait(H.dataDelay) end
	if H.dataFail and H.dataFail(op) then error("DataStore request failed (injected): " .. op, 0) end
end
local function jsonCopy(v)
	return if type(v) == "table" then serde.decode("json", serde.encode("json", pack(v, "datastore"))) else v
end
local function getStore(_, name)
	H.stores[name] = H.stores[name] or {}
	local data = H.stores[name]
	return {
		GetAsync = function(_, k) storeCall("Get"); return jsonCopy(data[k]) end,
		SetAsync = function(_, k, v) storeCall("Set"); data[k] = jsonCopy(v) end,
		RemoveAsync = function(_, k) storeCall("Remove"); local v = data[k]; data[k] = nil; return v end,
		UpdateAsync = function(_, k, fn)
			storeCall("Update")
			local v = fn(jsonCopy(data[k]))
			if v ~= nil then data[k] = jsonCopy(v) end
			if H.dataAckFail and H.dataAckFail("Update") then error("DataStore request timed out (injected, but written)", 0) end
			return jsonCopy(v)
		end,
		GetSortedAsync = function(_, asc, size)
			storeCall("Sorted")
			local rows = {}
			for k, v in data do table.insert(rows, { key = k, value = v }) end
			table.sort(rows, function(a, b) if asc then return a.value < b.value end return a.value > b.value end)
			for i = #rows, size + 1, -1 do rows[i] = nil end
			return { GetCurrentPage = function() return rows end, IsFinished = true }
		end,
	}
end
class("DataStoreService", { GetDataStore = getStore, GetOrderedDataStore = getStore, GetRequestBudgetForRequestType = function() return 100 end })
class("TeleportService", {}) class("SocialService", { PromptGameInvite = noop, CanSendGameInviteAsync = function() return true end })
class("LocalizationService", {}) class("BadgeService", { AwardBadge = noop, UserHasBadgeAsync = function() return false end })

---------------------------------------------------------------- environment + module loader
local moduleCache = {}
local env = {}
local function robloxTypeof(v)
	local mt = type(v) == "table" and getmetatable(v)
	return if type(mt) == "table" and mt.__type then mt.__type else typeof(v)
end
for _, n in { "Vector3", "Vector2", "CFrame", "Color3", "UDim", "UDim2", "Rect", "Ray", "Region3", "BrickColor", "NumberRange", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "ColorSequenceKeypoint", "PhysicalProperties", "Enum", "Font", "Content" } do
	local ok, v = pcall(function() return roblox[n] end)
	env[n] = if ok then v else nil
end
env.TweenInfo = { new = function(t, ...) return { Time = t or 1, extra = { ... } } end }
env.Content = { fromObject = function(object) return { object = object } end }
env.RaycastParams = { new = function() return {} end }
env.OverlapParams = { new = function() return {} end }
env.Random = { new = function(seed)
	local s = (seed or math.random(1, 2 ^ 30)) % 2147483647
	local r = {}
	local function nxt() s = (s * 48271) % 2147483647; return s / 2147483647 end
	nxt()
	function r:NextNumber(a, b) local x = nxt(); return if a then a + (b - a) * x else x end
	function r:NextInteger(a, b) return a + math.floor(nxt() * (b - a + 1)) end
	function r:Shuffle(t) for i = #t, 2, -1 do local j = self:NextInteger(1, i); t[i], t[j] = t[j], t[i] end end
	function r:NextUnitVector() return roblox.Vector3.new(nxt() - 0.5, nxt() - 0.5, nxt() - 0.5).Unit end
	function r:Clone() return env.Random.new(s) end
	return r
end }
env.Instance = { new = function(c, parent)
	local i = wrap(c)
	if parent then setParent(i, parent) end
	return i
end }
env.task, env.typeof = task, robloxTypeof
env.wait, env.spawn, env.delay = nil, nil, nil
env.time = function() return H.now end
env.tick = function() return H.epoch + H.now end
env.os = setmetatable({ clock = function() return H.now end, time = function(t) return if t then os.time(t) else math.floor(H.epoch + H.now) end }, { __index = os })
env.print = function(...) table.insert(H.logs, table.concat({ ... }, " ")) end
env.warn = function(...)
	local parts = {}
	for i, v in { ... } do parts[i] = tostring(v) end
	table.insert(H.warnings, table.concat(parts, " "))
end
env.shared, env._G = {}, {}

local compiled = {} -- source -> bytecode: every simulated player loads the same modules
local function loadSource(inst)
	if raw[inst].json then
		return function() return serde.decode("json", raw[inst].json) end
	end
	local src = raw[inst].source
	local e = table.clone(env) -- luau.load ignores metatables on the environment
	e.script = inst
	e.require = function(m) return H.require(m) end
	compiled[src] = compiled[src] or luau.compile(src, { debugLevel = 2 })
	return luau.load(compiled[src], { debugName = METHODS.GetFullName(inst), environment = e, injectGlobals = true })
end
-- Modules are cached per side, like the real engine.
function H.require(m)
	assert(raw[m] and raw[m].class == "ModuleScript", "require expects a ModuleScript, got " .. tostring(m))
	local key = currentSide() .. tostring(clientOf[coroutine.running()] and clientOf[coroutine.running()].UserId or "")
	moduleCache[key] = moduleCache[key] or {}
	local c = moduleCache[key]
	if c[m] == nil then
		c[m] = { loading = true }
		local v = loadSource(m)()
		assert(v ~= nil, METHODS.GetFullName(m) .. " did not return a value")
		c[m] = { value = v }
	end
	assert(not c[m].loading, "Circular require: " .. METHODS.GetFullName(m))
	return c[m].value
end
local function mount(path, name, parent)
	if fs.isFile(path) then
		local base, cls = name, nil
		for suffix, c in { [".server.luau"] = "Script", [".client.luau"] = "LocalScript" } do
			if string.sub(name, -#suffix) == suffix then base, cls = string.sub(name, 1, -#suffix - 1), c end
		end
		if not cls and string.sub(name, -5) == ".luau" then base, cls = string.sub(name, 1, -6), "ModuleScript" end
		if cls then
			local i = wrap(cls)
			i.Name = base
			raw[i].source = fs.readFile(path)
			setParent(i, parent)
		end
		return
	end
	local dir
	for init, c in { ["init.luau"] = "ModuleScript", ["init.server.luau"] = "Script", ["init.client.luau"] = "LocalScript" } do
		if fs.isFile(path .. "/" .. init) then
			dir = wrap(c)
			raw[dir].source = fs.readFile(path .. "/" .. init)
		end
	end
	dir = dir or wrap("Folder")
	dir.Name = name
	setParent(dir, parent)
	for _, f in fs.readDir(path) do
		if string.sub(f, 1, 5) ~= "init." then mount(path .. "/" .. f, f, dir) end
	end
end

-- Import a real .rbxm (Lune instance tree) into the mock tree.
local PROPS = { "Anchored", "CanCollide", "CanQuery", "CanTouch", "CFrame", "Size", "Color", "Material", "Transparency", "Shape", "Text", "Enabled" }
function H.import(real, parent)
	local i = wrap(real.ClassName)
	i.Name = real.Name
	for _, p in PROPS do
		local ok, v = pcall(function() return real[p] end)
		if ok and v ~= nil then raw[i].props[p] = v end
	end
	if real.ClassName == "ModuleScript" then raw[i].source = (real :: any).Source end
	for k, v in real:GetAttributes() do raw[i].attrs[k] = v end
	for _, t in real:GetTags() do raw[i].tags[t] = true end
	local map = { [real] = i }
	for _, k in real:GetChildren() do H.import(k, i) end
	local ok, pp = pcall(function() return real.PrimaryPart end)
	if ok and pp then raw[i].props.PrimaryPart = METHODS.FindFirstChild(i, pp.Name, true) end
	setParent(i, parent)
	return i
end

---------------------------------------------------------------- players
local playerList = {}
function H.players() return table.clone(playerList) end
function H.spawnCharacter(p)
	if p.Character then p.Character:Destroy() end
	local ch = wrap("Model")
	ch.Name = p.Name
	local root = wrap("Part")
	root.Name, root.Size, root.CFrame = "HumanoidRootPart", roblox.Vector3.new(2, 2, 1), roblox.CFrame.new(0, 5, 0)
	setParent(root, ch)
	local head = wrap("Part")
	head.Name = "Head"
	setParent(head, ch)
	local hum = wrap("Humanoid")
	raw[hum].props.WalkSpeed, raw[hum].props.Health, raw[hum].props.MaxHealth = 18, 100, 100
	setParent(hum, ch)
	setParent(wrap("Animator"), hum)
	raw[ch].props.PrimaryPart = root
	setParent(ch, H.game:GetService("Workspace"))
	raw[p].props.Character = ch
	-- physics does not run here: at rest on a floor until a test says otherwise
	raw[root].props.AssemblyLinearVelocity = roblox.Vector3.zero
	raw[hum].props.MoveDirection, raw[hum].props.FloorMaterial, raw[hum].props.Jump = roblox.Vector3.zero, roblox.Enum.Material.Plastic, false
	signalOf(p, "CharacterAdded"):Fire(ch)
	return ch
end
function H.addPlayer(userId, name)
	local p = wrap("Player")
	local d = raw[p].props
	d.Name, d.DisplayName, d.UserId, d.LocaleId, d.AccountAge = name or "P" .. userId, name or "P" .. userId, userId, "es-es", 100
	d.MembershipType = roblox.Enum.MembershipType.None
	setParent(wrap("PlayerGui"), p)
	setParent(wrap("PlayerScripts"), p)
	setParent(p, H.game:GetService("Players"))
	table.insert(playerList, p)
	H.localPlayer = H.localPlayer or p
	H.game:GetService("Players").LocalPlayer = nil
	H.spawnCharacter(p)
	signalOf(H.game:GetService("Players"), "PlayerAdded"):Fire(p)
	return p
end
function H.removePlayer(p)
	local i = table.find(playerList, p)
	if not i then return end
	table.remove(playerList, i)
	signalOf(H.game:GetService("Players"), "PlayerRemoving"):Fire(p)
	if p.Character then p.Character:Destroy() end
	setParent(p, nil)
end
function H.friends(a, b)
	raw[a].friends = raw[a].friends or {}
	raw[b].friends = raw[b].friends or {}
	raw[a].friends[b.UserId], raw[b].friends[a.UserId] = true, true
end
function H.moveTo(p, pos) p.Character.HumanoidRootPart.CFrame = roblox.CFrame.new(pos) end

---------------------------------------------------------------- boot
-- opts.assets = true imports the built assets/*.rbxm (slower; needed for world tests)
function H.boot(opts)
	opts = opts or {}
	-- keepStores: simulate a new server on top of the same DataStores
	local stores = if opts.keepStores then H.stores else {}
	H.stores, H.ownedPasses, H.closers, H.dataFail, H.dataAckFail, H.dataDelay = stores, H.ownedPasses or {}, {}, nil, nil, 0
	table.clear(queue) table.clear(services) table.clear(moduleCache) table.clear(playerList) table.clear(tagSignals) table.clear(stepSignals)
	H.logs, H.warnings, H.errors, H.analytics, H.remoteLog, H.localPlayer = {}, {}, {}, {}, {}, nil
	H.game = wrap("DataModel")
	raw[H.game].props.JobId = opts.jobId or "job-1"
	env.game = H.game
	local function svc(n) return H.game:GetService(n) end
	env.workspace = svc("Workspace")
	raw[env.workspace].props.Gravity = 196.2
	local cam = wrap("Camera")
	raw[cam].props.ViewportSize, raw[cam].props.CFrame = roblox.Vector2.new(1280, 720), roblox.CFrame.new()
	setParent(cam, env.workspace)
	raw[env.workspace].props.CurrentCamera = cam
	raw[env.workspace].props.Terrain = nil
	mount("src/shared", "Shared", svc("ReplicatedStorage"))
	mount("src/server", "Server", svc("ServerScriptService"))
	mount("src/client", "Client", svc("ReplicatedStorage")) -- moved into each player by startClient
	raw[svc("ReplicatedStorage").Client].props.Name = "ClientSource"
	local rAssets, sAssets = wrap("Folder"), wrap("Folder")
	rAssets.Name, sAssets.Name = "Assets", "Assets"
	setParent(rAssets, svc("ReplicatedStorage")) setParent(sAssets, svc("ServerStorage"))
	if opts.assets or opts.meshes then
		local meshes = wrap("Folder")
		meshes.Name = "Meshes"
		setParent(meshes, rAssets)
		for _, file in fs.readDir("assets/meshes") do
			local module = wrap("ModuleScript")
			module.Name = string.gsub(file, "%.json$", "")
			raw[module].json = fs.readFile("assets/meshes/" .. file) -- now: reading yields, and a require must not
			setParent(module, meshes)
		end
	end
	if opts.assets then
		local function import(file, parent, name)
			for _, r in roblox.deserializeModel(fs.readFile(file)) do
				if name then r.Name = name end
				H.import(r, parent)
			end
		end
		import("assets/Creatures.rbxm", rAssets, "Creatures")
		import("assets/Map.rbxm", env.workspace, "Map")
		sAssets:Destroy()
		import("assets/ServerAssets.rbxm", svc("ServerStorage"), "Assets")
	end
	-- Players.LocalPlayer depends on which client is running
	local pd = raw[svc("Players")]
	setmetatable(pd.props, { __index = function(_, k)
		if k == "LocalPlayer" then return clientOf[coroutine.running()] end
		return nil
	end })
	return H.game
end
function H.startServer()
	H.asServer(function()
		for _, s in H.game:GetService("ServerScriptService").Server:GetChildren() do
			if s:IsA("Script") then task.spawn(loadSource(s)) end
		end
	end)
end
function H.startClient(player)
	local c = H.game:GetService("ReplicatedStorage").ClientSource:Clone()
	c.Name = "Client"
	local function copySource(from, to)
		raw[to].source = raw[from].source
		for i, k in raw[from].kids do copySource(k, raw[to].kids[i]) end
	end
	copySource(H.game:GetService("ReplicatedStorage").ClientSource, c)
	setParent(c, player.PlayerScripts)
	H.asClient(player, function()
		if raw[c].source and raw[c].class == "LocalScript" then task.spawn(loadSource(c)) end
		for _, s in c:GetChildren() do
			if s:IsA("LocalScript") then task.spawn(loadSource(s)) end
		end
	end)
	return c
end
function H.shutdown()
	for _, fn in H.closers do H.asServer(fn) end
end
H.raw, H.env, H.roblox, H.isA = raw, env, roblox, isA

---------------------------------------------------------------- tiny test runner
local passed, failed = 0, 0
function H.test(name, fn)
	local ok, err = pcall(fn)
	if ok and #H.errors > 0 then
		ok, err = false, "script errors:\n" .. table.concat(H.errors, "\n")
	end
	if ok then
		passed += 1
		print("  ok   " .. name)
	else
		failed += 1
		print("  FAIL " .. name .. "\n       " .. string.gsub(tostring(err), "\n", "\n       "))
	end
	H.errors = {}
end
function H.eq(a, b, msg)
	if a ~= b then error(`{msg or "eq"}: expected {tostring(b)}, got {tostring(a)}`, 2) end
end
function H.finish()
	print(`{passed} passed, {failed} failed`)
	require("@lune/process").exit(if failed > 0 then 1 else 0)
end

return H
