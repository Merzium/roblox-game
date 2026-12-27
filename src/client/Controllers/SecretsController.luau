--!strict
-- Hidden things. Chests: closed they glint and fidget; opened (by anybody) the lid flies up, light comes out and they sink.
-- Memories: floating pieces that sing softly when near, so they can be found by ear; walking into one collects it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Locale = require(ReplicatedStorage.Shared.Locale)
local Secrets = require(ReplicatedStorage.Shared.Config.Secrets)

local Client = script.Parent.Parent
local Anim = require(Client.Fx.Anim)
local Audio = require(Client.Controllers.AudioController)
local Camera = require(Client.Fx.Camera)
local Emit = require(Client.Fx.Emit)
local Figure = require(Client.Fx.Figure)
local Fly = require(Client.Fx.Fly)
local Limbs = require(Client.Fx.Limbs)
local Prompts = require(Client.Fx.Prompts)
local Quality = require(Client.Fx.Quality)
local Remote = require(Client.Remote)
local Store = require(Client.Store)
local Tagged = require(Client.Fx.Tagged)
local UI = require(Client.UI) :: any
local Where = require(Client.Fx.Where)

local SecretsController = {}
local SCAN = 0.25
local VIEW = { 90, 130, 170 } -- studs, by tier
local AWAKE = 45 -- closer than this they move
local PROMPT, HOLD = 9, 0.3
local LID = math.rad(108)
local OPEN, STAY, SINK = 0.5, 1.5, 0.7 -- seconds of the lid, of staying open, of going down
local FIDGET = 4.5 -- seconds between the little jumps of a closed chest
local TOUCH, ASK_GAP = 6, 1.5 -- studs to take a memory; seconds between two tries
local HEAR, CALL = 45, 2.4 -- studs and seconds of its song
local GLOW: { [string]: Color3 } = { old = Color3.fromRGB(255, 196, 107), gilded = Color3.fromRGB(255, 217, 110), ancient = Color3.fromRGB(255, 92, 146) }
local MEMORY = Color3.fromRGB(255, 226, 160)

type Chest = { id: string, kind: string, area: string, at: CFrame, spot: Attachment, figure: Figure.Figure?, hush: (() -> ())? }
type Memory = { part: BasePart, id: string, figure: Figure.Figure, spot: Attachment, hush: () -> () }
local chests: { [Instance]: Chest } = {}
local memories: { [any]: Memory } = {}
local stopLoop: (() -> ())?
local callAt, askAt = 0, 0

local function spotAt(cf: CFrame): Attachment
	local spot = Instance.new("Attachment")
	spot.Name, spot.CFrame, spot.Parent = "SecretSpot", cf, Emit.root()
	return spot
end

---------------------------------------------------------------- chests
local function put(c: Chest)
	local figure = Figure.new(Secrets.byId[c.kind].mesh)
	c.figure = figure
	figure:pose(c.at, 0)
	c.hush = Emit.held("glint", c.spot, { color = GLOW[c.kind], scale = 1 + 0.4 * (Secrets.order[c.kind] - 1) })
end

local function away(c: Chest)
	if c.figure then
		c.figure:destroy()
		c.figure = nil
	end
	if c.hush then
		c.hush()
		c.hush = nil
	end
end

-- Somebody opened it. The figure lives on by itself until it is under the ground.
local function opened(c: Chest)
	local figure = c.figure
	c.figure = nil
	away(c)
	c.spot:Destroy()
	if not figure then
		return
	end
	Audio.play("chest", { at = c.at.Position })
	task.delay(OPEN * 0.35, function()
		Emit.play("chest", c.at * CFrame.new(0, 2, 0), { color = GLOW[c.kind], scale = 0.8 + 0.25 * Secrets.order[c.kind] })
	end)
	local total = OPEN + STAY + SINK
	local pose: { [string]: CFrame } = {}
	Anim.run(total, function(u)
		local t = u * total
		pose.Lid = CFrame.Angles(LID * Limbs.backOut(t / OPEN), 0, 0)
		local down = math.max(0, t - OPEN - STAY) / SINK
		local squash = if t < 0.12 then 0.94 else 1
		figure:pose(c.at * CFrame.new(0, -down * down * 5, 0), t, pose, squash)
	end, function()
		figure:destroy()
	end)
end

local function known(node: Instance)
	local at, kind = node:GetAttribute("Position"), node:GetAttribute("Chest")
	if typeof(at) == "Vector3" and Secrets.byId[kind :: any] then
		local cf = CFrame.new(at) * CFrame.Angles(0, (node:GetAttribute("Yaw") :: number?) or 0, 0)
		chests[node] = { id = node.Name, kind = kind :: string, area = tostring(node:GetAttribute("Area")), at = cf, spot = spotAt(cf * CFrame.new(0, 2, 0)) }
	end
end

local function reachable(area: string): boolean
	return area == "lobby" or (Store.get("biomes") or {})[area] == true
end

-- Hands InteractionController the chests within reach.
function SecretsController.prompts(wanted: { [any]: Prompts.Spec }, from: Vector3, reach: number)
	for node, c in chests do
		if c.figure and (c.at.Position - from).Magnitude < reach and reachable(c.area) then
			wanted[node] = {
				parent = c.spot, range = PROMPT, hold = HOLD, action = Locale.t("fx_open"), object = Locale.t("chest_" .. c.kind),
				run = function()
					local reply = Remote.call("OpenChest", c.id)
					if not reply.ok then
						UI.toast("bad", Locale.t(reply.err or "err_internal"))
						Audio.play("error")
					end
				end,
			}
		end
	end
end

