--!strict
-- The only door for client requests: checks argument count and types against Net, throttles,
-- runs one request per player at a time and turns every failure into { ok = false, err = key }.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Profiles = require(script.Parent.Profiles)
local TradeJournal = require(script.Parent.TradeJournal)

type Handler = (Player, Profiles.Profile, ...any) -> (boolean, any)
type Bucket = { tokens: number, at: number }

local BURST = 2 -- seconds of rate that can be spent at once
local BUSY_TIMEOUT = 10

local function text(min: number, max: number): (any) -> boolean
	return function(v)
		return type(v) == "string" and #v >= min and #v <= max
	end
end
local function integer(min: number, max: number): (any) -> boolean
	return function(v)
		return type(v) == "number" and v >= min and v <= max and v % 1 == 0
	end
end
local CHECK: { [string]: (any) -> boolean } = {
	uid = text(1, 40),
	id = text(0, 32), -- "" is meaningful for PlaceDecor
	key = text(1, 24),
	word = text(0, 16),
	count = integer(1, 999),
	slot = integer(1, 24),
	bool = function(v)
		return type(v) == "boolean"
	end,
	player = function(v)
		return typeof(v) == "Instance" and (v :: Instance):IsA("Player") and (v :: Instance).Parent == Players
	end,
}

local Dispatcher = {}
local handlers: { [string]: Handler } = {}
local ready: { [Player]: boolean } = {}
local busy: { [Player]: boolean } = {}
local buckets: { [Player]: { [string]: Bucket } } = {}

local function allowed(player: Player, action: string, rate: number): boolean
	local mine = buckets[player]
	local now, cap = os.clock(), rate * BURST
	local b = mine[action] or { tokens = cap, at = now }
	mine[action] = b
	b.tokens = math.min(cap, b.tokens + (now - b.at) * rate)
	b.at = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

local function fail(err: string)
	return { ok = false, err = err }
end

local function handle(action: string, player: Player, ...: any): any
	local def = Net.actions[action]
	if not ready[player] then
		return fail("err_loading")
	elseif not allowed(player, action, def.rate) then
		return fail("err_rate")
	elseif select("#", ...) ~= #def.args then
		return fail("err_bad_request")
	end
	for i, kind in def.args do
		if not CHECK[kind]((select(i, ...))) then
			return fail("err_bad_request")
		end
	end
	local handler = handlers[action]
	if not handler then
		return fail("err_internal")
	end
	local deadline = os.clock() + BUSY_TIMEOUT
	while busy[player] do
		if os.clock() > deadline then
			return fail("err_busy")
		end
		task.wait()
	end
	local profile = Profiles.get(player)
	if not ready[player] or not profile then
		return fail("err_loading")
	end
	for i, kind in def.args do -- an offer can still be taken back, which stops the trade
		if kind == "uid" and action ~= "TradeOffer" and TradeJournal.frozen[(select(i, ...))] then
			return fail("err_trade_frozen")
		end
	end
	busy[player] = true
	local ran, ok, result = pcall(handler, player, profile, ...)
	busy[player] = nil
	if not ran then
		warn(`[Dispatcher] {action}: {ok}`)
		return fail("err_internal")
	elseif ok == true then
		return { ok = true, data = result }
	end
	return fail(if type(result) == "string" then result else "err_internal")
end

function Dispatcher.setup()
	local folder = Instance.new("Folder")
	folder.Name = Net.FOLDER
	for action in Net.actions do
		local fn = Instance.new("RemoteFunction")
		fn.Name = action
		fn.OnServerInvoke = function(player: Player, ...: any)
			return handle(action, player, ...)
		end
		fn.Parent = folder
	end
	for _, name in Net.events do
		local event = Instance.new("RemoteEvent")
		event.Name = name
		event.Parent = folder
	end
	folder.Parent = ReplicatedStorage
end

function Dispatcher.register(action: string, handler: Handler)
	assert(Net.actions[action], `{action} is not in Shared/Net`)
	assert(not handlers[action], `{action} has two handlers`)
	handlers[action] = handler
end

function Dispatcher.missing(): { string }
	local out = {}
	for action in Net.actions do
		if not handlers[action] then
			table.insert(out, action)
		end
	end
	table.sort(out)
	return out
end

function Dispatcher.open(player: Player)
	buckets[player] = {}
	ready[player] = true
end

function Dispatcher.close(player: Player)
	ready[player], buckets[player] = nil, nil
end

return Dispatcher
