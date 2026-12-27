--!strict
-- What a power looks like on any character, mine or not: afterimages, a push of air, wings of light, thin air.
local Players = game:GetService("Players")

local Fx = script.Parent
local Anim = require(Fx.Anim)
local Audio = require(Fx.Parent.Controllers.AudioController)
local Emit = require(Fx.Emit)
local Quality = require(Fx.Quality)
local Textures = require(Fx.Textures)
local Tint = require(Fx.Tint)
local Where = require(Fx.Where)

local PowerLooks = {}
local GHOSTS, GHOST_EVERY, GHOST_LIFE = { 2, 3, 4 }, 0.06, 0.38 -- by tier
local SMEAR = 0.45 -- how much a ghost is drawn out along the way
local FEATHERS = { 1, 3, 3 } -- on each side, by tier
local OTHERS_GLIDE = 8 -- seconds at most: nobody tells us when they land
local MINE, THEIRS = 0.55, 0.94 -- how clear a veiled character is
local VEIL = Color3.fromRGB(176, 150, 255)

local wings: { [Player]: () -> () } = {}
local veils: { [Player]: { stop: () -> (), cancel: () -> () } } = {}
local SKIP = { HumanoidRootPart = true }

-- The parts of a character that are seen.
local function body(character: Model): { BasePart }
	local out = {}
	for _, p in character:GetDescendants() do
		if p:IsA("BasePart") and not SKIP[p.Name] and p.Transparency < 1 then
			table.insert(out, p)
		end
	end
	return out
end

---------------------------------------------------------------- dash
local function ghost(character: Model, center: Vector3, way: Vector3, color: Color3)
	local parts = {}
	for i, p in body(character) do
		if Quality.tier == 1 and i > 8 then
			break
		end
		local copy: any = p:Clone()
		copy:ClearAllChildren()
		copy.Name, copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.CastShadow = "Ghost", true, false, false, false, false
		copy.Material, copy.Color, copy.Transparency = Enum.Material.Neon, color, 0.45
		if copy:IsA("MeshPart") then
			copy.TextureID = ""
		end
		local off = p.Position - center
		copy.CFrame = p.CFrame + way * off:Dot(way) * SMEAR -- drawn out along the way
		copy.Parent = Emit.root()
		table.insert(parts, copy)
	end
	Anim.run(GHOST_LIFE, function(u)
		for _, p in parts do
			p.Transparency = 0.45 + 0.55 * u
		end
	end, function()
		for _, p in parts do
			p:Destroy()
		end
	end)
end

function PowerLooks.dash(player: Player, direction: Vector3?)
	local character, root = player.Character, Where.root(player)
	if not character or not root then
		return
	end
	local flat = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local way = direction or (if flat.Magnitude > 1 then flat.Unit else root.CFrame.LookVector)
	local color = Tint(player)
	-- emitters shoot along their Y axis: backwards, away from where they go
	local back = CFrame.lookAt(root.Position, root.Position + way) * CFrame.Angles(math.rad(90), 0, 0)
	Emit.play("dash", back, { color = color })
	Audio.play("dash", { at = if player == Players.LocalPlayer then nil else root.Position })
	for i = 1, GHOSTS[Quality.tier] do
		task.delay((i - 1) * GHOST_EVERY, function()
			if root.Parent then
				ghost(character, root.Position, way, color)
			end
		end)
	end
end

function PowerLooks.leap(player: Player)
	local root = Where.root(player)
	if root then
		Emit.play("leap", CFrame.new(root.Position - Vector3.new(0, 2.8, 0)), { color = Tint(player) })
		Audio.play("leap", { at = if player == Players.LocalPlayer then nil else root.Position })
	end
end

