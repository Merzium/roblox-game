--!strict
-- Draws every entity from server data (pedestal attributes, the map drops, Player attribute `Carrying`) and animates
-- it in code: every limb plays the movements its model was built with (Move_<Limb>, see build/creatures/kit.luau),
-- one CFrame per limb, moved in bulk. Nothing here changes game state.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local World = require(ReplicatedStorage.Shared.Config.World)
local Economy = require(ReplicatedStorage.Shared.Logic.Economy)
local Species = require(ReplicatedStorage.Shared.Config.Species)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local CreatureModel = require(ReplicatedStorage.Shared.Visual.CreatureModel)
local MeshLibrary = require(ReplicatedStorage.Shared.Visual.MeshLibrary)
local Limbs = require(script.Parent.Parent.Fx.Limbs)
local Quality = require(script.Parent.Parent.Fx.Quality)

local EVERY_FRAME = { 22, 40, 60 } -- studs, by device tier
local NEAR = 60 -- 20 Hz up to here
local LOW_RATE = 150 -- 10 Hz up to here, frozen beyond
local REMOVE = { 150, 200, 260 } -- not drawn from here on, by device tier
local KEEP = 15 -- a little further than REMOVE so models do not flicker at the edge
local AWAKE = 45
local LOOK = 28
local SCAN_EVERY = 1
local BUILDS_PER_FRAME = 2
local LIFT = 0.45 -- seconds from the ground to over the head
local ABSORB = 0.75 -- seconds of the spiral of what I just picked up
local EVOLVE_SWAP = 1 -- the new body appears this long after the spin starts
local HOP = { hop = 0.55, vanish = 0.7 } -- seconds of a jump and of melting away and coming back somewhere else
local DURATION = { eat = 1.1, happy = 1.3, evolve = 2, shake = 0.6, lift = 0.45, grow = 0.7, squash = 0.35 } -- "spawn" lasts longer for rarer entities


-- How each origin comes into the world. rise: heights above (+) or below (-) the ground where it starts; swirl: radians;
-- scatter: how far apart its pieces are; stagger: 0 all at once .. 1 piece by piece from the feet up; stretch: starts this much taller.
local ARRIVAL = {
	infernal = { rise = -0.9, swirl = 0, scatter = 0.4, stagger = 0.2, stretch = 0 },
	celestial = { rise = 1.6, swirl = 3, scatter = 0.2, stagger = 0, stretch = 0 },
	void = { rise = 0.2, swirl = 6, scatter = 2.2, stagger = 0.4, stretch = 0 },
	ancient = { rise = -0.35, swirl = 0.6, scatter = 0.9, stagger = 1, stretch = 0 },
	machine = { rise = 0, swirl = 1.57, scatter = 1.7, stagger = 0.8, stretch = 0 },
	nightmare = { rise = 0, swirl = 0, scatter = 0.3, stagger = 0, stretch = 1.6 },
}
-- Limbs without a movement of their own.
local DEFAULT = {
	Head = "gaze;sway,0,0,1,0.7,0.05",
	Tail = "sway,0,1,0,1.8,0.14",
	WingL = "sway,0,0,-1,2.2,0.12",
	WingR = "sway,0,0,1,2.2,0.12",
	ArmL = "sway,1,0,-0.7,1.5,0.07",
	ArmR = "sway,1,0,0.7,1.5,0.07,1",
}

