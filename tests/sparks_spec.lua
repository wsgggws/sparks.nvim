local failures = 0
-- Geometry-specific regressions opt out of text avoidance where needed.
local function setup(options)
	return require("sparks").setup(vim.tbl_deep_extend("force", {
		wukong = { enabled = false },
		render = { avoid_text = false, prefer_whitespace = false },
	}, options or {}))
end
local tests = 0

local function test(name, fn)
	tests = tests + 1
	local ok, err = pcall(fn)
	if ok then
		io.stdout:write("ok " .. tests .. " - " .. name .. "\n")
	else
		failures = failures + 1
		io.stderr:write("not ok " .. tests .. " - " .. name .. "\n" .. tostring(err) .. "\n")
	end
end

local function eq(expected, actual)
	assert(
		vim.deep_equal(expected, actual),
		string.format("expected %s, got %s", vim.inspect(expected), vim.inspect(actual))
	)
end

local function find_sparks_window()
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		local buf = vim.api.nvim_win_get_buf(win)
		if vim.b[buf].sparks_overlay then
			return win, buf
		end
	end
end

local function overlay_contains(text)
	local _, buf = find_sparks_window()
	if not buf then
		return false
	end
	return table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n"):find(text, 1, true) ~= nil
end

local function wait_for_overlay()
	assert(
		vim.wait(100, function()
			return find_sparks_window() ~= nil
		end),
		"Sparks did not create an overlay"
	)
	return find_sparks_window()
end

local function in_insert(callback)
	local failure, called
	_G.sparks_spec_insert = function()
		called = true
		eq("i", vim.api.nvim_get_mode().mode)
		local ok, err = pcall(callback)
		if not ok then
			failure = err
		end
	end
	local keys = "i<Cmd>lua sparks_spec_insert()<CR><Esc>"
	vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), "xt", false)
	_G.sparks_spec_insert = nil
	assert(called, "insert callback did not run")
	assert(not failure, failure)
end

test("default setup keeps avoidance and particles without removed feature modules or idle jobs", function()
	local sparks = require("sparks")
	sparks.setup()
	local config = require("sparks.config")
	for _, key in ipairs({ "feedback", "phrases", "phrase_cooldown", "companion" }) do
		eq(nil, config.options[key])
	end
	eq(nil, config.options.combo.meter)
	eq(nil, sparks.highlight)
	eq(nil, vim.api.nvim_get_commands({}).SparksCompanion)
	eq(0, sparks.status().jobs)
	for _, flag in ipairs({ "avoid_text", "avoid_selection", "prefer_whitespace" }) do
		eq(true, config.options.render[flag])
	end
	for _, name in ipairs({ "feedback", "companion", "zodiac", "zodiac_motion" }) do
		eq(nil, package.loaded["sparks." .. name])
		eq({}, vim.api.nvim_get_runtime_file("lua/sparks/" .. name .. ".lua", false))
	end
	for _, effect in ipairs({ "firework", "ripple", "orbit", "sakura", "constellation", "debris" }) do
		eq(true, sparks.emit({ effect = effect, text = "玥", throttle = false }))
	end
	sparks.disable()
end)

test("Wukong has an independent switch, 30-minute reminders and a non-mapping public action", function()
	local sparks = require("sparks")
	local mappings = vim.api.nvim_get_keymap("n")
	sparks.setup()
	local options = require("sparks.config").options.wukong
	eq(true, options.enabled)
	eq(true, options.rest.enabled)
	eq(30, options.rest.interval)
	eq(mappings, vim.api.nvim_get_keymap("n"))
	eq(true, sparks.wukong_action("search"))
	eq("search", sparks.status().wukong.action)
	vim.cmd("SparksWukong off")
	eq(false, sparks.wukong_action("cloud"))
	eq(false, require("sparks.config").options.wukong.enabled)
	sparks.disable()
	eq(0, sparks.status().jobs)
end)

test("emit rejects events while Sparks is disabled", function()
	local sparks = require("sparks")
	setup({ enabled = false })
	local accepted, reason = sparks.emit({ effect = "confetti" })
	eq(false, accepted)
	eq("disabled", reason)
end)

