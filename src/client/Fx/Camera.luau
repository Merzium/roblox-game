--!strict
-- Camera feel: shake, field-of-view punches and a held widening while carrying. Everything obeys the `shake` setting.
local RunService = game:GetService("RunService")
local Anim = require(script.Parent.Anim)
local Store = require(script.Parent.Parent.Store)

local Camera = {}
local BASE_FOV, FAR = 70, 160
local last = CFrame.identity
local trauma, fade, widen, wide, punch, punchFade, breath = 0, 1, 0, 0, 0, 1, 0
local touchedFov, time = false, 0

local function enabled(): boolean
	local s = Store.get("settings")
	return not (s and s.shake == "off")
end

-- magnitude in degrees; `at` fades it with distance from the camera
function Camera.shake(magnitude: number, seconds: number, at: Vector3?)
	if not enabled() then
		return
	end
	local camera = workspace.CurrentCamera
	if at and camera then
		magnitude *= math.clamp(1 - (camera.CFrame.Position - at).Magnitude / FAR, 0, 1)
	end
	if magnitude > trauma then
		trauma, fade = magnitude, magnitude / seconds
	end
end

function Camera.punch(degrees: number, seconds: number)
	if enabled() then
		punch, punchFade = degrees, math.abs(degrees) / seconds
	end
end

-- Stays until set back to 0.
function Camera.widen(degrees: number)
	widen = if enabled() then degrees else 0
end

-- The view opens slowly and comes back: a place worth looking at. The player keeps the control all along.
local calm: (() -> ())?
function Camera.breath(degrees: number, seconds: number)
	if not enabled() then
		return
	end
	if calm then
		calm()
	end
	calm = Anim.run(seconds, function(u)
		breath = degrees * math.sin(u * math.pi) ^ 2
	end, function()
		calm = nil
	end)
end

-- A short trip to `to` and back. Skipped with the shake setting off, like every other camera move.
local cancel: (() -> ())?
function Camera.flight(to: CFrame, seconds: number)
	local camera = workspace.CurrentCamera
	if not enabled() or not camera then
		return
	end
	if cancel then
		cancel()
	end
	local from = camera.CFrame
	camera.CameraType = Enum.CameraType.Scriptable
	cancel = Anim.run(seconds, function(u)
		local out = math.min(1, u / 0.4, (1 - u) / 0.2) -- go, look, come back
		camera.CFrame = from:Lerp(to, out * out * (3 - 2 * out))
	end, function()
		cancel = nil
		camera.CameraType = Enum.CameraType.Custom
	end)
end

function Camera.start()
	-- The camera scripts build each frame from the previous CFrame, so last frame's offset is taken off first.
	RunService:BindToRenderStep("FxShakeUndo", Enum.RenderPriority.Camera.Value - 1, function()
		local camera = workspace.CurrentCamera
		if camera and last ~= CFrame.identity then
			camera.CFrame *= last:Inverse()
			last = CFrame.identity
		end
	end)
	RunService:BindToRenderStep("FxShake", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		time += dt
		if trauma > 0 then
			local a = math.rad(trauma)
			last = CFrame.Angles(math.noise(time * 14, 1) * a, math.noise(time * 14, 5) * a, math.noise(time * 14, 9) * a * 1.4)
			camera.CFrame *= last
			trauma = math.max(0, trauma - fade * dt)
		end
		wide += (widen - wide) * math.min(1, dt * 5)
		punch = if punch > 0 then math.max(0, punch - punchFade * dt) else math.min(0, punch + punchFade * dt)
		local offset = wide + punch + breath
		if math.abs(offset) > 0.05 then
			camera.FieldOfView = BASE_FOV + offset
			touchedFov = true
		elseif touchedFov then
			camera.FieldOfView = BASE_FOV
			touchedFov = false
		end
	end)
end

return Camera