export type Action = "eat" | "happy" | "evolve" | "shake" | "squash"
-- How an entity that has to be won first (Config/Tempers) behaves on the ground: "" stands there turning; the others face you.
export type Feel = "" | "calm" | "nervous" | "tired" | "bound"
type Rig = {
	model: Model,
	parts: { BasePart },
	rest: { CFrame }, -- relative to Root
	sizes: { Vector3 },
	limbs: { string }, -- key into the pose table
	rank: { number }, -- 0 feet .. 1 top: when each part arrives
	pivots: { [string]: Vector3 },
	moves: { [string]: { Limbs.Move } },
	height: number,
	scale: number, -- studs of the model per stud of its template
	float: number,
	arrival: typeof(ARRIVAL.infernal),
	arrive: number, -- seconds its arrival takes
	size: number, -- scale currently applied to the parts
}
type Mood = {
	clock: number, -- its own time: slows down when nobody is around
	seed: number,
	energy: number, -- 1 calm; more = bigger movements
	action: string?,
	actionAt: number,
	from: number, -- starting scale of the "grow" pop
	nextBlink: number,
	nextHop: number,
	hopAt: number,
	yaw: number,
	pitch: number,
	sleep: number, -- 0 awake .. 1 asleep
	last: number,
}
type Nest = {
	at: CFrame,
	slot: BasePart?, -- nil for an object lying on the map
	connection: RBXScriptConnection?,
	dirty: boolean,
	uid: string,
	species: string,
	level: number,
	mutation: string,
	status: string,
	rig: Rig?,
	mood: Mood,
	drawn: number, -- time of the last pose
	frozen: boolean,
	swapAt: number?,
	fresh: boolean, -- the next model pops in
	feel: Feel,
	trip: { from: Vector3, at: number, style: string }?, -- on its way to another place
}
type Carried = { key: string, load: { { rig: Rig, mood: Mood, born: number, from: Vector3?, weight: number } } }

local CreatureController = {}
local nests: { [any]: Nest } = {} -- island * 100 + pedestal, or the name of a drop
local carried: { [Player]: Carried } = {}
local random = Random.new()
local folder: Folder
local moveParts: { BasePart } = {}
local moveFrames: { CFrame } = {}
local absorbFrom, absorbUntil = Vector3.zero, 0

local function newMood(now: number): Mood
	local seed = random:NextNumber(0, 100)
	return {
		clock = seed,
		seed = seed,
		energy = 1,
		action = nil,
		actionAt = 0,
		from = 0,
		nextBlink = now + random:NextNumber(1, 5),
		nextHop = now + random:NextNumber(3, 10),
		hopAt = -10,
		yaw = 0,
		pitch = 0,
		sleep = 1,
		last = now,
	}
end

local function act(mood: Mood, action: string, now: number)
	mood.action, mood.actionAt = action, now
end

---------------------------------------------------------------- rigs
local function newRig(species: string, level: number, mutation: string): Rig?
	local ok, model = pcall(CreatureModel.build, species, level, mutation)
	if not ok then
		warn(`[Objects] {species}: {model}`)
		return nil
	end
	local root = model.PrimaryPart :: BasePart
	local def = Species.byId[species]
	local height = model:GetAttribute("Height") :: number
	local rig: Rig = {
		model = model,
		parts = {},
		rest = {},
		sizes = {},
		limbs = {},
		rank = {},
		pivots = {},
		moves = {},
		height = height,
		scale = model:GetAttribute("Scale") :: number,
		float = (model:GetAttribute("Float") :: number?) or 0,
		arrival = (ARRIVAL :: any)[def.origin],
		arrive = 0.6 + Rarities.byId[def.rarity].order * 0.14,
		size = 1,
	}
	for name, value in model:GetAttributes() do
		if string.sub(name, 1, 6) == "Pivot_" then
			local limb = string.sub(name, 7)
			rig.pivots[limb] = value :: any
			rig.moves[limb] = Limbs.parse((model:GetAttribute("Move_" .. limb) :: string?) or (DEFAULT :: any)[limb] or "")
		end
	end
	local origin = root.CFrame:Inverse()
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			local rest = origin * child.CFrame
			table.insert(rig.parts, child)
			table.insert(rig.rest, rest)
			table.insert(rig.sizes, child.Size)
			table.insert(rig.limbs, if child == root then "Root" else child:GetAttribute("Limb") :: string)
			table.insert(rig.rank, math.clamp(rest.Position.Y / height, 0, 1))
		end
	end
	return rig
end

local function dropRig(nest: Nest)
	if nest.rig then
		nest.rig.model:Destroy()
		nest.rig = nil
	end
end

---------------------------------------------------------------- pose
local sin = math.sin

local backOut, noise = Limbs.backOut, Limbs.noise

