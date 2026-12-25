--!strict
-- Harvesting map nodes. The client only names a node: distance, cooldown, biome and loot are decided here.
local CollectionService = game:GetService("CollectionService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.Config.Balance)
local Nodes = require(Shared.Config.Nodes)
local Rarities = require(Shared.Config.Rarities)
local Species = require(Shared.Config.Species)
local World = require(Shared.Config.World)
local Economy = require(Shared.Logic.Economy)
local Growth = require(Shared.Logic.Growth)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local CreatureService = require(script.Parent.CreatureService)
local IslandService = require(script.Parent.IslandService)
local QuestsService = require(script.Parent.QuestsService)

type Profile = Profiles.Profile
local actions: { [string]: any } = {}
local GatherService = { actions = actions }

local BIOME_REACH = 600 -- nodes farther than this from every biome centre belong to none (always open)
local RARITY_FALLOFF = 4 -- each rarity step makes a wild egg this many times less likely

type Node = { kind: Nodes.Node, position: Vector3, biome: string?, area: string? }
local nodes: { [string]: Node } = {}
local readyAt: { [Player]: { [string]: number } } = {}
local rng = Random.new()

local function biomeAt(position: Vector3): string?
	local best, distance = nil :: string?, BIOME_REACH
	for id, biome in World.Biomes do
		local d = (biome.center - position).Magnitude
		if d < distance then
			best, distance = id, d
		end
	end
	return best
end

local function addNode(instance: Instance)
	local id, kind = instance:GetAttribute("NodeId"), Nodes.byId[instance:GetAttribute("Kind") :: any]
	if type(id) ~= "string" or not kind or not instance:IsA("PVInstance") then
		warn(`[Gather] {instance:GetFullName()} needs NodeId and a known Kind`)
		return
	end
	local position = instance:GetPivot().Position
	local biome = biomeAt(position)
	nodes[id] = { kind = kind, position = position, biome = biome, area = biome and World.areaAt(biome, position) }
end

-- Stats of any egg found in the wild or taken from others.
function GatherService.rollStats(max: number): Growth.Stats
	return { vigor = rng:NextInteger(3, max), heart = rng:NextInteger(3, max), guile = rng:NextInteger(3, max) }
end

-- Only species with wild eggs: event, crafted and secret ones keep their own way in.
function GatherService.rollSpecies(biome: string): string
	local pool: { { id: string, weight: number } }, total = {}, 0
	local function fill(any: boolean)
		for _, s in Species.list do
			if s.source == "egg" and (any or s.biome == biome) then
				local weight = RARITY_FALLOFF ^ -Rarities.byId[s.rarity].order
				total += weight
				table.insert(pool, { id = s.id, weight = weight })
			end
		end
	end
	fill(false)
	if #pool == 0 then
		fill(true) -- the arena and the sanctuary have no wild eggs of their own
	end
	local roll = rng:NextNumber() * total
	for _, row in pool do
		roll -= row.weight
		if roll < 0 then
			return row.id
		end
	end
	return pool[1].id
end

function actions.Gather(player: Player, profile: Profile, id: string): (boolean, any)
	local node, mine, now = nodes[id], readyAt[player], os.clock()
	if not node then
		return false, "err_not_found"
	elseif node.area and not profile.biomes[node.area] then
		return false, "err_locked"
	elseif not IslandService.near(player, node.position, Balance.GATHER_RANGE) then
		return false, "err_too_far"
	elseif (mine[id] or 0) > now then
		return false, "err_cooldown"
	elseif Economy.itemCount(profile.items) >= Profiles.capacity(profile) then
		return false, "err_full"
	end
	mine[id] = now + node.kind.cooldown
	local gloves = Economy.upgradeValue("gloves", profile.upgrades.gloves)
	local bonus = CreatureService.bonuses(profile).gather
	local got: { [string]: number }, total = {}, 0
	for _, loot in node.kind.loot do
		if rng:NextNumber() < loot.chance then
			local n = math.floor(rng:NextInteger(loot.min, loot.max) * gloves) + (if rng:NextNumber() < bonus then 1 else 0)
			local added = Profiles.addItem(player, loot.item, n)
			if added > 0 then
				got[loot.item] = added
				total += added
			end
		end
	end
	local seed: string?
	if rng:NextNumber() < Nodes.WILD_SEED_CHANCE then
		local species = GatherService.rollSpecies(node.biome or "forest")
		if Profiles.addSeed(player, species, GatherService.rollStats(10), true) then
			seed = species
			Replicator.notify(player, "rare", "toast_wild_seed", { species = "species_" .. species })
		end
	end
	QuestsService.bump(player, "gathered", total)
	return true, { items = got, seed = seed, cooldown = node.kind.cooldown }
end

function GatherService.onLoad(player: Player)
	readyAt[player] = {}
end

function GatherService.onLeave(player: Player)
	readyAt[player] = nil
end

function GatherService.init()
	for _, instance in CollectionService:GetTagged("ResourceNode") do
		addNode(instance)
	end
	CollectionService:GetInstanceAddedSignal("ResourceNode"):Connect(addNode)
end

return GatherService