test("callers can register and emit a custom effect", function()
	local sparks = require("sparks")
	setup({ enabled = true, enable_sound = false })

	local registered, register_error = sparks.register_effect("test-comet", {
		chars = { "*" },
		count = 1,
		life = { 2, 2 },
	})
	eq(true, registered)
	eq(nil, register_error)

	local accepted = sparks.emit({ effect = "test-comet", text = "T" })
	eq(true, accepted)

	local unknown, reason = sparks.emit({ effect = "does-not-exist" })
	eq(false, unknown)
	eq("unknown_effect", reason)
end)

test("setup accepts the four stable presets and rejects unknown presets", function()
	local sparks = require("sparks")
	for _, preset in ipairs({ "subtle", "power", "zen", "streamer" }) do
		local ok, result = pcall(setup, { preset = preset, enabled = false })
		eq(true, ok)
		eq(sparks, result)
	end

	local ok, err = pcall(setup, { preset = "missing" })
	eq(false, ok)
	assert(tostring(err):find("unknown preset", 1, true), tostring(err))
end)

test("position selects fixed or cursor rendering and preserves legacy modes", function()
	local sparks = require("sparks")
	local config = require("sparks.config")
	setup({ enabled = false })
	eq("right-center", config.options.position)
	eq("fixed", config.options.render.mode)
	eq(true, config.options.render.transparent)
	eq(true, config.options.render.show_text)
	eq("center", config.options.render.combo_position)

	setup({ enabled = false, position = "cursor" })
	eq("cursor", config.options.position)
	eq("cursor", config.options.render.mode)
	eq(true, config.options.render.transparent)
	eq(false, config.options.render.show_text)
	eq("top", config.options.render.combo_position)
	eq({ x = 1, y = 0 }, config.options.render.safe_radius)
	eq({ x = 2, y = 1 }, config.options.render.offset)

	setup({ enabled = false, position = "bottom-right" })
	eq("fixed", config.options.render.mode)

	setup({ enabled = false, position = "top-right", render = { mode = "cursor" } })
	eq("cursor", config.options.render.mode)
	eq(true, config.options.render.transparent)

	setup({ enabled = false, position = "bottom-right", render = { mode = "corner" } })
	eq("corner", config.options.render.mode)
	eq(false, config.options.render.transparent)
	eq(true, config.options.render.show_text)
	eq("center", config.options.render.combo_position)

	setup({
		enabled = false,
		render = {
			mode = "cursor",
			transparent = false,
			show_text = true,
			combo_position = "bottom",
			safe_radius = { x = 0, y = 2 },
			offset = { x = -3, y = -1 },
		},
	})
	eq(false, config.options.render.transparent)
	eq(true, config.options.render.show_text)
	eq("bottom", config.options.render.combo_position)
	eq({ x = 0, y = 2 }, config.options.render.safe_radius)
	eq({ x = -3, y = -1 }, config.options.render.offset)

	local ok, err = pcall(setup, { render = { safe_radius = { x = -1, y = 0 } } })
	eq(false, ok)
	assert(tostring(err):find("safe_radius", 1, true), tostring(err))
	local offset_ok, offset_err = pcall(setup, { render = { offset = { x = 0.5, y = 0 } } })
	eq(false, offset_ok)
	assert(tostring(offset_err):find("offset", 1, true), tostring(offset_err))
end)

test("fixed rendering supports right top, center, and bottom placement", function()
	local sparks = require("sparks")
	local target = vim.api.nvim_get_current_win()
	local target_width = vim.api.nvim_win_get_width(target)
	local target_height = vim.api.nvim_win_get_height(target)
	for _, case in ipairs({
		{
			position = "top-right",
			row = function()
				return 2
			end,
		},
		{
			position = "right-center",
			row = function(height)
				return math.floor((target_height - height) / 2)
			end,
		},
		{
			position = "bottom-right",
			row = function(height)
				return target_height - height
			end,
		},
	}) do
		setup({
			enabled = true,
			enable_combo = false,
			enable_sound = false,
			position = case.position,
			throttle = 0,
		})
		eq(true, sparks.emit({ effect = "sparkle", throttle = false }))
		local win = wait_for_overlay()
		local overlay = vim.api.nvim_win_get_config(win)
		eq(case.row(overlay.height), overlay.row)
		eq(target_width - overlay.width - 1, overlay.col)
	end
end)

