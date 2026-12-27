--!strict
-- Continuous effects that follow server attributes: portals, waterfalls, World Trees, shield domes,
-- aura and trail cosmetics. Scanned at 2 Hz; only the nearest few emitters exist at any time.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Cosmetics = require(ReplicatedStorage.Shared.Config.Cosmetics)
local Economy = require(ReplicatedStorage.Shared.Logic.Economy)

local Anim = require(script.Parent.Anim)
local Audio = require(script.Parent.Parent.Controllers.AudioController)
local Emit = require(script.Parent.Emit)
local PowerLooks = require(script.Parent.PowerLooks)
local Quality = require(script.Parent.Quality)
local Tagged = require(script.Parent.Tagged)
local Textures = require(script.Parent.Textures)
local Where = require(script.Parent.Where)

type Want = { parent: Instance, effect: string, color: Color3, scale: number?, distance: number }
local Dressing = { count = 0 }

local LIMIT = { 7, 18, 34 } -- held effects by tier
local GLOWS = { 45, 110, 1e4 } -- light range by tier
local VIEW, AURA_VIEW, ISLAND_VIEW = 150, 80, 260
local TREE_TIERS = 5
local SHIELD_BLUE, TREE_GOLD, WATER = Color3.fromRGB(120, 214, 255), Color3.fromRGB(190, 255, 140), Color3.fromRGB(150, 224, 252)

local live: { [any]: { parent: Instance, effect: string, stop: () -> () } } = {}
local shields: { [Instance]: { on: boolean, cancel: (() -> ())?, parts: { [BasePart]: number } } } = {}
local ribbons: { [Player]: { id: string, root: Instance, trail: Trail, a: Attachment, b: Attachment } } = {}

local function near(position: Vector3?, eye: Vector3, range: number): number?
	local d = if position then (position - eye).Magnitude else math.huge
	if d < range then
		return d
	end
	return nil
end

---------------------------------------------------------------- shield dome
local function shieldParts(island: Instance): { [BasePart]: number }
	local found: { [BasePart]: number } = {}
	local shield = island:FindFirstChild("Shield")
	if shield then
		local list = shield:GetDescendants()
		table.insert(list, shield)
		for _, d in list do
			if d:IsA("BasePart") then
				-- authored visible transparency; a dome saved fully hidden gets a soft default
				local t: number = (d:GetAttribute("ShownAt") :: any) or (if d.Transparency >= 0.99 then 0.72 else d.Transparency)
				d:SetAttribute("ShownAt", t)
				found[d] = t
			end
		end
	end
	return found
end

local function shield(island: Instance, center: Vector3)
	local row = shields[island]
	local on = (tonumber(island:GetAttribute("ShieldUntil")) or 0) > workspace:GetServerTimeNow()
	if row and row.on == on and next(row.parts) and (next(row.parts) :: BasePart).Parent then
		return
	end
	if row and row.cancel then
		row.cancel()
	end
	local fresh = { on = on, parts = shieldParts(island), cancel = nil :: (() -> ())? }
	shields[island] = fresh
	local function set(level: number, wobble: number)
		for part, shown in fresh.parts do
			part.Transparency = 1 - (1 - shown) * level * (1 - wobble)
		end
	end
	if on then
		if row and not row.on then
			Emit.play("shieldUp", CFrame.new(center), { color = SHIELD_BLUE, scale = 1.6 })
			Audio.play("shield", { at = center })
		end
		fresh.cancel = Anim.loop(function(t)
			set(math.min(1, t * 2), 0.18 + 0.18 * math.sin(t * 2.4))
		end)
	elseif not row or not row.on then
		set(0, 0)
	else
		fresh.cancel = Anim.run(0.6, function(u)
			set(1 - u, 0)
		end)
	end
end

-- Out of view: hide it and stop its loop. Coming back starts over without the pop-up effect.
local function forgetShield(island: Instance)
	local row = shields[island]
	if row then
		if row.cancel then
			row.cancel()
		end
		for part in row.parts do
			part.Transparency = 1
		end
		shields[island] = nil
	end
end

---------------------------------------------------------------- trail ribbon (cosmetic)
local function ribbon(player: Player)
	local root, id = Where.root(player), if PowerLooks.veiled(player) then "" else player:GetAttribute("Trail") or ""
	local row = ribbons[player]
	if row and (row.id ~= id or row.root ~= root) then
		row.trail:Destroy()
		row.a:Destroy()
		row.b:Destroy()
		ribbons[player] = nil
		row = nil :: any
	end
	local cosmetic = Cosmetics.byId[id :: string]
	if row or not root or not cosmetic then
		return
	end
	local a, b, t = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Trail")
	a.CFrame, b.CFrame = CFrame.new(0, 0.7, 0.5), CFrame.new(0, -1.7, 0.5)
	t.Attachment0, t.Attachment1 = a, b
	t.Texture, t.TextureMode = Textures.glow, Enum.TextureMode.Stretch
	t.Lifetime, t.MinLength, t.FaceCamera = 0.55, 0.1, true
	t.LightEmission, t.LightInfluence, t.Brightness = 0.6, 0, 2
	t.Color = ColorSequence.new(cosmetic.color:Lerp(Color3.new(1, 1, 1), 0.4), cosmetic.color)
	t.Transparency = NumberSequence.new(0.25, 1)
	t.WidthScale = NumberSequence.new(1, 0.1)
	a.Parent, b.Parent, t.Parent = root, root, root
	ribbons[player] = { id = id :: string, root = root, trail = t, a = a, b = b }
