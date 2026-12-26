--!strict
-- Rotating world events. Add a new one = one row here + one module in Server/Events/<id>.luau.
export type WorldEvent = { id: string, duration: number, zone: string, minPlayers: number, weight: number }

local list: { WorldEvent } = {
	{ id = "rain", duration = 75, zone = "lobby", minPlayers = 1, weight = 3 }, -- better objects all over the plaza
	{ id = "apparition", duration = 60, zone = "lobby", minPlayers = 1, weight = 2 }, -- one Legendary or better, first come first served
	{ id = "double", duration = 120, zone = "home", minPlayers = 1, weight = 2 }, -- every plot earns x2
	{ id = "hunt", duration = 120, zone = "lobby", minPlayers = 1, weight = 2 }, -- the server picks up N objects together
	{ id = "meteor", duration = 100, zone = "arena", minPlayers = 1, weight = 2 }, -- break meteors open
	{ id = "invasion", duration = 100, zone = "forest", minPlayers = 1, weight = 2 }, -- shoo wisps that hide objects
	{ id = "boss", duration = 120, zone = "arena", minPlayers = 1, weight = 2 }, -- co-op: tire the giant out, it drops its hoard
}

return { list = list, INTERVAL = 240, FIRST_DELAY = 120, WARNING = 20, DOUBLE = 2 }
