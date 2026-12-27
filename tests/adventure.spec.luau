-- The hunt on the real server code: entities that must be won, chests, memories, trials and powers.
local fs = require("@lune/fs")
local H = require("./harness")
local buildWorld = require("./gameplay_kit")
local V3, CF = H.roblox.Vector3, H.roblox.CFrame

local S, World, Keeper, Tempers, Secrets, Trials, Drops, Balance, Locale
local Profiles, DropService, Islands, Events
local OPEN = V3.new(0, 0, -990) -- the first area of the forest
local UP = V3.new(0, 3, 0)
local FREE = { V3.new(80, 0, -990), V3.new(-80, 0, -990) } -- the only other places it can go to
local RINGS = 9

local function start(opts)
	H.boot(opts)
	S = H.game:GetService("ReplicatedStorage").Shared
	local C = S.Config
	World, Keeper, Tempers, Secrets, Trials = H.require(C.World), H.require(C.Keeper), H.require(C.Tempers), H.require(C.Secrets), H.require(C.Trials)
	Drops, Balance, Locale = H.require(C.Drops), H.require(C.Balance), H.require(S.Locale)
	H.game:GetService("StarterPlayer").CharacterWalkSpeed = 18
	if not (opts and opts.assets) then
		if not (opts and opts.busy) then Drops.PER_AREA, Drops.IN_LOBBY = 0, 0 end -- only what the test puts there
		local map, part, group = buildWorld()
		for _, spot in H.game:GetService("CollectionService"):GetTagged("DropSpot") do
			if not (opts and opts.busy) and World.zoneAt(spot.WorldPosition) == "forest" then spot:Destroy() end
		end
		for _, at in if opts and opts.busy then {} else { OPEN, FREE[1], FREE[2] } do group("Attachment", "Spot", part("Spots", map, at)):AddTag("DropSpot") end
		for zone, center in { lobby = V3.new(0, 0, 0), forest = World.Biomes.forest.center + V3.new(0, 0, 100), desert = World.Biomes.desert.center, frost = World.Biomes.frost.center } do
			for i = 1, 9 do
				local at = part("ChestPlace", map, CF.new(center + V3.new(i * 12 - 60, 0, 30)) * CF.Angles(0, i / 3, 0))
				group("Attachment", "ChestSpot", at):AddTag("ChestSpot")
			end
			for i = 1, Secrets.FRAGMENTS[zone] do part("Memory", map, center + V3.new(i * 12 - 60, 0, -20), { FragmentId = zone .. i }, "Fragment") end
		end
		for _, trial in Trials.list do
			local center = World.Biomes[trial.id].center + V3.new(0, 0, 80)
			local altar = group("Model", "Altar", map)
			altar.PrimaryPart = part("Base", altar, center)
			altar:SetAttribute("TrialId", trial.id)
			altar:AddTag("TrialAltar")
			for i = RINGS, 1, -1 do part("Ring", map, center + V3.new((i % 2) * 20, 3, i * 25), { TrialId = trial.id, Order = i }, "TrialRing") end
		end
	end
	H.startServer()
	local server = H.game:GetService("ServerScriptService").Server
	Profiles, DropService = H.require(server.Profiles), H.require(server.Services.DropService)
	Islands, Events = H.require(server.Services.IslandService), H.require(server.Services.EventService)
end

---------------------------------------------------------------- helpers
local nextId = 200
local function xpFor(level) local xp = 0 for l = 1, level - 1 do xp += Keeper.need(l) end return xp end
local function join(name, level)
	nextId += 1
	local p = H.addPlayer(nextId, name)
	H.step(1.5)
	local pr = assert(Profiles.get(p), "profile not loaded")
	pr.stats.playtime, pr.stats.placed, pr.shield["until"] = 5000, 1, 0
	pr.quests.tutorial = #H.require(S.Config.Quests).tutorial + 1
	pr.xp = xpFor(level or 1)
	pr.task = { id = "k_level", base = 0, goal = 1e9, count = 1, big = false } -- a job that never ends: jobs pay by themselves
	return p, pr
end
local function ok(reply, msg) if not reply.ok then error(`{msg or "call"} failed: {reply.err}`, 2) end return reply.data end
local function refused(reply, err)
	if reply.ok then error("expected " .. err .. " but it was accepted", 2) end
	if reply.err ~= err then error(`expected {err}, got {reply.err}`, 2) end
	assert(Locale.t(reply.err) ~= reply.err, reply.err .. " has no text")
end
local function got(player, event, name)
	local found, n = nil, 0
	for _, r in H.remoteLog[player] or {} do
		if r.name == event and (r.args[1] == name or r.args[2] == name) then found = r.args n += 1 end
	end
	return found, n