-- Closest one that I can get to (guidance, Sense).
function SecretsController.nearestChest(from: Vector3): Vector3?
	local best, distance = nil :: Vector3?, math.huge
	for _, c in chests do
		local d = (c.at.Position - from).Magnitude
		if d < distance and reachable(c.area) then
			best, distance = c.at.Position, d
		end
	end
	return best
end

---------------------------------------------------------------- memories
local function mine(id: any): boolean
	return (Store.get("fragments") or {})[id] == true
end

local function forget(key: any)
	local m = memories[key]
	memories[key] = nil
	m.hush()
	m.figure:destroy()
	m.spot:Destroy()
end

local function take(m: Memory)
	if os.clock() >= askAt then
		askAt = os.clock() + ASK_GAP
		task.spawn(Remote.call, "TakeFragment", m.id)
	end
end

-- It is mine: it spins up, closes and runs into the player.
local function collected(p: any)
	for key, m in memories do
		if m.id == p.id then
			memories[key] = nil
			m.hush()
			local from, figure = m.part.Position, m.figure
			Emit.play("memory", CFrame.new(from), { color = MEMORY })
			Anim.run(1.1, function(u)
				local root = Where.root()
				local go = math.max(0, u - 0.55) / 0.45
				local at = (from + Vector3.new(0, 2.2 * math.min(1, u / 0.5), 0)):Lerp(if root then root.Position else from, go * go)
				figure:pose(CFrame.new(at) * CFrame.Angles(0, u * u * 16, 0), u, nil, 1 - 0.9 * go)
			end, function()
				figure:destroy()
				m.spot:Destroy()
			end)
		end
	end
	Audio.play("memory")
	Camera.breath(5, 2.4)
	UI.reward({ kind = "memory", id = p.zone, found = p.found, total = p.total })
end

---------------------------------------------------------------- what moves: only while something is near
local function frame(t: number)
	local from = Where.position()
	if not from then
		return
	end
	for _, c in chests do
		local figure = c.figure
		if figure and (c.at.Position - from).Magnitude < AWAKE then
			local u = ((t + c.at.X) % FIDGET) / 0.5 -- a quick double hop: there is something in here
			local hop = if u < 1 then math.abs(math.sin(u * math.pi * 2)) * (1 - u) else 0
			figure:pose(c.at * CFrame.new(0, hop * 0.5, 0) * CFrame.Angles(0, 0, if u < 1 then math.sin(u * 25) * 0.06 * (1 - u) else 0), t, { Lid = CFrame.Angles(hop * 0.22, 0, 0) })
		end
	end
	for _, m in memories do
		local at = m.part.Position
		local close = math.clamp(1 - (at - from).Magnitude / 16, 0, 1) -- it leans towards whoever comes
		m.figure:pose(CFrame.new(at:Lerp(from, close * 0.12) - Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, t * (0.7 + close * 2), 0), t, nil, 1 + close * 0.15)
	end
end

function SecretsController.scan()
	local from, view = Where.position(), VIEW[Quality.tier]
	local awake = false
	for _, c in chests do
		local d = if from then (c.at.Position - from).Magnitude else math.huge
		if d < view and not c.figure then
			put(c)
		elseif d > view + 20 and c.figure then
			away(c)
		elseif c.figure and c.figure.rough and d > AWAKE then
			c.figure:pose(c.at, 0) -- takes the sculpted one when it is ready
		end
		awake = awake or d < AWAKE + 5
	end
	local nearest, distance = nil :: Memory?, math.huge
	for part in Tagged.set("Fragment") do
		local id = part:GetAttribute("FragmentId")
		local d = if from then (part.Position - from).Magnitude else math.huge
		if not memories[part] and d < view and type(id) == "string" and not mine(id) then
			local spot = spotAt(CFrame.new(part.Position))
			memories[part] = { part = part, id = id, figure = Figure.new("Memory", 1.2), spot = spot, hush = Emit.held("memoryAura", spot, { color = MEMORY }) }
		end
	end
	for part, m in table.clone(memories) do
		local d = if from and part.Parent then (part.Position - from).Magnitude else math.huge
		if d > view + 20 or mine(m.id) then
			forget(part)
		elseif d < distance then
			nearest, distance = m, d
		end
	end
	awake = awake or nearest ~= nil
	if awake and not stopLoop then
		stopLoop = Anim.loop(frame)
	elseif not awake and stopLoop then
		stopLoop()
		stopLoop = nil
	end
	if nearest and distance < HEAR and os.clock() >= callAt then
		callAt = os.clock() + CALL
		Audio.play("memory_call", { at = nearest.part.Position, volume = 0.5 + 0.5 * (1 - distance / HEAR) })
	end
	if nearest and distance < TOUCH then
		take(nearest)
	end
end

function SecretsController.start()
	local folder = ReplicatedStorage:WaitForChild("Secrets", 20)
	if folder then
		folder.ChildAdded:Connect(known)
		folder.ChildRemoved:Connect(function(node)
			local c = chests[node]
			if c then
				chests[node] = nil
				opened(c)
			end
		end)
		for _, node in folder:GetChildren() do
			known(node)
		end
	end
	Anim.every(SCAN, SecretsController.scan)
	Remote.on("Fx", function(name: string, p: any)
		if name == "Chest" then
			Camera.shake(0.5, 0.3)
			UI.reward({ kind = "chest", id = p.chest, coins = p.coins, gems = p.gems })
			task.delay(OPEN * 0.5, Fly.spill, p.position + Vector3.new(0, 2, 0), function(i: number)
				Audio.play("coin", { pitch = 0.9 + i * 0.03, volume = 0.5 })
			end)
		elseif name == "Fragment" then
			collected(p)
		end
	end)
end

return SecretsController
