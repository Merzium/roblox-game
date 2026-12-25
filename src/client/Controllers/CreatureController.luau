--!strict
-- Draws every Wildling from server data (nest slot attributes, Player attribute `Carrying`) and animates
-- it in code: one CFrame per limb group, moved in bulk. Nothing here changes game state.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local World = require(ReplicatedStorage.Shared.Config.World)
local CreatureModel = require(ReplicatedStorage.Shared.Visual.CreatureModel)
local Quality = require(script.Parent.Parent.Fx.Quality)

local SLOTS = 12
local EVERY_FRAME = { 22, 40, 60 } -- studs, by device tier
local NEAR = 60 -- 20 Hz up to here
local LOW_RATE = 150 -- 10 Hz up to here, frozen beyond
local REMOVE = 260
local KEEP = 275 -- a little further than REMOVE so models do not flicker at the edge
local AWAKE = 45
local LOOK = 28
local SCAN_EVERY = 1
local BUILDS_PER_FRAME = 2
local EVOLVE_SWAP = 1 -- the new body appears this long after the spin starts
local DURATION = { eat = 1.1, happy = 1.3, evolve = 2, shake = 0.6, spawn = 0.55, grow = 0.7 }

export type Action = "eat" | "happy" | "evolve" | "shake"
type Rig = {
	model: Model,
	parts: { BasePart },
	rest: { CFrame }, -- relative to Root
	sizes: { Vector3 },
	limbs: { string }, -- key into the pose table
	pivots: { [string]: Vector3 },
	height: number,
	float: boolean,
	eyeDepth: number,
	size: number, -- scale currently applied to the parts
}
type Mood = {
	seed: number,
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
	slot: BasePart,
	connection: RBXScriptConnection,
	dirty: boolean,
	uid: string,
	species: string,
	stage: number,
	form: string,
	mutation: string,
	status: string,
	rig: Rig?,
	mood: Mood,
	drawn: number, -- time of the last pose
	frozen: boolean,
	swapAt: number?,
	fresh: boolean, -- the next model pops in
}
type Carried = { key: string, rig: Rig, mood: Mood }

local CreatureController = {}
local nests: { [number]: Nest } = {}
local carried: { [Player]: Carried } = {}
local random = Random.new()
local folder: Folder
local moveParts: { BasePart } = {}
local moveFrames: { CFrame } = {}

