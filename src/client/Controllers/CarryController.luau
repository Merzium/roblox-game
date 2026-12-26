--!strict
-- Hands full. Everyone who carries: dust and an arrow home. Thief: also a wider view and a heartbeat that speeds up as
-- time runs out. Owner side: an arrow to whoever carries my (or a friend's) object.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Arrow = require(Client.Fx.Arrow)
local Audio = require(Client.Controllers.AudioController)
local Camera = require(Client.Fx.Camera)
local Emit = require(Client.Fx.Emit)
local Rescue = require(Client.Fx.Rescue)
local Route = require(Client.Fx.Route)
local Where = require(Client.Fx.Where)

local CarryController = { chasing = nil :: Player?, carrying = false }
local GOLD, RED = Color3.fromRGB(255, 206, 74), Color3.fromRGB(255, 82, 92)
local WIDEN, TICK = 7, 0.2

local me = Players.LocalPlayer
local home, hunt = Arrow.new(GOLD), Arrow.new(RED)
local stopDust: { [Player]: { root: Instance, stop: () -> () } } = {}
local nextBeat, stealing = 0, false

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
	CarryController.carrying = carries(me)
	local running = CarryController.carrying and (me:GetAttribute("StolenFrom") or 0) ~= 0
	if running ~= stealing then
		stealing = running
		Camera.widen(if running then WIDEN else 0)
		if running then
			Camera.punch(6, 0.4)
			Audio.play("steal", { pitch = 1.1, volume = 0.7 })
		end
	end
	local from = Where.position()
	home.point(if CarryController.carrying and from then Route.home(from) else nil)
	local left = (tonumber(me:GetAttribute("CarryUntil")) or 0) - workspace:GetServerTimeNow()
	if running and left > 0 and left < 20 and os.clock() >= nextBeat then
		nextBeat = os.clock() + math.clamp(left / 20, 0.25, 1)
		Audio.play("click", { pitch = 1.5 - left / 40 })
	end

	local thief: Player? = nil
	for _, player in Players:GetPlayers() do
		if Rescue.allowed(player) then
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
