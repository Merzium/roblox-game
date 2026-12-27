--!strict
-- The player's powers (Config/Keeper). The movement happens here, at once, and the server is told; it only keeps the clock.
--   Dash: Q, R1 or its button.  Leap: jump again in the air.  Glide: keep jump held.  Sense: F, L1.  Veil: V, D-pad up.
-- Nothing works with a menu open or while typing. A thief's dash is short: what they carry still slows them down.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Keeper = require(ReplicatedStorage.Shared.Config.Keeper)

local Client = script.Parent.Parent
local Anim = require(Client.Fx.Anim)
local Audio = require(Client.Controllers.AudioController)
local Camera = require(Client.Fx.Camera)
local Ground = require(Client.Fx.Ground)
local PowerLooks = require(Client.Fx.PowerLooks)
local Prompts = require(Client.Fx.Prompts)
local Remote = require(Client.Remote)
local Sense = require(Client.Fx.Sense)
local Store = require(Client.Store)
local UI = require(Client.UI) :: any
local Where = require(Client.Fx.Where)

local PowerController = { gliding = false }
local me = Players.LocalPlayer
local DASH_STUDS, WALK, THIEF = 28, 18, 0.5 -- at the plain walk speed; share of it with something stolen in the arms
local LEAP_SPEED = 54 -- studs/s upwards, a little more than a jump
local FALL, HOLD = 12, 0.16 -- studs/s of a glide; seconds jump is held until the wings open
local FLOOR, LOST = 400, 3 -- with no ground this far below for so many seconds the wings close: the fall must end
local SOONER = { dash = "nimble", veil = "nimble", sense = "tracker" } :: { [string]: string }
local KEYS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.Q] = "dash", [Enum.KeyCode.ButtonR1] = "dash",
	[Enum.KeyCode.F] = "sense", [Enum.KeyCode.ButtonL1] = "sense",
	[Enum.KeyCode.V] = "veil", [Enum.KeyCode.DPadUp] = "veil",
}
local NOT_NOW = { [Enum.HumanoidStateType.Dead] = true, [Enum.HumanoidStateType.Climbing] = true, [Enum.HumanoidStateType.Swimming] = true, [Enum.HumanoidStateType.Seated] = true, [Enum.HumanoidStateType.PlatformStanding] = true }

local readyAt: { [string]: number } = {}

local function body(): (Humanoid?, BasePart?)
	local root = Where.root()
	local humanoid = if root and root.Parent then root.Parent:FindFirstChildOfClass("Humanoid") else nil
	if not humanoid or humanoid.Health <= 0 or NOT_NOW[humanoid:GetState()] then
		return nil, nil
	end
	return humanoid, root
end

local function has(id: string): boolean
	return Keeper.has(tonumber(me:GetAttribute("Level")) or 1, id)
end

local function talent(id: string): number
	return Keeper.talent(Store.get("talents"), id)
end

-- Tells the server; its answer corrects the clock that has already started here.
local function tell(id: string)
	local power = Keeper.powerById[id]
	local cooldown = power.cooldown * (1 - (if SOONER[id] then talent(SOONER[id]) else 0))
	readyAt[id] = os.clock() + cooldown
	local shown = SOONER[id] ~= nil -- the ones with a button
	if shown then
		UI.powerCooldown(id, cooldown)
	end
	task.spawn(function()
		local reply = Remote.call("UsePower", id)
		if not reply.ok and shown and reply.err ~= "err_cooldown" then
			readyAt[id] = 0
			UI.powerCooldown(id, 0)
		end
	end)
end

---------------------------------------------------------------- dash
local function dash(humanoid: Humanoid, root: BasePart): boolean
	local move = humanoid.MoveDirection * Vector3.new(1, 0, 1)
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local way = if move.Magnitude > 0.1 then move.Unit elseif look.Magnitude > 0.1 then look.Unit else Vector3.zAxis
	local stolen = (me:GetAttribute("Carrying") or "") ~= "" and (me:GetAttribute("StolenFrom") or 0) ~= 0
	local reach = Ground.free(root.Position, way, DASH_STUDS * humanoid.WalkSpeed / WALK * (if stolen then THIEF else 1))
	if reach < 3 then
		return false -- nose against a wall: nothing is spent
	end
	local seconds = Keeper.powerById.dash.duration
	local at, push = Instance.new("Attachment"), Instance.new("LinearVelocity")
	push.Attachment0, push.RelativeTo = at, Enum.ActuatorRelativeTo.World
	push.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane -- gravity goes on as always
	push.PrimaryTangentAxis, push.SecondaryTangentAxis = Vector3.xAxis, Vector3.zAxis
	push.ForceLimitsEnabled = false
	push.PlaneVelocity = Vector2.new(way.X, way.Z) * (reach / seconds)
	at.Parent, push.Parent = root, root
	local function stop()
		at:Destroy()
		push:Destroy()
	end
	local cancel: () -> ()
	cancel = Anim.run(seconds, function()
		if push.Parent and Ground.free(root.Position, way, 4) < 0.5 then -- something came in the way
			cancel()
			stop()
		end
	end, stop)
	PowerLooks.dash(me, way)
	Camera.punch(9, 0.4)
	return true
