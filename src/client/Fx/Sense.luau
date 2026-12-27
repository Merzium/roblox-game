--!strict
-- The pulse of Sense: a ring runs over the ground and what it reaches lights up through walls for a while: chests, memories
-- not found yet and the best entity around.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Economy = require(ReplicatedStorage.Shared.Logic.Economy)
local Locale = require(ReplicatedStorage.Shared.Locale)

local Fx = script.Parent
local Client = Fx.Parent
local Audio = require(Client.Controllers.AudioController)
local DropController = require(Client.Controllers.DropController)
local Emit = require(Fx.Emit)
local Sign = require(Fx.Sign)
local Store = require(Client.Store)
local Tagged = require(Fx.Tagged)
local Tint = require(Fx.Tint)

local Sense = {}
local REACH, SPEED, MOST = 170, 110, 14 -- studs; studs per second of the ring; marks at once
local MEMORY = Color3.fromRGB(255, 226, 160)

type Mark = { at: Vector3, look: Sign.Look, distance: number }
local live: { Sign.Sign } = {}
local round = 0

local function clear()
	round += 1
	for _, sign in live do
		sign:destroy()
	end
	table.clear(live)
end

-- What is worth a mark, nearest first.
local function around(from: Vector3): { Mark }
	local found: { Mark } = {}
	local function add(at: Vector3?, look: Sign.Look)
		if at and (at - from).Magnitude <= REACH then
			table.insert(found, { at = at, look = look, distance = (at - from).Magnitude })
		end
	end
	local folder = ReplicatedStorage:FindFirstChild("Secrets")
	for _, node in if folder then folder:GetChildren() else {} do
		local at, id = node:GetAttribute("Position"), node:GetAttribute("Chest")
		if typeof(at) == "Vector3" then
			add(at + Vector3.new(0, 4, 0), { icon = `chest_{id}`, px = 54, far = 400 })
		end
	end
	local mine = Store.get("fragments") or {}
	for part in Tagged.set("Fragment") do
		if not mine[part:GetAttribute("FragmentId")] then
			add(part.Position + Vector3.new(0, 2, 0), { icon = "memory", px = 54, color = MEMORY, far = 400 })
		end
	end
	table.sort(found, function(a: Mark, b: Mark)
		return a.distance < b.distance
	end)
	local best: DropController.Drop? = nil
	for _, d in DropController.all() do
		if (d.position - from).Magnitude <= REACH and DropController.open(d) and (not best or d.order > best.order) then
			best = d
		end
	end
	if best then
		local rarity = Economy.rarityOf(best.species)
		add(best.position + Vector3.new(0, 7, 0), { icon = "star", px = 54, under = Locale.t("species_" .. best.species), color = rarity.color, far = 400 })
		table.insert(found, 1, table.remove(found) :: Mark) -- it always gets its mark
	end
	return found
end

function Sense.pulse(from: Vector3, seconds: number)
	clear()
	local mine = round
	Emit.play("sense", CFrame.new(from), { color = Tint(Players.LocalPlayer) })
	Audio.play("sense")
	local count = 0
	for i, row in around(from) do
		if i > MOST then
			break
		end
		count += 1
		task.delay(row.distance / SPEED, function()
			if round == mine then
				local sign = Sign.new(row.at, row.look)
				sign:bounce()
				table.insert(live, sign)
				Audio.play("coin", { at = row.at, pitch = 1.4, volume = 0.5 })
			end
		end)
	end
	task.delay(seconds, function()
		if round == mine then
			clear()
		end
	end)
	return count
end

return Sense
