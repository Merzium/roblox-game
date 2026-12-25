--!strict
-- Draws the targets of the running world event and sends hits. The server owns positions, hp and points.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local Anim = require(Client.Fx.Anim)
local Audio = require(Client.Controllers.AudioController)
local Camera = require(Client.Fx.Camera)
local Emit = require(Client.Fx.Emit)
local Fly = require(Client.Fx.Fly)
local Props = require(Client.Fx.EventProps) :: any
local Remote = require(Client.Remote)
local Store = require(Client.Store)
local UI = require(Client.UI) :: any
local Items = require(ReplicatedStorage.Shared.Config.Items)

type Target = { position: Vector3, kind: string, range: number?, landsAt: number? }
type Shown = {
	prop: any, model: Model, stop: () -> (), mark: (() -> ())?,
	from: Vector3, to: Vector3, hop: number, grow: number, flinch: number, falling: boolean, data: Target,
}
local EventController = {}

local FALL_FROM = Vector3.new(46, 130, 34)
local HOP, HOP_HEIGHT, VIEW, HIT_RANGE = 0.55, 7, 320, 18
local QUIET = { err_rate = true, err_cooldown = true, err_not_found = true, err_event_over = true, err_too_far = true }

local shown: { [string]: Shown } = {}
local folder: Folder?
local stopLoop: (() -> ())?
local calm, phase = 0, ""

local function now(): number
	return workspace:GetServerTimeNow()
end

local function remove(id: string, burst: boolean)
	local s = shown[id]
	shown[id] = nil
	s.stop()
	if s.mark then
		s.mark()
	end
	if not burst then
		s.model:Destroy()
		return
	end
	Emit.play(if s.data.kind == "boss" then "unlock" else "coins", CFrame.new(s.to + Vector3.new(0, 1.5, 0)), { color = s.prop.color })
	local pivot = s.model:GetPivot()
	Anim.run(if s.data.kind == "boss" then 1.4 else 0.25, function(u)
		s.model:PivotTo(pivot * CFrame.new(0, -u * u * (if s.data.kind == "boss" then 32 else 4), 0))
	end, function()
		s.model:Destroy()
	end)
end

local function land(s: Shown)
	s.falling = false
	if s.mark then
		s.mark()
		s.mark = nil
	end
	s.stop()
	s.stop = Emit.held(s.prop.fx, s.model.PrimaryPart :: BasePart, { color = s.prop.color })
	Emit.play("impact", CFrame.new(s.to), { color = Color3.fromRGB(255, 128, 48) })
	Audio.play("hit", { at = s.to, pitch = 0.6, volume = 1.4 })
	Camera.shake(1.6, 0.5, s.to)
end

local function add(id: string, t: Target)
	if Props[t.kind] == nil then
		return
	end
	local prop: any = Props[t.kind]()
	local tint: Color3 = prop.color
	local model: Model = prop.model
	local falling = t.landsAt ~= nil and t.landsAt > now()
	local s: Shown = {
		prop = prop, model = model, stop = function() end, from = t.position, to = t.position,
		hop = 1, grow = 0, flinch = 0, falling = falling, data = t,
	}
	if falling then
		-- a ring that closes in on the landing point for as long as the rock is in the air
		local at: Attachment = Instance.new("Attachment")
		at.CFrame = CFrame.new(t.position + Vector3.new(0, 0.3, 0))
		at.Parent = Emit.root()
		local stopMark = Emit.held("mark", at, { color = Color3.fromRGB(255, 96, 72) })
		s.mark = function()
			stopMark()
			task.delay(1, at.Destroy, at)
		end
		s.stop = Emit.held("fuse", model.PrimaryPart :: BasePart, { color = Color3.fromRGB(255, 128, 48) })
	elseif prop.fx ~= nil then
		s.stop = Emit.held(prop.fx, model.PrimaryPart :: BasePart, { color = tint })
	end
	model.Name = id
	model:PivotTo(CFrame.new(t.position))
	model.Parent = folder
	shown[id] = s
end

