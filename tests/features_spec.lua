local api = vim.api
local sparks = require("sparks")
local config = require("sparks.config")
local particles = require("sparks.particles")
local clock = require("sparks.clock")
local failures, total = 0, 0
-- Tests opt independent features in explicitly so task counts remain meaningful.
local function setup(options)
	return sparks.setup(vim.tbl_deep_extend("force", {
		companion = { enabled = false },
		phrases = {},
		combo = { meter = false },
		feedback = { yank = false, paste = false, search = false, undo = false },
		render = { avoid_text = false, prefer_whitespace = false },
	}, options or {}))
end

local function eq(expected, actual)
	assert(vim.deep_equal(expected, actual), "expected " .. vim.inspect(expected) .. ", got " .. vim.inspect(actual))
end

local function test(name, run)
	total = total + 1
	local ok, err = xpcall(function()
		setup({ enable_sound = false, enable_shake = false, throttle = 0 })
		run()
	end, debug.traceback)
	if ok then
		io.stdout:write("ok " .. total .. " - " .. name .. "\n")
	else
		failures = failures + 1
		io.stderr:write("not ok " .. total .. " - " .. name .. "\n" .. err .. "\n")
	end
	sparks.disable()
	vim.g.sparks_enabled = nil
	vim.b.sparks_enabled = nil
end

local function marks(buf)
	return api.nvim_buf_get_extmarks(buf, api.nvim_get_namespaces()["sparks.feedback"], 0, -1, { details = true })
end

local function press(key)
	for _, mapping in ipairs(api.nvim_buf_get_keymap(0, "n")) do
		if mapping.lhs == key then
			mapping.callback()
			return
		end
	end
	error("missing gallery mapping " .. key)
end

test("the complete experience is on by default and can be explicitly disabled", function()
	sparks.setup()
	local options = config.options
	eq(true, options.feedback.enabled)
	for _, feature in ipairs({ "yank", "paste", "search", "undo" }) do
		eq(true, options.feedback[feature])
	end
	eq(true, options.companion.enabled)
	eq(12, options.companion.right_padding)
	eq(true, options.combo.meter)
	eq(true, options.render.transparent)
	eq(true, options.render.avoid_text)
	eq(true, options.render.prefer_whitespace)
	eq("celebrate", options.phrases[":spark:"])
	for _, integration in pairs(options.integrations) do
		eq(true, integration.enabled)
	end
	eq(1, clock.stats().jobs)
	sparks.setup({
		feedback = { enabled = false },
		companion = { enabled = false },
		phrases = {},
		combo = { meter = false },
	})
	eq(false, config.options.feedback.enabled)
	eq(false, config.options.companion.enabled)
	eq({}, config.options.phrases)
	eq(0, clock.stats().jobs)
end)