test("v1 rejects unknown configured effects during setup", function()
	local sparks = require("sparks")
	eq("1.0.0", sparks.version)
	setup({ enabled = true, default_effect = "sparkle", enable_sound = false })
	local ok, err = pcall(setup, { default_effect = "missing" })
	eq(false, ok)
	assert(tostring(err):find("unknown default effect", 1, true), tostring(err))
	eq(true, sparks.emit({ force = true, throttle = false }))
end)

test("register_effect rejects malformed definitions", function()
	local sparks = require("sparks")
	local ok, err = sparks.register_effect("empty", { chars = {} })
	eq(false, ok)
	assert(tostring(err):find("chars", 1, true), tostring(err))
end)

test("cursor rendering stays near the cursor and preserves Unicode display width", function()
	local sparks = require("sparks")
	setup({
		enabled = true,
		enable_combo = false,
		enable_sound = false,
		position = "cursor",
		throttle = 0,
		render = { radius = 4 },
	})
	vim.api.nvim_buf_set_lines(0, 0, -1, false, { "界👩‍💻" })
	vim.api.nvim_win_set_cursor(0, { 1, 0 })
	eq(true, sparks.emit({ effect = "heart", text = "界👩‍💻" }))
	vim.wait(100, function()
		local win, buf = find_sparks_window()
		if not win then
			return false
		end
		local config = vim.api.nvim_win_get_config(win)
		local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
		return #lines == config.height and vim.fn.strdisplaywidth(lines[1] or "") == config.width
	end)

	local win, buf = find_sparks_window()
	assert(win, "Sparks did not create an overlay")
	local config = vim.api.nvim_win_get_config(win)
	eq(-3, config.row)
	eq(-6, config.col)
	for _, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
		eq(config.width, vim.fn.strdisplaywidth(line))
	end
	assert(not overlay_contains("界👩‍💻"), "cursor mode rendered input text over buffer content")
end)

test("cursor overlays keep empty cells transparent and particle cells opaque", function()
	local sparks = require("sparks")
	setup({
		enabled = true,
		enable_combo = false,
		enable_sound = false,
		position = "cursor",
		throttle = 0,
		render = { radius = 4 },
	})
	eq(true, sparks.emit({ effect = "sparkle", throttle = false }))
	local win = wait_for_overlay()
	eq(100, vim.api.nvim_get_option_value("winblend", { win = win }))
	eq(100, vim.api.nvim_get_hl(0, { name = "SparksTransparentFloat", link = false }).blend)
	eq(0, vim.api.nvim_get_hl(0, { name = "SparksString", link = false }).blend)

	local _, buf = find_sparks_window()
	local marks
	assert(
		vim.wait(100, function()
			marks = vim.api.nvim_buf_get_extmarks(buf, -1, 0, -1, { details = true })
			return #marks > 0
		end),
		"particle render did not create highlight marks"
	)
	local particle_hl = marks[1][4].hl_group
	assert(type(particle_hl) == "string", vim.inspect(particle_hl))
	eq(0, vim.api.nvim_get_hl(0, { name = particle_hl, link = false }).blend)

	setup({
		enabled = true,
		enable_combo = false,
		enable_sound = false,
		position = "cursor",
		throttle = 0,
		winblend = 23,
		render = { transparent = false },
	})
	eq(true, sparks.emit({ effect = "sparkle", throttle = false }))
	local opaque_win = wait_for_overlay()
	eq(23, vim.api.nvim_get_option_value("winblend", { win = opaque_win }))
end)

test("cursor overlays hide input text, move combos, and protect the cursor line", function()
	local sparks = require("sparks")
	local particles = require("sparks.particles")
	local registered, err = sparks.register_effect("safe-zone-probe", function(particle)
		particle.char = "S"
		particle.dx = 0
		particle.dy = 0
		particle.life = 20
	end)
	eq(true, registered)
	eq(nil, err)
	setup({
		enabled = true,
		enable_combo = true,
		combo_threshold = 1,
		enable_sound = false,
		position = "cursor",
		throttle = 0,
		render = { radius = 4 },
	})
	eq(true, sparks.emit({ effect = "safe-zone-probe", kind = "insert", text = "INPUT", throttle = false }))
	local _, buf = wait_for_overlay()
	assert(
		vim.wait(100, function()
			local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
			return (lines[1] or ""):find("x1", 1, true) ~= nil
		end),
		"cursor combo was not rendered at the top"
	)
	assert(not overlay_contains("INPUT"), "cursor mode rendered input text over buffer content")
	local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
	local config = require("sparks.config")
	local window = require("sparks.window")
	local center_y = math.floor((particles.height + 1) / 2)
	local center_x = math.floor((particles.width + 1) / 2)
	local cursor_x, cursor_y = window.cursor_cell(config.options)
	eq(center_x - 2, cursor_x)
	eq(center_y - 1, cursor_y)
	eq("   ", lines[cursor_y]:sub(cursor_x - 1, cursor_x + 1))
	eq("S", lines[center_y]:sub(center_x, center_x))

	setup({
		enabled = true,
		enable_combo = true,
		combo_threshold = 1,
		enable_sound = false,
		position = "cursor",
		throttle = 0,
		render = { combo_position = "none" },
	})
	eq(true, sparks.emit({ effect = "sparkle", kind = "insert", text = "HIDDEN", throttle = false }))
	wait_for_overlay()
	assert(not overlay_contains("x1"), "disabled combo label was rendered")
	assert(not overlay_contains("HIDDEN"), "disabled cursor text was rendered")
end)

