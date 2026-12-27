--!strict
-- The keeper's emblem: a disc in the colour of the rank with the level inside, and one shard of light around it per rank won,
-- the same shards that float around the character.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Keeper = require(ReplicatedStorage.Shared.Config.Keeper)
local Kit = require(script.Parent.Parent.Kit)
local Theme = require(script.Parent.Parent.Theme)
local rgb = Color3.fromRGB

export type Emblem = { root: Frame, disc: Frame, shards: { Frame }, set: (level: number) -> () }
local Emblem = {}
Emblem.COLOR = { rgb(126, 116, 158), rgb(72, 176, 120), rgb(48, 164, 206), rgb(92, 104, 236), rgb(160, 84, 236), rgb(236, 76, 128), rgb(255, 176, 40) }

-- text = something else than the level inside
function Emblem.new(parent: Instance?, size: number, props: { [string]: any }): Emblem
	props.Size = UDim2.fromOffset(size, size)
	local root = Kit.group(parent, props)
	local shards: { Frame } = {}
	local function shard(i: number)
		local a = math.rad(-90 + (i - #Keeper.RANKS / 2) * 38)
		shards[i] = Kit.box(root, { Name = "Shard", BackgroundColor3 = Theme.gold, Rotation = 45, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + math.cos(a) * 0.49, 0.54 + math.sin(a) * 0.49), Size = UDim2.fromScale(0.17, 0.17), radius = 2, line = math.max(2, size / 30) })
	end
	local disc = Kit.box(root, { Name = "Disc", ZIndex = 2, BackgroundColor3 = Theme.white, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromScale(0.8, 0.8), radius = size, line = math.max(3, size / 22) })
	local paint = Kit.new("UIGradient", { Rotation = 90 }, disc)
	Kit.stroke(Kit.box(disc, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -size / 9, 1, -size / 9), radius = size }), math.max(1.5, size / 36), Theme.gold)
	local px = math.floor(size * 0.42)
	local label = Kit.text(disc, "", px, { Name = "Level", ZIndex = 3, outlined = true, center = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.9, 0, 0, px) })
	return {
		root = root,
		disc = disc,
		shards = shards,
		set = function(level: number)
			local rank = Keeper.rank(level)
			local color = Emblem.COLOR[rank]
			paint.Color = ColorSequence.new(color:Lerp(Theme.white, 0.2), color:Lerp(Theme.ink, 0.38))
			label.Text = tostring(level)
			for i = #shards + 1, rank - 1 do -- a rank is never lost
				shard(i)
			end
		end,
	}
end

return Emblem
