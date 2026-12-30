local api = vim.api
local sparks = require("sparks")
local config = require("sparks.config")
local particles = require("sparks.particles")
local clock = require("sparks.clock")
local failures, total = 0, 0
-- Geometry-specific regressions opt out of avoidance where needed.
local function setup(options)
	return sparks.setup(vim.tbl_deep_extend("force", {
		wukong = { enabled = false },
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

local function press(key)
	for _, mapping in ipairs(api.nvim_buf_get_keymap(0, "n")) do
		if mapping.lhs == key then
			mapping.callback()
			return
		end
	end
	error("missing gallery mapping " .. key)
end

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

test("real edit input preserves Unicode, combo bursts and deletion debris and stops on escape", function()
	setup({ show_on_insert = true, show_on_delete = true, enable_shake = true, throttle = 0 })
	vim.v.errmsg = ""
	api.nvim_buf_set_lines(0, 0, -1, false, { "" })
	local failure, stages = nil, {}
	_G.sparks_edit_check = function(stage)
		local ok, err = pcall(function()
			eq("i", api.nvim_get_mode().mode)
			if stage == "delete" then
				api.nvim_exec_autocmds("TextChangedI", { buffer = 0 })
				local debris = false
				for _, particle in ipairs(particles.particles) do
					debris = debris or particle.type == "debris"
				end
				assert(debris, "deleted text did not become debris")
			else
				assert(vim.wait(100, function()
					return require("sparks.window").is_valid()
				end))
				assert(#particles.particles > 0)
			end
			stages[stage] = true
		end)
		if not ok then
			failure = err
		end
	end
	local keys =
		"i你好abc<Cmd>lua sparks_edit_check('insert')<CR>1234567890abc<Cmd>lua sparks_edit_check('combo')<CR><BS><BS><Cmd>lua sparks_edit_check('delete')<CR><Esc>"
	api.nvim_feedkeys(api.nvim_replace_termcodes(keys, true, false, true), "xt", false)
	_G.sparks_edit_check = nil
	assert(not failure, failure)
	assert(stages.insert and stages.combo and stages.delete)
	eq("你好abc1234567890a", api.nvim_get_current_line())
	vim.wait(60) -- A scheduled start from InsertCharPre must not reopen in normal mode.
	eq(false, require("sparks.window").is_valid())
	eq(0, #particles.particles)
	eq(0, clock.stats().jobs)
	eq("", vim.v.errmsg)
end)

test("normal edits and former phrase text do not start independent animations", function()
	setup({ show_on_insert = false, show_on_delete = false })
	api.nvim_buf_set_lines(0, 0, -1, false, { "abc" })
	api.nvim_win_set_cursor(0, { 1, 0 })
	vim.cmd("normal! yy")
	api.nvim_exec_autocmds("TextChanged", { buffer = 0 })
	api.nvim_exec_autocmds("CursorMoved", { buffer = 0 })
	api.nvim_feedkeys(api.nvim_replace_termcodes("A:spark:<Esc>", true, false, true), "xt", false)
	vim.wait(80)
	eq(0, #particles.particles)
	eq(0, clock.stats().jobs)
	eq(false, require("sparks.window").is_valid())
end)

test("replace-mode input plays fireworks and closes them on escape", function()
	setup({ default_effect = "firework" })
	api.nvim_buf_set_lines(0, 0, -1, false, { "abc" })
	api.nvim_win_set_cursor(0, { 1, 0 })
	local checked, failure
	_G.sparks_replace_check = function()
		local ok, err = pcall(function()
			assert(api.nvim_get_mode().mode:match("^R"))
			assert(vim.wait(100, function()
				return require("sparks.window").is_valid()
			end))
			assert(#particles.particles > 0)
			eq("firework", particles.particles[1].type)
			checked = true
		end)
		if not ok then
			failure = err
		end
	end
	local keys = "RZ<Cmd>lua sparks_replace_check()<CR><Esc>"
	api.nvim_feedkeys(api.nvim_replace_termcodes(keys, true, false, true), "xt", false)
	_G.sparks_replace_check = nil
	assert(not failure, failure)
	assert(checked, "replace-mode check did not run")
	eq("Zbc", api.nvim_get_current_line())
	vim.wait(40)
	eq(0, clock.stats().jobs)
	eq(false, require("sparks.window").is_valid())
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

test("invalid scene references and non-finite budgets fail before replacing config", function()
	local original = config.options
	eq(false, pcall(setup, { scenes = { nope = { { effect = "missing" } } } }))
	eq(original, config.options)
	eq(false, pcall(setup, { performance = { frame_budget_ms = 0 / 0 } }))
	eq(original, config.options)
end)

test("fireworks in insert mode never interfere with typing, deletions, or insert expr mappings", function()
	local job = vim.fn.jobstart(
		{ vim.v.progpath, "--embed", "--headless", "--clean", "-u", "tests/minimal_init.lua", "-i", "NONE" },
		{ rpc = true }
	)
	local function remote(code, args)
		return vim.rpcrequest(job, "nvim_exec_lua", code, args or {})
	end
	local ok, err = pcall(function()
		remote([=[
			_G.sparks_insert_errors = {}
			vim.notify = function(msg)
				if tostring(msg):find("sparks.nvim", 1, true) then
					table.insert(_G.sparks_insert_errors, tostring(msg))
				end
			end
			-- Simulate an autopairs/completion insert <expr> mapping that holds textlock briefly.
			vim.keymap.set("i", "(", function()
				vim.wait(45)
				return "()<Left>"
			end, { expr = true })
		]=])
		local sequence = {
			"i",
			"hello ",
			"世界",
			"<BS>",
			"界(",
			"x",
			"<Right>",
			" word1 word2",
			"<C-w>",
			"<CR>",
			"temp line",
			"<C-u>",
			"keep",
			"<Left>",
			"<Del>",
			"<Esc>",
		}
		local reference
		for _, enabled in ipairs({ false, true }) do
			remote(
				[=[
					local enabled = ...
					require("sparks").setup({
						enabled = enabled,
						default_effect = "firework",
						show_on_insert = true,
						show_on_delete = true,
						enable_sound = false,
						throttle = 0,
						wukong = { enabled = enabled, rest = { enabled = false } },
					})
					local buf = vim.api.nvim_create_buf(true, false)
					vim.api.nvim_set_current_buf(buf)
					vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "" })
					vim.v.errmsg = ""
					_G.sparks_insert_errors = {}
				]=],
				{ enabled }
			)
			for _, chunk in ipairs(sequence) do
				vim.rpcrequest(job, "nvim_input", chunk)
				vim.wait(chunk == "(" and 90 or 25)
			end
			vim.wait(60)
			local result = remote([=[return {
				lines = vim.api.nvim_buf_get_lines(0, 0, -1, false),
				cursor = vim.api.nvim_win_get_cursor(0),
				mode = vim.api.nvim_get_mode().mode,
				errmsg = vim.v.errmsg,
				errors = _G.sparks_insert_errors,
			}]=])
			eq("n", result.mode)
			eq("", result.errmsg)
			eq(0, #result.errors)
			if reference then
				eq(reference, result)
			else
				reference = result
			end
		end
	end)
	vim.fn.jobstop(job)
	assert(ok, err)
end)

if failures > 0 then
	error(string.format("%d of %d feature tests failed", failures, total))
end
io.stdout:write("1.." .. total .. "\n")
