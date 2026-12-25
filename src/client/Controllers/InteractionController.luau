--!strict
-- Everything a player can touch in the world. Prompts exist only near the player (4 Hz scan);
-- pads, portals, eggs and egg pods also react to walking into them (10 Hz). Results always come from the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = ReplicatedStorage.Shared.Config
local Balance = require(Config.Balance)
local Nodes = require(Config.Nodes)
local Items = require(Config.Items)
local Rarities = require(Config.Rarities)
local Species = require(Config.Species)
local World = require(Config.World)
local Locale = require(ReplicatedStorage.Shared.Locale)

local Client = script.Parent.Parent
local Audio = require(Client.Controllers.AudioController)
local AreaWalls = require(Client.Fx.AreaWalls)
local EggController = require(Client.Controllers.EggController)
local Emit = require(Client.Fx.Emit)
local Format = require(ReplicatedStorage.Shared.Format)
local EventController = require(Client.Controllers.EventController)
local Fruit = require(Client.Fx.Fruit)
local FxController = require(Client.Controllers.FxController)
local Prompts = require(Client.Fx.Prompts)
local Remote = require(Client.Remote)
local Rescue = require(Client.Fx.Rescue)
local StealHold = require(Client.Fx.StealHold)
local Store = require(Client.Store)
local Tagged = require(Client.Fx.Tagged)
local UI = require(Client.UI) :: any
local Where = require(Client.Fx.Where)

local InteractionController = {}
local T = Locale.t
type Wanted = { [any]: Prompts.Spec }

local SCAN, TOUCH = 0.25, 0.1
local REACH = 22 -- prompts are created a little before they become usable
local NESTS = 12
local TRAVEL_GAP, COLLECT_GAP, TAG_GAP = 3.2, 1.5, 0.4
local PAD = Vector3.new(1, 6, 1) -- extra half size around pads
local TAG_TOUCH = 6

local me = Players.LocalPlayer
local travelAt, collectAt, tagAt, runeAt = 0, 0, 0, 0
local insidePortal: Instance? = nil
local fresh = true -- just spawned or arrived: portals underfoot do not count until left
local kudosDone: { [number]: boolean } = {}

-- Sends a request and shows a refusal, unless it is one of `quiet`.
local function ask(quiet: any, action: string, ...: any): any
	local reply = Remote.call(action, ...)
	if reply.ok then
		return reply.data or {}
	end
	if not quiet or not quiet[reply.err] then
		UI.toast("bad", T(reply.err or "err_internal"))
		Audio.play("error")
	end
	return nil
end

local function close(i: Instance?, from: Vector3, reach: number): boolean
	local p = i and Tagged.position(i)
	return p ~= nil and (p - from).Magnitude < reach
end
local function anchor(i: any): Instance?
	return if i:IsA("Model") then i.PrimaryPart else i
end
local function inside(part: BasePart, position: Vector3, extra: Vector3): boolean
	local p, half = part.CFrame:PointToObjectSpace(position), part.Size / 2 + extra
	return math.abs(p.X) < half.X and math.abs(p.Y) < half.Y and math.abs(p.Z) < half.Z
end

---------------------------------------------------------------- actions
local function travel(to: string)
	if os.clock() < travelAt then
		return
	end
	travelAt = os.clock() + TRAVEL_GAP
	local biome = World.Biomes[to]
	local open = Store.get("biomes")
	if biome and open and not open[to] then
		UI.open("map", { biome = to })
		return
	end
	local root = Where.root()
	if root then
		Emit.play("travel", CFrame.new(root.Position), { color = Color3.fromRGB(150, 120, 255) })
	end
	Audio.play("travel")
	if ask(nil, "Travel", to) then
		fresh = true
		local there = Where.root()
		if there then
			Emit.play("travel", CFrame.new(there.Position), { color = Color3.fromRGB(150, 120, 255) })
		end
	end
end

local function gather(node: Instance)
	if not Fruit.ready(node) then
		return
	end
	local data = ask({ err_cooldown = true }, "Gather", node:GetAttribute("NodeId"))
	if data then
		Fruit.picked(node, data.cooldown or 30)
		local first = Items.byId[next(data.items or {}) :: any]
		FxController.gathered((Tagged.position(node) or Where.position() :: any) + Vector3.new(0, 2, 0), data.items or {}, if first then first.color else Color3.new(1, 1, 1))
	end
end

