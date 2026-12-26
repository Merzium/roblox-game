--!strict
-- Objects lying on the shared map: a glowing disc and a label in the colour of the rarity, and a ray of light on the
-- valuable ones that shows from far away. CreatureController draws the object itself; the server owns the list.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Economy = require(Shared.Logic.Economy)
local Locale = require(Shared.Locale)
local Mutations = require(Shared.Config.Mutations)
local Origins = require(Shared.Config.Origins)
local Species = require(Shared.Config.Species)

local Client = script.Parent.Parent
local Anim = require(Client.Fx.Anim)
local Audio = require(Client.Controllers.AudioController)
local Creatures = require(Client.Controllers.CreatureController) :: any
local Emit = require(Client.Fx.Emit)
local Kit = require(Client.UI.Kit)
local Parts = require(Client.UI.Parts)
local Store = require(Client.Store)
local Where = require(Client.Fx.Where)

export type Drop = { id: string, species: string, mutation: string, area: string, position: Vector3, order: number }
type Mark = { parts: { BasePart }, disc: Part, stop: (() -> ())?, lang: string }

local DropController = {}
local VIEW, RAY_VIEW = 160, 420 -- studs: disc and label; ray
local EPIC, LEGENDARY = 4, 5
local LABEL = 70
local drops: { [string]: Drop } = {}
local marks: { [string]: Mark } = {}
local stopLoop: (() -> ())?

local function part(shape: Enum.PartType, size: Vector3, cf: CFrame, color: Color3, transparency: number): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Shape, p.Size, p.CFrame, p.Color, p.Material, p.Transparency = shape, size, cf, color, Enum.Material.Neon, transparency
	p.Parent = Emit.root()
	return p
end

local function label(d: Drop, at: Part)
	local rarity, mutation = Economy.rarityOf(d.species), Mutations.byId[d.mutation]
	local special = d.mutation ~= "none"
	local gui = Instance.new("BillboardGui")
	gui.Name, gui.Size, gui.StudsOffsetWorldSpace = "DropLabel", UDim2.fromOffset(220, if special then 96 else 72), Vector3.new(0, 6.5, 0)
	gui.MaxDistance, gui.LightInfluence, gui.Adornee = LABEL * (if d.order >= EPIC then 2 else 1), 0, at
	local y = 0
	if special then
		Kit.text(gui, Locale.t("mutation_" .. d.mutation), 22, { outlined = true, center = true, TextColor3 = mutation.color:Lerp(Color3.new(1, 1, 1), 0.25), Position = UDim2.fromOffset(0, 0) })
		y = 24
	end
	Kit.text(gui, Locale.t("species_" .. d.species), 24, { outlined = true, center = true, TextColor3 = rarity.color, Position = UDim2.fromOffset(0, y) })
	Kit.text(gui, Parts.rate(Economy.objectIncome({ species = d.species, level = 1, mutation = d.mutation })), 26, { outlined = true, center = true, TextColor3 = Color3.fromRGB(124, 255, 92), Position = UDim2.fromOffset(0, y + 28) })
	gui.Parent = at
end

local function mark(d: Drop): Mark
	local color = if d.mutation == "none" then Economy.rarityOf(d.species).color else Mutations.byId[d.mutation].color
	local floor = CFrame.new(d.position + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local width = 4.5 + d.order * 0.5
	local disc = part(Enum.PartType.Cylinder, Vector3.new(0.2, width, width), floor, color, 0.35)
	local out: Mark = { parts = { disc }, disc = disc, lang = Locale.lang }
	if d.order >= EPIC then
		table.insert(out.parts, part(Enum.PartType.Block, Vector3.new(0.4 + d.order * 0.12, 50, 0.4 + d.order * 0.12), CFrame.new(d.position + Vector3.new(0, 25, 0)), color, 0.6))
	end
	if d.order >= LEGENDARY or d.mutation ~= "none" then
		out.stop = Emit.held("tree", disc, { color = color, scale = 1.4 })
	end
	label(d, disc)
	return out
end

local function unmark(id: string)
	local m = marks[id]
	if m then
		marks[id] = nil
		if m.stop then
			m.stop()
		end
		for _, p in m.parts do
			p:Destroy()
		end
	end
end

-- Legendary and better breathe.
local function frame(t: number)
	for id, m in marks do
		local d = drops[id]
		if d.order >= LEGENDARY then
			local width = (4.5 + d.order * 0.5) * (1.15 + 0.15 * math.sin(t * 4))
			m.disc.Size = Vector3.new(0.2, width, width)
		end
	end
end

local function sync()
	local from = Where.position()
	for id, d in drops do
		local distance = if from then (d.position - from).Magnitude else math.huge
		local near = distance < (if d.order >= EPIC then RAY_VIEW else VIEW)
		local m = marks[id]
		if m and (not near or m.lang ~= Locale.lang) then
			unmark(id)
			m = nil :: any
		end
		if near and not m then
			marks[id] = mark(d)
		end
	end
	if next(marks) and not stopLoop then
		stopLoop = Anim.loop(frame)
	elseif not next(marks) and stopLoop then
		stopLoop()
		stopLoop = nil
	end
end

local function added(node: Instance)
	local species = node:GetAttribute("Species") :: string
	local d: Drop = {
		id = node.Name, species = species, mutation = node:GetAttribute("Mutation") :: string, area = node:GetAttribute("Area") :: string,
		position = node:GetAttribute("Position") :: Vector3, order = Economy.rarityOf(species).order,
	}
	drops[d.id] = d
	Creatures.addDrop(d.id, d.species, d.mutation, CFrame.new(d.position))
	local from = Where.position()
	if d.order >= LEGENDARY and from and (d.position - from).Magnitude < VIEW then -- the ground opens for the great ones
		local origin = Species.byId[species].origin
		Emit.play("evolveBurst", CFrame.new(d.position + Vector3.new(0, 1, 0)), { color = Economy.rarityOf(species).color, scale = 0.6 + 0.08 * d.order })
		Emit.play("arrive_" .. origin, CFrame.new(d.position), { color = Origins.byId[origin].color, scale = 1.4 })
		Audio.play("reveal", { at = d.position })
	end
end

local function removed(node: Instance)
	unmark(node.Name)
	drops[node.Name] = nil
	Creatures.removeDrop(node.Name)
end

---------------------------------------------------------------- for the other controllers
function DropController.open(d: Drop): boolean
	return d.area == "lobby" or (Store.get("biomes") or {})[d.area] == true
end

-- Drops within `reach` with the part to hang a prompt on.
function DropController.near(from: Vector3, reach: number): { { drop: Drop, part: BasePart } }
	local out = {}
	for id, m in marks do
		if (drops[id].position - from).Magnitude < reach then
			table.insert(out, { drop = drops[id], part = m.disc :: BasePart })
		end
	end
	return out
end

-- Nearest one this player may pick (guidance arrow).
function DropController.nearest(from: Vector3): Vector3?
	local best, distance = nil :: Vector3?, math.huge
	for _, d in drops do
		if DropController.open(d) and (d.position - from).Magnitude < distance then
			best, distance = d.position, (d.position - from).Magnitude
		end
	end
	return best
end

function DropController.start()
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("Drops")
		folder.ChildAdded:Connect(added)
		folder.ChildRemoved:Connect(removed)
		for _, node in folder:GetChildren() do
			added(node)
		end
		local elapsed = 0
		RunService.Heartbeat:Connect(function(dt)
			elapsed += dt
			if elapsed >= 0.5 then
				elapsed = 0
				sync()
			end
		end)
	end)
end

return DropController
