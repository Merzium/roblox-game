--!strict
-- The living background: tagged parts that spin, bob, sway, pulse or flow (only near the camera, moved in bulk),
-- zone lighting, and signs in the player's language.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Art = require(Client.UI.Art)
local Dressing = require(Client.Fx.Dressing)
local Lang = require(Client.Fx.Lang)
local Locale = require(ReplicatedStorage.Shared.Locale)
local Quality = require(Client.Fx.Quality)
local Tagged = require(Client.Fx.Tagged)
local UI = require(Client.UI) :: any
local Where = require(Client.Fx.Where)
local ZoneLight = require(Client.Fx.ZoneLight)

type Mover = { inst: any, isModel: boolean, anim: string, speed: number, amount: number, base: CFrame, phase: number, half: number, alpha: number, streaks: { { part: BasePart, base: CFrame, y: number } }? }
local AmbientController = { near = 0 }

local RANGE, LIMIT = { 70, 120, 170 }, { 60, 140, 260 } -- by quality tier
local SCAN, SLOW, NAME_AGAIN = 0.5, 2, 90 -- seconds
local movers: { [Instance]: Mover } = {}
local near: { Mover } = {}
local parts: { BasePart }, frames: { CFrame } = {}, {}
local named: { [string]: number } = {}
local clock = 0
local rng = Random.new()

local function mover(tagged: any): Mover?
	local inst, home = tagged, tagged.Parent
	local anim = tagged:GetAttribute("Anim") or "Bob"
	if home and home:IsA("Model") and home.PrimaryPart == tagged and anim ~= "Flow" and anim ~= "Pulse" then
		inst = home -- the main part of a small prop carries its details along
	end
	local isModel = inst:IsA("Model")
	if isModel and not inst.PrimaryPart or not (isModel or inst:IsA("BasePart")) then
		return nil
	end
	local base: CFrame = if isModel then inst:GetPivot() else inst.CFrame
	local streaks
	if anim == "Flow" and inst.Parent then
		-- a waterfall sheet: its sibling streaks run down it and wrap around
		streaks = {}
		for _, d in inst.Parent:GetChildren() do
			if d.Name == "Streak" and d:IsA("BasePart") then
				table.insert(streaks, { part = d, base = d.CFrame, y = base:PointToObjectSpace(d.Position).Y })
			end
		end
	end
	return {
		inst = inst, isModel = isModel, anim = anim, speed = tagged:GetAttribute("Speed") or 1, amount = tagged:GetAttribute("Amount") or 1,
		base = base, phase = rng:NextNumber(0, 6.28), half = if isModel then 0 else inst.Size.Y / 2, alpha = if isModel then 0 else inst.Transparency, streaks = streaks,
	}
end

local function offset(m: Mover, t: number): CFrame
	local s = t * m.speed
	if m.anim == "Spin" then
		-- a portal swirl turns in its own plane, everything else around its vertical axis
		return if m.inst.Name == "Swirl" then CFrame.Angles(0, 0, s) else CFrame.Angles(0, s, 0)
	elseif m.anim == "Bob" then
		return CFrame.new(0, math.sin(s * 2 + m.phase) * m.amount, 0)
	elseif m.anim == "Sway" then
		-- cloth hangs from its top edge, plants stand on their bottom edge
		local pivot = CFrame.new(0, if m.inst.Name == "Cloth" then m.half else -m.half, 0)
		local a = math.rad(m.amount * 3)
		return pivot * CFrame.Angles(math.sin(s * 1.6 + m.phase) * a, 0, math.sin(s * 1.1 + m.phase * 2) * a * 0.6) * pivot:Inverse()
	end
	return CFrame.identity
end

local function push(part: BasePart, cf: CFrame)
	table.insert(parts, part)
	table.insert(frames, cf)
end

local function animate(m: Mover, t: number)
	if m.anim == "Pulse" then
		if not m.isModel then
			m.inst.Transparency = math.clamp(m.alpha + (0.5 + 0.5 * math.sin(t * m.speed * 2 + m.phase)) * 0.35 * m.amount, 0, 1)
		end
	elseif m.anim == "Flow" then
		local streaks = m.streaks
		if streaks and #streaks > 0 then
			for _, k in streaks do
				local room = m.half * 2
				local y = (k.y - t * m.speed * 9 + m.half) % room - m.half
				push(k.part, k.base + m.base.UpVector * (y - k.y))
			end
		elseif not m.isModel then
			push(m.inst, m.base * CFrame.new(math.sin(t * m.speed + m.phase) * m.amount, 0, 0))
		end
	elseif m.isModel then
		m.inst:PivotTo(m.base * offset(m, t))
	else
		push(m.inst, m.base * offset(m, t))
	end
end

local function scan()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local range, limit = RANGE[Quality.tier], LIMIT[Quality.tier]
	table.clear(near)
	local set = Tagged.set("Ambient")
	for inst in set do
		local m = movers[inst]
		if not m then
			m = mover(inst) :: Mover
			movers[inst] = m
		end
		if m and #near < limit and (m.base.Position - eye).Magnitude < range then
			table.insert(near, m)
		end
	end
	for inst in movers do
		if not set[inst] then
			movers[inst] = nil -- streamed out
		end
	end
	AmbientController.near = #near
end

local function sign(label: any)
	local key = label:GetAttribute("LocKey")
	if key and label:IsA("TextLabel") then
		label.Text = Locale.t(key)
	end
end

-- Crossing into another place: its light, and its name if it was not shown lately.
local function enter(zone: string)
	if zone == ZoneLight.zone then
		return
	end
	local first = ZoneLight.zone == ""
	ZoneLight.set(zone)
	if not first and os.clock() >= (named[zone] or 0) then
		named[zone] = os.clock() + NAME_AGAIN
		UI.place(Locale.t("biome_" .. zone), Art.scenes[zone].top)
	end
end

function AmbientController.start()
	ZoneLight.start()
	Dressing.start()
	for label in Tagged.set("LocKey") do
		sign(label)
	end
	game:GetService("CollectionService"):GetInstanceAddedSignal("LocKey"):Connect(sign)
	Lang.changed(function()
		for label in Tagged.set("LocKey") do
			sign(label)
		end
	end)
	local sinceScan, sinceSlow = SCAN, SLOW
	RunService.PreRender:Connect(function(dt)
		clock += dt
		sinceScan += dt
		sinceSlow += dt
		if sinceScan >= SCAN then
			sinceScan = 0
			scan()
			Dressing.update()
			local position = Where.position()
			if position then
				enter(Where.zone(position))
			end
		end
		if sinceSlow >= SLOW then
			sinceSlow = 0
			Quality.refresh()
		end
		table.clear(parts)
		table.clear(frames)
		for _, m in near do
			if m.inst.Parent then
				animate(m, clock)
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return AmbientController
