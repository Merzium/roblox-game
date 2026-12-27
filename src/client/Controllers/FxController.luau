--!strict
-- Plays every Fx(name, payload) cue from the server. Recipes are in Fx/Library.luau; this file is the timing.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local Anim = require(Client.Fx.Anim)
local Audio = require(Client.Controllers.AudioController)
local Art = require(Client.UI.Art)
local Camera = require(Client.Fx.Camera)
local Creatures = require(Client.Controllers.CreatureController) :: any
local Emit = require(Client.Fx.Emit)
local Essence = require(Client.Fx.Essence)
local EventController = require(Client.Controllers.EventController)
local Fly = require(Client.Fx.Fly)
local IncomeNumbers = require(Client.Fx.IncomeNumbers)
local Remote = require(Client.Remote)
local Store = require(Client.Store)
local Tagged = require(Client.Fx.Tagged)
local Vignette = require(Client.Fx.Vignette)
local Where = require(Client.Fx.Where)
local Config = ReplicatedStorage.Shared.Config
local Cosmetics = require(Config.Cosmetics)
local Mutations = require(Config.Mutations)
local Origins = require(Config.Origins)
local Species = require(Config.Species)
local UI = require(Client.UI) :: any
local World = require(Config.World)
local Economy = require(ReplicatedStorage.Shared.Logic.Economy)
local Locale = require(ReplicatedStorage.Shared.Locale)

local FxController = {}
local handlers: { [string]: (any) -> () } = {}

local HIT = 1 -- seconds from an evolution's start to its flash; CreatureController swaps the body then
local VIEW = 260
local rgb = Color3.fromRGB
local GOLD, GREEN, RED, PINK, WHITE = rgb(255, 214, 82), rgb(126, 232, 96), rgb(255, 72, 84), rgb(255, 146, 200), Color3.new(1, 1, 1)
local BIOME = { forest = GREEN, desert = rgb(255, 178, 74), frost = rgb(118, 208, 255), arena = rgb(186, 104, 255), secret = rgb(92, 255, 232) }
local FIREWORKS = { RED, GOLD, GREEN, rgb(96, 190, 255), rgb(200, 120, 255), PINK }
local rng = Random.new()

local function slotCFrame(p: any): CFrame?
	local slot = Where.piece(Where.island(p.island), `Slots/Slot{p.slot}`)
	return if slot then CFrame.new(slot.Position) else nil
end
local function mine(p: any): boolean
	return p.island == Players.LocalPlayer:GetAttribute("Island")
end
-- Everyone gets island cues; skip the ones too far away to see.
local function visible(cf: CFrame?): boolean
	local camera = workspace.CurrentCamera
	return cf ~= nil and camera ~= nil and (camera.CFrame.Position - cf.Position).Magnitude < VIEW
end
local function me(): CFrame
	local root = Where.root()
	return if root then CFrame.new(root.Position) else CFrame.identity
end

-- Colour of what stands on a pedestal: its variant, or its rarity.
local function colorOf(species: any, mutation: any): Color3
	local variant = Mutations.byId[mutation]
	if variant and variant.id ~= "none" then
		return variant.color
	end
	return if species and species ~= "" then Economy.rarityOf(species).color else GOLD
end
local function slotColor(p: any): Color3
	local slot = Where.piece(Where.island(p.island), `Slots/Slot{p.slot}`)
	return if slot then colorOf(slot:GetAttribute("Species"), slot:GetAttribute("Mutation")) else GOLD
end

function handlers.Placed(p)
	local at = slotCFrame(p)
	if at and visible(at) then
		Emit.play("thump", at, { color = slotColor(p) })
		Audio.play("plant", { at = at.Position })
		if mine(p) then
			Emit.play("coins", at * CFrame.new(0, 2.5, 0), { color = GOLD, scale = 0.7 })
			Audio.play("grow")
			Creatures.play(p.island, p.slot, "happy")
		end
		local slot = Where.piece(Where.island(p.island), `Slots/Slot{p.slot}`)
		local def = slot and Species.byId[slot:GetAttribute("Species")]
		if def then -- it takes shape out of its own element
			local worn = Cosmetics.byId[(Where.island(p.island) :: Instance):GetAttribute("Arrival") :: any] -- chosen by its owner
			Emit.play(if worn then worn.id else "arrive_" .. def.origin, at, { color = if worn then worn.color else Origins.byId[def.origin].color, scale = 0.8 + 0.08 * Economy.rarityOf(def.id).order })
			Essence.speak(def.id, at.Position)
		end
		Camera.shake(0.5, 0.25, at.Position)
	end
end

