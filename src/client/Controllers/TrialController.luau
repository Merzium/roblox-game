--!strict
-- Races through rings (Config/Trials). The next ring shines and turns, the one after it waits dim, an arrow points ahead and
-- every ring sounds a note higher. The server decides which ring was crossed; the interface keeps the clock (UI.trial).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Locale = require(ReplicatedStorage.Shared.Locale)

local Client = script.Parent.Parent
local Anim = require(Client.Fx.Anim)
local Arrow = require(Client.Fx.Arrow)
local Audio = require(Client.Controllers.AudioController)
local Camera = require(Client.Fx.Camera)
local Emit = require(Client.Fx.Emit)
local Figure = require(Client.Fx.Figure)
local Limbs = require(Client.Fx.Limbs)
local Prompts = require(Client.Fx.Prompts)
local Remote = require(Client.Remote)
local Tagged = require(Client.Fx.Tagged)
local UI = require(Client.UI) :: any
local Vignette = require(Client.Fx.Vignette)
local Where = require(Client.Fx.Where)

local TrialController = { id = "" }
local SCAN, SHOW = 0.1, 70 -- studs from the altar at which its first ring is hinted
local REACH, HOLD = 13, 0.25
local SCALE = { next = 1.12, after = 0.95, hint = 1 } :: { [string]: number }
local CLEAR = { next = 0, after = 0.72, hint = 0.6 } :: { [string]: number }
local PENTATONIC = { 0, 2, 4, 7, 9 }
local GO, REST, RED = Color3.fromRGB(255, 220, 96), Color3.fromRGB(150, 196, 255), Color3.fromRGB(255, 82, 92)
local MEDAL = { [0] = REST, Color3.fromRGB(222, 138, 84), Color3.fromRGB(214, 224, 244), Color3.fromRGB(255, 214, 82) }

type Hoop = { figure: Figure.Figure, at: CFrame, kind: string, born: number }
local me = Players.LocalPlayer
local hoops: { [number]: Hoop } = {} -- by Order
local arrow = Arrow.new(GO)
local stopLoop: (() -> ())?
local rings, ring = 0, -1
local over = 0 -- until then what the last run left is still being told

local function ringsOf(id: string): { [number]: BasePart }
	local out = {}
	for part in Tagged.set("TrialRing") do
		if part:GetAttribute("TrialId") == id then
			out[part:GetAttribute("Order")] = part
		end
	end
	return out
end

local function altarNear(from: Vector3, reach: number): (any, string?)
	local best, distance = nil :: any, reach
	for altar in Tagged.set("TrialAltar") do
		local at = Tagged.position(altar)
		if at and (at - from).Magnitude < distance then
			best, distance = altar, (at - from).Magnitude
		end
	end
	return best, if best then best:GetAttribute("TrialId") else nil
end

local function frame(t: number)
	for _, h in hoops do
		local lively = h.kind == "next"
		local grow = math.min(1, Limbs.backOut((os.clock() - h.born) / 0.35))
		local size = if lively then 1 + 0.05 * math.sin(t * 6) else 1
		h.figure:pose(h.at * CFrame.Angles(0, 0, t * (if lively then 1.1 else 0.25)), t, nil, math.clamp(grow * size * SCALE[h.kind] / SCALE.next, 0.05, 1))
	end
end

local function set(order: number, part: BasePart?, kind: string?)
	local h = hoops[order]
	if h and (h.kind ~= kind or not part) then
		h.figure:destroy()
		hoops[order] = nil
		h = nil :: any
	end
	if part and kind and not h then
		local figure = Figure.new("TrialRing", SCALE.next)
		figure:glow(if kind == "next" then GO else REST)
		figure:fade(CLEAR[kind])
		hoops[order] = { figure = figure, at = part.CFrame, kind = kind, born = os.clock() }
	end
end

-- Draws exactly the rings that matter now.
local function show(wanted: { [number]: string }, parts: { [number]: BasePart })
	for order in table.clone(hoops) do
		if not wanted[order] then
			set(order, nil, nil)
		end
	end
	for order, kind in wanted do
		set(order, parts[order], kind)
	end
	if next(hoops) and not stopLoop then
		stopLoop = Anim.loop(frame)
	elseif not next(hoops) and stopLoop then
		stopLoop()
		stopLoop = nil
	end
