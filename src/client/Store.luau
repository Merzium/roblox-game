--!strict
-- Read-only mirror of the public profile (keys in docs/CONTRACTS.md), plus two live extras:
--   "event" = last Event(state), "trade" = last Trade(session); both nil when nothing runs.
--   Store.get(key)   Store.changed(key, fn) -> disconnect (fires at once when the value exists)
-- Values are replaced whole. Never mutate what you get.
local Remote = require(script.Parent.Remote)

local Store = {}
local values: { [string]: any } = {}
local listeners: { [string]: { [(any) -> ()]: true } } = {}

local function set(key: string, value: any)
	values[key] = value
	if listeners[key] then
		for fn in table.clone(listeners[key]) do
			task.spawn(fn, value)
		end
	end
end

function Store.get(key: string): any
	return values[key]
end

function Store.changed(key: string, fn: (any) -> ()): () -> ()
	-- own closure per subscription, so the same function can listen twice
	local function listener(value: any)
		fn(value)
	end
	listeners[key] = listeners[key] or {}
	listeners[key][listener] = true
	if values[key] ~= nil then
		task.spawn(listener, values[key])
	end
	return function()
		listeners[key][listener] = nil
	end
end

Remote.on("State", set)
Remote.on("Event", function(state)
	set("event", state)
end)
Remote.on("Trade", function(session)
	set("trade", session)
end)

return Store
