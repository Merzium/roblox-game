--!strict
-- The sculpted models made in Blender (build/blender), ready to clone. Client only. Three sources, best first:
--   1. ReplicatedStorage.Assets.ImportedMeshes: MeshParts "<Model>__<piece>" brought in by hand from assets/blender/*.glb
--   2. the mesh data in ReplicatedStorage.Assets.Meshes, rebuilt here with EditableMesh, frozen and released: nothing to upload
--   3. nil: the caller keeps the model made of Parts. Happens while a mesh is on its way and where Roblox does not allow meshes
--      (Game Settings > Security > Allow Mesh / Image APIs).
-- A template is a Model: PrimaryPart Root + one MeshPart per piece with the attributes Limb, Role and MinStage of a creature part.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

type Piece = {
	limb: string, role: string, stage: number, color: string, neon: boolean, alpha: number, name: string,
	pos: { number }, size: { number }, data: string,
}
export type Solid = { size: { number }, pos: { number }, rot: { number } }
export type Data = {
	name: string, float: number?, pivots: { [string]: { number } }, moves: { [string]: string }, base: { [string]: string },
	solid: { Solid }, box: { { number } }, tris: number, extra: any, pieces: { Piece },
}

local MeshLibrary = {
	-- false once Roblox refused to build one: nobody asks again
	available = true,
}

local FACES_PER_FRAME = 500
local templates: { [string]: Model } = {}
local waiting: { [string]: boolean } = {}
local queue: { string } = {}
local running = false
local spent = 0 -- triangles built since the last pause
local listeners: { (string) -> () } = {}

---------------------------------------------------------------- reading the data
local DIGIT: { [number]: number } = {}
for i = 1, 64 do
	DIGIT[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i)] = i - 1
end

local function decode(text: string): buffer
	local source = buffer.fromstring(text)
	local length = #text
	local tail = if string.sub(text, -2) == "==" then 2 elseif string.sub(text, -1) == "=" then 1 else 0
	local out = buffer.create(length // 4 * 3 - tail)
	local at, size = 0, buffer.len(out)
	for i = 0, length - 4, 4 do
		local word = bit32.bor(
			bit32.lshift(DIGIT[buffer.readu8(source, i)], 18),
			bit32.lshift(DIGIT[buffer.readu8(source, i + 1)], 12),
			bit32.lshift(DIGIT[buffer.readu8(source, i + 2)] or 0, 6),
			DIGIT[buffer.readu8(source, i + 3)] or 0
		)
		for shift = 16, 0, -8 do
			if at < size then
				buffer.writeu8(out, at, bit32.band(bit32.rshift(word, shift), 255))
				at += 1
			end
		end
	end
	return out
end

local function vector(v: { number }): Vector3
	return Vector3.new(v[1], v[2], v[3])
end

local function dataOf(name: string): Data?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Meshes")
	local module = folder and folder:FindFirstChild(name)
	return if module then (require :: any)(module) else nil
end
MeshLibrary.data = dataOf

---------------------------------------------------------------- building
-- Layout written by forge.py: u16 vertices, u16 triangles, vertices (3 x u16 inside the box), colours (3 x u8), triangles (3 x u16).
local function fill(mesh: EditableMesh, piece: Piece)
	local data = decode(piece.data)
	local vertices, faces = buffer.readu16(data, 0), buffer.readu16(data, 2)
	local size = vector(piece.size)
	local ids: { number }, colors: { number }, known: { [number]: number } = {}, {}, {}
	local at = 4
	for i = 1, vertices do
		local share = Vector3.new(buffer.readu16(data, at), buffer.readu16(data, at + 2), buffer.readu16(data, at + 4)) / 65535
		ids[i] = mesh:AddVertex((share - Vector3.one / 2) * size)
		at += 6
	end
	for i = 1, vertices do
		local r, g, b = buffer.readu8(data, at), buffer.readu8(data, at + 1), buffer.readu8(data, at + 2)
		local key = r * 65536 + g * 256 + b
		known[key] = known[key] or mesh:AddColor(Color3.fromRGB(r, g, b), 1)
		colors[i] = known[key]
		at += 3
	end
	for i = 1, faces do
		local a, b, c = buffer.readu16(data, at) + 1, buffer.readu16(data, at + 2) + 1, buffer.readu16(data, at + 4) + 1
		local face = mesh:AddTriangle(ids[a], ids[b], ids[c])
		mesh:SetFaceColors(face, { colors[a], colors[b], colors[c] })
		at += 6
		spent += 1
		if spent >= FACES_PER_FRAME then
			spent = 0
			task.wait()
		end
	end
end

local OPTIONS = { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }

local function meshPart(piece: Piece): MeshPart
	local mesh = assert(AssetService:CreateEditableMesh(), "no memory left for meshes")
	fill(mesh, piece)
	local content = Content.fromObject(mesh)
	-- frozen content costs far less memory than an editable mesh; keep the editable one only if freezing fails
	local ok, part = pcall(function()
		local _, frozen = AssetService:CreateDataModelContentAsync(content)
		return AssetService:CreateMeshPartAsync(frozen, OPTIONS)
	end)
	if ok then
		mesh:Destroy()
		return part
	end
	return AssetService:CreateMeshPartAsync(content, OPTIONS)
end

local function dress(part: BasePart, piece: Piece, cf: CFrame)
	part.Name = piece.name
	part.Size, part.CFrame = vector(piece.size), cf
	part.Color = Color3.fromHex(piece.color)
	part.Material = if piece.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Transparency = piece.alpha
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = true, false, false, false, true
	part.CastShadow = not piece.neon and piece.alpha < 0.3 and piece.role ~= "Eye"
	part:SetAttribute("Limb", piece.limb)
	part:SetAttribute("Role", piece.role)
	part:SetAttribute("MinStage", piece.stage)
end

local function make(name: string): Model?
	local data = dataOf(name)
	if not data then
		return nil
	end
	local imported = ReplicatedStorage.Assets:FindFirstChild("ImportedMeshes")
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name, root.Size, root.Transparency = "Root", Vector3.new(0.2, 0.2, 0.2), 1
	root.Anchored, root.CanCollide, root.CanQuery, root.CanTouch, root.CastShadow = true, false, false, false, false
	root.Parent = model
	model.PrimaryPart = root
	for i, piece in data.pieces do
		local own = imported and imported:FindFirstChild(`{name}__{i}`, true)
		local at = CFrame.new(vector(piece.pos))
		if own and own:IsA("MeshPart") then
			local copy = own:Clone()
			dress(copy, piece, at * CFrame.Angles(0, math.pi, 0)) -- the Studio importer turns glTF meshes round
			copy.Parent = model
		else
			local part = meshPart(piece)
			dress(part, piece, at)
			part.Parent = model
		end
	end
	for limb, pivot in data.pivots do
		model:SetAttribute("Pivot_" .. limb, vector(pivot))
	end
	for limb, move in data.moves do
		model:SetAttribute("Move_" .. limb, move)
	end
	for role, color in data.base do
		model:SetAttribute("Base_" .. role, Color3.fromHex(color))
	end
	model:SetAttribute("Float", data.float)
	return model
end

local function work()
	while MeshLibrary.available and #queue > 0 do
		local name = table.remove(queue, 1) :: string
		local ok, result = pcall(make, name)
		waiting[name] = nil
		if not ok then
			MeshLibrary.available = false
			warn(`[Meshes] not available here, keeping the Part models ({name}: {result})`)
		elseif result then
			templates[name] = result
			for _, fn in listeners do
				task.spawn(fn, name)
			end
		end
	end
	running = false
end

---------------------------------------------------------------- public
-- The finished template (never parent it: clone it), or nil. The first call for a name starts building it.
function MeshLibrary.template(name: string, urgent: boolean?): Model?
	local done = templates[name]
	if done or not MeshLibrary.available then
		return done
	end
	if not waiting[name] and dataOf(name) then
		waiting[name] = true
		table.insert(queue, if urgent then 1 else #queue + 1, name)
		if not running then
			running = true
			task.defer(work)
		end
	end
	return nil
end

-- fn(name) every time a template is finished.
function MeshLibrary.onReady(fn: (string) -> ())
	table.insert(listeners, fn)
end

-- A copy standing at `cf`, `scale` times its size; nil when there is no template (yet).
function MeshLibrary.place(name: string, cf: CFrame, scale: number?, parent: Instance?): Model?
	local source = MeshLibrary.template(name)
	if not source then
		return nil
	end
	local model, k = source:Clone(), scale or 1
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local rest = part.CFrame
			part.Size *= k
			part.CFrame = cf * (rest.Rotation + rest.Position * k)
		end
	end
	model.Parent = parent
	return model
end

return MeshLibrary