end

---------------------------------------------------------------- what should exist right now
local function collect(eye: Vector3): { [any]: Want }
	local wanted: { [any]: Want } = {}
	for portal in Tagged.set("Portal") do
		local d = near(Tagged.position(portal), eye, VIEW)
		if d then
			local disc: any = portal.Parent and portal.Parent:FindFirstChild("Disc")
			wanted[portal] = { parent = portal, effect = "portal", color = if disc then disc.Color else Color3.fromRGB(176, 84, 255), distance = d }
		end
	end
	for sheet in Tagged.set("Ambient") do
		if sheet:GetAttribute("Anim") == "Flow" then
			local mist: any = sheet.Parent and sheet.Parent:FindFirstChild("Mist")
			local d = mist and near(mist.Position, eye, VIEW)
			if d then
				wanted[mist] = { parent = mist, effect = "waterfall", color = WATER, distance = d + 20 }
			end
		end
	end
	local folder = workspace:FindFirstChild("Islands")
	for _, island in if folder then folder:GetChildren() else {} do
		local origin: any = island:FindFirstChild("Origin")
		local d = origin and near(origin.Position, eye, ISLAND_VIEW)
		if not d then
			forgetShield(island)
			continue
		end
		shield(island, origin.Position)
		local spot = island:FindFirstChild("TreeSpot")
		local level = tonumber(island:GetAttribute("TreeLevel")) or 0
		if spot and level > 0 and d < VIEW then
			local crown = Where.piece(spot, "FxCrown")
			if not crown then
				crown = Instance.new("Attachment")
				crown.Name, crown.Parent = "FxCrown", spot
			end
			local tier = math.min(TREE_TIERS, 1 + level // 10)
			crown.CFrame = CFrame.new(0, 6 + tier * 4, 0)
			wanted["tree" .. island.Name .. tier] = { parent = crown, effect = "tree", color = TREE_GOLD, scale = 1 + tier * 0.35, distance = d }
		end
		local aura = Cosmetics.byId[island:GetAttribute("Aura") :: any]
		if aura then
			for i = 1, Economy.SLOTS do
				local slot = Where.piece(island, "Slots/Slot" .. i)
				if slot and (slot:GetAttribute("Uid") or "") ~= "" and slot:GetAttribute("Status") == "home" then
					local sd = near(slot.Position, eye, AURA_VIEW)
					if sd then
						wanted["aura" .. island.Name .. i] = { parent = slot, effect = aura.id, color = aura.color, distance = sd }
					end
				end
			end
		end
	end
	for _, player in Players:GetPlayers() do
		ribbon(player)
		local trail, root = Cosmetics.byId[player:GetAttribute("Trail") :: any], Where.root(player)
		local d = root and near(root.Position, eye, VIEW)
		if trail and root and d and not PowerLooks.veiled(player) then
			wanted["trail" .. player.UserId] = { parent = root, effect = trail.id, color = trail.color, distance = d }
		end
	end
	return wanted
end

function Dressing.update()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local wanted = collect(eye)
	local order: { { key: any, distance: number } } = {}
	for key, w in wanted do
		table.insert(order, { key = key, distance = w.distance })
	end
	table.sort(order, function(a: any, b: any)
		return a.distance < b.distance
	end)
	for i = LIMIT[Quality.tier] + 1, #order do
		wanted[order[i].key] = nil
	end
	Dressing.count = 0
	for key, row in table.clone(live) do
		local w = wanted[key]
		if not w or w.parent ~= row.parent or w.effect ~= row.effect then
			row.stop()
			live[key] = nil
		end
	end
	for key, w in wanted do
		Dressing.count += 1
		if not live[key] then
			live[key] = { parent = w.parent, effect = w.effect, stop = Emit.held(w.effect, w.parent, { color = w.color, scale = w.scale }) }
		end
	end
	for island in table.clone(shields) do
		if not island.Parent then
			forgetShield(island)
		end
	end
	for part in Tagged.set("Glow") do
		local light = part:FindFirstChildWhichIsA("Light")
		if light then
			light.Enabled = near(Tagged.position(part), eye, GLOWS[Quality.tier]) ~= nil
		end
	end
end

function Dressing.start()
	Players.PlayerRemoving:Connect(function(player)
		ribbons[player] = nil -- its instances die with the character
	end)
end

return Dressing