local function frame(t: number, dt: number)
	local camera = workspace.CurrentCamera
	for _, s in shown do
		if s.falling then
			local left = (s.data.landsAt :: number) - now()
			if left <= 0 then
				land(s)
			else
				local u = math.clamp(left / 2.5, 0, 1)
				s.model:PivotTo(CFrame.new(s.to + FALL_FROM * u) * CFrame.Angles(t * 3, t * 2, 0))
			end
			continue
		end
		if not camera or (camera.CFrame.Position - s.to).Magnitude > VIEW then
			continue
		end
		local at = s.to
		if s.hop < 1 then
			s.hop = math.min(1, s.hop + dt / HOP)
			local e = s.hop * s.hop * (3 - 2 * s.hop)
			at = s.from:Lerp(s.to, e) + Vector3.new(0, math.sin(s.hop * math.pi) * HOP_HEIGHT, 0)
		end
		s.flinch = math.max(0, s.flinch - dt * 4)
		s.grow = math.min(1, s.grow + dt * 3)
		local rise = (1 - Anim.back(s.grow)) * -6
		local base = CFrame.new(at + Vector3.new(0, s.prop.lift + rise, 0))
			* s.prop.frame(t, calm)
			* CFrame.Angles(math.sin(s.flinch * 9) * s.flinch * 0.22, 0, math.sin(s.flinch * 14) * s.flinch * 0.16)
		s.model:PivotTo(base)
		if s.data.kind == "boss" then
			s.prop.pose(base, calm)
		end
	end
end

local function sync(state: any)
	if not state then
		local boss = calm
		for id, s in table.clone(shown) do
			remove(id, s.data.kind ~= "boss" or boss > 0.9)
		end
		phase, calm = "", 0
		if stopLoop then
			stopLoop()
			stopLoop = nil
		end
		return
	end
	if state.phase ~= phase then
		phase = state.phase
		Audio.play("event", { pitch = if phase == "warning" then 0.9 else 1.1 })
	end
	if state.maxHp and state.maxHp > 0 then
		calm = math.clamp(1 - state.hp / state.maxHp, 0, 1)
	end
	if not folder or not folder.Parent then
		local f = Instance.new("Folder")
		f.Name, f.Parent = "EventTargets", workspace
		folder = f
	end
	local targets: { [string]: Target } = state.targets or {}
	for id in table.clone(shown) do
		if not targets[id] then
			remove(id, true)
		end
	end
	for id, t in targets do
		local s: Shown? = shown[id]
		if not s then
			add(id, t)
		elseif (s.to - t.position).Magnitude > 0.1 then
			s.from, s.to, s.hop = s.to, t.position, 0
			s.data = t
		else
			s.data = t
		end
		local entry = shown[id]
		if entry and t.kind == "boss" then
			entry.prop.calm(calm)
		end
	end
	if next(shown) and not stopLoop then
		stopLoop = Anim.loop(frame)
	end
end

-- Fx("EventHit"): someone hit a target; every player sees it.
function EventController.hit(id: string, position: Vector3)
	local s = shown[id]
	if s then
		s.flinch = 1
	end
	local boss = s ~= nil and s.data.kind == "boss"
	local at = position + Vector3.new(0, if boss then 11 else 1.5, 0)
	Emit.play("hit", CFrame.new(at), { color = if s then s.prop.color else Color3.fromRGB(255, 214, 82), scale = if boss then 2.2 else 1 })
	Audio.play("hit", { at = at })
end

-- Targets that can be hit now, for InteractionController.
function EventController.targets(): { [string]: { position: Vector3, kind: string, range: number, part: BasePart } }
	local out = {}
	if phase == "active" then
		for id, s in shown do
			if not s.falling then
				out[id] = { position = s.to, kind = s.data.kind, range = s.data.range or HIT_RANGE, part = s.model.PrimaryPart :: BasePart }
			end
		end
	end
	return out
end

function EventController.act(id: string)
	local s = shown[id]
	if not s then
		return
	end
	if s.data.kind == "boss" then
		local best, most = "berry", 0
		for item, n in Store.get("items") or {} do
			local def = Items.byId[item]
			if def and def.kind == "food" and n > most then
				best, most = item, n
			end
		end
		if most > 0 then
			Fly.throw(s.to + Vector3.new(0, 11, 0), Items.byId[best].color)
		end
	end
	local reply = Remote.call("EventAction", id)
	if not reply.ok and not QUIET[reply.err :: string] then
		UI.toast("bad", reply.err)
	end
end

function EventController.start()
	-- Store fires on nil too, which is how an event ends
	Store.changed("event", sync)
end

return EventController
