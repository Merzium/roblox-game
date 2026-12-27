--!strict
-- One queue for everything that takes the middle of the screen: levels, powers, ranks, rewards, race results and the entrance
-- of a great entity. One at a time, never over an open window, each one short, and a tap goes on.
local UserInputService = game:GetService("UserInputService")

export type Moment = {
	show: (done: () -> ()) -> (() -> ())?, -- draws it; returns how to take it away (nil = it ends by itself and calls done)
	stay: number?, -- seconds
	least: number?, -- seconds before a tap counts
	key: string?, -- a newer one with the same key replaces the one still waiting
	over: boolean?, -- also over an open window
}

local Moments = { blocked = function(): boolean return false end }
Moments.TAP = { [Enum.UserInputType.MouseButton1] = true, [Enum.UserInputType.Touch] = true, [Enum.UserInputType.Gamepad1] = true }
local GAP, RETRY = 0.25, 0.3
local queue: { Moment } = {}
local busy, waiting = false, false
local skip: (() -> ())? = nil

local function pump()
	if busy or waiting or #queue == 0 then
		return
	end
	if Moments.blocked() and not queue[1].over then
		waiting = true
		task.delay(RETRY, function()
			waiting = false
			pump()
		end)
		return
	end
	busy = true
	local moment = table.remove(queue, 1) :: Moment
	local ended, tap = false, nil :: RBXScriptConnection?
	local close: (() -> ())? = nil
	local function finish()
		if ended then
			return
		end
		ended, skip = true, nil
		if tap then
			tap:Disconnect()
		end
		task.delay(GAP, function() -- before anything that could fail: a broken card must not hold back the others
			busy = false
			pump()
		end)
		if close then
			close()
		end
	end
	local ok, result = pcall(moment.show, finish)
	if not ok then
		warn(`[Moments] {result}`)
		finish()
		return
	end
	close = result
	if close then
		skip = finish
		task.delay(moment.stay or 2, finish)
		task.delay(moment.least or 0.5, function()
			if not ended then
				tap = UserInputService.InputBegan:Connect(function(input)
					if Moments.TAP[input.UserInputType] then
						finish()
					end
				end)
			end
		end)
	end
end

function Moments.push(moment: Moment)
	for i, waitingOne in queue do
		if moment.key and waitingOne.key == moment.key then
			queue[i] = moment
			return
		end
	end
	table.insert(queue, moment)
	pump()
end

function Moments.skip()
	if skip then
		skip()
	end
end

return Moments
