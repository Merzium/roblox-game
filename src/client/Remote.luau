--!strict
-- Client side of Shared/Net.
--   Remote.call("Feed", 1, "berry", 5) -> { ok, err?, data? }   yields, never throws
--   Remote.on("Fx", fn) -> RBXScriptConnection
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))

export type Reply = { ok: boolean, err: string?, data: any? }

local Remote = {}

local function find(name: string): Instance
	return ReplicatedStorage:WaitForChild(Net.FOLDER):WaitForChild(name)
end

function Remote.call(action: string, ...: any): Reply
	assert(Net.actions[action], `Unknown action {action}`)
	local ok, reply = pcall(function(...)
		return (find(action) :: RemoteFunction):InvokeServer(...)
	end, ...)
	if not ok or type(reply) ~= "table" then
		reply = { ok = false, err = "err_network" }
	end
	return reply
end

function Remote.on(event: string, fn: (...any) -> ()): RBXScriptConnection
	assert(table.find(Net.events, event), `Unknown event {event}`)
	return (find(event) :: RemoteEvent).OnClientEvent:Connect(fn)
end

return Remote
