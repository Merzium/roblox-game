--!strict
-- The entities that have to be won first (Config/Tempers). DropController knows them; here the ones around me get their
-- challenge drawn (Fx/Tempers/*) and the interface is told which one I am at. The server decides everything.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Economy = require(ReplicatedStorage.Shared.Logic.Economy)
local Tempers = require(ReplicatedStorage.Shared.Config.Tempers)

local Client = script.Parent.Parent
local Anim = require(Client.Fx.Anim)
local Audio = require(Client.Controllers.AudioController)
local Camera = require(Client.Fx.Camera)
local Creatures = require(Client.Controllers.CreatureController) :: any
local DropController = require(Client.Controllers.DropController)
local Emit = require(Client.Fx.Emit)
local Quality = require(Client.Fx.Quality)
local Remote = require(Client.Remote)
local UI = require(Client.UI) :: any
local Vignette = require(Client.Fx.Vignette)
local Where = require(Client.Fx.Where)

local LOOKS: { [string]: (any) -> any } = {
	restless = require(Client.Fx.Tempers.Restless),
	sealed = require(Client.Fx.Tempers.Sealed),
	watching = require(Client.Fx.Tempers.Watching),
	prize = require(Client.Fx.Tempers.Prize),
}

local TemperController = { count = 0 }
local SCAN = 0.1
local VIEW, LEAVE, MOST = 75, 90, { 3, 6, 10 } -- studs to appear and to go; at once, by tier
local TALK = 40 -- from here the interface says what to do
local SETTLE = 0.6 -- seconds a jump takes before the look follows
local RED = Color3.fromRGB(255, 48, 66)

type Near = { d: DropController.Drop, distance: number, kind: string }
type Look = { frame: (number, number, number) -> (), stop: () -> () }
local live: { [string]: { kind: string, at: Vector3, look: Look } } = {}
local movedAt: { [string]: number } = {}
local stopLoop: (() -> ())?
local told = ""

local function kindOf(d: DropController.Drop): string?
	if d.temper == "" then
		return nil
	elseif d.won ~= 0 then
		-- free again for everybody: it is an ordinary one
		return if d.wonUntil > workspace:GetServerTimeNow() then "prize" else nil
	end
	return d.temper
end

local function drop(id: string)
	local row = live[id]
	if row then
		live[id] = nil
		row.look.stop()
		DropController.quiet(id, false)
	end
end

local function frame(t: number, dt: number)
	local now = workspace:GetServerTimeNow()
	for _, row in live do
		row.look.frame(now, t, dt)
	end
end

-- The banner. Told only when something it shows has changed.
local function tell(d: DropController.Drop?)
	local mine = d ~= nil and d.won == Players.LocalPlayer.UserId
	local key = if d then `{d.id}|{d.hops}|{d.lit}|{d.sealEnd}|{mine}` else ""
	if key == told then
		return
	end
	told = key
	if not d then
		UI.challenge(nil)
		return
	end
	local restless, sealed = d.temper == "restless", d.temper == "sealed"
	local hops = Tempers.restless.hops[d.tier]
	local lit = 0
	for i = 1, d.stones do
		lit += if bit32.btest(d.lit, bit32.lshift(1, i - 1)) then 1 else 0
	end
	UI.challenge({
		temper = d.temper, species = d.species, mutation = d.mutation, tier = d.tier, won = mine,
		total = if restless then hops elseif sealed then d.stones else nil,
		done = if restless then hops - d.hops elseif sealed then lit else nil,
		lit = if sealed then d.lit else nil,
		ends = if sealed then d.sealEnd else nil,
		phase = if d.temper == "watching" then d.phase else nil,
	})
end

function TemperController.scan()
	local from, near = Where.position(), {} :: { Near }
	if from then
		for id, d in DropController.all() do
			local distance = (d.position - from).Magnitude
			if d.temper ~= "" and distance < LEAVE and (distance < VIEW or live[id]) then
				DropController.refresh(id)
				local kind = kindOf(d)
				if kind and (DropController.open(d) or kind == "prize") then
					table.insert(near, { d = d, distance = distance, kind = kind })
				end
			end
		end
		table.sort(near, function(a: Near, b: Near)
			return a.distance < b.distance
		end)
	end
	local keep: { [string]: boolean }, talk = {}, nil :: DropController.Drop?
	for i, row in near do
		local d, id = row.d, row.d.id
		if i > MOST[Quality.tier] then
			break
		end
		keep[id] = true
		local old = live[id]
		if old and (old.kind ~= row.kind or (old.at ~= d.position and row.kind ~= "restless")) then
			movedAt[id] = if old.at ~= d.position then os.clock() else nil
			drop(id)
			old = nil :: any
		end
		if not old and os.clock() - (movedAt[id] or -math.huge) > SETTLE then
			movedAt[id] = nil
			live[id] = { kind = row.kind, at = d.position, look = LOOKS[row.kind](d) }
		end
		if live[id] then
			DropController.quiet(id, row.kind ~= "prize") -- marks may have been drawn again since
		end
		local mine = d.won == Players.LocalPlayer.UserId
		if not talk and row.distance < TALK and (d.won == 0 or mine) then
			talk = d
		end
	end
	TemperController.count = 0
	for id in table.clone(live) do
		if keep[id] then
			TemperController.count += 1
		else
			drop(id)
		end
	end
	for id in table.clone(movedAt) do
		if not keep[id] then
			movedAt[id] = nil
		end
	end
	if TemperController.count > 0 and not stopLoop then
		stopLoop = Anim.loop(frame)
	elseif TemperController.count == 0 and stopLoop then
		stopLoop()
		stopLoop = nil
	end
	tell(talk)
end

local CUES: { [string]: (any) -> () } = {
	Won = function(p)
		local rarity = Economy.rarityOf(p.species)
		Emit.play("won", CFrame.new(p.position + Vector3.new(0, 2, 0)), { color = rarity.color, scale = 0.85 + 0.06 * rarity.order })
		Audio.play("won")
		Camera.punch(-6, 0.35)
		Creatures.playDrop(p.id, "happy")
	end,
	-- its eye caught somebody: only those it could see feel it
	Seen = function(p)
		local from = Where.position()
		if from and (from - p.position).Magnitude < Tempers.watching.sees + 4 then
			Vignette.flash(RED, 0.8, 0.75)
			Audio.play("seen")
			Camera.shake(0.8, 0.35)
		end
	end,
}

function TemperController.start()
	Anim.every(SCAN, TemperController.scan)
	Remote.on("Fx", function(name: string, payload: any)
		if name == "Hop" or name == "Seen" or name == "Won" or name == "Seal" or name == "SealLost" then
			DropController.refresh(payload.id)
			local cue = CUES[name]
			if cue then
				cue(payload)
			end
		end
	end)
end

return TemperController
