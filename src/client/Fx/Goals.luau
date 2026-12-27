--!strict
-- Where to go for each kind of goal (targets of Config/Quests and Config/Tasks). What lies in another land is reached through
-- its portal. Memories only give a wide circle: finding them is the fun.
--   Goals.find("chest", from, id?) -> { at, wide? }?     wide = radius: it is somewhere in there
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Secrets = require(ReplicatedStorage.Shared.Config.Secrets)
local World = require(ReplicatedStorage.Shared.Config.World)

local Client = script.Parent.Parent
local DropController = require(Client.Controllers.DropController)
local EventController = require(Client.Controllers.EventController)
local Route = require(script.Parent.Route)
local SecretsController = require(Client.Controllers.SecretsController)
local Store = require(Client.Store)
local Tagged = require(script.Parent.Tagged)
local Where = require(script.Parent.Where)

export type Goal = { at: Vector3, wide: number? }
local Goals = {}
local WIDE = 34 -- radius of the circle around a memory

local function reachable(zone: string): boolean
	return zone == "lobby" or not World.Biomes[zone] or (Store.get("biomes") or {})[zone] == true
end

-- The next place to walk to in order to reach `point`.
local function to(from: Vector3, point: Vector3?): Goal?
	if not point then
		return nil
	end
	local here, there = World.zoneAt(from), World.zoneAt(point)
	local at: Vector3? = point
	if here ~= there then
		if here ~= "lobby" then -- every land has only the way back
			at = Route.portal(from, "lobby") or Route.portal(from, "home")
		else
			at = Route.portal(from, there)
		end
	end
	return if at then { at = at } else nil
end

-- Nothing of the kind is in sight: the first land is where there is always something.
local function hunt(from: Vector3): Goal?
	return to(from, World.Biomes.forest.center + Vector3.new(0, 0, World.AREA_Z[1] + 40)) -- its open area: the centre is behind a wall
end

local function nearest(from: Vector3, tag: string, wanted: (any) -> boolean): any
	local best, distance = nil :: any, math.huge
	for one in Tagged.set(tag) do
		local at = Tagged.position(one)
		if at and (at - from).Magnitude < distance and wanted(one) then
			best, distance = one, (at - from).Magnitude
		end
	end
	return best
end

-- The circle is never centred on the memory, and it is the same one every time.
local function fragment(from: Vector3): Goal?
	local mine = Store.get("fragments") or {}
	local part = nearest(from, "Fragment", function(p)
		return not mine[p:GetAttribute("FragmentId")] and reachable(World.zoneAt(p.Position)) and World.zoneAt(p.Position) == World.zoneAt(from)
	end)
	if part then
		local at = part.Position
		local a = (at.X * 7.3 + at.Z * 3.1) % (2 * math.pi)
		return { at = at + Vector3.new(math.cos(a), 0, math.sin(a)) * WIDE * 0.6, wide = WIDE }
	end
	for _, zone in Secrets.FRAGMENT_ZONES do
		for i = 1, Secrets.FRAGMENTS[zone] do
			if not mine[zone .. i] and reachable(zone) and zone ~= World.zoneAt(from) then
				return to(from, if zone == "lobby" then World.LOBBY_SPAWN else World.Biomes[zone].center)
			end
		end
	end
	return nil
end

local FIND: { [string]: (from: Vector3, id: string?) -> Goal? } = {
	drop = function(from, id)
		local codex = Store.get("codex") or {}
		local at = DropController.nearest(from, false, if id == "k_rare" then function(d)
			return d.order >= Rarities.byId.Rare.order
		end elseif id == "k_discover" then function(d)
			return codex[d.species] == nil
		end else nil)
		return to(from, at or DropController.nearest(from))
	end,
	temper = function(from)
		return to(from, DropController.nearest(from, true)) or hunt(from)
	end,
	chest = function(from)
		return to(from, SecretsController.nearestChest(from)) or hunt(from)
	end,
	fragment = fragment,
	trial = function(from)
		local altar = nearest(from, "TrialAltar", function(a)
			return reachable(a:GetAttribute("TrialId"))
		end)
		return if altar then to(from, Tagged.position(altar)) else hunt(from)
	end,
	level = function(from)
		return to(from, Route.pedestal(false))
	end,
	collect = function(from)
		local pad = Where.piece(Where.myIsland(), "CollectPad")
		return to(from, if pad then Tagged.position(pad) else nil)
	end,
	board = function(from)
		local board = Where.piece(Where.myIsland(), "UpgradeBoard")
		return to(from, if board then Tagged.position(board) else nil)
	end,
	event = function(from)
		local best, distance = nil :: Vector3?, math.huge
		for _, target in EventController.targets() do
			if (target.position - from).Magnitude < distance then
				best, distance = target.position, (target.position - from).Magnitude
			end
		end
		local event = Store.get("event")
		local biome = if event then World.Biomes[event.zone] else nil
		return to(from, best or (if biome and World.zoneAt(from) ~= event.zone then biome.center else nil))
	end,
}

function Goals.find(target: string?, from: Vector3, id: string?): Goal?
	local find = if target then FIND[target] else nil
	return if find then find(from, id) else nil
end

return Goals