test("legacy and signature trajectories agree at 20, 30 and 60 FPS", function()
	local function run(effect, fps)
		config.setup({ animation_fps = fps, duration = 2000 })
		particles.init(100, 60)
		math.randomseed(1024)
		particles.spawn(50, 30, 8, effect, "玥♥")
		for _ = 1, fps do
			particles.update(1 / fps)
		end
		local result = {}
		for _, p in ipairs(particles.particles) do
			result[#result + 1] =
				{ math.floor(p.x * 1e5 + 0.5), math.floor(p.y * 1e5 + 0.5), p.char, math.floor(p.life + 0.5) }
		end
		return result
	end
	for _, effect in ipairs({ "confetti", "fizz", "firework", "ripple", "orbit", "sakura", "constellation" }) do
		local baseline = run(effect, 30)
		assert(#baseline > 0, effect .. " unexpectedly empty")
		eq(baseline, run(effect, 20))
		eq(baseline, run(effect, 60))
	end
end)

test("custom effects retain a 30 Hz update and life contract", function()
	local updates = 0
	assert(sparks.register_effect("legacy-clock", {
		chars = { "*" },
		life = { 60, 60 },
		update = function()
			updates = updates + 1
		end,
	}))
	particles.init(100, 100)
	particles.spawn(50, 50, 1, "legacy-clock")
	for _ = 1, 60 do
		particles.update(1 / 60)
	end
	eq(30, updates)
	assert(math.abs(particles.particles[1].life - 30) < 1e-6)
end)

test("fireworks launch then burst and constellation forms Unicode text", function()
	particles.init(100, 100)
	particles.spawn(50, 50, 24, "firework")
	eq(
		1,
		vim.tbl_count((function()
			local positions = {}
			for _, p in ipairs(particles.particles) do
				positions[p.x .. ":" .. p.y] = true
			end
			return positions
		end)())
	)
	particles.update(0.55)
	local first = particles.particles[1]
	assert(first.x ~= particles.particles[2].x or first.y ~= particles.particles[2].y)
	particles.init(100, 100)
	particles.spawn(50, 50, 2, "constellation", "玥♥")
	particles.update(0.65)
	eq("玥", particles.particles[1].char)
	eq("♥", particles.particles[2].char)
	particles.update(0.4)
	assert(particles.particles[1].opacity < 1)
end)

test("all personalized palettes and glyphs survive combo heat", function()
	local bindings = {
		["@"] = "nghuhu",
		["/"] = "yueyue",
		["&"] = "manman",
		["+"] = "shenyiao",
		["\\"] = "yueyue",
		["?"] = "manman",
		["!"] = "nghuhu",
		["`"] = "shenyiao",
		["-"] = "shenyiao",
		["*"] = "nghuhu",
		["("] = "yueyue",
		["["] = "manman",
		["{"] = "yueyue",
		["<"] = "manman",
		[">"] = "nghuhu",
		["="] = "shenyiao",
		[";"] = "manman",
		[","] = "yueyue",
		["."] = "nghuhu",
		["'"] = "shenyiao",
		['"'] = "nghuhu",
		[":"] = "manman",
		["~"] = "yueyue",
		["^"] = "shenyiao",
	}
	setup({ triggers = bindings })
	for key, value in pairs(bindings) do
		eq(value, config.options.triggers[key])
	end
	for _, effect in ipairs({ "nghuhu", "yueyue", "manman", "shenyiao" }) do
		particles.init(100, 100)
		math.randomseed(16)
		particles.spawn(50, 50, 10, effect)
		local ordinary = vim.deepcopy(particles.particles)
		particles.init(100, 100)
		math.randomseed(16)
		particles.spawn(50, 50, 10, effect, nil, "fire")
		eq(ordinary, particles.particles)
	end
end)

test("spawn work and memory remain bounded for oversized emissions", function()
	particles.init(100, 100)
	particles.spawn(50, 50, 1000000000, "ripple")
	eq(config.options.max_particles, #particles.particles)
	eq(false, sparks.emit({ effect = "ripple", intensity = 0 / 0 }))
end)

test("budget pressure reduces quality and cancellation leaves no queued job", function()
	clock.configure({ animation_fps = 120, performance = { frame_budget_ms = 0.1 } })
	config.options.performance.frame_budget_ms = 0.1
	clock.add("load", function()
		local start = (vim.uv or vim.loop).hrtime()
		while (vim.uv or vim.loop).hrtime() - start < 1000000 do
		end
	end)
	assert(vim.wait(200, function()
		return clock.stats().frames >= 4
	end))
	assert(clock.stats().quality < 1)
	sparks.disable()
	eq(0, clock.stats().jobs)
	vim.wait(30)
	eq(0, clock.stats().jobs)
end)

test("global and buffer switches override forced events", function()
	vim.b.sparks_enabled = false
	eq(false, sparks.emit({ effect = "ripple", force = true }))
	vim.b.sparks_enabled = nil
	vim.g.sparks_enabled = false
	eq(false, sparks.emit({ effect = "ripple", force = true }))
end)

test("text avoidance protects wide text and selects a nearby empty emission cell", function()
	setup({
		position = "cursor",
		render = { avoid_text = true, prefer_whitespace = true, offset = { x = 0, y = 0 } },
	})
	api.nvim_buf_set_lines(0, 0, -1, false, { "", "", "", "", "", "\t中文abc", "", "", "", "", "" })
	api.nvim_win_set_cursor(0, { 6, 1 })
	vim.cmd("redraw")
	local window = require("sparks.window")
	window.capture(config.options)
	window.create(config.options)
	local occupied = window.occupied_cells()
	local protected = 0
	local grid = {}
	for y = 1, window.state.height do
		grid[y] = {}
		for x = 1, window.state.width do
			grid[y][x] = { char = "✦", color = "SparksString" }
			if occupied[y][x] then
				protected = protected + 1
			end
		end
	end
	assert(protected >= 7, "wide characters were not captured")
	window.protect(grid, config.options)
	for y, row in ipairs(occupied) do
		for x in pairs(row) do
			eq(nil, grid[y][x])
		end
	end
	local x, y = window.emission_cell(config.options)
	eq(nil, occupied[y][x])
end)

test("a failing custom animation releases its overlay and permits a new animation", function()
	local old_notify = vim.notify
	local errors = {}
	vim.notify = function(message)
		errors[#errors + 1] = message
	end
	local ok, err = pcall(function()
		assert(sparks.register_effect("failing-update", {
			chars = { "x" },
			update = function()
				error("intentional failure")
			end,
		}))
		sparks.emit({ effect = "failing-update" })
		assert(vim.wait(200, function()
			return #errors > 0
		end))
		eq(0, clock.stats().jobs)
		eq(false, require("sparks.window").is_valid())
		eq(true, sparks.emit({ effect = "ripple" }))
		assert(vim.wait(100, function()
			return require("sparks.window").is_valid()
		end))
	end)
	vim.notify = old_notify
	assert(ok, err)
end)

test("geometry cache follows a buffer switch with identical changedticks", function()
	local window = require("sparks.window")
	local win, original = api.nvim_get_current_win(), api.nvim_get_current_buf()
	local first, second = api.nvim_create_buf(true, false), api.nvim_create_buf(true, false)
	api.nvim_buf_set_lines(first, 0, -1, false, { "AAAA" })
	api.nvim_buf_set_lines(second, 0, -1, false, { " B" })
	eq(api.nvim_buf_get_changedtick(first), api.nvim_buf_get_changedtick(second))
	api.nvim_win_set_buf(win, first)
	vim.cmd("redraw")
	local before = vim.deepcopy(window.content_cells(win))
	api.nvim_win_set_buf(win, second)
	vim.cmd("redraw")
	assert(not vim.deep_equal(before, window.content_cells(win)))
	api.nvim_win_set_buf(win, original)
	api.nvim_buf_delete(first, { force = true })
	api.nvim_buf_delete(second, { force = true })
end)

test("transparent particles leave the visual selection clear", function()
	setup({ position = "cursor", render = { avoid_text = false, avoid_selection = true, offset = { x = 0, y = 0 } } })
	api.nvim_buf_set_lines(0, 0, -1, false, { "abcdefghijkl" })
	api.nvim_win_set_cursor(0, { 1, 0 })
	vim.cmd("normal! v2l")
	vim.cmd("redraw")
	local window = require("sparks.window")
	window.capture(config.options)
	window.create(config.options)
	local grid = {}
	for y = 1, window.state.height do
		grid[y] = {}
		for x = 1, window.state.width do
			grid[y][x] = { char = "*" }
		end
	end
	window.protect(grid, config.options)
	local removed = 0
	for _, row in ipairs(grid) do
		removed = removed + window.state.width - vim.tbl_count(row)
	end
	api.nvim_feedkeys(api.nvim_replace_termcodes("<Esc>", true, false, true), "xt", false)
	assert(removed >= 3, "visual selection was covered")
end)

test("gallery tunes and copies settings and restores all original options", function()
	local original = vim.deepcopy(config.options)
	local origin = api.nvim_get_current_win()
	vim.cmd("SparksPreview")
	assert(vim.b.sparks_gallery)
	local overlay = require("sparks.window").state
	assert(vim.wait(100, function()
		return overlay.win ~= nil
	end))
	assert(
		api.nvim_win_get_config(overlay.win).zindex > api.nvim_win_get_config(overlay.target_win).zindex,
		"preview particles are hidden behind the gallery"
	)
	press("+")
	press("p")
	press("l")
	press("]")
	press(">")
	press("y")
	assert(vim.fn.getreg('"'):find("preset", 1, true))
	require("sparks.gallery").close()
	eq(original, config.options)
	eq(origin, api.nvim_get_current_win())
	eq(0, clock.stats().jobs)
end)

test("disable and setup inside a preview cannot resurrect previous settings", function()
	vim.cmd("SparksPreview")
	sparks.disable()
	eq(false, config.options.enabled)
	eq(0, clock.stats().jobs)
	sparks.enable()
	vim.cmd("SparksPreview")
	setup({ position = "bottom-right", preset = "zen" })
	eq("bottom-right", config.options.position)
	eq("zen", config.options.preset)
end)

test("closing the gallery window restores options and releases its autocmds", function()
	local original = vim.deepcopy(config.options)
	vim.cmd("SparksPreview")
	api.nvim_win_close(0, true)
	eq(original, config.options)
	eq(0, clock.stats().jobs)
	eq(false, pcall(api.nvim_get_autocmds, { group = "SparksGallery" }))
end)

test("range feedback uses byte columns and leaves Unicode buffer and mappings unchanged", function()
	api.nvim_buf_set_lines(0, 0, -1, false, { "local 名字 = '玥'", "return 名字" })
	local buf = api.nvim_get_current_buf()
	local before = api.nvim_buf_get_lines(buf, 0, -1, false)
	local mappings = api.nvim_buf_get_keymap(buf, "n")
	eq(true, sparks.highlight({ start = { 0, 6 }, finish = { 0, 12 }, duration = 120 }))
	assert(vim.wait(100, function()
		return #marks(buf) > 0
	end))
	local mark = marks(buf)[1]
	eq(6, mark[3])
	eq(12, mark[4].end_col)
	eq(before, api.nvim_buf_get_lines(buf, 0, -1, false))
	eq(mappings, api.nvim_buf_get_keymap(buf, "n"))
	assert(vim.wait(300, function()
		return #marks(buf) == 0
	end))
end)

test("yank highlights automatically without overwriting operator mappings", function()
	setup({ feedback = { yank = true } })
	api.nvim_buf_set_lines(0, 0, -1, false, { "copy me" })
	api.nvim_win_set_cursor(0, { 1, 0 })
	vim.cmd("normal! yy")
	assert(vim.wait(100, function()
		return #marks(api.nvim_get_current_buf()) > 0
	end))
end)

test("editing a highlighted range cancels stale extmarks", function()
	api.nvim_buf_set_lines(0, 0, -1, false, { "hello" })
	local buf = api.nvim_get_current_buf()
	sparks.highlight({ start = { 0, 0 }, finish = { 0, 5 } })
	assert(vim.wait(100, function()
		return #marks(buf) > 0
	end))
	api.nvim_buf_set_lines(buf, 0, -1, false, { "changed" })
	assert(vim.wait(100, function()
		return #marks(buf) == 0
	end))
end)

test("paste and undo feedback observe existing commands without mapping them", function()
	setup({ feedback = { paste = true, undo = true } })
	api.nvim_buf_set_lines(0, 0, -1, false, { "hello world" })
	api.nvim_win_set_cursor(0, { 1, 0 })
	api.nvim_exec_autocmds("BufEnter", { buffer = 0 })
	vim.fn.setreg('"', " inserted")
	api.nvim_feedkeys("p", "xt", false)
	api.nvim_exec_autocmds("TextChanged", { buffer = 0 })
	assert(
		vim.wait(100, function()
			return #marks(api.nvim_get_current_buf()) > 0
		end),
		"paste was not highlighted"
	)
	api.nvim_exec_autocmds("BufEnter", { buffer = 0 })
	require("sparks.feedback").highlight({ start = { 0, 0 }, finish = { 0, 1 }, duration = 1 })
	vim.wait(40)
	vim.cmd("normal! u")
	api.nvim_exec_autocmds("TextChanged", { buffer = 0 })
	assert(
		vim.wait(100, function()
			return #marks(api.nvim_get_current_buf()) > 0
		end),
		"undo was not highlighted"
	)
	for _, map in ipairs(api.nvim_buf_get_keymap(0, "n")) do
		assert(map.lhs ~= "p" and map.lhs ~= "u")
	end
end)

test("search navigation highlights the match at the destination", function()
	setup({ feedback = { search = true } })
	api.nvim_buf_set_lines(0, 0, -1, false, { "hello target", "other target" })
	vim.fn.setreg("/", "target")
	vim.o.hlsearch = true
	vim.v.hlsearch = 1
	api.nvim_win_set_cursor(0, { 2, 6 })
	api.nvim_exec_autocmds("CursorMoved", { buffer = 0 })
	assert(vim.wait(100, function()
		return #marks(api.nvim_get_current_buf()) > 0
	end))
	eq(1, marks(api.nvim_get_current_buf())[1][2])
end)

test("scene steps execute in order and disabling cancels later steps", function()
	setup({ scenes = { test = { { effect = "ripple" }, { delay = 100, effect = "firework" } } } })
	eq(true, sparks.play("test"))
	assert(vim.wait(90, function()
		return #particles.particles > 0
	end))
	eq("ripple", particles.particles[1].type)
	assert(vim.wait(200, function()
		for _, particle in ipairs(particles.particles) do
			if particle.type == "firework" then
				return true
			end
		end
	end))
	sparks.play("test")
	sparks.disable()
	vim.wait(130)
	eq(0, #particles.particles)
	eq(0, clock.stats().jobs)
end)

test("short phrases trigger Unicode scenes once and longest match wins", function()
	setup({ phrases = { ["玥"] = "love", ["爱玥"] = "focus" } })
	local scenes = require("sparks.scenes")
	scenes.input("爱")
	scenes.input("玥")
	assert(vim.wait(100, function()
		return #particles.particles > 0
	end))
	eq("orbit", particles.particles[1].type)
	local count = #particles.particles
	scenes.input("爱")
	scenes.input("玥")
	eq(count, #particles.particles)
end)

test("real insert, combo shakes, and backspace events animate outside textlock", function()
	sparks.setup({ show_on_insert = true, show_on_delete = true, enable_shake = true, throttle = 0 })
	vim.v.errmsg = ""
	api.nvim_buf_set_lines(0, 0, -1, false, { "" })
	api.nvim_feedkeys("i你好abc" .. api.nvim_replace_termcodes("<Esc>", true, false, true), "xt", false)
	eq("你好abc", api.nvim_get_current_line())
	assert(vim.wait(100, function()
		return require("sparks.window").is_valid()
	end))
	assert(#particles.particles > 0)
	api.nvim_feedkeys("A1234567890abc" .. api.nvim_replace_termcodes("<Esc>", true, false, true), "xt", false)
	eq("", vim.v.errmsg)
	api.nvim_feedkeys("A" .. api.nvim_replace_termcodes("<BS><BS><Esc>", true, false, true), "xt", false)
	api.nvim_exec_autocmds("TextChangedI", { buffer = 0 })
	eq("你好abc1234567890a", api.nvim_get_current_line())
	local debris = false
	for _, p in ipairs(particles.particles) do
		if p.type == "debris" then
			debris = true
		end
	end
	assert(debris, "deleted text did not become debris")
	eq("", vim.v.errmsg)
end)

test("phrases match actual inserted text and never join across a cursor jump", function()
	setup({ show_on_insert = false, phrases = { ["abc"] = "celebrate" } })
	api.nvim_buf_set_lines(0, 0, -1, false, { "" })
	api.nvim_feedkeys("iabc" .. api.nvim_replace_termcodes("<Esc>", true, false, true), "xt", false)
	assert(
		vim.wait(150, function()
			return #particles.particles > 0
		end),
		"phrase was not observed with insert particles disabled"
	)
	setup({ show_on_insert = false, phrases = { ["abc"] = "celebrate" } })
	api.nvim_buf_set_lines(0, 0, -1, false, { "" })
	api.nvim_feedkeys("iab" .. api.nvim_replace_termcodes("<Left>c<Esc>", true, false, true), "xt", false)
	vim.wait(60)
	eq(0, #particles.particles)
end)

test("the most specific project override wins without changing global triggers", function()
	local cwd = vim.fn.getcwd()
	setup({
		triggers = { ["@"] = "nghuhu" },
		projects = {
			[vim.fn.fnamemodify(cwd, ":h")] = { preset = "zen" },
			[cwd] = { preset = "subtle", position = "bottom-right" },
		},
	})
	eq("subtle", config.options.preset)
	eq("bottom-right", config.options.position)
	eq("nghuhu", config.options.triggers["@"])
end)

test("showcases animate a disposable copy and preserve source text and undo", function()
	api.nvim_buf_set_lines(0, 0, -1, false, { "local 中文 = 42", "return 中文" })
	local origin, source = api.nvim_get_current_win(), api.nvim_get_current_buf()
	local before, tick, undo = api.nvim_buf_get_lines(source, 0, -1, false), vim.b.changedtick, vim.fn.undotree()
	undo.synced = nil
	for _, effect in ipairs({ "sand", "stars", "assemble" }) do
		eq(true, require("sparks.showcase").open(effect))
		assert(vim.b.sparks_showcase)
		vim.wait(80)
		require("sparks.showcase").close()
		eq(origin, api.nvim_get_current_win())
		eq(before, api.nvim_buf_get_lines(source, 0, -1, false))
		eq(tick, vim.b.changedtick)
		local after = vim.fn.undotree()
		after.synced = nil
		eq(undo, after)
	end
	eq(0, clock.stats().jobs)
end)

test("companion stays still after normal-mode activity and closes with the plugin", function()
	setup({ companion = { enabled = true } })
	require("sparks.companion").activity(true)
	local expected = require("sparks.zodiac").frame(require("sparks.companion").selected(), "idle")
	assert(vim.wait(200, function()
		for _, win in ipairs(api.nvim_list_wins()) do
			local lines = api.nvim_buf_get_lines(api.nvim_win_get_buf(win), 0, -1, false)
			if vim.deep_equal(expected, lines) then
				return true
			end
		end
	end))
	sparks.disable()
	eq(0, clock.stats().jobs)
end)

test("the default companion hides when no empty dock is available", function()
	setup({ companion = { enabled = true } })
	local height, width = api.nvim_win_get_height(0), api.nvim_win_get_width(0)
	local wrap = vim.wo.wrap
	vim.wo.wrap = false
	local lines = {}
	for row = 1, height * 2 do
		lines[row] = string.rep("X", width)
	end
	api.nvim_buf_set_lines(0, 0, -1, false, lines)
	api.nvim_win_set_cursor(0, { 1, 0 })
	vim.cmd("normal! gg")
	vim.cmd("redraw")
	vim.wait(250)
	local namespace = api.nvim_get_namespaces()["sparks.companion"]
	for _, win in ipairs(api.nvim_list_wins()) do
		eq(0, #api.nvim_buf_get_extmarks(api.nvim_win_get_buf(win), namespace, 0, -1, {}))
	end
	vim.wo.wrap = wrap
end)

test("all twelve zodiac sprites share the largest ASCII canvas across every species and pose", function()
	local zodiac = require("sparks.zodiac")
	local names = zodiac.names()
	eq(12, #names)
	local seen = {}
	local _, common_width, common_height = zodiac.frame(names[1], "idle")
	local touches_left, touches_right, touches_bottom = false, false, false
	for _, name in ipairs(names) do
		local idle, width, height = zodiac.frame(name, "idle")
		eq(common_width, width)
		eq(common_height, height)
		local signature = table.concat(idle, "\n")
		assert(not seen[signature], "duplicate zodiac sprite: " .. name)
		seen[signature] = true
		for _, mood in ipairs({ "idle", "active", "success" }) do
			for phase = 0, 3 do
				local lines, frame_width, frame_height = zodiac.frame(name, mood, phase)
				eq(width, frame_width)
				eq(height, frame_height)
				touches_bottom = touches_bottom or lines[height]:find("[^ ]") ~= nil
				for _, line in ipairs(lines) do
					touches_left = touches_left or line:sub(1, 1) ~= " "
					touches_right = touches_right or line:sub(-1) ~= " "
					eq(width, #line)
					assert(not line:find("[^\032-\126]"), name .. " contains non-ASCII characters")
				end
			end
		end
	end
	assert(touches_left and touches_right and touches_bottom, "canvas exceeds the largest animation bounds")
	eq("dragon", zodiac.choose("龙"))
	eq("rat", zodiac.choose("鼠"))
end)

test("year selection follows the twelve-year cycle with a Gregorian January boundary", function()
	local zodiac = require("sparks.zodiac")
	local expected =
		{ "rat", "ox", "tiger", "rabbit", "dragon", "snake", "horse", "goat", "monkey", "rooster", "dog", "pig" }
	for index, name in ipairs(expected) do
		eq(name, zodiac.choose("year", 2020 + index - 1))
		eq(name, zodiac.choose("year", 2032 + index - 1))
	end
	eq("horse", zodiac.choose("year", 2026))
	eq("goat", zodiac.choose("year", 2027))
	eq(zodiac.choose("year", tonumber(os.date("%Y"))), zodiac.choose("year"))
end)

test("every zodiac moves anatomical features beyond eye expressions", function()
	local zodiac = require("sparks.zodiac")
	for _, name in ipairs(zodiac.names()) do
		local base = zodiac.frame(name, "active", 0)
		local changed = false
		for phase = 1, 3 do
			local lines = zodiac.frame(name, "active", phase)
			for row, line in ipairs(lines) do
				for col = 1, #line do
					local a, b = base[row]:sub(col, col), line:sub(col, col)
					if a ~= b and ((a:match("[^ oO%^%-]") ~= nil) or (b:match("[^ oO%^%-]") ~= nil)) then
						changed = true
					end
				end
			end
		end
		assert(changed, name .. " only changes its eyes")
	end
end)

test("snake turns to flick its tongue horizontally in both directions without moving its coils", function()
	local zodiac = require("sparks.zodiac")
	local retracted, width, height = zodiac.frame("snake", "active", 0)
	local extended = zodiac.frame("snake", "active", 1)
	assert(not table.concat(retracted):find("--<", 1, true))
	assert(table.concat(extended):find("--<", 1, true))
	assert(zodiac.frame("snake", "active", 3)[height - 8]:find(">--", 1, true))
	for phase = 0, 3 do
		local lines, w, h = zodiac.frame("snake", "active", phase)
		eq(width, w)
		eq(height, h)
		for row = height - 4, height do
			eq(retracted[row], lines[row])
		end
	end
end)

test("chewing, scratching above the ears, and barking animate the requested body parts", function()
	local zodiac = require("sparks.zodiac")
	for _, gesture in ipairs({
		{ name = "ox", height = 11, moving_rows = { 7, 8 } },
		{ name = "monkey", height = 10, moving_rows = { 2 } },
		{ name = "dog", height = 12, moving_rows = { 8, 9 } },
	}) do
		local rest = zodiac.frame(gesture.name, "active", 0)
		local moving = zodiac.frame(gesture.name, "active", 1)
		for row, line in ipairs(rest) do
			if vim.tbl_contains(gesture.moving_rows, row - (#rest - gesture.height)) then
				assert(line ~= moving[row], gesture.name .. " did not animate its gesture")
			else
				eq(line, moving[row])
			end
		end
	end
	assert(zodiac.frame("dog", "active", 2)[9]:find(")))", 1, true))
end)

test("companion animates only during insert input and stays still in normal mode and after pauses", function()
	local companion = require("sparks.companion")
	local zodiac = require("sparks.zodiac")
	local uv = vim.uv or vim.loop
	local original_add, original_mode, original_now = clock.add, api.nvim_get_mode, uv.now
	local draw, mode, now = nil, "n", 1000
	clock.add = function(id, callback, ...)
		if id == "companion" then
			draw = callback
		else
			return original_add(id, callback, ...)
		end
	end
	api.nvim_get_mode = function()
		return { mode = mode, blocking = false }
	end
	uv.now = function()
		return now
	end
	local ok, err = xpcall(function()
		api.nvim_buf_set_lines(0, 0, -1, false, { "" })
		setup({ companion = { enabled = true, zodiac = "monkey" } })
		local elapsed = 0
		local function snapshot()
			elapsed = elapsed + 0.25
			draw(0.25, elapsed)
			local namespace = api.nvim_get_namespaces()["sparks.companion"]
			for _, win in ipairs(api.nvim_list_wins()) do
				local buf = api.nvim_win_get_buf(win)
				if #api.nvim_buf_get_extmarks(buf, namespace, 0, -1, {}) > 0 then
					return { lines = api.nvim_buf_get_lines(buf, 0, -1, false), row = api.nvim_win_get_config(win).row }
				end
			end
			error("missing companion")
		end
		local idle = snapshot()
		companion.activity(true)
		eq(idle, snapshot()) -- A test-success event must not animate normal mode.
		mode = "i"
		eq(idle, snapshot()) -- Entering insert mode alone is not input.
		companion.activity()
		local animated = false
		for _ = 1, 4 do
			animated = not vim.deep_equal(idle, snapshot()) or animated
		end
		assert(animated, "typing never animated the companion")
		now = now + 901
		eq(idle, snapshot())
		eq(idle, snapshot()) -- Paused insert mode returns to a stable frame.
		companion.activity()
		mode = "n"
		eq(idle, snapshot())
		mode = "i"
		eq(idle, snapshot()) -- Re-entering insert mode must not revive previous input.
		companion.activity()
		api.nvim_exec_autocmds("InsertLeave", { modeline = false })
		eq(idle, snapshot()) -- A fast escape/re-entry between frames also clears activity.
		eq(zodiac.frame("monkey", "idle", 0), idle.lines)
	end, debug.traceback)
	clock.add, api.nvim_get_mode, uv.now = original_add, original_mode, original_now
	companion.close()
	assert(ok, err)
end)

test("companion right padding is configurable in English character columns", function()
	api.nvim_buf_set_lines(0, 0, -1, false, { "" })
	for _, padding in ipairs({ 12, 5, 0 }) do
		setup({ companion = { enabled = true, zodiac = "horse", right_padding = padding } })
		local namespace = api.nvim_get_namespaces()["sparks.companion"]
		assert(vim.wait(200, function()
			for _, win in ipairs(api.nvim_list_wins()) do
				if #api.nvim_buf_get_extmarks(api.nvim_win_get_buf(win), namespace, 0, -1, {}) > 0 then
					local placement = api.nvim_win_get_config(win)
					eq(padding, api.nvim_win_get_width(placement.win) - placement.col - placement.width)
					return true
				end
			end
		end))
	end
	eq(false, pcall(setup, { companion = { right_padding = -1 } }))
	eq(false, pcall(setup, { companion = { right_padding = 1.5 } }))
end)

test("random zodiac is stable across setup and toggle and does not reseed particle randomness", function()
	local zodiac = require("sparks.zodiac")
	math.randomseed(343)
	local expected = math.random()
	math.randomseed(343)
	local selected = zodiac.choose("random")
	eq(expected, math.random())
	setup({ companion = { enabled = true, zodiac = "random" } })
	eq(selected, require("sparks.companion").selected())
	require("sparks.companion").toggle()
	require("sparks.companion").toggle()
	eq(selected, require("sparks.companion").selected())
	setup({ companion = { enabled = true, zodiac = "random" } })
	eq(selected, sparks.status().companion)
end)

test("separate Neovim sessions avoid repeating the previous random zodiac", function()
	local directory = vim.fn.tempname()
	vim.fn.mkdir(directory, "p")
	local command = {
		vim.v.progpath,
		"--headless",
		"--clean",
		"--cmd",
		"let $XDG_STATE_HOME = " .. vim.fn.string(directory),
		"-u",
		"tests/minimal_init.lua",
		"-c",
		"lua io.stdout:write(require('sparks.zodiac').choose('random')); vim.cmd('qa!')",
	}
	local first = vim.fn.system(command)
	eq(0, vim.v.shell_error)
	local second = vim.fn.system(command)
	eq(0, vim.v.shell_error)
	local names = require("sparks.zodiac").names()
	assert(vim.tbl_contains(names, first), "invalid first session choice: " .. first)
	assert(vim.tbl_contains(names, second), "invalid second session choice: " .. second)
	assert(first ~= second, "random zodiac repeated across consecutive sessions")
end)

test("fixed Chinese and English selections render the requested zodiac at its actual size", function()
	api.nvim_buf_set_lines(0, 0, -1, false, { "" })
	local zodiac = require("sparks.zodiac")
	local choices = zodiac.names()
	vim.list_extend(choices, { "龙", "牛" })
	for _, value in ipairs(choices) do
		setup({ companion = { enabled = true, zodiac = value } })
		local companion = require("sparks.companion")
		eq(zodiac.choose(value), companion.selected())
		companion.activity(true)
		local expected, width, height = zodiac.frame(companion.selected(), "idle")
		local namespace = api.nvim_get_namespaces()["sparks.companion"]
		assert(
			vim.wait(200, function()
				for _, win in ipairs(api.nvim_list_wins()) do
					local buf = api.nvim_win_get_buf(win)
					if #api.nvim_buf_get_extmarks(buf, namespace, 0, -1, {}) > 0 then
						eq(expected, api.nvim_buf_get_lines(buf, 0, -1, false))
						eq(width, api.nvim_win_get_width(win))
						eq(height, api.nvim_win_get_height(win))
						eq(math.max(0, api.nvim_win_get_width(0) - width - 12), api.nvim_win_get_config(win).col)
						return true
					end
				end
			end),
			"selected zodiac did not render: " .. value
		)
		companion.close()
	end
	local previous = config.options
	eq(false, pcall(setup, { companion = { zodiac = "unicorn" } }))
	eq(previous, config.options)
end)

test("the companion command selects zodiac modes without replacing personal options", function()
	setup({ triggers = { ["@"] = "nghuhu" } })
	vim.cmd("SparksCompanion 龙")
	eq("dragon", require("sparks.companion").selected())
	eq("nghuhu", config.options.triggers["@"])
	vim.cmd("SparksCompanion year")
	eq(require("sparks.zodiac").choose("year"), require("sparks.companion").selected())
	vim.cmd("SparksCompanion random")
	eq(require("sparks.zodiac").choose("random"), require("sparks.companion").selected())
	vim.cmd("SparksCompanion")
	eq(false, config.options.companion.enabled)
end)

test("the left-shifted large companion stays inside a narrow split", function()
	local origin = api.nvim_get_current_win()
	api.nvim_buf_set_lines(0, 0, -1, false, { "" })
	vim.cmd("vsplit")
	local target = api.nvim_get_current_win()
	local _, sprite_width = require("sparks.zodiac").frame("horse", "idle")
	api.nvim_win_set_width(target, sprite_width + 3)
	local ok, err = xpcall(function()
		setup({ companion = { enabled = true, zodiac = "horse" } })
		local namespace = api.nvim_get_namespaces()["sparks.companion"]
		assert(
			vim.wait(200, function()
				for _, win in ipairs(api.nvim_list_wins()) do
					if #api.nvim_buf_get_extmarks(api.nvim_win_get_buf(win), namespace, 0, -1, {}) > 0 then
						local placement = api.nvim_win_get_config(win)
						eq(target, placement.win)
						eq(0, placement.col)
						assert(placement.col + placement.width <= api.nvim_win_get_width(target))
						assert(placement.row + placement.height <= api.nvim_win_get_height(target))
						return true
					end
				end
			end),
			"large companion did not fit the narrow split"
		)
	end, debug.traceback)
	require("sparks.companion").close()
	if api.nvim_win_is_valid(target) then
		api.nvim_win_close(target, true)
	end
	api.nvim_set_current_win(origin)
	assert(ok, err)
end)

test("invalid scene references and non-finite budgets fail before replacing config", function()
	local original = config.options
	eq(false, pcall(setup, { scenes = { nope = { { effect = "missing" } } } }))
	eq(original, config.options)
	eq(false, pcall(setup, { performance = { frame_budget_ms = 0 / 0 } }))
	eq(original, config.options)
end)

if failures > 0 then
	error(string.format("%d of %d feature tests failed", failures, total))
end
io.stdout:write("1.." .. total .. "\n")