local function touchRune(rune: Instance)
	local id = rune:GetAttribute("RuneId")
	if os.clock() >= runeAt and not (Store.get("runes") or {})[id] then
		runeAt = os.clock() + 1
		ask({ err_owned = true }, "TouchRune", id)
	end
end

local function tag(thief: Player)
	if os.clock() >= tagAt then
		tagAt = os.clock() + TAG_GAP
		ask({ err_too_far = true, err_not_stealing = true, err_rate = true }, "TagThief", thief)
	end
end

-- False behind a wall that is still closed.
local function reachable(i: Instance): boolean
	local position = Tagged.position(i) :: Vector3
	local area = World.areaAt(Where.zone(position), position)
	return not World.areaById[area] or (Store.get("biomes") or {})[area] == true
end

---------------------------------------------------------------- prompt providers
local function nests(wanted: Wanted, from: Vector3)
	local folder = workspace:FindFirstChild("Islands")
	local mine = me:GetAttribute("Island")
	for index = 1, World.ISLANDS do
		local island = folder and folder:FindFirstChild("Island" .. index)
		if not island or (World.islandCFrame(index).Position - from).Magnitude > 120 then
			continue
		end
		local ownerId = tonumber(island:GetAttribute("OwnerId")) or 0
		local owner = if ownerId > 0 and index ~= mine then Players:GetPlayerByUserId(ownerId) else nil
		local shielded = (tonumber(island:GetAttribute("ShieldUntil")) or 0) > workspace:GetServerTimeNow()
		local canSteal = owner and not shielded and not owner:GetAttribute("Protected") and (me:GetAttribute("Carrying") or "") == ""
		for i = 1, NESTS do
			local slot = Where.piece(island, "Slots/Slot" .. i)
			if not slot or not close(slot, from, REACH) then
				continue
			end
			local uid, stage = slot:GetAttribute("Uid") or "", slot:GetAttribute("Stage") or 0
			local species = Species.byId[slot:GetAttribute("Species")]
			if index == mine then
				if uid ~= "" or Where.piece(island, "Nests/Nest" .. i) then -- locked nests are not in the world
					wanted[slot] = {
						parent = slot, range = 10,
						action = if uid == "" then T("fx_plant") elseif stage == 3 then T("fx_evolve") else T("fx_care"),
						object = if species then T("species_" .. species.id) else T("fx_nest_empty"),
						run = function()
							UI.open("nest", { slot = i })
						end,
					}
				end
			elseif species and owner and (canSteal and stage >= 2 and species.source ~= "rune" and slot:GetAttribute("Status") == "home" or StealHold.active() == slot) then
				wanted[slot] = {
					parent = slot, range = Balance.STEAL_RANGE - 3, hold = Rarities.byId[species.rarity].steal,
					action = T("fx_steal"), object = T("species_" .. species.id),
					run = StealHold.ring, ended = StealHold.release,
					began = function()
						StealHold.begin(owner, slot, i)
					end,
				}
			end
		end
		local box: any = island:FindFirstChild("KudosBox")
		if owner and box and close(box, from, REACH) and not kudosDone[ownerId] and (Store.get("kudos") or 1) > 0 then
			wanted[box] = {
				parent = anchor(box) or box, range = 12, action = T("fx_kudos"), object = T("fx_kudos_of", { name = owner.DisplayName }),
				run = function()
					if ask(nil, "GiveKudos", owner) then
						kudosDone[ownerId] = true
						UI.toast("good", T("fx_kudos_sent"))
						Emit.play("kudos", CFrame.new((Tagged.position(box) or from) + Vector3.new(0, 3, 0)), { color = Color3.fromRGB(255, 146, 200) })
						Audio.play("quest", { pitch = 1.15 })
					end
				end,
			}
		end
		local board = island:FindFirstChild("UpgradeBoard")
		if index == mine and board and close(board, from, REACH) and not board:HasTag("Stand") then
			wanted[board] = {
				parent = anchor(board) or board, range = 12, action = T("fx_open"), object = T("fx_stand_upgrades"),
				run = function()
					UI.open("upgrades")
				end,
			}
		end
	end
end

