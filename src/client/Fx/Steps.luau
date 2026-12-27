--!strict
-- Feet on the ground: dust in its colour when landing and, on devices with room for it, small puffs while running. The
-- sounds of the steps are the ones Roblox plays for each material.
local Players = game:GetService("Players")

local Anim = require(script.Parent.Anim)
local Audio = require(script.Parent.Parent.Controllers.AudioController)
local Camera = require(script.Parent.Camera)
local Emit = require(script.Parent.Emit)
local Ground = require(script.Parent.Ground)
local Quality = require(script.Parent.Quality)
local Where = require(script.Parent.Where)

local Steps = {}
local TICK, STRIDE = 0.1, 7.5 -- studs between two puffs
local SOFT, HARD = 24, 75 -- studs/s of a fall that raises dust, and of one that is felt
local PALE = Color3.new(1, 1, 1)

local down, walked, last = 0, 0, nil :: Vector3?

local function dust(name: string, at: Vector3, scale: number?)
	local floor, part = Ground.below(at, 0, 6)
	if floor and part then
		Emit.play(name, CFrame.new(floor + Vector3.new(0, 0.3, 0)), { color = part.Color:Lerp(PALE, 0.45), scale = scale })
	end
end

local function look()
	local root, character = Where.root(), Players.LocalPlayer.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if not root or not humanoid then
		last = nil
		return
	end
	local at = root.Position
	if humanoid.FloorMaterial == Enum.Material.Air then
		down = math.max(down, -root.AssemblyLinearVelocity.Y)
	else
		if down > SOFT then
			local hard = math.clamp((down - SOFT) / (HARD - SOFT), 0, 1)
			dust("land", at, 0.8 + hard)
			Audio.play("land", { volume = 0.6 + hard, pitch = 1.1 - hard * 0.3 })
			Camera.shake(hard * 0.9, 0.25)
		end
		down = 0
		walked += if last then math.min(((at - last) * Vector3.new(1, 0, 1)).Magnitude, STRIDE) else 0
		if walked >= STRIDE and Quality.tier > 1 then
			walked = 0
			dust("step", at)
		end
	end
	last = at
end

function Steps.start()
	Anim.every(TICK, look)
end

return Steps
