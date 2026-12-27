--!strict
-- Objects lying on the shared map: where, what and for how long. Everyone sees the same ones and the first to pick gets it.
-- They are Configurations in ReplicatedStorage.Drops (attributes only), so streaming never hides them; clients draw them.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Drops = require(Shared.Config.Drops)
local Mutations = require(Shared.Config.Mutations)
local Species = require(Shared.Config.Species)
local Tempers = require(Shared.Config.Tempers)
local World = require(Shared.Config.World)
local Economy = require(Shared.Logic.Economy)
local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local IslandService = require(script.Parent.IslandService)

export type Drop = {
	node: Configuration,
	species: string,
	mutation: string,
	level: number, -- it enters the hands at this level
	area: string,
	position: Vector3,
	expires: number,
	event: string?,
	spilled: boolean?, -- somebody already had it in their hands: nothing is earned twice
	extra: boolean?, -- on top of the limit of its area
	-- how it behaves, see TemperService and Config/Tempers
	temper: string, -- "" = calm
	tier: number,
	phase: number,
	won: number?, -- user id
	wonUntil: number,
}
export type Options = {
	species: string?, mutation: string?, level: number?, life: number?, event: string?, luck: number?,
	temper: string?, spilled: boolean?, extra: boolean?,
}

local DropService = {
	onAdd = {} :: { (string, Drop) -> () },
}

local drops: { [string]: Drop } = {}
local spots: { [string]: { Vector3 } } = {} -- area -> places
local nextAt: { [string]: number } = {}
local folder: Folder
local rng = Random.new()
local serial = 0
local welcome: { [Player]: string } = {} -- the object waiting at the door of a newcomer
local WELCOME_STUDS = { 14, 11, 8 } -- in front of the spawn pad; the first one with ground under it

local function now(): number
	return workspace:GetServerTimeNow()
end

function DropService.remove(id: string)
	drops[id] = nil
	local node = folder:FindFirstChild(id)
	if node then
		node:Destroy()
	end
end

function DropService.get(id: string): Drop?
	return drops[id]
end

-- Changes one of the attributes the clients see.
function DropService.show(id: string, name: string, value: any)
	local drop = drops[id]
	if drop then
		drop.node:SetAttribute(name, value)
	end
end

function DropService.all(): { [string]: Drop }
	return drops
end

function DropService.move(id: string, position: Vector3)
	drops[id].position = position
	DropService.show(id, "Position", position)
end

function DropService.extend(id: string, seconds: number)
	drops[id].expires += seconds
	DropService.show(id, "Expires", drops[id].expires)
end

-- What a player can bump into between two points of the map.
local function solid(from: Vector3, to: Vector3): RaycastResult?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace:FindFirstChild("Map") or Workspace, Workspace:FindFirstChild("Islands") or Workspace }
	params.RespectCanCollide = true
	return Workspace:Raycast(from, to - from, params)
end

function DropService.blocked(from: Vector3, to: Vector3): boolean
	return solid(from, to) ~= nil
end

-- The floor near `position`, or nil.
function DropService.ground(position: Vector3, up: number, down: number): Vector3?
	local hit = solid(position + Vector3.new(0, up, 0), position - Vector3.new(0, down, 0))
	return if hit then hit.Position else nil
end

-- `odds` = a row of Config/Drops. The object can be picked by whoever has opened the area it lies in.
function DropService.add(odds: string, position: Vector3, options: Options?): string
	local o: Options = options or {}
	local zone = World.zoneAt(position)
	local species = o.species or Drops.roll(odds, zone, rng:NextNumber(), rng:NextNumber())
	local rarity = Economy.rarityOf(species)
	local temper = o.temper or (if o.species or o.event then "" else Tempers.roll(Species.byId[species].origin, rarity.order, zone, rng:NextNumber()))
	local tier = Tempers.tier(zone)
	serial += 1
	local id = "d" .. serial
	local node = Instance.new("Configuration")
	node.Name = id
	local drop: Drop = {
		node = node, species = species, mutation = o.mutation or Mutations.roll(rng:NextNumber(), o.luck), area = World.areaAt(zone, position),
		level = o.level or (if temper == "" then 1 else Tempers.LEVEL), position = position, expires = now() + (o.life or rarity.life),
		event = o.event, spilled = o.spilled, extra = o.extra, temper = temper, tier = tier, phase = 0, wonUntil = 0,
	}
	drops[id] = drop
	for _, fn in DropService.onAdd do -- before the clients see it
		fn(id, drop)
	end
	local attributes: { [string]: any } = {
		Species = species, Mutation = drop.mutation, Area = drop.area, Position = position, Expires = drop.expires,
		Temper = drop.temper, Tier = tier, Phase = drop.phase, Won = 0, WonUntil = 0,
	}
	for name, value in attributes do
		node:SetAttribute(name, value)
	end
	node.Parent = folder
	if rarity.order >= Drops.BROADCAST and not o.species then
		Replicator.notifyAll("rare", "toast_rare_drop", { species = "species_" .. species, rarity = "rarity_" .. rarity.id, zone = "biome_" .. drop.area })
	end
	return id
