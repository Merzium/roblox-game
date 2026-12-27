--!strict
-- What is under or in front of a point. Characters and effects never count.
local Players = game:GetService("Players")

local Ground = {}
local params: RaycastParams = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true

local function cast(from: Vector3, way: Vector3): RaycastResult?
	local characters = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(characters, player.Character)
		end
	end
	params.FilterDescendantsInstances = characters
	return workspace:Raycast(from, way, params)
end

-- Floor from `up` studs over the point down to `down` studs under it.
function Ground.below(at: Vector3, up: number, down: number): (Vector3?, BasePart?)
	local hit = cast(at + Vector3.new(0, up, 0), Vector3.new(0, -up - down, 0))
	if hit then
		return hit.Position, hit.Instance :: BasePart
	end
	return nil, nil
end

-- The same point standing on the floor; where it was when there is none near.
function Ground.snap(at: Vector3): Vector3
	local floor = Ground.below(at, 5, 8)
	return floor or at
end

-- Free studs along `way` (a unit vector), up to `reach`. Looks at knee, chest and shoulders so that neither a low wall nor a
-- branch lets a dash through.
function Ground.free(at: Vector3, way: Vector3, reach: number): number
	local side = way:Cross(Vector3.yAxis)
	local free = reach
	for _, from in { at, at + Vector3.new(0, -1.6, 0), at + side * 0.9, at - side * 0.9 } do
		local hit = cast(from, way * (reach + 2))
		if hit and hit.Normal.Y < 0.6 then -- a slope is no wall
			free = math.min(free, (hit.Position - from).Magnitude - 2)
		end
	end
	return math.max(free, 0)
end

return Ground