test("corner overlays preserve configured opacity and centered text", function()
	local sparks = require("sparks")
	setup({
		enabled = true,
		enable_combo = false,
		enable_sound = false,
		throttle = 0,
		winblend = 37,
		render = { mode = "corner" },
	})
	eq(true, sparks.emit({ effect = "sparkle", text = "CORNER", throttle = false }))
	local win = wait_for_overlay()
	eq(37, vim.api.nvim_get_option_value("winblend", { win = win }))
	assert(
		vim.wait(100, function()
			return overlay_contains("CORNER")
		end),
		"corner mode stopped rendering event text"
	)
end)

test("corner rendering follows the active split and uses the true bottom edge", function()
	local sparks = require("sparks")
	setup({
		enabled = true,
		enable_combo = false,
		enable_sound = false,
		throttle = 0,
		render = { mode = "corner" },
		position = "bottom-right",
	})
	vim.cmd("vnew")
	local target = vim.api.nvim_get_current_win()
	local target_width = vim.api.nvim_win_get_width(target)
	local target_height = vim.api.nvim_win_get_height(target)
	eq(true, sparks.emit({ effect = "sparkle", throttle = false }))
	assert(
		vim.wait(100, function()
			local win = find_sparks_window()
			return win and vim.api.nvim_win_get_config(win).win == target
		end),
		"overlay did not follow the active split"
	)
	local win = find_sparks_window()
	local overlay = vim.api.nvim_win_get_config(win)
	eq(target_height - overlay.height, overlay.row)
	eq(target_width - overlay.width - 1, overlay.col)
	vim.cmd("wincmd p")
	local next_target = vim.api.nvim_get_current_win()
	assert(
		vim.wait(100, function()
			local moved = find_sparks_window()
			return moved and vim.api.nvim_win_get_config(moved).win == next_target
		end),
		"active overlay did not migrate after switching splits"
	)
	vim.api.nvim_win_close(target, true)
end)

test("combo restarts after its timeout", function()
	local sparks = require("sparks")
	setup({
		enabled = true,
		enable_combo = true,
		combo_threshold = 1,
		combo_timeout = 20,
		enable_sound = false,
		throttle = 0,
	})
	sparks.emit({ effect = "sparkle", kind = "insert", text = "A", throttle = false })
	sparks.emit({ effect = "sparkle", kind = "insert", text = "B", throttle = false })
	assert(
		vim.wait(100, function()
			return overlay_contains("x2")
		end),
		"combo did not reach x2"
	)
	vim.wait(30)
	sparks.emit({ effect = "sparkle", kind = "insert", text = "C", throttle = false })
	assert(
		vim.wait(100, function()
			return overlay_contains("x1")
		end),
		"combo did not restart at x1"
	)
end)

test("SparksToggle controls subsequent emissions", function()
	local sparks = require("sparks")
	setup({ enabled = true, enable_sound = false })
	vim.cmd("SparksToggle")
	local accepted, reason = sparks.emit({ effect = "sparkle", force = true, throttle = false })
	eq(false, accepted)
	eq("disabled", reason)
	vim.cmd("SparksToggle")
	eq(true, sparks.emit({ effect = "sparkle", force = true, throttle = false }))
end)

