--!strict
-- The chase. Thief: wider view, dust, an arrow home and a heartbeat that speeds up as time runs out.
-- Owner side: an arrow to whoever carries my (or a friend's) Wildling.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local World = require(ReplicatedStorage.Shared.Config.World)

local Client = script.Parent.Parent
local Arrow = require(Client.Fx.Arrow)
local Audio = require(Client.Controllers.AudioController)
local Camera = require(Client.Fx.Camera)
local Emit = require(Client.Fx.Emit)
local Rescue = require(Client.Fx.Rescue)
local Where = require(Client.Fx.Where)

local CarryController = { chasing = nil :: Player?, carrying = false }
local GOLD, RED = Color3.fromRGB(255, 206, 74), Color3.fromRGB(255, 82, 92)
local WIDEN, TICK = 7, 0.2

local me = Players.LocalPlayer
local home, hunt = Arrow.new(GOLD), Arrow.new(RED)
local stopDust: { [Player]: { root: Instance, stop: () -> () } } = {}
local nextBeat = 0

local function carries(player: Player): boolean
	return (player:GetAttribute("Carrying") or "") ~= ""
end

local function dust(player: Player)
	local root, row = Where.root(player), stopDust[player]
	local on = carries(player) and root ~= nil
	if row and (not on or row.root ~= root) then
		row.stop()
		stopDust[player] = nil
		row = nil :: any
	end
	if on and not row then
		stopDust[player] = { root = root :: Instance, stop = Emit.held("rush", root :: Instance, { color = GOLD }) }
	end
end

local function update()
	for _, player in Players:GetPlayers() do
		dust(player)
	end
	local mine = carries(me)
	if mine ~= CarryController.carrying then
		CarryController.carrying = mine
		Camera.widen(if mine then WIDEN else 0)
		if mine then
			Camera.punch(6, 0.4)
			Audio.play("steal", { pitch = 1.1, volume = 0.7 })
		end
	end
	if mine then
		local gate = Where.piece(Where.myIsland(), "Gate")
		local index = me:GetAttribute("Island")
		-- the gate may not be streamed in yet: aim at the island itself
		home.point(if gate then gate.Position elseif type(index) == "number" then World.islandCFrame(index).Position else nil)
		local left = (tonumber(me:GetAttribute("CarryUntil")) or 0) - workspace:GetServerTimeNow()
		if left > 0 and left < 20 and os.clock() >= nextBeat then
			nextBeat = os.clock() + math.clamp(left / 20, 0.25, 1)
			Audio.play("click", { pitch = 1.5 - left / 40 })
		end
	else
		home.point(nil)
	end

	local thief: Player? = nil
	for _, player in Players:GetPlayers() do
		if Rescue.source(player) then
			thief = player
		end
	end
	CarryController.chasing = thief
	local root = if thief then Where.root(thief) else nil
	hunt.point(if root then root.Position else nil)
end

function CarryController.start()
	Players.PlayerRemoving:Connect(function(player)
		if stopDust[player] then
			stopDust[player].stop()
			stopDust[player] = nil
		end
	end)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= TICK then
			elapsed = 0
			update()
		end
	end)
end

return CarryController
