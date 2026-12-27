--!strict
-- What is hidden around the map. Chests: the same for everybody, first to open one has it, and another appears somewhere else.
-- Memories: fixed places, found once per player and for ever.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Keeper = require(Shared.Config.Keeper)
local Secrets = require(Shared.Config.Secrets)
local World = require(Shared.Config.World)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local CreatureService = require(script.Parent.CreatureService)
local IslandService = require(script.Parent.IslandService)
local KeeperService = require(script.Parent.KeeperService)
local QuestsService = require(script.Parent.QuestsService)

type Profile = Profiles.Profile
type Spot = { position: Vector3, yaw: number, area: string, chest: string? } -- chest = name of the one standing there
type Chest = { def: Secrets.Chest, zone: string, spot: Spot }

local actions: { [string]: any } = {}
local SecretsService = { actions = actions }

local spots: { [string]: { Spot } } = {} -- by zone
local chests: { [string]: Chest } = {}
local due: { { at: number, zone: string, last: Spot } } = {} -- opened ones waiting to appear again
local folder: Folder
local rng = Random.new()
local serial = 0

local function open(profile: Profile, area: string): boolean
	return area == "lobby" or profile.biomes[area] == true
end

local function kind(): Secrets.Chest
	local total = 0
	for _, c in Secrets.chests do
		total += c.weight
	end
	local roll = rng:NextNumber() * total
	for _, c in Secrets.chests do
		roll -= c.weight
		if roll < 0 then
			return c
		end
	end
	return Secrets.chests[1]
end

-- One more chest in the zone; `last` = where the previous one was, so it always moves (if there is anywhere to go).
local function appear(zone: string, last: Spot?)
	local free: { Spot } = {}
	for _, spot in spots[zone] do
		if not spot.chest and spot ~= last then
			table.insert(free, spot)
		end
	end
	local spot = if #free > 0 then free[rng:NextInteger(1, #free)] else last
	if not spot or spot.chest then
		return
	end
	serial += 1
	local id, def = "c" .. serial, kind()
	spot.chest = id
	chests[id] = { def = def, zone = zone, spot = spot }
	local node = Instance.new("Configuration")
	node.Name = id
	for name, value in { Chest = def.id, Zone = zone, Area = spot.area, Position = spot.position, Yaw = spot.yaw } :: { [string]: any } do
		node:SetAttribute(name, value)
	end
	node.Parent = folder
end

function actions.OpenChest(player: Player, profile: Profile, id: string): (boolean, any)
	local chest = chests[id]
	if not chest then
		return false, "err_chest_gone"
	elseif not open(profile, chest.spot.area) then
		return false, "err_locked"
	elseif not IslandService.near(player, chest.spot.position, Secrets.REACH) then
		return false, "err_too_far"
	end
	chests[id], chest.spot.chest = nil, nil
	local node = folder:FindFirstChild(id)
	if node then
		node:Destroy()
	end
	table.insert(due, { at = os.clock() + Secrets.EVERY, zone = chest.zone, last = chest.spot })

	local def = chest.def
	local coins = math.max(def.coins, CreatureService.income(player, profile) * 60 * def.minutes)
	coins = math.ceil(coins * (1 + KeeperService.talent(player, "haggle")))
	Profiles.earn(player, coins, "chest")
	if def.gems > 0 then
		Profiles.earn(player, def.gems, "chest", "gems")
	end
	local xp = Keeper.XP.chest[Secrets.order[def.id]]
	KeeperService.xp(player, "chest", xp, chest.spot.position)
	QuestsService.bump(player, "chests", 1)
	Replicator.fx(player, "Chest", { chest = def.id, position = chest.spot.position, coins = coins, gems = def.gems })
	return true, { coins = coins, gems = def.gems, xp = xp }
end

function actions.TakeFragment(player: Player, profile: Profile, id: string): (boolean, any)
	local zone, n = string.match(id, "^(%l+)(%d+)$")
	local total = if zone then Secrets.FRAGMENTS[zone] else nil
	local place = nil :: Vector3?
	for _, part in CollectionService:GetTagged("Fragment") do
		if part:IsA("BasePart") and part:GetAttribute("FragmentId") == id then
			place = part.Position
		end
	end
	if not zone or not total or not place or `{zone}{math.clamp(tonumber(n) or 0, 1, total)}` ~= id then -- the profile only keeps these
		return false, "err_not_found"
	elseif profile.fragments[id] then
		return false, "err_owned"
	elseif not open(profile, World.areaAt(World.zoneAt(place), place)) then
		return false, "err_locked"
	elseif not IslandService.near(player, place, Secrets.REACH) then
		return false, "err_too_far"
	end
	profile.fragments[id] = true
	Replicator.touch(player, "fragments")
	local found = 0
	for i = 1, total do
		found += if profile.fragments[zone .. i] then 1 else 0
	end
	local complete = found == total
	Profiles.earn(player, Secrets.FRAGMENT_GEMS + (if complete then Secrets.SET_GEMS else 0), "fragment", "gems")
	KeeperService.xp(player, "fragment", Keeper.XP.fragment, place)
	QuestsService.bump(player, "fragments", 1)
	Replicator.fx(player, "Fragment", { id = id, zone = zone, found = found, total = total, complete = complete })
	if complete then
		Replicator.notify(player, "rare", "toast_fragments_done", { zone = "biome_" .. zone, gems = Secrets.SET_GEMS })
	end
	return true, { zone = zone, found = found, total = total }
end

function SecretsService.init()
	folder = Instance.new("Folder")
	folder.Name = "Secrets"
	for _, spot in CollectionService:GetTagged("ChestSpot") do
		if spot:IsA("Attachment") and spot.Parent and spot.Parent:IsA("BasePart") then
			local frame = spot.Parent.CFrame * spot.CFrame
			local zone = World.zoneAt(frame.Position)
			spots[zone] = spots[zone] or {}
			local look = frame.LookVector
			local place: Spot = { position = frame.Position, yaw = math.atan2(-look.X, -look.Z), area = World.areaAt(zone, frame.Position) }
			table.insert(spots[zone], place)
		end
	end
	for zone in spots do
		for _ = 1, Secrets.PER_ZONE do
			appear(zone)
		end
	end
	folder.Parent = ReplicatedStorage
end

function SecretsService.start()
	while true do
		task.wait(1)
		for i = #due, 1, -1 do
			if os.clock() >= due[i].at then
				local row = table.remove(due, i) :: any
				appear(row.zone, row.last)
			end
		end
	end
end

return SecretsService