test("save integration animates only while editing", function()
	local sparks = require("sparks")
	setup({
		enabled = true,
		enable_sound = false,
		integrations = { save = { enabled = true, effect = "sparkle" } },
	})
	vim.api.nvim_exec_autocmds("BufWritePost", { buffer = 0 })
	eq(0, sparks.status().jobs)
	in_insert(function()
		vim.api.nvim_exec_autocmds("BufWritePost", { buffer = 0 })
		assert(
			vim.wait(100, function()
				return find_sparks_window() ~= nil
			end),
			"save did not create feedback"
		)
	end)
end)

test("clearing diagnostics animates only while editing", function()
	local sparks = require("sparks")
	setup({
		enabled = true,
		enable_sound = false,
		integrations = { diagnostics_clear = { enabled = true, effect = "confetti" } },
	})
	in_insert(function()
		local namespace = vim.api.nvim_create_namespace("sparks-test-diagnostics")
		local buf = vim.api.nvim_get_current_buf()
		vim.diagnostic.set(
			namespace,
			buf,
			{ { lnum = 0, col = 0, message = "error", severity = vim.diagnostic.severity.ERROR } }
		)
		vim.wait(50)
		vim.diagnostic.reset(namespace, buf)
		assert(
			vim.wait(150, function()
				return find_sparks_window() ~= nil
			end),
			"diagnostics clear did not create feedback"
		)
	end)
end)

test("test-success integration respects edit mode while manual preview remains available", function()
	local sparks = require("sparks")
	setup({
		enabled = true,
		enable_sound = false,
		integrations = {
			test_success = { enabled = true, effect = "fire", user_events = { "SparksSpecPassed" } },
		},
	})
	vim.api.nvim_exec_autocmds("User", { pattern = "SparksSpecPassed" })
	eq(0, sparks.status().jobs)
	in_insert(function()
		vim.api.nvim_exec_autocmds("User", { pattern = "SparksSpecPassed" })
		assert(
			vim.wait(100, function()
				return find_sparks_window() ~= nil
			end),
			"test-success event did not create feedback"
		)
	end)
	vim.cmd("SparksPreview")
	assert(
		vim.wait(100, function()
			return find_sparks_window() ~= nil
		end),
		"preview did not create feedback"
	)
end)

test("user Lua mappings reach Wukong endpoints without animating later programmatic commands", function()
	local api, sparks = vim.api, require("sparks")
	setup({ wukong = { enabled = true, rest = { enabled = false } }, show_on_insert = false })
	local lines = {}
	for i = 1, 100 do
		lines[i] = "line " .. i
	end
	api.nvim_buf_set_lines(0, 0, -1, false, lines)
	local mappings = {
		{ "G", "G", 1, 100 },
		{ "gg", "gg", 0, 1 },
		{ "20G", "G", 19 / 99, 20 },
		{ "<F12>", "G", 1, 100 },
		{ "<F12>", "gg", 0, 1, "<Cmd>normal! gg<CR>" },
	}
	local failure
	for _, case in ipairs(mappings) do
		local lhs = case[1] == "<F12>" and "<F12>" or case[2]
		vim.keymap.set("n", lhs, case[5] or function()
			vim.cmd("normal! " .. (vim.v.count > 0 and vim.v.count or "") .. case[2])
		end)
		local ok, err = pcall(function()
			api.nvim_win_set_cursor(0, { 50, 0 })
			assert(sparks.wukong_action({ kind = "climb", target = 0.5 }))
			vim.wait(150)
			api.nvim_feedkeys(api.nvim_replace_termcodes(case[1], true, false, true), "xt", false)
			vim.wait(500)
			eq(case[4], api.nvim_win_get_cursor(0)[1])
			assert(math.abs(sparks.status().wukong.position - case[3]) < 0.001, case[1] .. " lost the motion")
			vim.cmd("normal! " .. (case[3] == 0 and "G" or "gg"))
			vim.wait(400)
			assert(math.abs(sparks.status().wukong.position - case[3]) < 0.001, "programmatic motion animated")
		end)
		vim.keymap.del("n", lhs)
		failure = failure or (not ok and err or nil)
	end
	sparks.disable()
	assert(not failure, failure)
end)

