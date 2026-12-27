--!strict
-- Music by zone, stingers, UI and 3D sound effects. Ids live in Fx/SoundIds.luau.
--   Audio.play("coin", { at = position?, pitch = 1?, volume = 1? })   any script may call it
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Client = script.Parent.Parent
local Emit = require(Client.Fx.Emit)
local Ids = require(Client.Fx.SoundIds)
local Store = require(Client.Store)
local Where = require(Client.Fx.Where)

local Audio = { zone = "", track = "" }

local MUSIC_LEVEL, FADE = 0.5, 1.6
local DUCK, DUCK_IN, DUCK_OUT = 0.4, 0.15, 0.8
local UI_SOUNDS = { click = true, open = true, close = true, error = true }
local STINGERS = { evolve = 3, discover = 1.8, mutation = 1.8, unlock = 2.2, quest = 1.4, event = 2, recovered = 1.2, alarm = 1.3, reveal = 2.4, reveal_divine = 3, reveal_forbidden = 3, reveal_secret = 5, won = 1.3, memory = 2.4, medal = 2.4, level = 1.6, rank = 2.6, power = 2 } -- seconds of ducking
-- notes that belong together or say something exact: always at their own pitch
local TUNED = { seal1 = true, seal2 = true, seal3 = true, ring = true, memory_call = true, heart = true, warn = true, tick = true, pick = true }
local TRACK_OF = { secret = "frost" } -- zones without a track of their own
local REPEAT_GAP, POOL = 0.045, 24

local groups: { [string]: SoundGroup } = {}
local music: { [string]: Sound } = {}
local pool: { { sound: Sound, host: Attachment } } = {}
local lastPlay: { [string]: number } = {}
local musicVolume, duckUntil = MUSIC_LEVEL, 0
local rng = Random.new()

local function group(name: string): SoundGroup
	local g = groups[name] or SoundService:FindFirstChild(name) :: any
	if not g then
		g = Instance.new("SoundGroup")
		g.Name, g.Volume = name, 1
		g.Parent = SoundService
	end
	groups[name] = g
	return g
end

local function tween(instance: Instance, seconds: number, goal: { [string]: any })
	TweenService:Create(instance, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), goal):Play()
end

local function duck(seconds: number)
	local now = os.clock()
	if now + seconds <= duckUntil then
		return
	end
	duckUntil = now + seconds
	tween(group("Music"), DUCK_IN, { Volume = musicVolume * DUCK })
	task.delay(seconds, function()
		if os.clock() >= duckUntil - 0.02 then
			tween(group("Music"), DUCK_OUT, { Volume = musicVolume })
		end
	end)
end

local function voice(): { sound: Sound, host: Attachment }
	for _, v in pool do
		if v.host.Parent and not v.sound.IsPlaying then
			return v
		end
	end
	local v = if #pool >= POOL then table.remove(pool, 1) :: any else nil
	if not v or not v.host.Parent then
		local host = Instance.new("Attachment")
		host.Parent = Emit.root()
		local s = Instance.new("Sound")
		s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 14, 130
		s.Parent = host
		v = { sound = s, host = host }
	end
	table.insert(pool, v)
	return v
end

function Audio.play(name: string, options: { at: Vector3?, pitch: number?, volume: number? }?)
	local def, o: any = Ids.sfx[name], options or {}
	local now = os.clock()
	if not def or now - (lastPlay[name] or -1) < REPEAT_GAP then
		return
	end
	lastPlay[name] = now
	local v = voice()
	local s = v.sound
	s.SoundId = if def.id > 0 then "rbxassetid://" .. def.id else def.fallback
	s.PlaybackSpeed = (if def.id > 0 then 1 else def.pitch) * (o.pitch or 1) * (if STINGERS[name] or TUNED[name] then 1 else rng:NextNumber(0.95, 1.05))
	s.Volume = def.volume * (o.volume or 1)
	s.SoundGroup = group(if UI_SOUNDS[name] then "UI" else "SFX")
	-- a Sound inside an attachment is positional; inside SoundService it is not
	if o.at then
		v.host.CFrame = CFrame.new(o.at)
		s.Parent = v.host
	else
		s.Parent = SoundService
	end
	s:Play()
	if STINGERS[name] and (not o.at or o.at == Where.position()) then
		duck(STINGERS[name])
	end
end

-- A sound that goes on while something lasts (the wind of a glide): set(volume, pitch), stop().
function Audio.loop(name: string): { set: (number, number) -> (), stop: () -> () }
	local def = Ids.sfx[name]
	local s = Instance.new("Sound")
	s.Name, s.Looped, s.Volume = "Loop_" .. name, true, 0
	s.SoundId = if def.id > 0 then "rbxassetid://" .. def.id else def.fallback
	s.SoundGroup, s.Parent = group("SFX"), SoundService
	s:Play()
	return {
		set = function(volume: number, pitch: number)
			s.Volume = def.volume * volume
			s.PlaybackSpeed = (if def.id > 0 then 1 else def.pitch) * pitch
		end,
		stop = function()
			tween(s, 0.25, { Volume = 0 })
			task.delay(0.3, function()
				s:Destroy()
			end)
		end,
	}
end

local function track(name: string): Sound?
	local id = Ids.music[name]
	if not id or id == 0 then
		return nil
	end
	local s = music[name]
	if not s then
		s = Instance.new("Sound")
		s.Name, s.SoundId, s.Looped, s.Volume = "Music_" .. name, "rbxassetid://" .. id, true, 0
		s.SoundGroup = group("Music")
		s.Parent = SoundService
		music[name] = s
	end
	return s
end

-- Crossfade. The old track keeps running while it fades and pauses at silence, so coming back resumes it.
local function switch(name: string)
	if name == Audio.track then
		return
	end
	local old = music[Audio.track]
	Audio.track = name
	if old then
		tween(old, FADE, { Volume = 0 })
		task.delay(FADE + 0.1, function()
			if music[Audio.track] ~= old then
				old:Pause()
			end
		end)
	end
	local new = track(name)
	if new then
		if new.TimePosition > 0 then
			new:Resume()
		else
			new:Play()
		end
		tween(new, FADE, { Volume = 1 })
	end
end

function Audio.start()
	Store.changed("settings", function(settings)
		local function level(key: string): number
			return math.clamp((tonumber(settings[key]) or 7) / 10, 0, 1)
		end
		musicVolume = level("music") * MUSIC_LEVEL
		tween(group("Music"), 0.2, { Volume = musicVolume })
		group("SFX").Volume = level("sfx")
		group("UI").Volume = level("sfx")
	end)
	-- UI clicks; panels opening and closing are noticed by polling, whoever opened them
	local UI = require(Client.UI) :: any
	UI.clicked:Connect(function()
		Audio.play("click")
	end)
	local wasOpen = false
	local elapsed = 1
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if UI.isOpen() ~= wasOpen then
			wasOpen = not wasOpen
			Audio.play(if wasOpen then "open" else "close")
		end
		local position = Where.position()
		if elapsed < 0.5 or not position then
			return
		end
		elapsed = 0
		Audio.zone = Where.zone(position)
		local event = Store.get("event")
		local fighting = event and event.phase == "active" and event.zone == Audio.zone
		switch(if fighting then "arena" else TRACK_OF[Audio.zone] or Audio.zone)
	end)
end

return Audio