end
local function quiet()
	H.eq(#H.warnings, 0, "warnings: " .. table.concat(H.warnings, " | "))
	H.eq(#H.errors, 0, "errors: " .. table.concat(H.errors, " | "))
end
local function now() return H.epoch + H.now end
local function put(species, temper, options)
	options = options or {}
	options.species, options.temper, options.mutation = species, temper, options.mutation or "none"
	local id = H.asServer(DropService.add, "forest", options.at or OPEN, options)
	return id, H.game:GetService("ReplicatedStorage").Drops[id]
end
local function root(p) return p.Character.HumanoidRootPart end
local function walk(p, to, speed)
	speed = speed or 18
	while (root(p).Position - to).Magnitude > 0.2 do
		local d = to - root(p).Position
		H.moveTo(p, root(p).Position + d.Unit * math.min(d.Magnitude, speed * 0.1))
		H.step(0.1)
	end
end
local function stand(p, at) H.moveTo(p, at + UP) H.step(0.3) end
local function chase(p, node) -- runs after it until it is won
	for _ = 1, 400 do
		if node:GetAttribute("Won") ~= 0 then return end
		local d = node:GetAttribute("Position") + UP - root(p).Position
		if d.Magnitude > 0.2 then H.moveTo(p, root(p).Position + d.Unit * math.min(d.Magnitude, 1.8)) end
		H.step(0.1)
	end
	error("never won")
end
local function stone(node, i) return Tempers.stone(node:GetAttribute("Position"), i, node:GetAttribute("Stones"), node:GetAttribute("Phase")) end
local function seals(p, node) for i = 1, node:GetAttribute("Stones") do walk(p, stone(node, i) + UP) end end
local function looking(node) return Tempers.looking(now(), node:GetAttribute("Phase"), node:GetAttribute("Tier")) end
local function sneak(p, node, target) -- walks only while the eye is shut
	for _ = 1, 400 do
		if node:GetAttribute("Won") ~= 0 then return end
		local open, left = looking(node)
		local d = (target or node:GetAttribute("Position") + UP) - root(p).Position
		if not open and left > 0.2 and d.Magnitude > 0.2 then H.moveTo(p, root(p).Position + d.Unit * math.min(d.Magnitude, 1.8)) end
		H.step(0.1)
	end
	error("never won")
end
local function wonBy(node, p, pr)
	H.eq(node:GetAttribute("Won"), p.UserId, "won by")
	assert(node:GetAttribute("WonUntil") > now() + Tempers.HOLD - 1, "kept for the winner")
	H.eq(pr.stats.tamed, 1)
	assert(got(p, "Fx", "Won"))
end

---------------------------------------------------------------- rolling
H.test("which entities have a temper: never on the plaza, never from events, always the kind of their origin", function()
	start({ busy = true })
	local Species, seen = H.require(S.Config.Species), {}
	for _ = 1, 60 do
		for area, z in { frost2 = 0, forest = 110, desert3 = -90 } do
			local biome = string.gsub(area, "%d", "")
			local id = H.asServer(DropService.add, area, World.Biomes[biome].center + V3.new(0, 0, z))
			local d = DropService.get(id)
			local node = H.game:GetService("ReplicatedStorage").Drops[id]
			H.eq(node:GetAttribute("Temper"), d.temper)
			assert(d.temper == "" or d.temper == Tempers.byOrigin[Species.byId[d.species].origin], d.temper)
			H.eq(d.level, if d.temper == "" then 1 else Tempers.LEVEL)
			H.eq(d.tier, Tempers.tier(biome))
			if d.temper == "sealed" then H.eq(node:GetAttribute("Stones"), Tempers.sealed.stones[d.tier]) end
			if d.temper == "restless" then H.eq(node:GetAttribute("Hops"), Tempers.restless.hops[d.tier]) end
			seen[d.temper] = true
			H.asServer(DropService.remove, id)
		end
		for _, options in { {}, { species = "Weeper" }, { event = "invasion" } } do
			local lobby = next(options) == nil
			local id = H.asServer(DropService.add, if lobby then "boss" else "invasion", if lobby then V3.new(0, 0, 0) else OPEN, options)
			H.eq(DropService.get(id).temper, "")
			H.asServer(DropService.remove, id)
		end
	end
	assert(seen.restless and seen.sealed and seen.watching and seen[""], "all kinds")
	quiet()
end)
H.test("seal stones only stand where a player can walk to them", function()
	start()
	local workspace, V = H.game:GetService("Workspace"), V3
	local wall = OPEN.X + 6 -- everything to the right of this is behind a wall
	workspace.Raycast = function(_, from, step)
		local a, b = from.X, from.X + step.X
		if a < wall and b > wall then return { Position = V.new(wall, from.Y, from.Z) } end
		return if step.Y < 0 then { Position = V.new(b, 0, from.Z + step.Z) } else nil
	end
	local _, node = put("Idol", "sealed") -- 3 stones around it never fit in the half that is left
	H.eq(node:GetAttribute("Temper"), "", "so it is a calm one")
	wall = OPEN.X + 9
	for _ = 1, 10 do
		local _, turned = put("Idol", "sealed")
		H.eq(turned:GetAttribute("Temper"), "sealed")
		for i = 1, 3 do assert(stone(turned, i).X <= wall, "behind the wall") end
	end
	wall = math.huge
	local _, edge = put("Idol", "sealed", { at = World.Biomes.forest.center + V3.new(0, 0, World.AREA_Z[1] + 9) })
	if edge:GetAttribute("Temper") == "sealed" then
		for i = 1, 3 do assert(stone(edge, i).Z - World.Biomes.forest.center.Z > World.AREA_Z[1], "in the next area") end
	end
	quiet()
end)

---------------------------------------------------------------- restless
H.test("restless: it flees, tires, and belongs to whoever chased it", function()
	start()
	local p, pr = join("Ana")
	local id, node = put("Weeper", "restless")
	H.moveTo(p, OPEN + V3.new(0, 3, 40))
	H.step(1)
	H.eq(node:GetAttribute("HopAt"), 0, "calm from far away")
	assert(got(p, "Notify", "temper_desc_restless"), "explained once")
	H.moveTo(p, OPEN + V3.new(0, 3, 13))
	H.step(0.2)
	assert(node:GetAttribute("HopAt") > now(), "it noticed")
	refused(H.call(p, "PickUp", id), "err_untamed")
	H.step(0.5)
	local where = node:GetAttribute("Position")
	assert(where == FREE[1] or where == FREE[2], "to a free place of the area")
	H.eq(node:GetAttribute("Hops"), 1) H.eq(node:GetAttribute("HopAt"), 0)
	H.eq(DropService.get(id).position, where)
	assert(got(p, "Fx", "Hop"))
	chase(p, node)
	H.eq(node:GetAttribute("Hops"), 0, "tired")
	wonBy(node, p, pr)
	stand(p, node:GetAttribute("Position"))
	local before = pr.xp
	ok(H.call(p, "PickUp", id))
	H.eq(p:GetAttribute("Carrying"), `Weeper|{Tempers.LEVEL}|none`, "already awake")
	H.eq(pr.xp - before, math.floor(Keeper.XP.catch[2] * Tempers.XP + 0.5), "worth more than a calm one")
	quiet()
end)
H.test("restless: with nowhere to go it gives up, and a quick or unseen hand is enough", function()
	start()
	local p, pr = join("Ana", 16)
	for _, at in FREE do put("Rootshade", "", { at = at }) end
	local _, node = put("Weeper", "restless")
	H.moveTo(p, OPEN + V3.new(0, 3, 14.5))
	H.step(0.8)
	H.eq(node:GetAttribute("Position"), OPEN) H.eq(node:GetAttribute("Hops"), 0)
	H.moveTo(p, OPEN + V3.new(0, 3, 12))
	H.step(0.2)
	wonBy(node, p, pr)
	H.asServer(DropService.remove, node.Name)
	-- a dash reaches it before it jumps
	local _, second = put("Weeper", "restless")
	H.moveTo(p, OPEN + V3.new(0, 3, 14)) H.step(0.2)
	H.moveTo(p, OPEN + V3.new(0, 3, 2)) H.step(0.1)
	H.eq(second:GetAttribute("Won"), p.UserId)
	H.asServer(DropService.remove, second.Name)
	-- a veiled player is not even noticed
	local _, third = put("Weeper", "restless")
	H.moveTo(p, OPEN + V3.new(0, 3, 30))
	ok(H.call(p, "UsePower", "veil"))
	walk(p, OPEN + V3.new(0, 3, 10))
	H.eq(third:GetAttribute("HopAt"), 0) H.eq(third:GetAttribute("Position"), OPEN)
	walk(p, OPEN + V3.new(0, 3, 6))
	H.eq(third:GetAttribute("Won"), p.UserId)
	quiet()
end)

---------------------------------------------------------------- sealed
H.test("sealed: every stone in time, or from the start again", function()
	start()
	local p, pr = join("Ana")
	local id, node = put("Idol", "sealed")
	H.eq(node:GetAttribute("Stones"), 3)
	H.moveTo(p, OPEN + (stone(node, 2) - OPEN) * 2 + UP) -- from outside, so as not to brush another stone on the way
	walk(p, stone(node, 2) + UP, 100)
	H.step(0.2)
	H.eq(node:GetAttribute("Lit"), 2, "bit of the second stone")
	assert(node:GetAttribute("SealEnd") > now())
	H.moveTo(p, OPEN + V3.new(0, 3, 60))
	H.step(Tempers.sealed.seconds[1])
	H.eq(node:GetAttribute("Lit"), 0) H.eq(node:GetAttribute("SealEnd"), 0)
	assert(got(p, "Fx", "SealLost"))
	stand(p, OPEN)
	refused(H.call(p, "PickUp", id), "err_untamed")
	seals(p, node) -- at walking speed
	wonBy(node, p, pr)
	local _, n = got(p, "Fx", "Seal")
	H.eq(n, 4)
	stand(p, OPEN)
	ok(H.call(p, "PickUp", id))
	quiet()
end)
H.test("sealed by two: whoever touched more has it, and the other waits", function()
	start()
	local a, ap = join("Ana")
	local b, bp = join("Bea")
	local id, node = put("Idol", "sealed")
	H.moveTo(a, stone(node, 1) + UP) H.step(0.2)
	H.moveTo(a, stone(node, 2) + UP) H.step(0.2)
	H.moveTo(b, stone(node, 3) + UP) H.step(0.2)
	wonBy(node, a, ap)
	H.eq(bp.stats.tamed, 0)
	stand(b, OPEN)
	refused(H.call(b, "PickUp", id), "err_not_yours")
	H.step(Tempers.HOLD)
	local xp = bp.xp
	ok(H.call(b, "PickUp", id), "after that it is for everybody")
	H.eq(b:GetAttribute("Carrying"), `Idol|{Tempers.LEVEL}|none`)
	assert(bp.xp > xp)
	quiet()
end)

---------------------------------------------------------------- watching
H.test("watching: seen when moving under its eye, won when nobody noticed", function()
	start()
	local p, pr = join("Ana")
	local id, node = put("VeilOracle", "watching")
	H.moveTo(p, OPEN + V3.new(0, 3, 38))
	H.step(1)
	while not looking(node) do H.step(0.1) end
	H.step(0.2)
	H.moveTo(p, OPEN + V3.new(0, 3, 30))
	H.step(3.2)
	H.eq(node:GetAttribute("Position"), OPEN, "standing still under the eye is safe")
	while looking(node) do H.step(0.1) end -- a whole look, not the end of one
	while not looking(node) do H.step(0.1) end
	walk(p, OPEN + V3.new(0, 3, 14))
	assert(node:GetAttribute("Position") ~= OPEN, "it melted away")
	assert(got(p, "Fx", "Seen"))
	H.moveTo(p, node:GetAttribute("Position") + V3.new(0, 3, 10.5))
	refused(H.call(p, "PickUp", id), "err_untamed")
	H.moveTo(p, node:GetAttribute("Position") + V3.new(0, 3, 60))
	H.step(1)
	sneak(p, node)
	wonBy(node, p, pr)
	quiet()
end)
H.test("watching: a veiled player walks up to it, and the full hands of somebody else do not matter", function()
	start()
	local p, pr = join("Ana", 16)
	local b = join("Bea")
	local _, node = put("VeilOracle", "watching")
	stand(b, OPEN + V3.new(0, 0, 20))
	ok(H.call(b, "PickUp", (put("Rootshade", "", { at = OPEN + V3.new(0, 0, 20) }))))
	for i = 1, 40 do H.moveTo(b, OPEN + V3.new(0, 3, 20 + i % 2 * 2)) H.step(0.1) end
	H.eq(node:GetAttribute("Position"), OPEN, "passing by with something in the arms")
	H.moveTo(p, OPEN + V3.new(0, 3, 32))
	ok(H.call(p, "UsePower", "veil"))
	walk(p, OPEN + V3.new(0, 3, 8), 9)
	wonBy(node, p, pr)
	quiet()
end)

---------------------------------------------------------------- all of them
H.test("whoever leaves, fails or takes too long never leaves an entity that cannot be won", function()
	start()
	local a = join("Ana")
	local b, bp = join("Bea")
	local id, node = put("Weeper", "restless")
	H.moveTo(a, OPEN + V3.new(0, 3, 13)) H.step(0.2)
	H.removePlayer(a) -- it was about to jump
	H.step(1)
	H.eq(node:GetAttribute("Hops"), 1)
	H.moveTo(b, node:GetAttribute("Position") + V3.new(0, 3, 39))
	chase(b, node)
	wonBy(node, b, bp)
	local c = join("Cid")
	H.removePlayer(b) -- the winner leaves: free for the others at once
	stand(c, node:GetAttribute("Position"))
	ok(H.call(c, "PickUp", id))
	-- busy with it: its time is extended, but not for ever
	local _, late = put("Idol", "sealed", { life = 4 })
	local ends = late:GetAttribute("Expires")
	H.moveTo(c, stone(late, 1) + UP)
	c:LoadCharacter() H.step(0.5) -- hands empty again
	H.moveTo(c, stone(late, 1) + UP)
	H.step(6)
	assert(late.Parent and late:GetAttribute("Expires") > ends, "still there")
	H.step(Tempers.EXTEND + 20)
	H.eq(late.Parent, nil, "gone in the end")
	-- won at the last second
	local _, last = put("Idol", "sealed", { life = 3 })
	for i = 1, 3 do H.moveTo(c, stone(last, i) + UP) H.step(0.2) end
	H.eq(last:GetAttribute("Won"), c.UserId)
	H.step(Tempers.HOLD + 2)
	assert(last.Parent, "the winner has the whole hold, and the others a moment too")
	-- alone it just expires
	H.moveTo(c, V3.new(0, 3, 0))
	local _, alone = put("Weeper", "restless", { life = 5 })
	H.step(6)
	H.eq(alone.Parent, nil)
	quiet()
end)
H.test("closed areas, thieves with full hands and racers do not disturb them", function()
	start()
	local p, pr = join("Ana")
	local at = World.Biomes.desert.center + V3.new(0, 0, 100)
	local id, node = put("Tether", "restless", { at = at })
	H.moveTo(p, at + V3.new(0, 3, 10))
	H.step(2)
	H.eq(node:GetAttribute("HopAt"), 0) H.eq(node:GetAttribute("Won"), 0)
	refused(H.call(p, "PickUp", id), "err_locked")
	pr.biomes.desert = true
	H.step(0.2)
	assert(node:GetAttribute("HopAt") > 0)
	quiet()
end)
H.test("the first entity ever comes without a challenge", function()
	start()
	local p, pr = join("Ana")
	pr.stats.placed = 0
	for temper, species in { restless = "Weeper", sealed = "Idol", watching = "VeilOracle" } do
		local _, node = put(species, temper)
		walk(p, OPEN + V3.new(0, 3, 30), 200)
		walk(p, OPEN + V3.new(0, 3, 6))
		H.step(0.2)
		H.eq(node:GetAttribute("Won"), p.UserId, temper) H.eq(node:GetAttribute("Position"), OPEN)
		H.asServer(DropService.remove, node.Name)
	end
	quiet()
end)
H.test("what falls goes back as it was, and nothing is earned twice", function()
	start()
	local p, pr = join("Ana")
	local id, node = put("Idol", "sealed")
	seals(p, node)
	stand(p, OPEN)
	ok(H.call(p, "PickUp", id))
	local tamed, xp, picked = pr.stats.tamed, pr.xp, pr.stats.picked
	p:LoadCharacter()
	H.step(0.5)
	local back
	for _, n in H.game:GetService("ReplicatedStorage").Drops:GetChildren() do if n:GetAttribute("Species") == "Idol" then back = n end end
	H.eq(back:GetAttribute("Temper"), "sealed") H.eq(DropService.get(back.Name).spilled, true)
	stand(p, OPEN)
	refused(H.call(p, "PickUp", back.Name), "err_untamed")
	seals(p, back)
	stand(p, OPEN)
	ok(H.call(p, "PickUp", back.Name))
	H.eq(p:GetAttribute("Carrying"), `Idol|{Tempers.LEVEL}|none`)
	H.eq(pr.stats.tamed, tamed) H.eq(pr.xp, xp) H.eq(pr.stats.picked, picked, "picked: jobs and quests pay for it")
	quiet()
end)
H.test("talents: patience gives time, fortune and the charm give variants once", function()
	start()
	local p, pr = join("Ana", 30)
	pr.talents.patience = 4
	H.step(0.2)
	local _, node = put("Idol", "sealed")
	H.moveTo(p, stone(node, 1) + UP)
	H.step(0.1)
	assert(math.abs(node:GetAttribute("SealEnd") - now() - Tempers.sealed.seconds[1] * 1.4) < 0.11, "40 % longer")
	H.asServer(DropService.remove, node.Name)
	local Mutations = H.require(S.Config.Mutations)
	local lucks, real = {}, Mutations.roll
	Mutations.roll = function(r, luck) table.insert(lucks, luck or 1) return if luck and luck > 1 then "golden" else real(r, luck) end
	local function find(options)
		p:LoadCharacter() H.step(0.4) stand(p, OPEN)
		local id = put("Rootshade", "", options)
		return ok(H.call(p, "PickUp", id)).mutation, id
	end
	pr.charm = 2
	H.eq(find(), "golden") H.eq(pr.charm, 1)
	H.eq(lucks[#lucks], 2, "three times in all with the roll when it appeared")
	assert(got(p, "Notify", "toast_lucky"))
	H.eq(find({ mutation = "dark" }), "dark", "a variant stays what it is") H.eq(pr.charm, 0)
	local rolls = #lucks
	H.eq(find(), "none") H.eq(#lucks, rolls, "no luck, no roll")
	pr.talents.fortune = 4
	find()
	assert(math.abs(lucks[#lucks] - 0.32) < 1e-9)
	pr.charm = 5
	rolls = #lucks
	find({ spilled = true })
	H.eq(#lucks, rolls, "not for something that was already found") H.eq(pr.charm, 5)
	quiet()
end)

---------------------------------------------------------------- chests
local function chests(zone)
	local list = {}
	for _, node in H.game:GetService("ReplicatedStorage").Secrets:GetChildren() do if node:GetAttribute("Zone") == zone then table.insert(list, node) end end
	return list
end
H.test("chests: three per zone, first to open has it, and another appears elsewhere", function()
	start()
	local p, pr = join("Ana")
	for _, zone in { "lobby", "forest", "desert", "frost" } do
		local places = {}
		H.eq(#chests(zone), Secrets.PER_ZONE, zone)
		for _, node in chests(zone) do
			assert(Secrets.byId[node:GetAttribute("Chest")] and type(node:GetAttribute("Yaw")) == "number")
			local key = tostring(node:GetAttribute("Position"))
			assert(not places[key], "two on one spot")
			places[key] = true
		end
	end
	local node = chests("lobby")[1]
	local id, def, at = node.Name, Secrets.byId[node:GetAttribute("Chest")], node:GetAttribute("Position")
	H.moveTo(p, at + V3.new(0, 3, 20))
	refused(H.call(p, "OpenChest", id), "err_too_far")
	H.moveTo(p, at + UP)
	local coins, gems = pr.coins, pr.gems
	local reply = ok(H.call(p, "OpenChest", id))
	H.eq(reply.coins, def.coins) H.eq(reply.gems, def.gems) H.eq(reply.xp, Keeper.XP.chest[Secrets.order[def.id]])
	H.eq(pr.coins, coins + def.coins) H.eq(pr.gems, gems + def.gems) H.eq(pr.stats.chests, 1)
	assert(pr.xp > 0 and got(p, "Fx", "Chest"))
	H.eq(got(p, "Fx", "Chest")[2].position, at)
	refused(H.call(p, "OpenChest", id), "err_chest_gone")
	H.eq(#chests("lobby"), Secrets.PER_ZONE - 1)
	H.step(Secrets.EVERY - 2)
	H.eq(#chests("lobby"), Secrets.PER_ZONE - 1)
	H.step(4)
	H.eq(#chests("lobby"), Secrets.PER_ZONE)
	for _, other in chests("lobby") do assert(other:GetAttribute("Position") ~= at, "it moved") end
	node = chests("desert")[1]
	H.moveTo(p, node:GetAttribute("Position"))
	refused(H.call(p, "OpenChest", node.Name), "err_locked")
	quiet()
end)
H.test("chests pay with the income of the finder and the talent, and a thousand of them never share a spot", function()
	start()
	local p, pr = join("Ana", 30)
	pr.creatures.rich = { uid = "rich", species = "PyreJudge", level = 1, mutation = "none", locked = false, echo = false }
	pr.slots["2"] = "rich"
	pr.talents.haggle = 2
	Secrets.EVERY = 1
	local Creatures = H.require(H.game:GetService("ServerScriptService").Server.Services.CreatureService)
	local seen = {}
	for _ = 1, 150 do
		local node = chests("forest")[1]
		local def = Secrets.byId[node:GetAttribute("Chest")]
		seen[def.id] = (seen[def.id] or 0) + 1
		H.moveTo(p, node:GetAttribute("Position"))
		local income = H.asServer(Creatures.income, p, pr) -- every time: the double earnings event may be running
		local want = math.ceil(math.max(def.coins, income * 60 * def.minutes) * 1.2)
		H.eq(ok(H.call(p, "OpenChest", node.Name)).coins, want)
		H.step(2.1)
		local places = {}
		H.eq(#chests("forest"), Secrets.PER_ZONE)
		for _, n in chests("forest") do local k = tostring(n:GetAttribute("Position")) assert(not places[k]) places[k] = true end
	end
	assert(seen.old > seen.gilded and seen.gilded > (seen.ancient or 0), "the good ones are rarer")
	quiet()
end)
H.test("a map without tags is not an error", function()
	H.boot()
	S = H.game:GetService("ReplicatedStorage").Shared
	buildWorld()
	H.startServer()
	Profiles = H.require(H.game:GetService("ServerScriptService").Server.Profiles)
	local p = H.addPlayer(1, "Ana")
	H.step(2)
	H.eq(H.call(p, "StartTrial", "forest").err, "err_not_found")
	H.eq(H.call(p, "TakeFragment", "forest1").err, "err_not_found")
	H.eq(H.call(p, "OpenChest", "c1").err, "err_chest_gone")
	quiet()
end)

---------------------------------------------------------------- memories
H.test("memories: once and for ever, and the whole set pays", function()
	start()
	local p, pr = join("Ana")
	local function place(id)
		for _, part in H.game:GetService("CollectionService"):GetTagged("Fragment") do if part:GetAttribute("FragmentId") == id then return part.Position end end
	end
	refused(H.call(p, "TakeFragment", "forest1"), "err_too_far")
	for _, bad in { "forest0", "forest99", "forest01", "moon1", "", "forest" } do refused(H.call(p, "TakeFragment", bad), "err_not_found") H.step(0.5) end
	H.moveTo(p, place("desert1"))
	refused(H.call(p, "TakeFragment", "desert1"), "err_locked")
	local gems = pr.gems
	for i = 1, 6 do
		H.moveTo(p, place("forest" .. i))
		local r = ok(H.call(p, "TakeFragment", "forest" .. i))
		H.eq(r.found, i) H.eq(r.total, 6) H.eq(r.zone, "forest")
		H.eq(got(p, "Fx", "Fragment")[2].complete, i == 6)
		refused(H.call(p, "TakeFragment", "forest" .. i), "err_owned")
		H.step(1)
	end
	H.eq(pr.gems, gems + 6 * Secrets.FRAGMENT_GEMS + Secrets.SET_GEMS)
	H.eq(pr.stats.fragments, 6)
	assert(got(p, "Notify", "toast_fragments_done"))
	local id = p.UserId
	H.removePlayer(p) H.step(2)
	p = H.addPlayer(id, "Ana") H.step(1.5)
	H.eq(Profiles.get(p).fragments.forest3, true, "saved")
	quiet()
end)

---------------------------------------------------------------- trials
local function altar(id) return World.Biomes[id].center + V3.new(0, 0, 80) end
local function ring(id, i) return altar(id) + V3.new((i % 2) * 20, 3, i * 25) end
local function race(p, id, speed, from) for i = from or 1, RINGS do walk(p, ring(id, i), speed) end end
local function begin(p, id)
	H.moveTo(p, altar(id) + V3.new(0, 3, 5))
	local r = ok(H.call(p, "StartTrial", id))
	H.eq(r.rings, RINGS)
	H.step(Trials.COUNTDOWN)
	return r
end
local function over(p) H.eq(p:GetAttribute("Trial"), "") H.eq(p:GetAttribute("TrialRing"), 0) H.eq(p:GetAttribute("TrialStart"), 0) end
H.test("a trial from the altar to a medal, the coins and the next time", function()
	start()
	local p, pr = join("Ana")
	refused(H.call(p, "StartTrial", "forest"), "err_too_far")
	refused(H.call(p, "StartTrial", "moon"), "err_not_found")
	H.step(1)
	H.moveTo(p, altar("forest") + V3.new(0, 3, 5))
	local r = ok(H.call(p, "StartTrial", "forest"))
	H.eq(p:GetAttribute("Trial"), "forest") H.eq(p:GetAttribute("TrialRing"), 0) H.eq(p:GetAttribute("TrialStart"), r.starts)
	H.moveTo(p, ring("forest", 1)) -- too eager
	H.step(0.3)
	assert((root(p).Position - altar("forest")).Magnitude < 18, "back to the line")
	H.step(Trials.COUNTDOWN)
	H.eq(p:GetAttribute("TrialRing"), 1)
	walk(p, ring("forest", 2) + V3.new(0, 0, 10), 6) -- slowly, and past the second without the first one counts nothing
	assert(p:GetAttribute("TrialRing") <= 3)
	local coins, gems = pr.coins, pr.gems
	race(p, "forest", 7)
	over(p)
	local done = got(p, "Fx", "TrialDone")[2]
	local times = Trials.byId.forest.times
	assert(done.time > times[2] and done.time <= times[1], "bronze " .. done.time)
	H.eq(done.medal, 1) H.eq(done.first, true) H.eq(done.best, done.time)
	H.eq(pr.trials.forest.medal, 1) H.eq(pr.stats.trials, 1)
	H.eq(pr.gems, gems + Trials.GEMS[1]) H.eq(pr.coins, coins + Trials.byId.forest.coins)
	-- better at once: the medals that are new, and no coins yet
	begin(p, "forest")
	race(p, "forest", 18)
	H.eq(pr.trials.forest.medal, 3)
	H.eq(pr.gems, gems + Trials.GEMS[1] + Trials.GEMS[2] + Trials.GEMS[3])
	H.eq(pr.coins, coins + Trials.byId.forest.coins)
	local best = pr.trials.forest.best
	assert(best < times[3])
	-- worse and later: no medal again, coins again, the best stays
	H.step(Trials.REPEAT)
	begin(p, "forest")
	race(p, "forest", 9)
	H.eq(pr.trials.forest.best, best) H.eq(pr.trials.forest.medal, 3)
	H.eq(pr.gems, gems + Trials.GEMS[1] + Trials.GEMS[2] + Trials.GEMS[3])
	H.eq(pr.coins, coins + 2 * Trials.byId.forest.coins)
	local _, laps = got(p, "Fx", "TrialRing")
	H.eq(laps, 3 * RINGS)
	quiet()
end)
H.test("a trial ends by time, travelling, falling, dying, teleporting or leaving it", function()
	start()
	local p, pr = join("Ana")
	local ways = {
		time = function() H.step(Trials.byId.forest.times[1] * 1.5 + 0.5) end,
		travel = function() ok(H.call(p, "Travel", "lobby")) end,
		fall = function() for i = 1, 9 do H.moveTo(p, root(p).Position - V3.new(0, 10, 0)) H.step(0.1) end end,
		death = function() p.Character.Humanoid.Health = 0 H.step(0.3) end,
		respawn = function() p:LoadCharacter() H.step(0.3) end,
		teleport = function() H.moveTo(p, ring("forest", RINGS)) H.step(0.2) end,
		quit = function() ok(H.call(p, "LeaveTrial")) end,
	}
	for name, how in ways do
		begin(p, "forest")
		walk(p, ring("forest", 1))
		how()
		over(p)
		local _, lost = got(p, "Fx", "TrialLost")
		H.eq(lost, 1, name)
		H.remoteLog[p] = {}
		if name == "death" then p:LoadCharacter() end
		H.step(4)
	end
	H.eq(pr.stats.trials, 0)
	begin(p, "forest")
	H.removePlayer(p)
	H.step(1)
	quiet()
end)
H.test("nobody races with full hands, and nobody grabs things on the way", function()
	start()
	local p, pr = join("Ana")
	local at = altar("forest") + V3.new(0, 0, 5)
	stand(p, at)
	ok(H.call(p, "PickUp", (put("Rootshade", "", { at = at }))))
	refused(H.call(p, "StartTrial", "forest"), "err_trial_hands")
	p:LoadCharacter() H.step(1)
	begin(p, "forest")
	refused(H.call(p, "PickUp", (put("Rootshade", "", { at = at }))), "err_in_trial")
	ok(H.call(p, "LeaveTrial"))
	ok(H.call(p, "PickUp", (put("Rootshade", "", { at = at }))))
	p:LoadCharacter() H.step(1)
	H.moveTo(p, altar("desert"))
	refused(H.call(p, "StartTrial", "desert"), "err_locked")
	pr.biomes.desert = true
	for _, part in H.game:GetService("CollectionService"):GetTagged("TrialRing") do
		if part:GetAttribute("TrialId") == "desert" and part:GetAttribute("Order") == 5 then part.CFrame = CF.new(World.Biomes.desert.center) end
	end
	H.step(1)
	refused(H.call(p, "StartTrial", "desert"), "err_trial_area")
	quiet()
end)
H.test("impossible speeds do not count", function()
	start()
	local p, pr = join("Ana")
	begin(p, "forest")
	walk(p, ring("forest", 1), 200)
	for i = 2, RINGS do
		if p:GetAttribute("Trial") == "" then break end
		walk(p, ring("forest", i), 200) -- under the teleport limit
	end
	over(p)
	H.eq(pr.stats.trials, 0) H.eq(pr.trials.forest.best, 0)
	assert(got(p, "Notify", "toast_trial_fast"))
	quiet()
end)

---------------------------------------------------------------- powers
H.test("powers: level, cooldown, talents and who is told", function()
	start()
	local p, pr = join("Ana")
	local other = join("Bea")
	refused(H.call(p, "UsePower", "dash"), "err_power_level")
	refused(H.call(p, "UsePower", "fly"), "err_not_found")
	pr.xp = xpFor(2)
	H.eq(ok(H.call(p, "UsePower", "dash")).cooldown, 3.5)
	H.eq(pr.stats.powers, 1)
	local seen = got(other, "Fx", "Power")[2]
	H.eq(seen.player, p.UserId) H.eq(seen.id, "dash")
	H.eq(got(p, "Fx", "Power"), nil, "their own client already drew it")
	refused(H.call(p, "UsePower", "dash"), "err_cooldown")
	H.step(3)
	refused(H.call(p, "UsePower", "dash"), "err_cooldown")
	H.step(0.5)
	ok(H.call(p, "UsePower", "dash"))
	pr.xp, pr.talents.nimble, pr.talents.tracker = xpFor(30), 4, 4
	H.step(4)
	assert(math.abs(ok(H.call(p, "UsePower", "dash")).cooldown - 3.5 * 0.6) < 1e-9)
	assert(math.abs(ok(H.call(p, "UsePower", "sense")).cooldown - 30 * 0.4) < 1e-9)
	assert(math.abs(ok(H.call(p, "UsePower", "veil")).cooldown - 45 * 0.6) < 1e-9)
	assert(math.abs(p:GetAttribute("Veil") - now() - Keeper.powerById.veil.duration) < 0.01)
	p.Character.Humanoid.Health = 0
	H.step(1)
	refused(H.call(p, "UsePower", "leap"), "err_dead")
	quiet()
end)
H.test("a veiled player cannot be snatched from, and protection makes it slower", function()
	start()
	local a = join("Ana")
	local b, bp = join("Bea", 30)
	stand(b, V3.new(0, 0, 30))
	ok(H.call(b, "PickUp", (put("HaloNovice", "", { at = V3.new(0, 0, 30) }))))
	H.moveTo(a, root(b).Position)
	ok(H.call(b, "UsePower", "veil"))
	refused(H.call(a, "SnatchBegin", b), "err_veiled")
	H.step(Keeper.powerById.veil.duration)
	bp.talents.ward = 4
	local seconds = ok(H.call(a, "SnatchBegin", b)).seconds
	assert(math.abs(seconds - Balance.SNATCH_SECONDS * 1.4) < 1e-9)
	H.step(Balance.SNATCH_SECONDS)
	refused(H.call(a, "Snatch", b), "err_too_soon")
	H.step(0.5)
	ok(H.call(a, "Snatch", b))
	H.step(1)
	bp.upgrades.shield = 0
	H.eq(math.floor(ok(H.call(b, "RaiseShield"))["until"] - now() + 0.5), 84, "a longer shield too")
	quiet()
end)
H.test("quick feet and strong arms reach the walk speed", function()
	start()
	local p, pr = join("Ana", 30)
	local speed = function() return p.Character.Humanoid.WalkSpeed end
	pr.xp = xpFor(30)
	for _ = 1, 4 do ok(H.call(p, "SpendTalent", "swift")) end
	H.step(0.3)
	assert(math.abs(speed() - 18 * 1.12) < 1e-9, "at once")
	p:LoadCharacter() H.step(0.5)
	assert(math.abs(speed() - 18 * 1.12) < 1e-9, "after respawning")
	pr.talents.burden = 4
	stand(p, OPEN)
	ok(H.call(p, "PickUp", (put("HaloNovice", ""))))
	assert(math.abs(speed() - 18 * 1.12 * (1 - 3 * Balance.CARRY_SLOW * 0.4)) < 1e-6, "and carrying weighs less")
	quiet()
end)

---------------------------------------------------------------- texts
H.test("every name and error of the adventure has a text in both languages", function()
	start()
	local keys = { "biome_forest" }
	for _, id in { "restless", "sealed", "watching" } do table.insert(keys, "temper_" .. id) table.insert(keys, "temper_desc_" .. id) end
	for _, power in Keeper.powers do table.insert(keys, "power_" .. power.id) table.insert(keys, "power_desc_" .. power.id) end
	for _, chest in Secrets.chests do table.insert(keys, "chest_" .. chest.id) end
	for _, trial in Trials.list do table.insert(keys, "trial_" .. trial.id) end
	for _, lang in { "es", "en" } do
		Locale.setLanguage(lang)
		for _, key in keys do assert(Locale.t(key) ~= key, key) end
	end
	for key, row in H.require(S.Locale.Adventure) do assert(row.es ~= "" and row.en ~= "" and row.es ~= row.en or key == "power_dash", key) end
end)
if fs.isFile("assets/Map.rbxm") and #string.split(fs.readFile("assets/Map.rbxm"), "TrialAltar") > 1 then
	H.test("the built map has everything the adventure needs", function()
		start({ assets = true })
		join("Ana")
		local CS = H.game:GetService("CollectionService")
		for _, zone in Secrets.FRAGMENT_ZONES do H.eq(#chests(zone), Secrets.PER_ZONE, zone .. " chests") end
		local memories = {}
		for _, part in CS:GetTagged("Fragment") do memories[part:GetAttribute("FragmentId")] = true end
		for zone, n in Secrets.FRAGMENTS do for i = 1, n do assert(memories[zone .. i], zone .. i) end end
		for _, trial in Trials.list do
			local rings = {}
			for _, part in CS:GetTagged("TrialRing") do if part:GetAttribute("TrialId") == trial.id then rings[part:GetAttribute("Order")] = part.Position end end
			assert(#rings >= 9 and #rings <= 12, trial.id .. " rings " .. #rings)
			local length = 0
			for i = 2, #rings do length += (rings[i] - rings[i - 1]).Magnitude end
			assert(length / 24 < trial.times[2], `{trial.id}: {length} studs in {trial.times[2]} s`)
			assert(length / trial.times[3] < 45, "gold is within the speed that counts")
		end
		quiet()
	end)
end
H.finish()
