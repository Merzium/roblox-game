--!strict
-- Tutorial guidance: one arrow to the current step's target. Hidden near it, while a panel is open, during a chase,
-- and for good once the tutorial is done.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = ReplicatedStorage.Shared.Config
local Quests = require(Config.Quests)
local World = require(Config.World)

local Client = script.Parent.Parent
local Arrow = require(Client.Fx.Arrow)
local Carry = require(Client.Controllers.CarryController)
local EggController = require(Client.Controllers.EggController)
local Fruit = require(Client.Fx.Fruit)
local Store = require(Client.Store)
local Tagged = require(Client.Fx.Tagged)
local UI = require(Client.UI) :: any
local Where = require(Client.Fx.Where)

local GuideController = { target = nil :: Vector3? }
local NESTS, TICK = 12, 0.3
local arrow = Arrow.new(Color3.fromRGB(126, 232, 96))

local function nearest(tag: string, from: Vector3, test: (Instance) -> boolean): Vector3?
	local best, distance = nil :: Vector3?, math.huge
	for i in Tagged.set(tag) do
		local p = Tagged.position(i)
		if p and test(i) and (p - from).Magnitude < distance then
			best, distance = p, (p - from).Magnitude
		end
	end
	return best
end

local function portal(from: Vector3, to: string): Vector3?
	return nearest("Portal", from, function(i)
		return i:GetAttribute("To") == to
	end)
end

-- First nest whose Wildling fits the step ("t_plant" wants an empty one).
local function nest(island: Instance, step: string): Vector3?
	for i = 1, NESTS do
		local slot = Where.piece(island, "Slots/Slot" .. i)
		if slot then
			local empty, stage = (slot:GetAttribute("Uid") or "") == "", slot:GetAttribute("Stage") or 0
			local fits = if step == "t_plant" then empty and Where.piece(island, "Nests/Nest" .. i) ~= nil
				elseif step == "t_evolve" then stage == 3
				elseif step == "t_adult" then not empty and stage < 3
				else not empty and stage < 4
			if fits then
				return slot.Position
			end
		end
	end
	return nil
end

function GuideController.find(from: Vector3): Vector3?
	local quests = Store.get("quests")
	local step = quests and Quests.tutorial[quests.tutorial]
	local index = game:GetService("Players").LocalPlayer:GetAttribute("Island")
	if not step or type(index) ~= "number" then
		return nil
	end
	local zone, target = Where.zone(from), step.target
	local biome = World.Biomes[zone] ~= nil
	-- biomes are reached by portal, so the way out of one is always its own portal
	local function via(point: Vector3?): Vector3?
		return if biome then portal(from, "home") or portal(from, "lobby") else point
	end
	local home = World.islandCFrame(index).Position
	local island = Where.myIsland()
	if target == "egg" and next(Store.get("seeds") or {}) then
		return via(island and nest(island, step.id) or home)
	elseif target == "egg" or target == "portal_forest" then
		if zone == "forest" then
			return if target == "egg" then EggController.nearest(from) else nearest("ResourceNode", from, function(i)
				local at = Tagged.position(i) :: Vector3
				return Fruit.ready(i) and (Store.get("biomes") or {})[World.areaAt("forest", at)] == true
			end)
		end
		return via(portal(from, "forest") or World.LOBBY_SPAWN)
	elseif target == "collect" then
		local pad = Where.piece(island, "CollectPad")
		return via(pad and Tagged.position(pad) or home)
	end
	return via(island and nest(island, step.id) or home)
end

function GuideController.start()
	local elapsed = 0
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < TICK then
			return
		end
		elapsed = 0
		local quests = Store.get("quests")
		if quests and not Quests.tutorial[quests.tutorial] then
			connection:Disconnect() -- finished: never comes back
			GuideController.target = nil
			arrow.destroy()
			return
		end
		local from = Where.position()
		local busy = UI.isOpen() or Carry.carrying or Carry.chasing ~= nil
		GuideController.target = if from and not busy then GuideController.find(from) else nil
		arrow.point(GuideController.target)
	end)
end

return GuideController
