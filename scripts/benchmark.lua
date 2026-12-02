local sparks = require("sparks")
local uv = vim.uv or vim.loop

vim.api.nvim_buf_set_lines(0, 0, -1, false, {
	"local function benchmark()",
	"  return 'sparks.nvim'",
	"end",
})
vim.api.nvim_win_set_cursor(0, { 2, 9 })

sparks.setup({
	preset = "power",
	enable_combo = false,
	enable_sound = false,
	companion = { enabled = false },
	feedback = { enabled = false },
	phrases = {},
	position = "cursor",
})

collectgarbage("collect")
local before_kib = collectgarbage("count")
local started = uv.hrtime()
local events = 1000
local accepted = 0

for index = 1, events do
	local ok = sparks.emit({
		effect = index % 2 == 0 and "sparkle" or "confetti",
		force = true,
		throttle = false,
	})
	if ok then
		accepted = accepted + 1
	end
end

local elapsed_ms = (uv.hrtime() - started) / 1e6
local after_kib = collectgarbage("count")
sparks.disable()

assert(accepted == events, string.format("accepted %d of %d events", accepted, events))
local uname = uv.os_uname()
local version = vim.version()
io.stdout:write("scope: emit_admission_and_particle_budget\n")
io.stdout:write(string.format("neovim: %d.%d.%d\n", version.major, version.minor, version.patch))
io.stdout:write(string.format("platform: %s %s\n", uname.sysname, uname.machine))
io.stdout:write(string.format("events: %d\n", events))
io.stdout:write(string.format("elapsed_ms: %.2f\n", elapsed_ms))
io.stdout:write(string.format("events_per_second: %.0f\n", events / (elapsed_ms / 1000)))
io.stdout:write(string.format("lua_memory_delta_kib: %.1f\n", after_kib - before_kib))

local maximum_ms = tonumber(os.getenv("SPARKS_BENCH_MAX_MS") or "0")
if maximum_ms > 0 then
	assert(elapsed_ms <= maximum_ms, string.format("benchmark exceeded %.2fms budget", maximum_ms))
end

-- Measure the synchronous frame pipeline separately from event admission.
-- This includes Neovim API submission, not terminal/GPU presentation latency.
local particles = require("sparks.particles")
local window = require("sparks.window")
local config = require("sparks.config")
sparks.setup({
	preset = "power",
	enable_combo = false,
	enable_sound = false,
	position = "cursor",
	render = { avoid_text = true, prefer_whitespace = true },
	companion = { enabled = false },
	feedback = { enabled = false },
	phrases = {},
})
window.capture(config.options)
local width, height = window.create(config.options)
particles.init(width, height)
local samples = {}
for index = 1, 240 do
	particles.spawn(math.floor(width / 2), math.floor(height / 2), 12, index % 2 == 0 and "firework" or "orbit", "*")
	local frame_start = uv.hrtime()
	window.check_and_update(config.options)
	particles.update(1 / 30)
	local grid = particles.generate_grid()
	window.protect(grid, config.options)
	window.render_grid(grid)
	samples[#samples + 1] = (uv.hrtime() - frame_start) / 1e6
end
table.sort(samples)
local p50, p95, maximum = samples[120], samples[228], samples[#samples]
io.stdout:write("scope: frame_update_grid_avoidance_and_api_submission\n")
io.stdout:write(
	string.format(
		"frames: %d\nframe_p50_ms: %.3f\nframe_p95_ms: %.3f\nframe_max_ms: %.3f\n",
		#samples,
		p50,
		p95,
		maximum
	)
)
local frame_limit = tonumber(os.getenv("SPARKS_FRAME_MAX_MS") or "0")
sparks.disable()
if frame_limit > 0 then
	assert(p95 <= frame_limit, string.format("frame p95 %.3fms exceeded %.3fms budget", p95, frame_limit))
end