-- A white silhouette that covers the change of body, then clears. One Highlight, reused.
local highlight: Highlight?
local cancelGlow: (() -> ())?
local function silhouette(island: number, slot: number, color: Color3)
	if cancelGlow then
		cancelGlow()
	end
	local h = highlight or Instance.new("Highlight")
	highlight = h
	h.DepthMode, h.OutlineTransparency, h.OutlineColor = Enum.HighlightDepthMode.Occluded, 0, color
	h.Enabled, h.Parent = true, Emit.root()
	cancelGlow = Anim.run(HIT + 0.45, function(u)
		local t = u * (HIT + 0.45)
		h.Adornee = Creatures.getModel(island, slot)
		h.FillColor = color:Lerp(WHITE, math.min(1, t / HIT))
		h.FillTransparency = if t < HIT then 1 - (t / HIT) ^ 1.6 else (t - HIT) / 0.45
		h.OutlineTransparency = h.FillTransparency
	end, function()
		h.Adornee, h.Enabled = nil, false
	end)
end

-- The last look of an object: a second of gathering energy, then the new body.
local function transform(p: any, at: CFrame, color: Color3)
	local own = mine(p)
	Creatures.play(p.island, p.slot, "evolve")
	silhouette(p.island, p.slot, color)
	Emit.play("evolveCharge", at * CFrame.new(0, 0.3, 0), { color = color })
	Audio.play("evolve", { at = if own then nil else at.Position })
	Camera.shake(0.35, HIT, at.Position)
	if own then
		Camera.widen(5)
	end
	task.delay(HIT, function()
		if own then
			Camera.widen(0)
			Camera.punch(-9, 0.35)
		end
		Camera.shake(1.9, 0.6, at.Position)
		Emit.play("evolveBurst", at * CFrame.new(0, 2.5, 0), { color = color })
	end)
end

function handlers.LevelUp(p)
	local at = slotCFrame(p)
	if not at or not visible(at) then
		return
	elseif p.evolved and p.stage == 4 then
		transform(p, at, slotColor(p))
	elseif p.evolved then
		Emit.play("mutation", at * CFrame.new(0, 2, 0), { color = slotColor(p) })
		Audio.play("mutation", { at = if mine(p) then nil else at.Position })
	elseif mine(p) then
		Creatures.play(p.island, p.slot, "squash")
		Emit.play("gather", at * CFrame.new(0, 2, 0), { color = GREEN })
		Audio.play("grow", { pitch = 1.25, volume = 0.7 })
	end
end

function handlers.Expand(p)
	local land = Where.piece(Where.myIsland(), "Lands/Land" .. tostring(p.land))
	local at = if land then land:GetPivot() else me()
	Audio.play("unlock")
	Emit.play("evolveBurst", CFrame.new(at.Position) * CFrame.new(0, 3, 0), { color = GREEN, scale = 1.6 })
	Camera.shake(2, 0.9, at.Position)
end

function handlers.Rebirth(p)
	local own = mine(p)
	local center = World.islandCFrame(p.island)
	if own then
		Audio.play("discover", { pitch = 0.8 })
		Camera.widen(8)
		task.delay(0.8, function()
			Camera.widen(0)
			Camera.punch(-10, 0.4)
		end)
		Emit.play("unlock", me(), { color = GOLD, follow = Where.root() })
	end
	if visible(center) then
		Emit.play("evolveBurst", center * CFrame.new(0, 8, 0), { color = GOLD, scale = 2.5 })
		Audio.play("evolve", { at = if own then nil else center.Position })
	end
end

function handlers.Snatch(p)
	local taker = p.by == Players.LocalPlayer.DisplayName
	Audio.play("steal", { pitch = if taker then 1.1 else 0.7 })
	Emit.play("steal", me() * CFrame.new(0, 2, 0), { color = if taker then GOLD else RED, follow = Where.root() })
	Camera.shake(1, 0.3)
end

function handlers.Collect(p)
	local pad = Where.piece(Where.myIsland(), "CollectPad")
	local position = pad and Tagged.position(pad) or me().Position
	-- measured in minutes of income, so that a good haul feels like one at any point of the game
	local minutes = (p.amount or 0) / math.max((Store.get("income") or 0) * 60, 1)
	local share = math.clamp(minutes / 5, 0, 1) ^ 0.5
	local big = share > 0.55
	if visible(CFrame.new(position)) then
		Emit.play("coins", CFrame.new(position + Vector3.new(0, 0.6, 0)), { color = GOLD, scale = 0.7 + 0.7 * share })
	end
	if big then
		Camera.punch(-4, 0.25)
	end
	Audio.play(if big then "coins" else "coin")
	Fly.coins(position + Vector3.new(0, 2, 0), share, function(i)
		Audio.play("coin", { pitch = 0.9 + i * 0.045, volume = 0.45 })
	end)
end