end

-- Places of the area without an object.
function DropService.freeSpots(area: string): { Vector3 }
	local free = {}
	for _, spot in spots[area] or {} do
		local taken = false
		for _, drop in drops do
			taken = taken or (drop.position - spot).Magnitude < 1
		end
		if not taken then
			table.insert(free, spot)
		end
	end
	return free
end

function DropService.freeSpot(area: string): Vector3?
	local free = DropService.freeSpots(area)
	return if #free > 0 then free[rng:NextInteger(1, #free)] else nil
end

local function count(area: string): number
	local n = 0
	for _, drop in drops do
		n += if drop.area == area and not drop.event and not drop.extra then 1 else 0
	end
	return n
end

local function appear(area: string)
	local spot = DropService.freeSpot(area)
	if spot and count(area) < (if area == "lobby" then Drops.IN_LOBBY else Drops.PER_AREA) then
		DropService.add(area, spot)
	end
end

-- Until they pick up their first object, a newcomer always has one in front of them when they step out.
local function greet(player: Player)
	local profile = Profiles.get(player)
	local pad, gate = IslandService.position(player, "SpawnPad"), IslandService.position(player, "Gate")
	if not profile or profile.quests.tutorial ~= 1 or profile.stats.picked > 0 or not pad or not gate or drops[welcome[player]] then
		return
	end
	local way = (gate - pad) * Vector3.new(1, 0, 1)
	local ahead = if way.Magnitude > 1 then way.Unit else Vector3.zAxis
	local at = pad + ahead * WELCOME_STUDS[1]
	for _, studs in WELCOME_STUDS do
		local ground = DropService.ground(pad + ahead * studs, 6, 12)
		if ground then
			at = ground
			break
		end
	end
	welcome[player] = DropService.add("lobby", at, { species = Drops.roll("lobby", "lobby", 0, rng:NextNumber()), mutation = "none", extra = true })
end

function DropService.onLoad(player: Player)
	greet(player)
end

function DropService.onLeave(player: Player)
	if welcome[player] then
		DropService.remove(welcome[player])
		welcome[player] = nil
	end
end

-- Who opened what decides picking, so closed areas show what waits behind their wall.
function DropService.init()
	folder = Instance.new("Folder")
	folder.Name = "Drops"
	folder.Parent = ReplicatedStorage
	for _, spot in CollectionService:GetTagged("DropSpot") do
		local position = (spot :: Attachment).WorldPosition
		local area = World.areaAt(World.zoneAt(position), position)
		spots[area] = spots[area] or {}
		table.insert(spots[area], position)
	end
	for _, s in Species.list do
		assert(Economy.rarityOf(s.id), s.id)
	end
end

function DropService.start()
	for area in spots do -- a map that starts full
		for _ = 1, if area == "lobby" then Drops.IN_LOBBY else Drops.PER_AREA do
			appear(area)
		end
	end
	while true do
		task.wait(0.25)
		local at = now()
		for id, drop in table.clone(drops) do
			if at >= drop.expires then
				DropService.remove(id)
			end
		end
		for _, player in Players:GetPlayers() do
			greet(player)
		end
		for area in spots do
			if at >= (nextAt[area] or 0) then
				-- more people, more objects
				nextAt[area] = at + Drops.EVERY / math.max(1, #Players:GetPlayers() / 2)
				appear(area)
			end
		end
	end
end

return DropService