test("counted native movement climbs without staff effects through the public interface", function()
	local api, sparks = vim.api, require("sparks")
	setup({ wukong = { enabled = true, rest = { enabled = false } }, show_on_insert = false })
	local lines = {}
	for i = 1, 100 do
		lines[i] = "line " .. i
	end
	api.nvim_buf_set_lines(0, 0, -1, false, lines)
	api.nvim_win_set_cursor(0, { 50, 0 })
	assert(sparks.wukong_action({ kind = "climb", target = 0.5 }))
	vim.wait(150)
	api.nvim_feedkeys("5j", "xt", false)
	require("sparks.wukong_actions").flush()
	local state = sparks.status().wukong
	local ok = state.action == "climb" and state.target > 0.5 and api.nvim_win_get_cursor(0)[1] == 55
	sparks.disable()
	assert(ok, "5j did not climb without a staff while preserving its native movement")
end)

test("yy starts a staff twirl without adding edits or moving Wukong", function()
	local api, sparks = vim.api, require("sparks")
	setup({ wukong = { enabled = true, rest = { enabled = false } }, show_on_insert = false })
	api.nvim_buf_set_lines(0, 0, -1, false, { "yank this line", "keep this line" })
	api.nvim_win_set_cursor(0, { 1, 0 })
	local before, tick = api.nvim_buf_get_lines(0, 0, -1, false), api.nvim_buf_get_changedtick(0)
	local position = sparks.status().wukong.position
	api.nvim_feedkeys("yy", "xt", false)
	require("sparks.wukong_actions").flush()
	local state = sparks.status().wukong
	local ok = state.action == "twirl" and state.target == position and api.nvim_buf_get_changedtick(0) == tick
	eq(before, api.nvim_buf_get_lines(0, 0, -1, false))
	eq("yank this line\n", vim.fn.getreg('"'))
	sparks.disable()
	assert(ok, "yy did not twirl the staff with native yank behavior intact")
end)

