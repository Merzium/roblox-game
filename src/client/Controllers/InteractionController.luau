--!strict
-- Everything a player can touch in the world. Prompts exist only near the player (4 Hz scan);
-- pads and portals also react to walking into them (10 Hz). Results always come from the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = ReplicatedStorage.Shared.Config
local Balance = require(Config.Balance)
local Economy = require(ReplicatedStorage.Shared.Logic.Economy)
local Keeper = require(ReplicatedStorage.Shared.Config.Keeper)
local Rarities = require(Config.Rarities)
local World = require(Config.World)
local Locale = require(ReplicatedStorage.Shared.Locale)

local Client = script.Parent.Parent
local Audio = require(Client.Controllers.AudioController)
local AreaWalls = require(Client.Fx.AreaWalls)
local Camera = require(Client.Fx.Camera)
local Creatures = require(Client.Controllers.CreatureController) :: any
local DropController = require(Client.Controllers.DropController)
local Emit = require(Client.Fx.Emit)
local Essence = require(Client.Fx.Essence)
local Format = require(ReplicatedStorage.Shared.Format)
local EventController = require(Client.Controllers.EventController)
local Prompts = require(Client.Fx.Prompts)
local Remote = require(Client.Remote)
local Rescue = require(Client.Fx.Rescue)
local SecretsController = require(Client.Controllers.SecretsController)
local StealHold = require(Client.Fx.StealHold)
local Store = require(Client.Store)
local Tagged = require(Client.Fx.Tagged)
local TrialController = require(Client.Controllers.TrialController)
local UI = require(Client.UI) :: any
local Where = require(Client.Fx.Where)

local InteractionController = {}
local T = Locale.t
type Wanted = { [any]: Prompts.Spec }

local SCAN, TOUCH = 0.25, 0.1
local REACH = 22 -- prompts are created a little before they become usable
local REVEAL = { Legendary = "reveal", Mythic = "reveal", Divine = "reveal_divine", Celestial = "reveal_divine", Forbidden = "reveal_forbidden", Secret = "reveal_secret" } :: { [string]: string }
local TRAVEL_GAP, COLLECT_GAP, TAG_GAP = 3.2, 1.5, 0.4
local PAD = Vector3.new(1, 6, 1) -- extra half size around pads
local TAG_TOUCH = 6

local me = Players.LocalPlayer
local travelAt, collectAt, tagAt, runeAt = 0, 0, 0, 0
local insidePortal: Instance? = nil
local fresh = true -- just spawned or arrived: portals underfoot do not count until left
local kudosDone: { [number]: boolean } = {}
local snatching: Player? = nil
local snatchAt = 0 -- when the server will accept it
local snatchSeconds: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any -- their talents make it longer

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

local function pickUp(d: DropController.Drop)
	Creatures.playDrop(d.id, "squash") -- the hands close on it at once, whatever the server says later
	Creatures.absorb(d.position)
	local data = ask(nil, "PickUp", d.id)
	if data then
		local rarity = Economy.rarityOf(d.species)
		local rare = rarity.order >= Rarities.byId.Rare.order
		Emit.play(if rare then "stage" else "pick", CFrame.new(d.position + Vector3.new(0, 1.5, 0)), { color = rarity.color, scale = 0.7 + 0.15 * rarity.order })
		-- one after another climbs a scale
		Audio.play("pick", { pitch = 2 ^ (math.min(tonumber(me:GetAttribute("Chain")) or 0, 10) * 2 / 12) })
		local root = Where.root()
		if root then
			Emit.play("absorb", CFrame.new(root.Position), { color = rarity.color, follow = root })
		end
		Audio.play("absorb", { pitch = 0.95 + 0.03 * rarity.order })
		if REVEAL[rarity.id] then
			Audio.play(REVEAL[rarity.id])
			Camera.shake(0.25 * rarity.order, 0.7)
		elseif rare then
			Audio.play("discover", { pitch = 0.95 + 0.05 * rarity.order })
		end
		Essence.speak(d.species)
		UI.found(d.species, data.mutation or d.mutation) -- luck may have turned it into a variant
	end
end

local function snatch(target: Player)
	if snatching == target then
		snatching = nil
		local left = snatchAt - os.clock()
		if left > 0 then -- the first time the prompt did not know how long it takes
			task.wait(left)
		end
		ask(nil, "Snatch", target)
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

---------------------------------------------------------------- prompt providers
-- "": hands empty, "found": something from the map, "stolen": something from another plot
local function hands(player: Player): string
	if (player:GetAttribute("Carrying") or "") == "" then
		return ""
	end
	return if (player:GetAttribute("StolenFrom") or 0) == 0 then "found" else "stolen"
end