-- target: world point to look at. held: carried or being lifted (restless, wide awake).
local function pose(rig: Rig, mood: Mood, base: CFrame, now: number, sleepy: boolean, target: Vector3?, held: boolean, fit: number)
	local dt = math.clamp(now - mood.last, 0, 0.25)
	mood.last = now
	local height = rig.height
	mood.sleep += ((if sleepy then 1 else 0) - mood.sleep) * math.min(dt * 4, 1)
	local sleep, awake = mood.sleep, 1 - mood.sleep
	mood.clock += dt * (1 - sleep * 0.4)
	local t = mood.clock

	-- where to look
	local yaw, pitch = sin(t * 0.37) * 0.35 * awake, sin(t * 0.53) * 0.08
	if target and awake > 0.5 then
		local neck = rig.pivots.Head or Vector3.new(0, height / 2, 0)
		local d = base:PointToObjectSpace(target) - neck
		if d.Z < 0.5 * math.abs(d.X) then -- not behind
			yaw = math.clamp(math.atan2(-d.X, -d.Z), -0.9, 0.9)
			pitch = math.clamp(math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z)) * 0.6, -0.35, 0.35)
		end
	end
	local ease = math.min(dt * 7, 1)
	mood.yaw += (yaw - mood.yaw) * ease
	mood.pitch += (pitch - mood.pitch) * ease

	-- idle events
	local blink = false
	if now >= mood.nextBlink then
		blink = true
		if now > mood.nextBlink + 0.13 then
			mood.nextBlink = now + random:NextNumber(2, 6)
		end
	end
	if now >= mood.nextHop then -- now and then something stirs in it
		mood.nextHop = now + random:NextNumber(4, 11)
		if awake > 0.7 and not held then
			mood.hopAt = now
		end
	end

	local lift, turn, roll, scale, squash = 0, 0, 0, 1, 1
	local energy = if held then 2 else 1
	local gather = 0 -- 1 = not here yet
	local stir = (now - mood.hopAt) / 0.9
	if stir < 1 then
		lift = sin(stir * math.pi) * height * 0.06
		energy += sin(stir * math.pi) * 1.5
	end

	local action = mood.action
	if action then
		local e = now - mood.actionAt
		local p = e / (if action == "spawn" then rig.arrive else (DURATION :: any)[action])
		if p >= 1 then
			mood.action = nil
		elseif action == "eat" then -- takes in the upgrade
			squash = 1 + sin(p * math.pi * 6) * 0.05 * (1 - p)
			gather = sin(p * math.pi) * 0.12
			energy = 2.5
		elseif action == "happy" then
			lift = math.abs(sin(p * math.pi * 2)) * height * 0.12
			turn = math.pi * 2 * p * p * (3 - 2 * p)
			energy = 3
		elseif action == "shake" then
			roll = sin(e * 45) * 0.12 * (1 - p)
		elseif action == "squash" then -- somebody's hands close on it
			squash = 1 - sin(p * math.pi) * 0.3
		elseif action == "evolve" then
			if e < EVOLVE_SWAP then -- wind up: rise, come apart, spin faster and faster
				local q = e / EVOLVE_SWAP
				turn, lift, scale = q ^ 3 * math.pi * 8, q * height * 0.15, 1 - q * 0.45
				gather = q * q * 0.5
			else
				local q = (e - EVOLVE_SWAP) / (DURATION.evolve - EVOLVE_SWAP)
				turn = (1 - q) ^ 3 * math.pi * 4
				lift = (1 - q) ^ 2 * height * 0.15
				scale = 0.55 + 0.45 * backOut(q * 1.4)
				gather = (1 - q) ^ 2 * 0.5
				energy = 3
			end
		elseif action == "spawn" then
			gather = 1 - p
			scale = math.clamp(p * 2.5, 0.05, 1)
			energy = 1 + p * (1 - p) * 8
		elseif action == "lift" then
			scale = math.max(backOut(p), 0.05)
		elseif action == "grow" then
			scale = mood.from + (1 - mood.from) * backOut(p)
			squash = 1 + sin(p * math.pi * 3) * 0.08 * (1 - p)
		end
	end
	if held then
		roll += sin(t * 9) * 0.07
	end
	mood.energy += (energy - mood.energy) * math.min(dt * 10, 1)

	-- limbs, in the unscaled space of the model
	local breath = sin(t * 1.7)
	local body = CFrame.new(0, (breath * 0.3 + 1) * height * rig.float * (1 - sleep * 0.5) + breath * height * 0.004, 0)
	local frames: { [string]: CFrame } = { Root = CFrame.identity }
	local swell: { [string]: number } = {}
	for limb, moves in rig.moves do
		local frame, breathe = Limbs.frame(moves, rig.pivots[limb], rig.scale, t, mood.energy, mood.yaw, mood.pitch, blink)
		frames[limb] = body * frame
		if breathe > 0 then
			swell[limb] = breathe
		end
	end

	scale *= fit
	if scale ~= rig.size then
		rig.size = scale
		for i, part in rig.parts do
			part.Size = rig.sizes[i] * scale
		end
	end
	local world = base * CFrame.new(0, lift, 0) * CFrame.Angles(0, turn, roll)
	local come = rig.arrival
	if gather > 0 then
		squash *= 1 + come.stretch * gather ^ 2
	end
	local wide = scale / math.sqrt(squash)
	local stretch = Vector3.new(wide, scale * squash, wide)
	for i, part in rig.parts do
		local limb = rig.limbs[i]
		local rest = rig.rest[i]
		if swell[limb] then
			local pivot = rig.pivots[limb]
			rest = rest.Rotation + pivot + (rest.Position - pivot) * (1 + swell[limb])
		end
		local cf = frames[limb] * rest
		local at = cf.Position * stretch
		if gather > 0 and i > 1 then -- i 1 is the root
			local g = math.clamp(gather * (1 + come.stagger) - come.stagger * (1 - rig.rank[i]), 0, 1) ^ 2
			local spread = 1 + g * come.scatter * (1.6 + noise(i))
			at = CFrame.fromAxisAngle(Vector3.yAxis, g * come.swirl) * Vector3.new(at.X * spread, at.Y + g * (come.rise + noise(i + 0.3) * come.scatter * 0.4) * height, at.Z * spread)
		end
		table.insert(moveParts, part)
		table.insert(moveFrames, world * (cf.Rotation + at))
	end
