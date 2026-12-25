--!strict
-- The wild eggs of this player: draws the ones nearby and picks them by walking over them.
-- The server owns where they are and what is inside.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Rarities = require(Shared.Config.Rarities)
local Species = require(Shared.Config.Species)

local Client = script.Parent.Parent
local Anim = require(Client.Fx.Anim)
local Audio = require(Client.Controllers.AudioController)
local Emit = require(Client.Fx.Emit)
local Props = require(Client.Fx.EventProps) :: any
local Remote = require(Client.Remote)
local Store = require(Client.Store)
local UI = require(Client.UI) :: any
local Where = require(Client.Fx.Where)

type Shown = { prop: any, position: Vector3, grow: number }
local EggController = {}

local VIEW, MOVING, TOUCH = 420, 130, 7
local RETRY = 4 -- seconds before trying again after a refusal (a full bag, for instance)
local RARE = Rarities.byId.Rare.order
local shown: { [string]: Shown } = {}
local folder = Instance.new("Folder")
local stopLoop: (() -> ())?
local waitUntil = 0

local function frame(t: number, dt: number)
	local from = Where.position()
	for _, s in shown do
		if s.grow < 1 or (from and (from - s.position).Magnitude < MOVING) then
			s.grow = math.min(1, s.grow + dt * 3)
			s.prop.model:PivotTo(CFrame.new(s.position + Vector3.new(0, 1.9 - (1 - Anim.back(s.grow)) * 4, 0)) * s.prop.frame(t + s.position.X))
		end
	end
end

local function sync()
	local eggs, from = Store.get("eggs") or {}, Where.position()
	local function near(position: Vector3): boolean
		return from ~= nil and (position - from).Magnitude < VIEW
	end
	for id, s in table.clone(shown) do
		if not eggs[id] or eggs[id].position ~= s.position or not near(s.position) then
			shown[id] = nil
			s.prop.model:Destroy()
		end
	end
	for id, egg in eggs do
		if not shown[id] and near(egg.position) then
			local rarity = Rarities.byId[egg.rarity]
			local prop = Props.egg(rarity.color, rarity.order >= RARE)
			prop.model:PivotTo(CFrame.new(egg.position))
			if not folder.Parent then
				folder.Name, folder.Parent = "WildEggs", workspace
			end
			prop.model.Parent = folder
			shown[id] = { prop = prop, position = egg.position, grow = 0 }
		end
	end
	if next(shown) and not stopLoop then
		stopLoop = Anim.loop(frame)
	elseif not next(shown) and stopLoop then
		stopLoop()
		stopLoop = nil
	end
end

local function pick(id: string, position: Vector3)
	waitUntil = os.clock() + RETRY
	local reply = Remote.call("PickEgg", id)
	if not reply.ok then
		UI.toast("bad", reply.err or "err_internal")
		return
	end
	waitUntil = 0
	local rarity = Rarities.byId[Species.byId[reply.data.species].rarity]
	Emit.play("stage", CFrame.new(position + Vector3.new(0, 1.5, 0)), { color = rarity.color, scale = 0.8 + 0.15 * rarity.order })
	Audio.play(if rarity.order >= RARE then "discover" else "gather", { pitch = 0.95 + 0.05 * rarity.order })
	UI.egg(reply.data.species)
end

-- Nearest egg this player may pick now (tutorial arrow).
function EggController.nearest(from: Vector3): Vector3?
	local best, distance = nil :: Vector3?, math.huge
	local open = Store.get("biomes") or {}
	for _, egg in Store.get("eggs") or {} do
		if open[egg.area] and (egg.position - from).Magnitude < distance then
			best, distance = egg.position, (egg.position - from).Magnitude
		end
	end
	return best
end

function EggController.touch(from: Vector3)
	if os.clock() < waitUntil then
		return
	end
	local open = Store.get("biomes") or {}
	for id, egg in Store.get("eggs") or {} do
		if open[egg.area] and (egg.position - from).Magnitude < TOUCH then
			task.spawn(pick, id, egg.position)
			return
		end
	end
end

function EggController.start()
	Store.changed("eggs", sync)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= 1 then
			elapsed = 0
			sync()
		end
	end)
end

return EggController
