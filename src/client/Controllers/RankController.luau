--!strict
-- What the level of a player looks like: the pieces of light that float behind them (meshes Rank2..7, attribute Rank) and
-- the burst everybody sees when somebody grows. One loop for all, asleep while nobody around has a rank to show.
local Players = game:GetService("Players")

local Client = script.Parent.Parent
local Anim = require(Client.Fx.Anim)
local Audio = require(Client.Controllers.AudioController)
local Camera = require(Client.Fx.Camera)
local Emit = require(Client.Fx.Emit)
local Figure = require(Client.Fx.Figure)
local PowerLooks = require(Client.Fx.PowerLooks)
local Quality = require(Client.Fx.Quality)
local Remote = require(Client.Remote)
local Tint = require(Client.Fx.Tint)
local Where = require(Client.Fx.Where)

local RankController = { count = 0 }
local SCAN, VIEW = 0.3, { 60, 110, 160 } -- studs, by tier
local FIRST_PERSON = 2.5 -- studs from the camera to my own head
local BACK = CFrame.new(0, 0.2, 0.55)
local GOLD = Color3.fromRGB(255, 220, 120)

type Look = { rank: number, figure: Figure.Figure, at: CFrame, root: BasePart }
local looks: { [Player]: Look } = {}
local stopLoop: (() -> ())?

local function frame(t: number, dt: number)
	for player, look in looks do
		local root = look.root
		if root.Parent and look.figure.shown then
			-- it trails a little behind the turns of the body and opens with speed
			local goal = root.CFrame * BACK
			look.at = (if (goal.Position - look.at.Position).Magnitude > 12 then goal else look.at:Lerp(goal, math.min(1, dt * 16))).Rotation + goal.Position
			local speed = math.min(root.AssemblyLinearVelocity.Magnitude / 24, 1)
			look.figure:pose(look.at, t + player.UserId % 7, nil, nil, 0.8 + speed * 0.7)
		end
	end
end

local function forget(player: Player)
	local look = looks[player]
	if look then
		looks[player] = nil
		look.figure:destroy()
	end
end

local function scan()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	RankController.count = 0
	for _, player in Players:GetPlayers() do
		local rank, root = math.min(tonumber(player:GetAttribute("Rank")) or 1, 7), Where.root(player)
		local distance = if root then (root.Position - eye).Magnitude else math.huge
		local look = looks[player]
		if look and (rank ~= look.rank or root ~= look.root or distance > VIEW[Quality.tier]) then
			forget(player)
			look = nil :: any
		end
		if not look and root and rank > 1 and distance < VIEW[Quality.tier] - 5 then
			look = { rank = rank, figure = Figure.new("Rank" .. rank), at = root.CFrame * BACK, root = root }
			looks[player] = look
		end
		local now = looks[player]
		if now then
			RankController.count += 1
			local head = root :: BasePart
			now.figure:show(not PowerLooks.veiled(player) and not (player == Players.LocalPlayer and (head.Position + Vector3.new(0, 1.5, 0) - eye).Magnitude < FIRST_PERSON))
		end
	end
	if RankController.count > 0 and not stopLoop then
		stopLoop = Anim.loop(frame)
	elseif RankController.count == 0 and stopLoop then
		stopLoop()
		stopLoop = nil
	end
end

local CUES: { [string]: (any) -> () } = {
	-- mine: the words are the interface's
	KeeperLevel = function(p)
		Audio.play(if p.rankUp then "rank" elseif p.powers and #p.powers > 0 then "power" else "level")
		Camera.punch(-7, 0.5)
		if p.rankUp then
			Camera.shake(1.2, 0.6)
		end
	end,
	KeeperUp = function(p)
		local player: any = if typeof(p.player) == "Instance" then p.player elseif type(p.player) == "number" then Players:GetPlayerByUserId(p.player) else nil
		local root, camera = Where.root(player), workspace.CurrentCamera
		if player and root and camera and (root.Position - camera.CFrame.Position).Magnitude < 200 then
			Emit.play("keeperUp", CFrame.new(root.Position), { color = if (player:GetAttribute("Rank") or 1) >= 6 then GOLD else Tint(player), follow = root })
			if player ~= Players.LocalPlayer then
				Audio.play("level", { at = root.Position, volume = 0.6 })
			end
		end
	end,
}

function RankController.start()
	Anim.every(SCAN, scan)
	Players.PlayerRemoving:Connect(forget)
	Remote.on("Fx", function(name: string, payload: any)
		local cue = CUES[name]
		if cue then
			cue(payload)
		end
	end)
end

return RankController
