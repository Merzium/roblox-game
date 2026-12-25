--!strict
-- The lift of a theft. Holding the prompt starts it on the server, which answers how long it takes; a bar over the
-- nest shows the real time. Letting go before the ring closes, or walking away, cancels. The server decides everything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Balance = require(ReplicatedStorage.Shared.Config.Balance)
local Locale = require(ReplicatedStorage.Shared.Locale)

local Anim = require(script.Parent.Anim)
local Emit = require(script.Parent.Emit)
local Remote = require(script.Parent.Parent.Remote)
local UI = require(script.Parent.Parent.UI) :: any
local Where = require(script.Parent.Where)

local StealHold = {}
local INK, FILL, WHITE = Color3.fromRGB(44, 38, 66), Color3.fromRGB(255, 190, 60), Color3.new(1, 1, 1)
local MARGIN = 0.05 -- finish a touch after the server's own clock

type Try = { slot: BasePart, held: boolean, ringDone: boolean, over: boolean, seconds: number? }
local current: Try?

local function bar(slot: BasePart): (BillboardGui, Frame)
	local gui = Instance.new("BillboardGui")
	gui.Name, gui.Size, gui.StudsOffsetWorldSpace, gui.AlwaysOnTop = "StealBar", UDim2.fromOffset(190, 48), Vector3.new(0, 7.5, 0), true
	gui.Adornee = slot
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency, label.Size, label.Text = 1, UDim2.new(1, 0, 0, 22), Locale.t("fx_stealing")
	label.Font, label.TextSize, label.TextColor3 = Enum.Font.FredokaOne, 20, WHITE
	label.TextStrokeTransparency, label.TextStrokeColor3 = 0, INK
	label.Parent = gui
	local back = Instance.new("Frame")
	back.Position, back.Size, back.BackgroundColor3, back.BorderSizePixel = UDim2.fromOffset(4, 26), UDim2.new(1, -8, 0, 18), INK, 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Position, fill.Size, fill.BackgroundColor3, fill.BorderSizePixel = UDim2.fromOffset(3, 3), UDim2.new(0, 0, 1, -6), FILL, 0
	fill.Parent = back
	for _, f in { back, fill } do
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = f
	end
	gui.Parent = Emit.root()
	return gui, fill
end

local function close(try: Try, tell: boolean)
	if try.over then
		return
	end
	try.over = true
	if current == try then
		current = nil
	end
	if tell then
		Remote.call("StealCancel")
	end
end

-- Prompt went down. `victim` owns the island.
function StealHold.begin(victim: Player, slot: BasePart, index: number)
	if current then
		return
	end
	local try: Try = { slot = slot, held = true, ringDone = false, over = false, seconds = nil }
	current = try
	local startedAt = os.clock()
	local reply = Remote.call("StealBegin", victim, index)
	if not reply.ok then
		close(try, false)
		UI.toast("bad", Locale.t(reply.err or "err_internal"))
		return
	elseif not try.held and not try.ringDone then -- let go while the request was travelling
		close(try, true)
		return
	end
	local seconds: number = reply.data.seconds
	try.seconds = seconds
	local gui, fill = bar(slot)
	-- the server started counting when the request arrived, so the reply time is a safe upper bound
	local ends = os.clock() + seconds + MARGIN
	local stop: () -> ()
	stop = Anim.loop(function()
		local now, position = os.clock(), Where.position()
		fill.Size = UDim2.new(math.clamp((now - startedAt) / (ends - startedAt), 0, 1), -6, 1, -6)
		local away = not position or not slot.Parent or (position - slot.Position).Magnitude > Balance.STEAL_RANGE
		if try.over or away or now >= ends then
			stop()
			gui:Destroy()
			if away then
				task.spawn(close, try, true)
			elseif not try.over then
				task.spawn(function()
					local finish = Remote.call("StealFinish")
					close(try, false)
					if not finish.ok then
						UI.toast("bad", Locale.t(finish.err or "err_internal"))
					end
				end)
			end
		end
	end)
end

-- The prompt's ring closed: from here on only distance matters.
function StealHold.ring()
	if current then
		current.ringDone = true
	end
end

-- Prompt released (Roblox also fires this right around the trigger, hence the short wait).
function StealHold.release()
	local try = current
	if not try then
		return
	end
	try.held = false
	task.delay(0.1, function()
		if not try.ringDone and not try.over and try.seconds then
			close(try, true)
		end
	end)
end

function StealHold.active(): BasePart?
	return if current then current.slot else nil
end

return StealHold
