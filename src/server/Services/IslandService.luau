--!strict
-- Owns Workspace.Islands: one clone of the template per island index, assigned to players on join.
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage").Shared
local Cosmetics = require(Shared.Config.Cosmetics)
local Keeper = require(Shared.Config.Keeper)
local Economy = require(Shared.Logic.Economy)
local World = require(Shared.Config.World)

local PlotTheme = require(script.Parent.Parent.PlotTheme)
local Profiles = require(script.Parent.Parent.Profiles)
local Replicator = require(script.Parent.Parent.Replicator)

local IslandService = {}

-- Parts of the template that upgrades bring: folder in the template -> what decides how many are shown.
local GROWS = { "Lands", "Fences", "Alarms" }
local TREE_TIERS = 5
local LEVELS_PER_TIER = 10
local STAND_HEIGHT = 4 -- how far above a pad a character is placed

type Island = {
	index: number,
	model: Model,
	owner: Player?,
	pieces: { [string]: { Instance } }, -- by folder; kept out of the DataModel while locked
	treeTier: number,
	theme: string, -- cosmetic id it is painted with
	decor: { [string]: string }, -- spot -> cosmetic id currently shown
}

local islands: { Island } = {}
local byPlayer: { [Player]: Island } = {}
local connections: { [Player]: RBXScriptConnection } = {}
local slowed: { [Player]: number } = {} -- what they carry makes them this much slower
local warned: { [string]: boolean } = {}

local function part(island: Island, path: string): BasePart?
	local node: Instance? = island.model
	for name in string.gmatch(path, "[^/]+") do
		node = node and node:FindFirstChild(name)
	end
	if node and node:IsA("BasePart") then
		return node
	elseif node and node:IsA("Model") then
		return node.PrimaryPart or node:FindFirstChildWhichIsA("BasePart", true)
	end
	if not warned[path] then
		warned[path] = true
		warn(`[Island] the template has no {path}`)
	end
	return nil
end

function IslandService.index(player: Player): number?
	local island = byPlayer[player]
	return if island then island.index else nil
end

function IslandService.model(player: Player): Model?
	local island = byPlayer[player]
	return if island then island.model else nil
end

function IslandService.slot(player: Player, slot: number): BasePart?
	local island = byPlayer[player]
	return if island then part(island, "Slots/Slot" .. slot) else nil
end

-- Position of a named child of the player's island (Gate, CollectPad...), or its centre.
function IslandService.position(player: Player, path: string): Vector3?
	local island = byPlayer[player]
	if not island then
		return nil
	end
	local p = part(island, path)
	return if p then p.Position else island.model:GetPivot().Position
end

-- Living character position as the server sees it.
function IslandService.characterPosition(player: Player): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local at = if root and humanoid and humanoid.Health > 0 then root.Position else nil
	-- The client moves its character: NaN would pass every "is it too far" check.
	return if at and at.Magnitude < math.huge then at else nil
end

function IslandService.near(player: Player, target: Vector3?, range: number): boolean
	local at = IslandService.characterPosition(player)
	return at ~= nil and target ~= nil and (at - target).Magnitude <= range
end

function IslandService.moveCharacter(player: Player, to: CFrame): boolean
	local character = player.Character
	if not character or not IslandService.characterPosition(player) then
		return false
	end
	character:PivotTo(to + Vector3.new(0, STAND_HEIGHT, 0))
	return true
end

function IslandService.spawnCFrame(player: Player): CFrame?
	local island = byPlayer[player]
	if not island then
		return nil
	end
	local pad = part(island, "SpawnPad")
	return if pad then pad.CFrame else island.model:GetPivot()
end

