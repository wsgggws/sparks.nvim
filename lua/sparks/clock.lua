-- One timer for particles, range feedback, scenes, and the companion.
local M = {}
local uv = vim.uv or vim.loop
local jobs = {}
local timer, pending, previous
local fps, budget = 30, 8
local metrics = { frame_ms = 0, quality = 1, frames = 0, coalesced = 0 }

local function stop()
	if timer then
		timer:stop()
		timer:close()
		timer = nil
	end
	previous = nil
end

function M.configure(options)
	fps = options.animation_fps
	budget = options.performance.frame_budget_ms
	metrics = { frame_ms = 0, quality = 1, frames = 0, coalesced = 0 }
	if timer then
		timer:set_repeat(math.max(1, math.floor(1000 / fps)))
	end
end

function M.stats()
	return vim.tbl_extend("force", vim.deepcopy(metrics), { jobs = vim.tbl_count(jobs) })
end

function M.cancel(id)
	jobs[id] = nil
	if not next(jobs) then
		stop()
	end
end

function M.clear()
	jobs = {}
	stop()
end

function M.add(id, callback, on_error)
	jobs[id] = { callback = callback, elapsed = 0, on_error = on_error }
	if timer then
		return
	end
	previous = uv.hrtime()
	timer = uv.new_timer()
	local owner = timer
	timer:start(0, math.max(1, math.floor(1000 / fps)), function()
		if pending then
			metrics.coalesced = metrics.coalesced + 1
			return
		end
		pending = true
		vim.schedule(function()
			pending = false
			if timer ~= owner then
				return
			end
			local started = uv.hrtime()
			local dt = math.max(0, (started - previous) / 1e9)
			previous = started
			local snapshot = vim.tbl_extend("force", {}, jobs)
			for key, job in pairs(snapshot) do
				if jobs[key] == job then
					job.elapsed = job.elapsed + dt
					local ok, keep = pcall(job.callback, dt, job.elapsed)
					if (not ok or keep == false) and jobs[key] == job then
						jobs[key] = nil
					end
					if not ok then
						if job.on_error then
							pcall(job.on_error)
						end
						vim.notify("sparks.nvim: " .. tostring(keep), vim.log.levels.ERROR)
					end
				end
			end
			local cost = (uv.hrtime() - started) / 1e6
			metrics.frame_ms = metrics.frames == 0 and cost or metrics.frame_ms * 0.85 + cost * 0.15
			metrics.frames = metrics.frames + 1
			local options = require("sparks.config").options.performance
			if options.adaptive then
				local change = metrics.frame_ms > budget and -0.1 or 0.015
				metrics.quality = math.max(options.min_quality, math.min(1, metrics.quality + change))
			end
			if not next(jobs) then
				stop()
			end
		end)
	end)
end

return M