end

---------------------------------------------------------------- nests
local function dropNest(key: any)
	local nest = nests[key]
	if nest then
		if nest.connection then
			nest.connection:Disconnect()
		end
		dropRig(nest)
		nests[key] = nil
	end
end

local function read(nest: Nest, now: number)
	nest.dirty = false
	local slot = nest.slot
	if not slot then
		return
	end
	local uid = (slot:GetAttribute("Uid") :: string?) or ""
	local species = (slot:GetAttribute("Species") :: string?) or ""
	local level = (slot:GetAttribute("Level") :: number?) or 1
	local mutation = (slot:GetAttribute("Mutation") :: string?) or "none"
	local status = (slot:GetAttribute("Status") :: string?) or "home"
	local same = uid == nest.uid and species == nest.species
	local stage, before = Economy.stage(level), Economy.stage(nest.level)
	local changed = not same or stage ~= before or mutation ~= nest.mutation
	if status == "home" and nest.status == "away" then
		nest.fresh = true -- walked back home
	end
	if changed then
		local rig = nest.rig
		if rig and same and stage == 4 and before < 4 then
			act(nest.mood, "evolve", now)
			nest.swapAt = now + EVOLVE_SWAP
		elseif rig and same then
			nest.mood.from = rig.height
			dropRig(nest)
			act(nest.mood, "grow", now)
		else
			dropRig(nest)
			nest.swapAt = nil
			nest.fresh = uid ~= ""
			nest.mood = newMood(now)
		end
	end
	nest.uid, nest.species, nest.level, nest.mutation, nest.status = uid, species, level, mutation, status
end