local function newMood(now: number): Mood
	return {
		seed = random:NextNumber(0, 100),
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
local EYES = { Pupil = true, Iris = true, Shine = true }

local function newRig(species: string, stage: number, form: string, mutation: string): Rig?
	local ok, model = pcall(CreatureModel.build, species, stage, form, mutation)
	if not ok then
		warn(`[Creatures] {species}: {model}`)
		return nil
	end
	local root = model.PrimaryPart :: BasePart
	local rig: Rig = {
		model = model,
		parts = {},
		rest = {},
		sizes = {},
		limbs = {},
		pivots = {},
		height = model:GetAttribute("Height") :: number,
		float = model:GetAttribute("Float") == true,
		eyeDepth = 0.3,
		size = 1,
	}
	for name, value in model:GetAttributes() do
		if string.sub(name, 1, 6) == "Pivot_" then
			rig.pivots[string.sub(name, 7)] = value :: any
		end
	end
	local origin = root.CFrame:Inverse()
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			local limb = if child == root then "Root" else child:GetAttribute("Limb") :: string
			if EYES[child.Name] then
				limb = "Eyes"
				if child.Name == "Pupil" then
					rig.eyeDepth = child.Size.Y * 0.45
				end
			elseif child:GetAttribute("Spin") then
				limb = "Spin"
			end
			table.insert(rig.parts, child)
			table.insert(rig.rest, origin * child.CFrame)
			table.insert(rig.sizes, child.Size)
			table.insert(rig.limbs, limb)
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

local function about(pivot: Vector3?, turn: CFrame): CFrame
	local p = pivot or Vector3.zero
	return CFrame.new(p) * turn * CFrame.new(-p)
end

---------------------------------------------------------------- pose
local sin = math.sin

local function backOut(t: number): number -- 0 -> 1 with overshoot
	local u = math.clamp(t, 0, 1) - 1
	return 1 + 2.7 * u ^ 3 + 1.7 * u ^ 2
end

-- target: world point to look at. held: carried or being lifted (dangling, wide awake).
local function pose(rig: Rig, mood: Mood, base: CFrame, now: number, sleepy: boolean, target: Vector3?, held: boolean, fit: number)
	local dt = math.clamp(now - mood.last, 0, 0.25)
	mood.last = now
	local t = now + mood.seed
	local height = rig.height
	mood.sleep += ((if sleepy then 1 else 0) - mood.sleep) * math.min(dt * 4, 1)
	local sleep, awake = mood.sleep, 1 - mood.sleep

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

	-- idle events
	local blink = sleep > 0.6
	if now >= mood.nextBlink then
		blink = true
		if now > mood.nextBlink + 0.13 then
			mood.nextBlink = now + random:NextNumber(2, 6)
		end
	end
	if now >= mood.nextHop then
		mood.nextHop = now + random:NextNumber(4, 11)
		if awake > 0.7 and not held then
			mood.hopAt = now
		end
	end

	local lift, turn, roll, scale, squash = 0, 0, 0, 1, 1
	local wag, flap, nod = 1, 1, 0
	local hop = (now - mood.hopAt) / 0.5
	if hop < 1 then
		lift = sin(hop * math.pi) * height * 0.09
		squash = 1 + sin(hop * math.pi * 2) * 0.05
		flap = 3
	end

	local action = mood.action
	if action then
		local e = now - mood.actionAt
		local p = e / (DURATION :: any)[action]
		if p >= 1 then
			mood.action = nil
		elseif action == "eat" then
			nod = -math.abs(sin(p * math.pi * 3)) * 0.5
			squash = 1 + sin(p * math.pi * 6) * 0.03
			wag, yaw, pitch = 3, 0, 0
		elseif action == "happy" then
			lift = math.abs(sin(p * math.pi * 2)) * height * 0.16
			squash = 1 + sin(p * math.pi * 4) * 0.05
			turn = math.pi * 2 * p * p * (3 - 2 * p)
			wag, flap, blink = 4, 4, true
		elseif action == "shake" then
			roll = sin(e * 45) * 0.12 * (1 - p)
		elseif action == "evolve" then
			if e < EVOLVE_SWAP then -- wind up: rise, shrink, spin faster and faster
				local q = e / EVOLVE_SWAP
				turn, lift, scale = q ^ 3 * math.pi * 8, q * height * 0.15, 1 - q * 0.45
				blink = true
			else
				local q = (e - EVOLVE_SWAP) / (DURATION.evolve - EVOLVE_SWAP)
				turn = (1 - q) ^ 3 * math.pi * 4
				lift = (1 - q) ^ 2 * height * 0.15
				scale = 0.55 + 0.45 * backOut(q * 1.4)
				flap = 5
			end
		elseif action == "spawn" then
			scale = math.max(backOut(p), 0.05)
		elseif action == "grow" then
			scale = mood.from + (1 - mood.from) * backOut(p)
			squash = 1 + sin(p * math.pi * 3) * 0.08 * (1 - p)
		end
	end
	if held then
		roll += sin(t * 9) * 0.07
		wag, flap = 2, 3
	end

	local ease = math.min(dt * 7, 1)
	mood.yaw += (yaw - mood.yaw) * ease
	mood.pitch += (pitch - mood.pitch) * ease

	-- limb groups, in the unscaled space of the model
	local breath = sin(t * (2.4 - sleep * 1.2))
	local pivots = rig.pivots
	local L: { [string]: CFrame } = {}
	local float = if rig.float then sin(t * 1.6) * height * 0.035 + height * 0.05 else 0
	local body = CFrame.new(0, breath * height * 0.008 + float - sleep * height * 0.03, 0)
	L.Root = CFrame.identity
	L.Body = body
	local head = body * about(pivots.Head, CFrame.new(0, breath * height * 0.006, 0) * CFrame.Angles(0, mood.yaw, 0) * CFrame.Angles(mood.pitch + nod - sleep * 0.28, 0, sin(t * 0.7) * 0.04))
	L.Head = head
	L.Eyes = if blink then head * CFrame.new(0, 0, rig.eyeDepth) else head
	local swing = sin(t * 3 * wag) * 0.22 * (awake * 0.85 + 0.15)
	L.Tail = body * about(pivots.Tail, CFrame.Angles(breath * 0.05, swing, 0))
	local flick = math.max(0, sin(t * 0.9) - 0.94) * 14 * sin(t * 24) * 0.12
	local beat = (sin(t * 2.2 * flap) + 0.4) * 0.12 - sleep * 0.15
	for _, side in { -1, 1 } do
		local s = if side < 0 then "L" else "R"
		L["Ear" .. s] = head * about(pivots["Ear" .. s], CFrame.Angles(breath * 0.04 + sleep * 0.15, 0, side * (breath * 0.03 - sleep * 0.12) + flick))
		L["Wing" .. s] = body * about(pivots["Wing" .. s], CFrame.Angles(0, 0, side * beat))
		L["Arm" .. s] = body * about(pivots["Arm" .. s], CFrame.Angles(sin(t * 1.7 + side) * 0.08, 0, side * (breath * 0.05 + (if held or lift > 0 then 0.35 else 0))))
		local dangle = if held then sin(t * 8 + side * 1.5) * 0.35 elseif lift > 0 then 0.25 else 0
		L["LegF" .. s] = about(pivots["LegF" .. s], CFrame.Angles(dangle, 0, 0))
		L["LegB" .. s] = about(pivots["LegB" .. s], CFrame.Angles(-dangle, 0, 0))
	end
	local bob = sin(t * 1.9) * height * 0.02
	L.Extra = body * CFrame.new(0, bob, 0)
	L.Spin = CFrame.new(0, bob + float, 0) * about(Vector3.new(0, 0, (pivots.Extra or Vector3.zero).Z), CFrame.Angles(0, t * 0.9, 0))

	scale *= fit
	if scale ~= rig.size then
		rig.size = scale
		for i, part in rig.parts do
			part.Size = rig.sizes[i] * scale
		end
	end
	local world = base * CFrame.new(0, lift, 0) * CFrame.Angles(0, turn, roll)
	local wide = scale / math.sqrt(squash)
	local stretch = Vector3.new(wide, scale * squash, wide)
	for i, part in rig.parts do
		local cf = L[rig.limbs[i]] * rig.rest[i]
		table.insert(moveParts, part)
		table.insert(moveFrames, world * (cf.Rotation + cf.Position * stretch))
	end
end

---------------------------------------------------------------- nests
local function dropNest(key: number)
	local nest = nests[key]
	if nest then
		nest.connection:Disconnect()
		dropRig(nest)
		nests[key] = nil
	end
end

local function read(nest: Nest, now: number)
	nest.dirty = false
	local slot = nest.slot
	local uid = (slot:GetAttribute("Uid") :: string?) or ""
	local species = (slot:GetAttribute("Species") :: string?) or ""
	local stage = (slot:GetAttribute("Stage") :: number?) or 1
	local form = (slot:GetAttribute("Form") :: string?) or "base"
	local mutation = (slot:GetAttribute("Mutation") :: string?) or "none"
	local status = (slot:GetAttribute("Status") :: string?) or "home"
	local same = uid == nest.uid and species == nest.species
	local changed = not same or stage ~= nest.stage or form ~= nest.form or mutation ~= nest.mutation
	if status == "home" and nest.status == "away" then
		nest.fresh = true -- walked back home
	end
	if changed then
		local rig = nest.rig
		if rig and same and stage == 4 and nest.stage == 3 then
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
	nest.uid, nest.species, nest.stage, nest.form, nest.mutation, nest.status = uid, species, stage, form, mutation, status
end

-- Finds slots that streamed in, and forgets the ones that streamed out or were rebuilt.
local function scan(now: number)
	local islands = workspace:FindFirstChild("Islands")
	for i = 1, World.ISLANDS do
		local island = islands and islands:FindFirstChild("Island" .. i)
		local slots = island and island:FindFirstChild("Slots")
		for s = 1, SLOTS do
			local key = i * 100 + s
			local slot = slots and slots:FindFirstChild("Slot" .. s)
			local nest = nests[key]
			if nest and nest.slot ~= slot then
				dropNest(key)
				nest = nil :: any
			end
			if slot and slot:IsA("BasePart") and not nest then
				local new: Nest = {
					slot = slot,
					connection = nil :: any,
					dirty = true,
					uid = "",
					species = "",
					stage = 0,
					form = "",
					mutation = "",
					status = "home",
					rig = nil,
					mood = newMood(now),
					drawn = 0,
					frozen = false,
					swapAt = nil,
					fresh = false,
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

local function updateNest(nest: Nest, now: number, eye: Vector3, character: Vector3?, budget: number): number
	if nest.dirty then
		read(nest, now)
	end
	local distance = (nest.slot.Position - eye).Magnitude
	local rig = nest.rig
	if nest.uid == "" or nest.status == "away" or distance > (if rig then KEEP else REMOVE) then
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
		local built = newRig(nest.species, nest.stage, nest.form, nest.mutation)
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
	local near = if character then (nest.slot.Position - character).Magnitude else math.huge
	local held = nest.status == "held"
	pose(rig :: Rig, nest.mood, nest.slot.CFrame * CFrame.new(0, if held then 0.6 else 0, 0), now, near > AWAKE and not held and not nest.mood.action, if near < LOOK then character else nil, held, 1)
	return budget
end

---------------------------------------------------------------- Wildlings above thieves
local function dropCarried(player: Player)
	local c = carried[player]
	if c then
		c.rig.model:Destroy()
		carried[player] = nil
	end
end

local function updateCarried(player: Player, now: number, eye: Vector3)
	local key = (player:GetAttribute("Carrying") :: string?) or ""
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if key == "" or not root or not root:IsA("BasePart") or (root.Position - eye).Magnitude > REMOVE then
		dropCarried(player)
		return
	end
	local c = carried[player]
	if c and c.key ~= key then
		dropCarried(player)
		c = nil :: any
	end
	if not c then
		local f = string.split(key, "|")
		local rig = newRig(f[1], tonumber(f[2]) or 1, f[3] or "base", f[4] or "none")
		if not rig then
			return
		end
		rig.model.Parent = folder
		local new: Carried = { key = key, rig = rig, mood = newMood(now) }
		new.mood.sleep = 0
		act(new.mood, "spawn", now)
		carried[player] = new
		c = new
	end
	-- big ones are shown smaller so they do not cover the thief's camera
	pose(c.rig, c.mood, root.CFrame * CFrame.new(0, 2.7 + sin(now * 7) * 0.12, 0), now, false, nil, true, math.min(1, 3.6 / c.rig.height))
end

---------------------------------------------------------------- public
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
	folder.Name = "Wildlings"
	folder.Parent = workspace

	Players.PlayerRemoving:Connect(dropCarried)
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