---------------------------------------------------------------- glide
-- Feathers made of light: beams from the shoulders to tips that open and beat slowly.
function PowerLooks.spread(player: Player)
	local root = Where.root(player)
	if wings[player] or not root then
		return
	end
	local color = Tint(player)
	local feathers: { { a: Attachment, b: Attachment, beam: Beam, side: number, i: number } } = {}
	for side = -1, 1, 2 do
		for i = 1, FEATHERS[Quality.tier] do
			local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = a, b
			beam.CurveSize0, beam.CurveSize1, beam.Segments, beam.FaceCamera = 2, 1, 10, true
			beam.Texture, beam.TextureMode = Textures.glow, Enum.TextureMode.Stretch
			beam.LightEmission, beam.LightInfluence, beam.Brightness = 0.8, 0, 3
			beam.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
			beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.7, 0.35), NumberSequenceKeypoint.new(1, 1) })
			beam.Width0, beam.Width1 = 0.8, 2.6 - i * 0.4
			a.Parent, b.Parent, beam.Parent = root, root, a
			table.insert(feathers, { a = a, b = b, beam = beam, side = side, i = i })
		end
	end
	local function set(open: number, t: number)
		local beat = math.sin(t * 3.2) * 0.12
		for _, f in feathers do
			local lift = math.rad(34 - f.i * 24) + beat
			local long = (6.4 - f.i * 0.9) * open
			f.a.CFrame = CFrame.new(f.side * 0.5, 0.7, 0.6) * CFrame.Angles(0, if f.side > 0 then 0 else math.pi, math.rad(50))
			f.b.CFrame = CFrame.new(f.side * (0.5 + math.cos(lift) * long), 0.7 + math.sin(lift) * long, 1.2 + f.i * 0.3) * CFrame.Angles(0, if f.side > 0 then 0 else math.pi, 0)
		end
	end
	local began = os.clock()
	local cancel: () -> ()
	cancel = Anim.loop(function(t)
		if not root.Parent or (player ~= Players.LocalPlayer and (os.clock() - began > OTHERS_GLIDE or (t > 0.4 and root.AssemblyLinearVelocity.Y > -2))) then
			PowerLooks.fold(player)
			return
		end
		set(math.min(1, Anim.back(math.min(1, t / 0.3))), t)
	end)
	set(0, 0)
	wings[player] = function()
		cancel()
		Anim.run(0.2, function(u)
			set(1 - u, 0)
		end, function()
			for _, f in feathers do
				f.beam:Destroy()
				f.a:Destroy()
				f.b:Destroy()
			end
		end)
	end
end

function PowerLooks.fold(player: Player)
	local stop = wings[player]
	if stop then
		wings[player] = nil
		stop()
	end
end

---------------------------------------------------------------- veil
function PowerLooks.veiled(player: Player): boolean
	return veils[player] ~= nil
end

local function dissolve(player: Player, character: Model)
	local own, root = player == Players.LocalPlayer, Where.root(player)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local clear, seen: { any }, listed = if own then MINE else THEIRS, {}, 0
	local names = if humanoid then humanoid.DisplayDistanceType else nil
	if humanoid and not own then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	if root then
		Emit.play("veil", CFrame.new(root.Position), { color = VEIL })
		Audio.play("veil", { at = if own then nil else root.Position })
	end
	local stopStars = if own and root then Emit.held("veiled", root, { color = VEIL }) else nil
	local function set(value: number)
		for _, p in seen do
			p.LocalTransparencyModifier = value
		end
	end
	local cancel = Anim.loop(function(t, dt)
		listed -= dt
		if listed <= 0 then -- what they carry or wear may change
			listed = 0.5
			table.clear(seen)
			for _, p in character:GetDescendants() do
				if p:IsA("BasePart") or p:IsA("Decal") then
					table.insert(seen, p)
				end
			end
		end
		set(math.min(1, t * 4) * (clear + (if own then 0.08 * math.sin(t * 5) else 0)))
	end)
	veils[player] = {
		cancel = cancel,
		stop = function()
			cancel()
			set(0)
			if stopStars then
				stopStars()
			end
			if humanoid and names and not own then
				humanoid.DisplayDistanceType = names
			end
			if root and root.Parent then
				Emit.play("veil", CFrame.new(root.Position), { color = VEIL })
			end
		end,
	}
end

-- Looks at everybody's Veil attribute, a few times a second.
function PowerLooks.update()
	local now = workspace:GetServerTimeNow()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local on = character ~= nil and (tonumber(player:GetAttribute("Veil")) or 0) > now
		local row = veils[player]
		if on and not row then
			dissolve(player, character :: Model)
		elseif row and not on then
			veils[player] = nil
			row.stop()
		end
	end
end

function PowerLooks.forget(player: Player)
	PowerLooks.fold(player)
	local row = veils[player]
	if row then
		veils[player] = nil
		row.cancel()
	end
end

-- Another player used one.
function PowerLooks.play(player: Player, id: string)
	local root, eye = Where.root(player), workspace.CurrentCamera
	if not root or not eye or (root.Position - eye.CFrame.Position).Magnitude > 160 then
		return
	elseif id == "dash" then
		PowerLooks.dash(player)
	elseif id == "leap" then
		PowerLooks.leap(player)
	elseif id == "glide" then
		PowerLooks.spread(player)
	elseif id == "sense" then
		Emit.play("sense", CFrame.new(root.Position), { color = Tint(player), scale = 0.3 })
	end
end

return PowerLooks