local function world(wanted: Wanted, from: Vector3)
	for node in Tagged.set("ResourceNode") do
		local kind = Nodes.byId[node:GetAttribute("Kind")]
		if kind and close(node, from, REACH) and Fruit.ready(node) and reachable(node) then
			wanted[node] = {
				parent = anchor(node) :: Instance, range = Balance.GATHER_RANGE - 4, action = T("fx_gather"), object = T("fx_node_" .. kind.id),
				run = function()
					gather(node)
				end,
			}
		end
	end
	for portal in Tagged.set("Portal") do
		local to = portal:GetAttribute("To")
		if type(to) == "string" and close(portal, from, REACH) then
			local open = not World.Biomes[to] or (Store.get("biomes") or {})[to]
			wanted[portal] = {
				parent = portal, range = 14, action = if open then T("fx_travel") else T("fx_locked"), object = T("biome_" .. to),
				run = function()
					travel(to)
				end,
			}
		end
	end
	for _, wall in AreaWalls.near(from, REACH) do
		local area = wall.area
		wanted[area.id] = {
			parent = wall.at, range = 16, hold = 0.4, action = T("fx_unlock", { coins = Format.number(area.cost) }), object = T("biome_" .. area.id),
			run = function()
				ask(nil, "UnlockBiome", area.id)
			end,
		}
	end
	for stand in Tagged.set("Stand") do
		local panel = stand:GetAttribute("Panel")
		if type(panel) == "string" and close(stand, from, REACH) then
			wanted[stand] = {
				parent = anchor(stand) :: Instance, range = 13, action = T("fx_open"), object = T("fx_stand_" .. panel),
				run = function()
					UI.open(panel)
				end,
			}
		end
	end
	for rune in Tagged.set("Rune") do
		if close(rune, from, REACH) and not (Store.get("runes") or {})[rune:GetAttribute("RuneId")] then
			wanted[rune] = {
				parent = anchor(rune) :: Instance, range = 11, action = T("fx_rune"), object = T("fx_rune_name"),
				run = function()
					touchRune(rune)
				end,
			}
		end
	end
	for id, target in EventController.targets() do
		if (target.position - from).Magnitude < target.range + 4 then
			wanted["event" .. id] = {
				parent = target.part, range = target.range - 2, action = T("fx_" .. target.kind), object = T(`fx_{target.kind}_name`),
				run = function()
					EventController.act(id)
				end,
			}
		end
	end
	for _, thief in Players:GetPlayers() do
		local root = Where.root(thief)
		if root and close(root, from, REACH) and Rescue.source(thief) then
			wanted[thief] = {
				parent = root, range = Balance.STEAL_TAG_RANGE, action = T("fx_tag"), object = thief.DisplayName,
				run = function()
					tag(thief)
				end,
			}
		end
	end
end

local function scan()
	local from = Where.position()
	local wanted: Wanted = {}
	if from and not UI.isOpen() then
		nests(wanted, from)
		world(wanted, from)
	end
	Prompts.set(wanted)
end

---------------------------------------------------------------- walking into things
local function touch()
	local from = Where.position()
	if not from then
		fresh = true
		return
	end
	local portalHere: any = nil
	for portal in Tagged.set("Portal") do
		if close(portal, from, 20) and inside(portal, from, Vector3.new(0, 1, 1.6)) then
			portalHere = portal
		end
	end
	if portalHere and portalHere ~= insidePortal and not fresh and not UI.isOpen() then
		task.spawn(travel, portalHere:GetAttribute("To") :: string)
	end
	insidePortal = portalHere
	fresh = fresh and portalHere ~= nil

	local pad = Where.piece(Where.myIsland(), "CollectPad")
	local pot = Store.get("pot") or 0
	local surface = pad and anchor(pad)
	if surface and pot >= 1 and os.clock() >= collectAt and inside(surface :: BasePart, from, PAD) then
		collectAt = os.clock() + COLLECT_GAP
		task.spawn(ask, { err_pot_empty = true, err_too_far = true, err_rate = true }, "Collect")
	end
	EggController.touch(from)
	for id, target in EventController.targets() do
		if target.kind == "pod" and (target.position - from).Magnitude < 5 then
			task.spawn(EventController.act, id)
			break
		end
	end
	for _, thief in Players:GetPlayers() do
		if thief ~= me and (thief:GetAttribute("Carrying") or "") ~= "" and close(Where.root(thief), from, TAG_TOUCH) and Rescue.source(thief) then
			task.spawn(tag, thief)
		end
	end
end

function InteractionController.start()
	Fruit.start()
	AreaWalls.start()
	me.CharacterAdded:Connect(function()
		fresh, insidePortal = true, nil
	end)
	local sinceScan, sinceTouch = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		sinceScan += dt
		sinceTouch += dt
		if sinceTouch >= TOUCH then
			sinceTouch = 0
			touch()
		end
		if sinceScan >= SCAN then
			sinceScan = 0
			scan()
		end
	end)
end

return InteractionController