-- My own pedestal: put down what I carry, or level up what stands there.
local function pedestal(wanted: Wanted, slot: BasePart, i: number)
	local uid, load = slot:GetAttribute("Uid") or "", hands(me)
	local object = (Store.get("creatures") or {})[uid]
	local home = slot:GetAttribute("Status") == "home"
	local name = if object then T("species_" .. object.species) else T("fx_nest_empty")
	local function open()
		UI.open("nest", { slot = i })
	end
	if load == "found" then
		if home then
			wanted[slot] = {
				parent = slot, range = 10, action = T(if object then "fx_swap" else "fx_place"), object = name,
				run = function()
					ask(nil, "PlaceCarried", i)
				end,
			}
		end
		return
	elseif load == "stolen" then
		return
	end
	local cost = if object and home then Economy.levelCost(object, Keeper.talent(Store.get("talents"), "thrift")) else nil
	if object and cost then
		wanted[slot] = {
			parent = slot, range = 10, action = T("fx_level", { coins = Format.number(cost) }), object = T("fx_level_of", { species = name, n = object.level }),
			run = function()
				ask(nil, "LevelUp", uid, 1)
			end,
		}
		wanted["menu" .. i] = { parent = slot, range = 10, action = T("fx_options"), object = name, second = true, run = open }
	else
		wanted[slot] = { parent = slot, range = 10, action = T(if object then "fx_options" else "fx_choose"), object = name, run = open }
	end
end

local function plots(wanted: Wanted, from: Vector3)
	local folder = workspace:FindFirstChild("Islands")
	local mine = me:GetAttribute("Island")
	for index = 1, World.ISLANDS do
		local island = folder and folder:FindFirstChild("Island" .. index)
		if not island or (World.islandCFrame(index).Position - from).Magnitude > 140 then
			continue
		end
		local ownerId = tonumber(island:GetAttribute("OwnerId")) or 0
		local owner = if ownerId > 0 and index ~= mine then Players:GetPlayerByUserId(ownerId) else nil
		local shielded = (tonumber(island:GetAttribute("ShieldUntil")) or 0) > workspace:GetServerTimeNow()
		local canSteal = owner and not shielded and not owner:GetAttribute("Protected") and hands(me) == ""
		for i = 1, Economy.SLOTS do
			local slot = Where.piece(island, "Slots/Slot" .. i)
			if not slot or not close(slot, from, REACH) then
				continue
			end
			if index == mine then
				if Where.piece(island, "Nests/Nest" .. i) then -- closed pedestals are not in the world
					pedestal(wanted, slot, i)
				end
			elseif owner and (slot:GetAttribute("Uid") or "") ~= "" then
				local species = slot:GetAttribute("Species")
				if canSteal and not slot:GetAttribute("Echo") and slot:GetAttribute("Status") == "home" or StealHold.active() == slot then
					wanted[slot] = {
						parent = slot, range = Balance.STEAL_RANGE - 3, hold = Economy.rarityOf(species).steal,
						action = T("fx_steal"), object = T("species_" .. species),
						run = StealHold.ring, ended = StealHold.release,
						began = function()
							StealHold.begin(owner, slot, i)
						end,
					}
				end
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
	if hands(me) ~= "stolen" then
		for _, row in DropController.near(from, REACH) do
			local d = row.drop
			if DropController.open(d) and DropController.free(d) then
				wanted[d.id] = {
					parent = row.part, range = Balance.PICK_RANGE - 4, action = T("fx_pick"), object = T("species_" .. d.species),
					run = function()
						pickUp(d)
					end,
				}
			end
		end
	end
	SecretsController.prompts(wanted, from, REACH)
	TrialController.prompts(wanted, from)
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
	for _, other in Players:GetPlayers() do
		local root = Where.root(other)
		if other == me or not root or not close(root, from, REACH) then
			continue
		elseif Rescue.allowed(other) then
			wanted[other] = {
				parent = root, range = Balance.STEAL_TAG_RANGE, action = T("fx_tag"), object = other.DisplayName,
				run = function()
					tag(other)
				end,
			}
		elseif hands(other) == "found" and hands(me) ~= "stolen" and not me:GetAttribute("Protected") and not other:GetAttribute("Protected") then
			wanted[other] = {
				parent = root, range = Balance.SNATCH_RANGE - 2, hold = snatchSeconds[other] or Balance.SNATCH_SECONDS, action = T("fx_snatch"), object = other.DisplayName,
				run = function()
					snatch(other)
				end,
				began = function()
					local reply = ask(nil, "SnatchBegin", other)
					snatching = if reply then other else nil
					if reply then
						snatchSeconds[other] = reply.seconds
						snatchAt = os.clock() + (reply.seconds or 0)
					end
				end,
			}
		end
	end
end

local function scan()
	local from = Where.position()
	local wanted: Wanted = {}
	if from and not UI.isOpen() then
		plots(wanted, from)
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
	for _, thief in Players:GetPlayers() do
		if close(Where.root(thief), from, TAG_TOUCH) and Rescue.allowed(thief) then
			task.spawn(tag, thief)
		end
	end
end

function InteractionController.start()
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