local function applySpeed(player: Player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local profile = Profiles.get(player)
	if humanoid and profile then
		humanoid.WalkSpeed = StarterPlayer.CharacterWalkSpeed * (slowed[player] or 1) * (1 + Keeper.talent(profile.talents, "swift"))
	end
end

function IslandService.walkSpeed(player: Player, factor: number)
	slowed[player] = if factor ~= 1 then factor else nil
	applySpeed(player)
end

-- Just outside the island, on the side visitors arrive from.
function IslandService.gateCFrame(player: Player): CFrame?
	local island = byPlayer[player]
	if not island then
		return nil
	end
	local origin = island.model:GetPivot()
	local gate = part(island, "Gate")
	local at = if gate then Vector3.new(gate.Position.X, origin.Y, gate.Position.Z) else (origin * CFrame.new(0, 0, -30)).Position
	return CFrame.lookAt(at, origin.Position)
end

local function assets(name: string): Instance?
	local folder = ServerStorage:FindFirstChild("Assets")
	return folder and folder:FindFirstChild(name)
end

local function showTree(island: Island, level: number)
	local tier = math.min(TREE_TIERS, 1 + level // LEVELS_PER_TIER)
	if island.treeTier == tier then
		return
	end
	island.treeTier = tier
	local old = island.model:FindFirstChild("WorldTree")
	if old then
		old:Destroy()
	end
	local source, spot = assets("WorldTree" .. tier), part(island, "TreeSpot")
	if source and spot then
		local tree = source:Clone() :: Model
		tree.Name = "WorldTree"
		tree:PivotTo(spot.CFrame)
		PlotTheme(tree, island.theme)
		tree.Parent = island.model
	end
end

local function showTheme(island: Island, theme: string)
	if island.theme ~= theme then
		island.theme = theme
		PlotTheme(island.model, theme)
		for _, pieces in island.pieces do -- the ones still locked too
			for _, piece in pieces do
				if not piece.Parent then
					PlotTheme(piece, theme)
				end
			end
		end
	end
end

local function showDecor(island: Island, wanted: { [string]: string })
	local folder = island.model:FindFirstChild("Decor")
	local source = assets("Decor")
	for i = 1, Cosmetics.DECOR_SPOTS do
		local key = tostring(i)
		local id = wanted[key] or ""
		if island.decor[key] ~= id then
			island.decor[key] = id
			local old = island.model:FindFirstChild("DecorItem" .. i)
			if old then
				old:Destroy()
			end
			local model = source and id ~= "" and source:FindFirstChild(id)
			local spot = folder and folder:FindFirstChild("Decor" .. i)
			if model and spot then
				local copy = model:Clone() :: Model
				copy.Name = "DecorItem" .. i
				copy:PivotTo((spot :: BasePart).CFrame)
				copy.Parent = island.model
			end
		end
	end
end

-- Shows the first pieces of every growing folder and the pedestals that are open.
local function showPieces(island: Island, land: number, fence: number, alarm: number, rebirths: number)
	local shown = { Lands = land, Fences = fence, Alarms = math.ceil(alarm / 2) }
	for name, pieces in island.pieces do
		local folder = island.model:FindFirstChild(name)
		for i, piece in pieces do
			local open = if name == "Nests" then Economy.slotOpen(i, land, rebirths) else i <= shown[name]
			piece.Parent = if open then folder else nil
		end
	end
end

local function reset(island: Island)
	island.owner = nil
	local model = island.model
	for name, value in { OwnerId = 0, OwnerName = "", ShieldUntil = 0, Kudos = 0, TreeLevel = 0, Land = 0, Rebirths = 0, Theme = "", Aura = "", Arrival = "", Income = 0 } :: { [string]: any } do
		model:SetAttribute(name, value)
	end
	for i = 1, Economy.SLOTS do
		local slot = part(island, "Slots/Slot" .. i)
		if slot then
			for name, value in { Uid = "", Species = "", Level = 0, Mutation = "", Echo = false, Status = "home" } :: { [string]: any } do
				slot:SetAttribute(name, value)
			end
		end
	end
	showPieces(island, 0, 0, 0, 0)
	showTree(island, 0)
	showTheme(island, "")
	showDecor(island, {})
	IslandService.setSign(island.model, "")
end

function IslandService.setSign(model: Model, text: string)
	local sign = model:FindFirstChild("NameSign")
	local label = sign and sign:FindFirstChild("Label", true)
	if label and label:IsA("TextLabel") then
		label.Text = text
	end
end

-- Shows on the island everything that comes from the profile. Runs whenever one of those keys goes out.
function IslandService.refresh(player: Player, profile: any)
	local island = byPlayer[player]
	if not island then
		return
	end
	local cosmetics = profile.cosmetics
	local model = island.model
	model:SetAttribute("TreeLevel", profile.upgrades.tree)
	model:SetAttribute("Land", profile.upgrades.land)
	model:SetAttribute("Rebirths", profile.stats.rebirths)
	model:SetAttribute("Kudos", profile.stats.kudosReceived)
	model:SetAttribute("ShieldUntil", profile.shield["until"])
	model:SetAttribute("Theme", cosmetics.theme or "")
	model:SetAttribute("Aura", cosmetics.aura or "")
	model:SetAttribute("Arrival", cosmetics.arrival or "")
	showPieces(island, profile.upgrades.land, profile.upgrades.fence, profile.upgrades.alarm, profile.stats.rebirths)
	showTree(island, profile.upgrades.tree)
	showTheme(island, cosmetics.theme or "")
	showDecor(island, cosmetics.decor or {})
end

local function sendHome(player: Player)
	-- The engine places the character on a SpawnLocation around CharacterAdded; run after it.
	task.defer(function()
		local character = player.Character
		local to = IslandService.spawnCFrame(player)
		if to and character and character:WaitForChild("HumanoidRootPart", 5) then
			IslandService.moveCharacter(player, to)
			applySpeed(player)
		end
	end)
end

-- Services load alphabetically and CreatureService needs the island first, so this may run twice.
function IslandService.onLoad(player: Player, profile: any)
	if byPlayer[player] then
		return
	end
	local free: Island?
	for _, island in islands do
		local owner = island.owner
		if owner and not owner.Parent then
			IslandService.onLeave(owner) -- kicked with a lost session: onLeave never ran for them
		end
		if not island.owner then
			free = island
			break
		end
	end
	if not free then
		warn(`[Island] no free island for {player.Name}; set the server size to {World.ISLANDS}`)
		return
	end
	free.owner = player
	byPlayer[player] = free
	free.model:SetAttribute("OwnerId", player.UserId)
	free.model:SetAttribute("OwnerName", player.DisplayName)
	IslandService.setSign(free.model, player.DisplayName)
	player:SetAttribute("Island", free.index)
	IslandService.refresh(player, profile)
	connections[player] = player.CharacterAdded:Connect(function()
		sendHome(player)
	end)
	if player.Character then
		sendHome(player)
	end
end

function IslandService.onLeave(player: Player)
	local connection = connections[player]
	if connection then
		connection:Disconnect()
		connections[player] = nil
	end
	local island = byPlayer[player]
	byPlayer[player], slowed[player] = nil, nil
	if island then
		reset(island)
	end
end

function IslandService.init()
	for _, key in { "upgrades", "cosmetics", "shield", "stats" } do
		Replicator.observe(key, IslandService.refresh)
	end
	Replicator.observe("talents", applySpeed)
	local template = assets("IslandTemplate") :: Model?
	if not template then
		warn("[Island] ServerStorage.Assets.IslandTemplate is missing: players will have no island")
	end
	local folder = Instance.new("Folder")
	folder.Name = "Islands"
	for i = 1, World.ISLANDS do
		local model = if template then template:Clone() else Instance.new("Model")
		model.Name = "Island" .. i
		model:PivotTo(World.islandCFrame(i))
		local island: Island = { index = i, model = model, pieces = {}, treeTier = 0, theme = "", decor = {} }
		for _, name in { "Nests", table.unpack(GROWS) } do
			local source, pieces = model:FindFirstChild(name), {}
			for n = 1, if source then #source:GetChildren() else 0 do
				pieces[n] = (source :: Instance):FindFirstChild(string.sub(name, 1, -2) .. n) :: Instance
			end
			island.pieces[name] = pieces
		end
		model.Parent = folder
		islands[i] = island
		reset(island)
	end
	folder.Parent = Workspace
end

return IslandService
