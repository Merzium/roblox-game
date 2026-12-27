--!strict
-- One RenderStepped loop for every short code-driven motion. It disconnects itself when idle.
--   Anim.run(seconds, fn(u, dt), done?) -> cancel      Anim.loop(fn(t, dt)) -> stop      Anim.every(seconds, fn(dt)) -> stop
local RunService = game:GetService("RunService")

type Job = { t: number, length: number, fn: (number, number) -> (), done: (() -> ())? }
local Anim = {}
local jobs: { [Job]: true } = {}
local connection: RBXScriptConnection?

local function step(dt: number)
	for job in table.clone(jobs) do
		if not jobs[job] then
			continue
		end
		job.t += dt
		local u = math.min(1, job.t / job.length)
		if job.length == math.huge then
			job.fn(job.t, dt)
		else
			job.fn(u, dt)
			if u >= 1 then
				jobs[job] = nil
				if job.done then
					job.done()
				end
			end
		end
	end
	if not next(jobs) and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function add(length: number, fn: (number, number) -> (), done: (() -> ())?): () -> ()
	local job: Job = { t = 0, length = length, fn = fn, done = done }
	jobs[job] = true
	connection = connection or RunService.RenderStepped:Connect(step)
	return function()
		jobs[job] = nil
	end
end

function Anim.run(seconds: number, fn: (number, number) -> (), done: (() -> ())?): () -> ()
	return add(seconds, fn, done)
end
function Anim.loop(fn: (number, number) -> ()): () -> ()
	return add(math.huge, fn)
end

-- A look around now and then (what is near, what changed): never per frame.
function Anim.every(seconds: number, fn: (number) -> ()): () -> ()
	local elapsed = 0
	local connection = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= seconds then
			local passed = elapsed
			elapsed = 0
			fn(passed)
		end
	end)
	return function()
		connection:Disconnect()
	end
end

-- 0 -> 1 with an overshoot, for things that pop in
function Anim.back(u: number): number
	local x = u - 1
	return 1 + 2.7 * x ^ 3 + 1.7 * x ^ 2
end

return Anim
