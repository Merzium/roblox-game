--!strict
-- Rotating world events. Add a new one = one row here + one module in Server/Events/<id>.luau.
export type WorldEvent = { id: string, duration: number, zone: string, minPlayers: number, weight: number }

local list: { WorldEvent } = {
	{ id = "seedrain", duration = 90, zone = "lobby", minPlayers = 1, weight = 3 }, -- floating seed pods to catch
	{ id = "meteor", duration = 100, zone = "arena", minPlayers = 1, weight = 2 }, -- star shards + Cometail
	{ id = "invasion", duration = 100, zone = "forest", minPlayers = 1, weight = 2 }, -- shoo wild Runewisps
	{ id = "boss", duration = 150, zone = "arena", minPlayers = 1, weight = 2 }, -- co-op: calm the giant by throwing food
}

return { list = list, INTERVAL = 480, FIRST_DELAY = 180, WARNING = 20 }