-- Finds slots that streamed in, and forgets the ones that streamed out or were rebuilt.
local function scan(now: number)
	local islands = workspace:FindFirstChild("Islands")
	for i = 1, World.ISLANDS do
		local island = islands and islands:FindFirstChild("Island" .. i)
		local slots = island and island:FindFirstChild("Slots")
		for s = 1, Economy.SLOTS do
			local key = i * 100 + s
			local slot = slots and slots:FindFirstChild("Slot" .. s)
			local nest = nests[key]
			if nest and nest.slot ~= slot then
				dropNest(key)
				nest = nil :: any
			end
			if slot and slot:IsA("BasePart") and not nest then
				local new: Nest = {
					at = slot.CFrame,
					slot = slot,
					connection = nil,
					dirty = true,
					uid = "",
					species = "",
					level = 1,
					mutation = "",
					status = "home",
					rig = nil,
					mood = newMood(now),
					drawn = 0,
					frozen = false,
					swapAt = nil,
					fresh = false,
					feel = "",
				}
				new.connection = slot.AttributeChanged:Connect(function()
					new.dirty = true
				end)
				nests[key] = new
				read(new, now)
				new.fresh = false -- it was already there, no pop
			end
		end
	end
end

-- Where an entity of the map is right now, how it moves and how big it is drawn.
local function lying(nest: Nest, now: number, character: Vector3?): (CFrame, number)
	local at, fit, feel = nest.at.Position, 1, nest.feel
	local trip = nest.trip
	if trip then
		local u = (now - trip.at) / (HOP :: any)[trip.style]
		if u >= 1 then
			nest.trip = nil
		elseif trip.style == "hop" then
			local e = u * u * (3 - 2 * u)
			at = trip.from:Lerp(at, e) + Vector3.new(0, sin(u * math.pi) * math.min(16, 5 + (at - trip.from).Magnitude * 0.16), 0)
			fit = 1 - 0.35 * sin(u * math.pi)
			return CFrame.new(at) * CFrame.Angles(0, u * math.pi * 6, 0), fit
		else
			at = if u < 0.5 then trip.from else at
			fit = math.max(math.abs(1 - 2 * u), 0.02)
			return CFrame.new(at) * CFrame.Angles(0, (1 - fit) * 9, 0), fit
		end
	end
	if feel == "" then
		return CFrame.new(at) * CFrame.Angles(0, now * 0.8 + nest.mood.seed, 0), 1
	end
	local flat = if character then (character - at) * Vector3.new(1, 0, 1) else Vector3.zero
	local base = if flat.Magnitude > 0.5 then CFrame.lookAt(at, at + flat) else CFrame.new(at)
	if feel == "nervous" then -- about to jump: trembles and leans away from you
		return base * CFrame.new(sin(now * 71) * 0.14, math.abs(sin(now * 26)) * 0.25, 0.2) * CFrame.Angles(math.rad(8), sin(now * 53) * 0.05, sin(now * 47) * 0.07), 1
	elseif feel == "tired" then -- dizzy: sways in a slow circle, half sitting
		return base * CFrame.new(0, -0.15, 0) * CFrame.Angles(sin(now * 2.4) * 0.17 + 0.1, sin(now * 1.2) * 0.4, math.cos(now * 2.4) * 0.17), 0.94
	elseif feel == "bound" then -- pulls at its chains now and then
		local pull = math.max(0, sin(now * 1.9 + nest.mood.seed)) ^ 8
		return base * CFrame.new(sin(now * 40) * 0.1 * pull, 0, 0) * CFrame.Angles(0, sin(now * 33) * 0.12 * pull, 0), 1
	end
	return base, 1
end

local function updateNest(nest: Nest, now: number, eye: Vector3, character: Vector3?, budget: number): number
	if nest.dirty then
		read(nest, now)
	end
	local distance = (nest.at.Position - eye).Magnitude
	local rig = nest.rig
	if nest.uid == "" or nest.status == "away" or distance > REMOVE[Quality.tier] + (if rig then KEEP else 0) then
		dropRig(nest)
		nest.swapAt = nil
		return budget
	end
	if rig and nest.swapAt and now >= nest.swapAt then
		dropRig(nest)
		rig = nil
		nest.swapAt = nil
		budget = math.max(budget, 1) -- never leave a hole in the middle of an evolution
	end
	if not rig then
		if budget <= 0 then
			return budget
		end
		budget -= 1
		local built = newRig(nest.species, nest.level, nest.mutation)
		if not built then
			nest.uid = "" -- unknown species: wait for the next change
			return budget
		end
		rig = built
		nest.rig, nest.frozen = built, false
		nest.drawn = 0
		built.model.Parent = folder
		if nest.fresh then
			nest.fresh = false
			act(nest.mood, "spawn", now)
		elseif nest.mood.action == "grow" and nest.mood.from > 1 then
			nest.mood.from = math.clamp(nest.mood.from / built.height, 0.3, 1)
		end
	end

	if distance > LOW_RATE then
		if nest.frozen then
			return budget
		end
		nest.frozen = true
		nest.mood.action = nil
	else
		nest.frozen = false
		if distance > EVERY_FRAME[Quality.tier] and now - nest.drawn < (if distance > NEAR then 0.1 else 0.05) then
			return budget
		end
	end
	nest.drawn = now
	local near = if character then (nest.at.Position - character).Magnitude else math.huge
	local held = nest.status == "held"
	local base, fit = nest.at * CFrame.new(0, if held then 0.6 else 0, 0), 1
	if not nest.slot then
		base, fit = lying(nest, now, character)
	end
	local restless = held or nest.feel == "nervous" or nest.feel == "bound"
	pose(rig :: Rig, nest.mood, base, now, near > AWAKE and not held and not nest.mood.action, if near < LOOK and (nest.slot or nest.feel ~= "") then character else nil, restless, fit)
	return budget