end

local USE: { [string]: (Humanoid, BasePart) -> boolean } = {
	dash = dash,
	sense = function(_, root)
		Sense.pulse(root.Position, Keeper.powerById.sense.duration * (1 + talent("tracker")))
		return true
	end,
	veil = function()
		return true -- the server's attribute makes it visible (Fx/PowerLooks)
	end,
}

function PowerController.use(id: string)
	local humanoid, root = body()
	if not humanoid or not root or UI.isOpen() or not has(id) then
		return
	elseif os.clock() < (readyAt[id] or 0) then
		Audio.play("tick", { pitch = 0.7 })
	elseif USE[id](humanoid, root) then
		tell(id)
	end
end

---------------------------------------------------------------- in the air
local airborne, heldFor, leapt, lost, wasHeld = 0, 0, false, 0, false
local wind: { set: (number, number) -> (), stop: () -> () }?

local function land()
	if PowerController.gliding then
		PowerController.gliding = false
		PowerLooks.fold(me)
		if wind then
			wind.stop()
			wind = nil
		end
	end
end

local function air(dt: number)
	local humanoid, root = body()
	local held = humanoid ~= nil and humanoid.Jump and not UI.isOpen()
	local pressed = held and not wasHeld
	wasHeld = held
	if not humanoid or not root or humanoid.FloorMaterial ~= Enum.Material.Air then
		airborne, heldFor, leapt, lost = 0, 0, false, 0
		land()
		return
	end
	airborne += dt
	heldFor = if held then heldFor + dt else 0
	local v = root.AssemblyLinearVelocity
	if pressed and airborne > 0.1 and not leapt and has("leap") then
		leapt = true
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		root.AssemblyLinearVelocity = Vector3.new(v.X, LEAP_SPEED, v.Z)
		PowerLooks.leap(me)
		if os.clock() >= (readyAt.leap or 0) then
			tell("leap")
		end
		return
	end
	if heldFor < HOLD or v.Y > -FALL or lost > LOST or not has("glide") then
		if PowerController.gliding and (not held or lost > LOST) then
			land()
		end
		return
	end
	if not PowerController.gliding then
		PowerController.gliding = true
		PowerLooks.spread(me)
		wind = Audio.loop("glide")
		tell("glide")
	end
	root.AssemblyLinearVelocity = Vector3.new(v.X, -FALL, v.Z)
	if wind then
		wind.set(0.5 + math.min(Vector3.new(v.X, 0, v.Z).Magnitude / 36, 0.5), 0.9 + math.min(airborne, 4) * 0.05)
	end
end

function PowerController.start()
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		local id = KEYS[input.KeyCode]
		if not id or processed then
			return
		end
		local from = Where.position()
		if input.KeyCode == Enum.KeyCode.F and from and Prompts.secondNear(from) then
			return -- the same key opens what stands here
		end
		PowerController.use(id)
	end)
	UI.powerPressed(PowerController.use)
	-- after the control scripts have written humanoid.Jump: true while the key, button or touch pad is down
	RunService:BindToRenderStep("PowerAir", Enum.RenderPriority.Input.Value + 1, air)
	Anim.every(0.5, function()
		local from = if PowerController.gliding then Where.position() else nil
		if from then
			lost = if Ground.below(from, 0, FLOOR) then 0 else lost + 0.5
		end
	end)
	Anim.every(0.15, PowerLooks.update)
	Players.PlayerRemoving:Connect(PowerLooks.forget)
	Remote.on("Fx", function(name: string, payload: any)
		local player = if name == "Power" then Players:GetPlayerByUserId(payload.player) else nil
		if player then
			PowerLooks.play(player, payload.id)
		end
	end)
end

return PowerController