function handlers.StealStart(p)
	Audio.play("alarm")
	Vignette.flash(RED, 1.2, 0.6)
	Camera.shake(0.9, 0.5)
	local at = slotCFrame(p)
	if at then
		Emit.play("alarm", at * CFrame.new(0, 1, 0), { color = RED })
	end
end

function handlers.StealDone(p)
	local thief = p.thief == Players.LocalPlayer.DisplayName
	Audio.play("steal", { pitch = if thief then 1 else 0.7 })
	if thief then
		Emit.play("steal", me(), { color = GOLD, follow = Where.root() })
		task.delay(0.25, function()
			Emit.play("coins", me(), { color = GOLD })
			Fly.coins(me().Position, 0.8)
		end)
	else
		Emit.play("steal", me() * CFrame.new(0, 3, 0), { color = RED, scale = 0.8 })
	end
end

function handlers.Recovered(p)
	Audio.play("recovered")
	if p.by == Players.LocalPlayer.DisplayName then
		Emit.play("recovered", me(), { color = GREEN })
		Camera.punch(-5, 0.3)
	elseif p.thief == Players.LocalPlayer.DisplayName then
		Emit.play("steal", me(), { color = RED })
		Camera.shake(1.4, 0.4)
	end
end

function handlers.Unlock(p)
	Audio.play("unlock")
	local area = World.areaById[p.biome]
	local biome = if area then area.biome else p.biome
	UI.place(Locale.t("biome_" .. p.biome), Art.scenes[biome].top, Locale.t("fx_area_open"))
	Emit.play("unlock", me(), { color = BIOME[biome] or GOLD })
	local center = World.Biomes[biome].center
	if (me().Position - center).Magnitude < 500 then -- it is on screen: fly over the wall that just fell
		local wall = if area and area.after then World.AREA_Z[(tonumber(string.sub(p.biome, -1)) :: number) - 1] else 150
		Camera.flight(CFrame.lookAt(center + Vector3.new(0, 48, wall + 34), center + Vector3.new(0, 4, wall - 60)), 3)
	else
		Camera.shake(1.6, 0.8)
	end
end

function handlers.Rune(p)
	Audio.play("discover", { pitch = 0.85 })
	Emit.play("rune", me() * CFrame.new(0, 2, 0), { color = BIOME[p.id] or BIOME.secret })
end

function handlers.Fireworks()
	for i = 1, 9 do
		task.delay((i - 1) * 0.32 + rng:NextNumber(0, 0.15), function()
			local a, r = rng:NextNumber(0, 6.28), rng:NextNumber(25, 60)
			local from = me().Position + Vector3.new(math.cos(a) * r, 2, math.sin(a) * r)
			local top = from + Vector3.new(rng:NextNumber(-6, 6), rng:NextNumber(38, 58), rng:NextNumber(-6, 6))
			local color = FIREWORKS[i % #FIREWORKS + 1]
			local rocket = Instance.new("Attachment")
			rocket.CFrame = CFrame.new(from)
			rocket.Parent = Emit.root()
			local stop = Emit.held("trail_star", rocket, { color = color, scale = 1.4 })
			Anim.run(0.65, function(u)
				rocket.CFrame = CFrame.new(from:Lerp(top, 1 - (1 - u) ^ 2))
			end, function()
				stop()
				task.delay(1.5, rocket.Destroy, rocket)
				Emit.play("firework", CFrame.new(top), { color = color })
				Audio.play("hit", { at = top, pitch = 0.55 + rng:NextNumber(0, 0.15), volume = 1.6 })
			end)
		end)
	end
end

function handlers.QuestDone()
	Audio.play("quest")
	Emit.play("quest", me() * CFrame.new(0, 3, 0), { color = GOLD, follow = Where.root() })
end

function handlers.Discover(p)
	Audio.play("discover")
	Emit.play("discover", me() * CFrame.new(0, 3, 0), { color = colorOf(p.species, p.mutation), follow = Where.root() })
end

function handlers.EventHit(p)
	EventController.hit(p.id, p.position)
end

function handlers.Kudos()
	Audio.play("quest", { pitch = 1.15, volume = 0.8 })
	Emit.play("kudos", me() * CFrame.new(0, 3, 0), { color = PINK, follow = Where.root() })
	local box = Where.piece(Where.myIsland(), "KudosBox")
	local at = box and Tagged.position(box)
	if at and visible(CFrame.new(at)) then
		Emit.play("kudos", CFrame.new(at + Vector3.new(0, 3, 0)), { color = PINK })
	end
end

function FxController.start()
	Camera.start()
	IncomeNumbers.start()
	Essence.start()
	Remote.on("Fx", function(name: string, payload: any)
		local handler = handlers[name]
		if handler then
			handler(payload or {})
		end
	end)
end

return FxController