end

---------------------------------------------------------------- in the arms of players
local function dropCarried(player: Player)
	local c = carried[player]
	if c then
		for _, item in c.load do
			item.rig.model:Destroy()
		end
		carried[player] = nil
	end
end

local function updateCarried(player: Player, now: number, eye: Vector3)
	local key = (player:GetAttribute("Carrying") :: string?) or ""
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if key == "" or not root or not root:IsA("BasePart") or (root.Position - eye).Magnitude > REMOVE[Quality.tier] then
		dropCarried(player)
		return
	end
	local c = carried[player]
	if c and c.key ~= key and string.sub(key, 1, #c.key + 1) ~= c.key .. ";" then
		dropCarried(player)
		c = nil :: any
	end
	if not c or c.key ~= key then
		local new: Carried = c or { key = key, load = {} }
		new.key = key
		for i, one in string.split(key, ";") do
			if new.load[i] then
				continue -- already up there
			end
			local f = string.split(one, "|")
			local rig = newRig(f[1], tonumber(f[2]) or 1, f[3] or "none")
			if rig then
				rig.model.Parent = folder
				local mood = newMood(now)
				mood.sleep = 0
				act(mood, "lift", now)
				local from = if player == Players.LocalPlayer and now < absorbUntil then absorbFrom else nil
				table.insert(new.load, { rig = rig, mood = mood, born = now, from = from, weight = Rarities.byId[Species.byId[f[1]].rarity].order })
			end
		end
		carried[player] = new
		c = new
	end
	-- stacked over the head; big ones are shown smaller so they do not cover the camera. The heavier (rarer) the slower and
	-- deeper the bounce, and only as fast as the legs
	local weight = 1
	for _, item in c.load do
		weight = math.max(weight, item.weight)
	end
	local pace = math.min((root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude / 16, 1.2)
	local swing = sin(now * (13 - weight * 0.7))
	local y = 2.7 + sin(now * 2) * 0.08 + math.abs(swing) * pace * (0.12 + weight * 0.045)
	for i, item in c.load do
		local fit = math.min(1, (if i == 1 then 3.6 else 2.4) / item.rig.height)
		-- swings up from the ground in front of the player
		local u = math.min(1, (now - item.born) / LIFT)
		local e = 1 - (1 - u) ^ 2
		local at = CFrame.new(0, -2.5 + (y + 2.5) * e + sin(u * math.pi) * 2, -4 * (1 - e))
		local where = root.CFrame * at * CFrame.Angles(0, 0, swing * pace * 0.012 * weight * i)
		local t = (now - item.born) / ABSORB
		if item.from and t < 1 then
			-- drawn in: it leaves the ground, shrinks to a spark circling the player and takes shape again overhead
			local k = t * t * (3 - 2 * t)
			local turn, wide = k * 9, sin(k * math.pi) * 5
			where = CFrame.new((item.from :: Vector3):Lerp((root.CFrame * CFrame.new(0, y, 0)).Position, k) + Vector3.new(math.cos(turn) * wide, sin(k * math.pi) * 2, sin(turn) * wide)) * CFrame.Angles(0, turn * 2, 0)
			pose(item.rig, item.mood, where, now, false, nil, true, fit * (1 - 0.8 * sin(k * math.pi)))
		else
			pose(item.rig, item.mood, where, now, false, nil, true, fit)
		end
		y += item.rig.height * fit
	end
end

---------------------------------------------------------------- public
-- An object lying on the map, standing at `at`.
function CreatureController.addDrop(id: string, species: string, mutation: string, at: CFrame)
	nests[id] = {
		at = at, slot = nil, connection = nil, dirty = false, uid = id, species = species, level = 1, mutation = mutation, status = "home",
		rig = nil, mood = newMood(os.clock()), drawn = 0, frozen = false, swapAt = nil, fresh = true, feel = "",
	}
end

function CreatureController.removeDrop(id: string)
	dropNest(id)
end

-- It jumps ("hop") or melts away ("vanish") to another place.
function CreatureController.moveDrop(id: string, to: Vector3, style: string)
	local nest = nests[id]
	if nest then
		nest.trip = { from = nest.at.Position, at = os.clock(), style = style }
		nest.at = CFrame.new(to)
		nest.frozen = false
	end
end

function CreatureController.feel(id: string, feel: Feel)
	local nest = nests[id]
	if nest then
		nest.feel = feel
	end
end

-- Height of an entity of the map as it is drawn; a guess while it is not.
function CreatureController.height(id: string): number
	local nest = nests[id]
	return if nest and nest.rig then nest.rig.height else 5
end

function CreatureController.playDrop(id: string, action: Action)
	local nest = nests[id]
	if nest and nest.rig then
		act(nest.mood, action, os.clock())
	end
end

-- The next thing I lift comes from here (InteractionController, while the server is asked).
function CreatureController.absorb(from: Vector3)
	absorbFrom, absorbUntil = from, os.clock() + 2
end

-- Entities standing within `reach`, on pedestals or on the map.
function CreatureController.near(from: Vector3, reach: number): { { model: Model, species: string, height: number, distance: number } }
	local out = {}
	for _, nest in nests do
		local distance = (nest.at.Position - from).Magnitude
		if nest.rig and distance < reach then
			table.insert(out, { model = nest.rig.model, species = nest.species, height = nest.rig.height, distance = distance })
		end
	end
	return out
end

function CreatureController.getModel(island: number, slot: number): Model?
	local nest = nests[island * 100 + slot]
	return if nest and nest.rig then nest.rig.model else nil
end

function CreatureController.play(island: number, slot: number, action: Action)
	local nest = nests[island * 100 + slot]
	if not nest or not nest.rig then
		return
	end
	local now = os.clock()
	local mood = nest.mood
	-- an evolution that already started from the slot data must not restart when the Fx event lands
	if mood.action == "evolve" or (mood.action == action and now - mood.actionAt < 0.3) then
		return
	end
	act(mood, action, now)
end

local function update()
	local now = os.clock()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local me = Players.LocalPlayer
	local head = me and me.Character and me.Character:FindFirstChild("Head")
	local at = if head and head:IsA("BasePart") then head.Position else nil

	table.clear(moveParts)
	table.clear(moveFrames)
	local budget = BUILDS_PER_FRAME
	for _, nest in nests do
		budget = updateNest(nest, now, eye, at, budget)
	end
	for _, player in Players:GetPlayers() do
		updateCarried(player, now, eye)
	end
	if #moveParts > 0 then
		workspace:BulkMoveTo(moveParts, moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local started = false
function CreatureController.start()
	if started then
		return
	end
	started = true
	folder = Instance.new("Folder")
	folder.Name = "Objects"
	folder.Parent = workspace

	Players.PlayerRemoving:Connect(dropCarried)
	MeshLibrary.onReady(function(species) -- its sculpted model just arrived: swap it in where it stands
		for _, nest in nests do
			if nest.species == species and nest.rig then
				dropRig(nest)
			end
		end
	end)
	task.spawn(function()
		ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Creatures") -- the render loop below must never yield
		RunService.PreRender:Connect(update)
		while true do
			scan(os.clock())
			task.wait(SCAN_EVERY)
		end
	end)
end

return CreatureController
