--!strict
-- Repaints a sanctuary with a theme (Config/Cosmetics, kind "theme"). Each part keeps its own light and shade: only the
-- colour family changes. Roles: glow = neon, leaf and roof by name, ground = greens, stone = violet greys.
local Shared = game:GetService("ReplicatedStorage").Shared
local Cosmetics = require(Shared.Config.Cosmetics)
local ThemeTint = require(Shared.Visual.ThemeTint)

local LEAF = { Leaf = true, Leaves = true, LeafTip = true, Bud = true, Blossom = true }
local ROOF = { Roof = true, Spire = true, PierTip = true, HoodTip = true }
local SKIP = { Shield = true, Decor = true, NameSign = true, UpgradeBoard = true, KudosBox = true, KudosPost = true }
local original: { [BasePart]: Color3 } = setmetatable({}, { __mode = "k" }) :: any

local function roleOf(part: BasePart, color: Color3): string?
	if part.Material == Enum.Material.Neon then
		return "glow"
	elseif LEAF[part.Name] then
		return "leaf"
	elseif ROOF[part.Name] then
		return "roof"
	end
	local h, s = color:ToHSV()
	if s > 0.2 and h > 0.36 and h < 0.52 then
		return "ground"
	elseif s > 0.15 and s < 0.5 and h > 0.68 and h < 0.88 then
		return "stone"
	end
	return nil
end

-- id "" = the colours it was built with.
return function(root: Instance, id: string)
	local theme = Cosmetics.byId[id]
	local palette = theme and theme.palette
	local function walk(node: Instance)
		if SKIP[node.Name] or string.sub(node.Name, 1, 9) == "DecorItem" then
			return
		end
		if node:IsA("BasePart") and node.Transparency < 1 then
			local base = original[node] or node.Color
			original[node] = base
			local role = palette and roleOf(node, base)
			if palette and role then
				node.Color = ThemeTint(base, palette :: any, role)
			else
				node.Color = base
			end
		end
		for _, child in node:GetChildren() do
			walk(child)
		end
	end
	walk(root)
end
