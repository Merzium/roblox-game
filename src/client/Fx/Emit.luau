--!strict
-- Pooled particle bursts. Emit.play("evolveBurst", cframe, { color = c, scale = 1.5 }) fires every layer of
-- Fx/Library.luau; Emit.held(...) keeps a rate-based effect running until its handle is stopped.
local Library = require(script.Parent.Library)
local Quality = require(script.Parent.Quality)
local Textures = require(script.Parent.Textures) :: { [string]: string }

type Opts = { color: Color3?, scale: number?, follow: BasePart? }
type Slot = { host: any, emitter: ParticleEmitter, busy: boolean }

local Emit = { active = 0 } -- burst emitters with live particles
local pools: { [any]: { Slot } } = {}
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local holder: BasePart?

local function root(): BasePart
	if not holder or not holder.Parent then
		-- streaming never touches client-made parts; attachments at the origin take world CFrames directly
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Transparency = "FxRoot", true, 1
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.Size, p.CFrame = Vector3.one, CFrame.identity
		p.Parent = workspace
		holder = p
		table.clear(pools)
	end
	return holder :: BasePart
end
Emit.root = root

local function tone(token: any, main: Color3): Color3
	return if typeof(token) == "Color3" then token
		elseif token == "white" then WHITE
		elseif token == "black" then BLACK
		elseif token == "hot" then main:Lerp(WHITE, 0.65)
		elseif token == "dark" then main:Lerp(BLACK, 0.6)
		else main
end
local function colors(tokens: { any }, main: Color3): ColorSequence
	local keys: { ColorSequenceKeypoint } = {}
	for i, tk in tokens do
		keys[i] = ColorSequenceKeypoint.new((i - 1) / math.max(1, #tokens - 1), tone(tk, main))
	end
	if #keys == 1 then
		keys[2] = ColorSequenceKeypoint.new(1, keys[1].Value)
	end
	return ColorSequence.new(keys)
end
-- { time, value, time, value, ... }
local function numbers(flat: { number }, k: number): NumberSequence
	local keys: { NumberSequenceKeypoint } = {}
	for i = 1, #flat, 2 do
		table.insert(keys, NumberSequenceKeypoint.new(flat[i], flat[i + 1] * k))
	end
	return NumberSequence.new(keys)
end

local function emitter(layer: any): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Enabled, e.Rate = false, 0
	e.Texture = Textures[layer.tex]
	e.Lifetime = NumberRange.new(layer.life[1], layer.life[2] or layer.life[1])
	e.LightEmission, e.LightInfluence = layer.light or 0, layer.lit or 0
	e.Brightness, e.ZOffset = math.min(layer.bright or 1, 2), layer.z or 0
	e.Transparency = numbers(layer.alpha or { 0, 0, 1, 1 }, 1)
	e.SpreadAngle = Vector2.new(layer.spread or 0, layer.spread or 0)
	e.Drag = layer.drag or 0
	e.EmissionDirection = Enum.NormalId.Top
	e.Orientation = (Enum.ParticleOrientation :: any)[layer.orient or "FacingCamera"]
	e.LockedToPart = layer.locked == true
	e.Rotation = NumberRange.new(layer.rot and layer.rot[1] or 0, layer.rot and layer.rot[2] or 360)
	e.RotSpeed = NumberRange.new(layer.spin and layer.spin[1] or 0, layer.spin and layer.spin[2] or 0)
	if layer.squash then
		e.Squash = numbers(layer.squash, 1)
	end
	if layer.shell then
		e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Surface
		e.ShapeInOut = if layer.inward then Enum.ParticleEmitterShapeInOut.Inward else Enum.ParticleEmitterShapeInOut.Outward
	end
	return e
end

local function build(layer: any): Slot
	local host: any
	if layer.shell then
		host = Instance.new("Part") -- emits from the surface of a sphere, inwards or outwards
		host.Shape, host.Anchored, host.Transparency = Enum.PartType.Ball, true, 1
		host.CanCollide, host.CanQuery, host.CanTouch = false, false, false
	else
		host = Instance.new("Attachment")
	end
	local e = emitter(layer)
	e.Parent = host
	host.Parent = root()
	return { host = host, emitter = e, busy = false }
end

local function take(layer: any): Slot
	root()
	local pool = pools[layer]
	if not pool then
		pool = {}
		pools[layer] = pool
	end
	for _, slot in pool do
		if not slot.busy then
			slot.busy = true
			return slot
		end
	end
	local slot = build(layer)
	slot.busy = true
	table.insert(pool, slot)
	return slot
end

local function dress(e: ParticleEmitter, layer: any, opts: Opts)
	local k = opts.scale or 1
	e.Color = colors(layer.color or { "main" }, opts.color or WHITE)
	e.Size = numbers(layer.size, k)
	local s = layer.speed or { 0.001, 0.001 }
	e.Speed = NumberRange.new(s[1] * k, (s[2] or s[1]) * k)
	e.Acceleration = Vector3.new(0, (layer.lift or 0) * k, 0)
end

-- Fires every layer once. Layers marked `extra` are dropped on low tiers and when half the budget is in use.
function Emit.play(name: string, cf: CFrame, options: Opts?)
	local opts: Opts = options or {}
	local follow = opts.follow
	local offset = if follow then cf.Position - follow.Position else Vector3.zero
	for _, layer in Library[name] do
		if layer.extra and (Quality.tier == 1 or Emit.active > Quality.cap() / 2) then
			continue
		end
		task.delay(layer.at or 0, function()
			if Emit.active >= Quality.cap() then
				return
			end
			local slot = take(layer)
			Emit.active += 1
			local k = opts.scale or 1
			slot.host.CFrame = (if follow and follow.Parent then CFrame.new(follow.Position + offset) else cf) * CFrame.new(0, (layer.y or 0) * k, 0)
			if layer.shell then
				slot.host.Size = Vector3.one * layer.shell * 2 * k
			end
			dress(slot.emitter, layer, opts)
			slot.emitter:Emit(if layer.n == 1 then 1 else Quality.count(layer.n))
			task.wait(slot.emitter.Lifetime.Max + 0.1)
			slot.busy = false
			Emit.active -= 1
		end)
	end
end

-- Continuous version for auras, trails and ambience: emitters live under `parent`, not in the pool.
-- Returns stop(): cuts the rate, then destroys once the last particle is gone.
function Emit.held(name: string, parent: Instance, options: Opts?): () -> ()
	local opts: Opts = options or {}
	local made = {}
	for _, layer in Library[name] do
		if layer.extra and Quality.tier < 3 then
			continue
		end
		local e = emitter(layer)
		dress(e, layer, opts)
		e.Rate = (layer.rate or 4) * (if Quality.tier == 1 then 0.5 else 1)
		e.Enabled = true
		e.Parent = parent
		table.insert(made, e)
	end
	return function()
		for _, e in made do
			e.Enabled = false
			task.delay(e.Lifetime.Max + 0.1, function()
				e:Destroy()
			end)
		end
	end
end

return Emit
