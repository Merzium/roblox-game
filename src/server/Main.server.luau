--!strict
-- Boot order: remotes, services (alphabetical; a broken one is skipped), then players.
local Players = game:GetService("Players")

local Dispatcher = require(script.Parent.Dispatcher)
local Profiles = require(script.Parent.Profiles)
local Replicator = require(script.Parent.Replicator)

local CLOSE_TIMEOUT = 25 -- Roblox gives BindToClose 30 s

type Service = {
	name: string,
	init: (() -> ())?,
	start: (() -> ())?,
	actions: { [string]: any }?,
	onLoad: ((Player, Profiles.Profile) -> ())?,
	onLeave: ((Player, Profiles.Profile) -> ())?,
}
local services: { Service } = {}

local function guard(what: string, fn: any, ...: any): (boolean, any)
	local ok, result = pcall(fn, ...)
	if not ok then
		warn(`[Main] {what}: {result}`)
	end
	return ok, result
end

Dispatcher.setup()
Replicator.derive("capacity", function(_, profile)
	return Profiles.capacity(profile)
end)
Replicator.derive("income", function() -- replaced by the island service
	return 0
end)

local modules = script.Parent.Services:GetChildren()
table.sort(modules, function(a: Instance, b: Instance)
	return a.Name < b.Name
end)
for _, module in modules do
	local ok, service = guard(module.Name, require, module)
	if ok then
		service.name = module.Name
		table.insert(services, service)
	end
end
for i = #services, 1, -1 do
	local service = services[i]
	if service.init and not guard(`{service.name}.init`, service.init) then
		table.remove(services, i)
	end
end
for _, service in services do
	for action, handler in service.actions or {} do
		guard(`{service.name}.{action}`, Dispatcher.register, action, handler)
	end
end
local missing = Dispatcher.missing()
if #missing > 0 then
	warn(`[Main] actions without a handler: {table.concat(missing, ", ")}`)
end
Profiles.start()
Replicator.start()
for _, service in services do
	if service.start then
		task.spawn(guard, `{service.name}.start`, service.start)
	end
end

local joined: { [Player]: boolean } = {}
local attached: { [Player]: Profiles.Profile } = {} -- outlives a lost session lock, so onLeave always runs

local function join(player: Player)
	if joined[player] then
		return
	end
	joined[player] = true
	local profile = Profiles.load(player)
	if not profile then
		joined[player] = nil
		return
	elseif not joined[player] then -- left during the very last step of the load
		Profiles.release(player)
		return
	end
	Replicator.attach(player, profile)
	attached[player] = profile
	for _, service in services do
		if service.onLoad then
			guard(`{service.name}.onLoad`, service.onLoad, player, profile)
		end
	end
	if Profiles.get(player) then -- onLoad may have yielded long enough for the player to leave
		Replicator.snapshot(player)
		Dispatcher.open(player)
	end
end

local function leave(player: Player)
	Dispatcher.close(player)
	local profile = attached[player]
	attached[player] = nil
	if profile then
		for i = #services, 1, -1 do -- reverse of the load order: analytics leaves last
			local service = services[i]
			if service.onLeave then
				guard(`{service.name}.onLeave`, service.onLeave, player, profile)
			end
		end
	end
	Replicator.detach(player)
	joined[player] = nil
	Profiles.release(player)
end

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(leave)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		task.spawn(leave, player)
	end
	local deadline = os.clock() + CLOSE_TIMEOUT
	while Profiles.isReleasing() and os.clock() < deadline do
		task.wait(0.1)
	end
end)