test("every staff action opens with the same diagonal grip in the actual float", function()
	local api, sparks = vim.api, require("sparks")
	for _, kind in ipairs({ "staff", "vault", "sweep", "reverse", "stow", "twirl" }) do
		setup({ wukong = { enabled = true, rest = { enabled = false } }, show_on_insert = false })
		assert(sparks.wukong_action(kind))
		assert(
			vim.wait(80, function()
				local actor = sparks.status().wukong.surfaces.actor
				if not actor then
					return false
				end
				local marks = api.nvim_buf_get_extmarks(
					api.nvim_win_get_buf(actor.win),
					api.nvim_get_namespaces()["sparks.wukong.art"],
					0,
					-1,
					{ details = true }
				)
				local ink = {}
				for _, mark in ipairs(marks) do
					if mark[2] == 6 then
						ink[#ink + 1] = mark[4].virt_text[1][1]
					end
				end
				return table.concat(ink) == "╲o╯┻╰╮"
			end),
			kind .. " did not begin with the diagonal staff grip"
		)
	end
	sparks.disable()
end)

test("integrations can opt into normal-mode firing via only_in_insert = false", function()
	local sparks = require("sparks")
	setup({
		enabled = true,
		enable_sound = false,
		integrations = { save = { enabled = true, effect = "sparkle", only_in_insert = false } },
	})
	vim.api.nvim_exec_autocmds("BufWritePost", { buffer = 0 })
	assert(
		vim.wait(100, function()
			return find_sparks_window() ~= nil
		end),
		"normal-mode save integration did not animate when only_in_insert = false"
	)
	sparks.disable()
end)

test("delayed expression textobjects and other multi-key commands preserve native editing", function()
	local job = vim.fn.jobstart(
		{ vim.v.progpath, "--embed", "--headless", "--clean", "-u", "tests/minimal_init.lua", "-i", "NONE" },
		{ rpc = true }
	)
	local function remote(code, args)
		return vim.rpcrequest(job, "nvim_exec_lua", code, args or {})
	end
	local ok, err = pcall(function()
		remote([=[
			_G.sparks_input_errors = {}
			vim.notify = function(msg)
				if tostring(msg):find("sparks.nvim", 1, true) then table.insert(_G.sparks_input_errors, tostring(msg)) end
			end
			for _, prefix in ipairs({ "i", "a" }) do
				vim.keymap.set({ "o", "x" }, prefix, function()
					-- Let queued frames run under the same textlock as plugin textobjects.
					vim.wait(80)
					local char = vim.fn.getcharstr()
					return char == "\027" and "<Esc>" or prefix .. char
				end, { expr = true })
			end
			vim.keymap.set("n", "<F6>", function()
				vim.wait(80)
				return "f" .. vim.fn.getcharstr()
			end, { expr = true })
		]=])
		local cases = {
			{ "inner single quotes", { "y", "i", "'" }, "single", "single quoted" },
			{ "around single quotes", { "y", "a", "'" }, "single", " 'single quoted'" },
			{ "delete single quotes", { "d", "i", "'" }, "single" },
			{ "change single quotes", { "c", "i", "'", "changed", "<Esc>" }, "single" },
			{ "inner quotes", { "y", "i", '"' }, "hello", "hello world" },
			{ "around quotes", { "y", "a", '"' }, "hello" },
			{ "delete inner", { "d", "i", '"' }, "hello" },
			{ "delete around", { "d", "a", '"' }, "hello" },
			{ "change inner", { "c", "i", '"', "changed", "<Esc>" }, "hello" },
			{ "inner parentheses", { "y", "i", "(" }, "alpha" },
			{ "around parentheses", { "d", "a", "(" }, "alpha" },
			{ "named register", { '"', "a", "y", "i", '"' }, "hello" },
			{ "forced character motion", { "y", "v", "i", '"' }, "hello" },
			{ "uppercase operator", { "g", "U", "i", '"' }, "hello" },
			{ "word change", { "c", "a", "w", "changed", "<Esc>" }, "hello" },
			{ "counted deletion", { "d", "2", "w" }, "alpha" },
			{ "counted yank", { "2", "y", "y" }, "hello" },
			{ "find argument", { "f", '"' }, "hello" },
			{ "replace argument", { "r", "X" }, "hello" },
			{ "mapped find argument", { "<F6>", '"' }, "hello" },
			{ "visual inner single quotes", { "v", "i", "'", "y" }, "single", "single quoted" },
			{ "canceled textobject", { "y", "i", "<Esc>" }, "single", "sentinel" },
		}
		for _, case in ipairs(cases) do
			local reference
			for _, enabled in ipairs({ false, true }) do
				remote(
					[=[
					local enabled, focus = ...
					require("sparks").setup({ show_on_insert = false, show_on_delete = false, wukong = { enabled = enabled, rest = { enabled = false } } })
					local buf = vim.api.nvim_create_buf(true, false)
					vim.api.nvim_set_current_buf(buf)
					local line = [[local text = "hello world"; local other = 'single quoted'; call(alpha beta)]]
					vim.api.nvim_buf_set_lines(buf, 0, -1, false, { line, "second line", "third line" })
					vim.api.nvim_win_set_cursor(0, { 1, line:find(focus, 1, true) - 1 })
					vim.fn.setreg('"', "sentinel"); vim.fn.setreg("a", "named sentinel")
					_G.sparks_input_errors = {}
					_G.sparks_input_tick = vim.api.nvim_buf_get_changedtick(buf)
					_G.sparks_input_undo = vim.fn.undotree().seq_cur
					if enabled then require("sparks").wukong_action({ kind = "twirl", count = 5 }) end
				]=],
					{ enabled, case[3] }
				)
				vim.wait(40)
				for _, key in ipairs(case[2]) do
					vim.rpcrequest(job, "nvim_input", key)
					vim.wait((key == "i" or key == "a") and 250 or 100)
				end
				local result = remote([=[return {
					text = vim.api.nvim_buf_get_lines(0, 0, -1, false), cursor = vim.api.nvim_win_get_cursor(0),
					register = vim.fn.getreg('"'), regtype = vim.fn.getregtype('"'), named = vim.fn.getreg("a"),
					mode = vim.api.nvim_get_mode().mode, tick = vim.api.nvim_buf_get_changedtick(0) - _G.sparks_input_tick,
					undo = vim.fn.undotree().seq_cur - _G.sparks_input_undo, errors = _G.sparks_input_errors,
				}]=])
				assert(
					result.mode == "n" and #result.errors == 0,
					case[1] .. " did not finish cleanly: " .. vim.inspect(result)
				)
				if case[4] then
					eq(case[4], result.register)
				end
				if reference then
					assert(
						vim.deep_equal(reference, result),
						case[1] .. " differs with Wukong enabled: " .. vim.inspect(result)
					)
				else
					reference = result
				end
			end
		end
	end)
	vim.fn.jobstop(job)
	assert(ok, err)
end)

if failures > 0 then
	error(string.format("%d of %d tests failed", failures, tests))
end

io.stdout:write(string.format("1..%d\n", tests))