end

local function tell(id: string, at: number, start: number, result: any)
	UI.trial({ id = id, ring = at, rings = rings, start = start, result = result })
end

local function scan()
	local id, from = (me:GetAttribute("Trial") :: string?) or "", Where.position()
	if id == "" then
		if TrialController.id ~= "" then
			UI.trial(nil) -- the cue that ends it may have come before its last attributes, and those started the clock again
		end
		TrialController.id, ring = "", -1
		if os.clock() > over then
			rings = 0
		end
		arrow.point(nil)
		-- near an altar its first ring floats in sight: that is where it starts
		local altar, hinted = nil, nil :: string?
		if from and os.clock() > over then
			altar, hinted = altarNear(from, SHOW)
		end
		show(if altar and hinted then { [1] = "hint" } else {}, if hinted then ringsOf(hinted) else {})
		return
	end
	local parts = ringsOf(id)
	local now = (me:GetAttribute("TrialRing") :: number?) or 0
	if id ~= TrialController.id then
		show({}, {}) -- a hint may be there
	end
	if id ~= TrialController.id or now ~= ring then
		TrialController.id, ring = id, now
		for order in parts do -- the answer to StartTrial says it better, but may come later
			rings = math.max(rings, order)
		end
		tell(id, now, (me:GetAttribute("TrialStart") :: number?) or 0)
	end
	local at = math.max(now, 1)
	show({ [at] = "next", [at + 1] = "after" }, parts)
	arrow.point(if parts[at] then parts[at].Position else nil)
end

-- Hands InteractionController the altar I stand at.
function TrialController.prompts(wanted: { [any]: Prompts.Spec }, from: Vector3)
	local altar, id = altarNear(from, REACH + 6)
	if altar and id and TrialController.id == "" and altar.PrimaryPart and (me:GetAttribute("Carrying") or "") == "" then
		wanted[altar] = {
			parent = altar.PrimaryPart, range = REACH, hold = HOLD, action = Locale.t("fx_trial"), object = Locale.t("trial_" .. id),
			run = function()
				local reply = Remote.call("StartTrial", id)
				if reply.ok then
					rings, ring = reply.data.rings, -1 -- and the interface hears it at the next look
					Audio.play("unlock", { pitch = 1.2, volume = 0.7 })
				else
					UI.toast("bad", Locale.t(reply.err or "err_internal"))
					Audio.play("error")
				end
			end,
		}
	end
end

local CUES: { [string]: (any) -> () } = {
	TrialRing = function(p)
		local step = p.ring - 1
		Audio.play("ring", { pitch = 2 ^ ((PENTATONIC[step % 5 + 1] + 12 * (step // 5)) / 12) * 0.8 })
		local h = hoops[p.ring]
		if h then
			Emit.play("trialRing", h.at, { color = GO })
		end
		Camera.punch(5, 0.3)
	end,
	TrialDone = function(p)
		over = os.clock() + 3
		tell(p.id, rings, 0, { time = p.time, medal = p.medal, best = p.best, first = p.first })
		Audio.play("medal", { pitch = 0.9 + 0.08 * p.medal })
		local root = Where.root()
		if root then
			Emit.play("keeperUp", CFrame.new(root.Position), { color = MEDAL[p.medal], follow = root })
			for i = 1, p.medal * 2 do -- one volley for each medal
				task.delay(0.35 * i, function()
					local a = i * 2.4
					Emit.play("firework", CFrame.new(root.Position + Vector3.new(math.cos(a) * 14, 14 + i * 1.5, math.sin(a) * 14)), { color = MEDAL[p.medal] })
					Audio.play("hit", { pitch = 0.6, volume = 0.8 })
				end)
			end
		end
		Camera.shake(1, 0.5)
	end,
	TrialLost = function(p)
		over = os.clock() + 1.5
		tell(p.id, math.max(ring, 0), 0, { medal = 0 })
		Audio.play("lost")
		Vignette.flash(RED, 0.5, 0.35)
	end,
}

function TrialController.start()
	Anim.every(SCAN, scan)
	Remote.on("Fx", function(name: string, payload: any)
		local cue = CUES[name]
		if cue then
			cue(payload)
		end
	end)
end

return TrialController
