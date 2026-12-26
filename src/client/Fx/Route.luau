--!strict
-- Where to walk: the nearest thing of a kind, the way out of a biome (always its own portal) and the way home.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local World = require(ReplicatedStorage.Shared.Config.World)
local Economy = require(ReplicatedStorage.Shared.Logic.Economy)

local Tagged = require(script.Parent.Tagged)
local Where = require(script.Parent.Where)

local Route = {}

function Route.portal(from: Vector3, to: string): Vector3?
	local best, distance = nil :: Vector3?, math.huge
	for portal in Tagged.set("Portal") do
		local p = Tagged.position(portal)
		if p and portal:GetAttribute("To") == to and (p - from).Magnitude < distance then
			best, distance = p, (p - from).Magnitude
		end
	end
	return best
end

-- `point`, or the portal back when it is on the other side of one.
function Route.via(from: Vector3, point: Vector3?): Vector3?
	if World.Biomes[Where.zone(from)] then
		return Route.portal(from, "lobby") or Route.portal(from, "home")
	end
	return point
end

-- First open pedestal of my plot that is empty (or taken).
function Route.pedestal(empty: boolean): Vector3?
	local island = Where.myIsland()
	for i = 1, Economy.SLOTS do
		local slot = Where.piece(island, "Slots/Slot" .. i)
		if slot and Where.piece(island, "Nests/Nest" .. i) and ((slot:GetAttribute("Uid") or "") == "") == empty then
			return slot.Position
		end
	end
	return nil
end

-- The next step to bring home what I carry: thieves must cross their gate, finders put it on a free pedestal.
function Route.home(from: Vector3): Vector3?
	local me = Players.LocalPlayer
	local index = me:GetAttribute("Island")
	if type(index) ~= "number" then
		return nil
	end
	local center = World.islandCFrame(index).Position
	local gate = Where.piece(Where.myIsland(), "Gate")
	local goal: Vector3 = if gate then gate.Position else center -- the gate may not be streamed in yet
	if (me:GetAttribute("StolenFrom") or 0) == 0 and World.onPlot(World.islandCFrame(index), from, 0.8) then
		goal = Route.pedestal(true) or center
	end
	return Route.via(from, goal)
end

return Route
