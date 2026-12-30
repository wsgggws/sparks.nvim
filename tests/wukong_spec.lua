local api = vim.api
local sparks = require("sparks")
local clock = require("sparks.clock")
local total, failures = 0, 0

local function eq(a, b)
	assert(vim.deep_equal(a, b), "expected " .. vim.inspect(a) .. ", got " .. vim.inspect(b))
end

local function keys(text)
	api.nvim_feedkeys(api.nvim_replace_termcodes(text, true, false, true), "xt", false)
	require("sparks.wukong_actions").flush()
end

local function state()
	return sparks.status().wukong
end

local function test(name, fn)
	total = total + 1
	local ok, err = xpcall(function()
		sparks.setup({
			show_on_insert = false,
			show_on_delete = false,
			enable_sound = false,
			wukong = { rest = { enabled = false } },
		})
		local lines = {}
		for row = 1, 100 do
			lines[row] = "alpha beta needle delta " .. row
		end
		api.nvim_buf_set_lines(0, 0, -1, false, lines)
		api.nvim_win_set_cursor(0, { 50, 10 })
		assert(sparks.wukong_action({ kind = "climb", target = 0.5 }))
		vim.wait(150)
		fn()
	end, debug.traceback)
	sparks.disable()
	vim.g.sparks_enabled, vim.b.sparks_enabled = nil, nil
	if ok then
		io.stdout:write("ok " .. total .. " - " .. name .. "\n")
	else
		failures = failures + 1
		io.stderr:write("not ok " .. total .. " - " .. name .. "\n" .. err .. "\n")
	end
end

test("native h/k move up and j/l move down without remapping or editing the file", function()
	local before = api.nvim_buf_get_lines(0, 0, -1, false)
	local mappings, undo = api.nvim_get_keymap("n"), vim.fn.undotree().seq_cur
	for _, key in ipairs({ "h", "k", "j", "l" }) do
		local start = state().target
		keys(key)
		if key == "h" or key == "k" then
			assert(state().target < start, key)
		else
			assert(state().target > start, key)
		end
	end
	eq(before, api.nvim_buf_get_lines(0, 0, -1, false))
	eq(undo, vim.fn.undotree().seq_cur)
	eq(mappings, api.nvim_get_keymap("n"))
end)

test("word motions accelerate, counts coalesce, and direct line targets land proportionally", function()
	keys("w")
	assert(state().target >= 0.56)
	keys("b")
	assert(state().target <= 0.51)
	keys("5j")
	assert(state().target > 0.55 and state().target <= 1)
	keys("gg")
	eq(0, state().target)
	keys("G")
	eq(1, state().target)
	keys("42gg")
	assert(math.abs(state().target - 41 / 99) < 0.001)
	keys("75G")
	assert(math.abs(state().target - 74 / 99) < 0.001)
	vim.wait(500)
	eq("idle", state().action)
	eq(0, clock.stats().jobs)
end)

test("file boundaries do not prevent climbing, while unsupported combinations stay quiet", function()
	api.nvim_win_set_cursor(0, { 1, 0 })
	keys("h")
	assert(state().target < 0.5)
	vim.wait(150)
	eq("idle", state().action)
	keys("fk")
	eq("idle", state().action)
	keys("<C-f>")
	eq("idle", state().action)
	keys("zz")
	eq("idle", state().action)
	keys("yj")
	eq("idle", state().action)
end)

test("single h/j steps visibly move at different heights even in short windows", function()
	local actor = require("sparks.wukong")
	local function row()
		actor.refresh()
		return assert(state().surfaces.actor).row
	end
	for _, start in ipairs({ 0.5, 0.6 }) do
		for _, key in ipairs({ "h", "j" }) do
			assert(sparks.wukong_action({ kind = "climb", target = start }))
			vim.wait(150)
			local before = row()
			keys(key)
			vim.wait(180)
			assert(key == "h" and row() < before or key == "j" and row() > before, key .. " did not visibly move")
		end
	end
	vim.cmd("split")
	local split = api.nvim_get_current_win()
	api.nvim_win_set_height(split, require("sparks.wukong_art").height_for() + 8)
	assert(sparks.wukong_action({ kind = "climb", target = 0.5 }))
	vim.wait(150)
	local before = row()
	keys("j")
	vim.wait(180)
	local after = row()
	api.nvim_win_close(split, true)
	assert(after > before, "short-window single step was rounded away")
end)

test("the whole actor keeps three blank rows above and below, including after resizing", function()
	local actor = require("sparks.wukong")
	local function bounds(target)
		assert(sparks.wukong_action({ kind = "cloud", target = target }))
		vim.wait(450)
		actor.refresh()
		local surface = assert(state().surfaces.actor)
		local placement = api.nvim_win_get_config(surface.win)
		local height = api.nvim_win_get_height(0)
		assert(surface.row >= 3, "actor is too close to the top")
		assert(surface.row + placement.height <= height - 3, "actor is too close to the bottom")
	end
	bounds(0)
	bounds(1)
	vim.cmd("split")
	local split = api.nvim_get_current_win()
	local min_height = require("sparks.wukong_art").height_for() + 6
	api.nvim_win_set_height(split, min_height)
	bounds(0)
	bounds(1)
	api.nvim_win_set_height(split, min_height - 1)
	actor.refresh()
	eq(nil, state().surfaces.actor)
	api.nvim_win_close(split, true)
end)

test("gg/G always reach tree endpoints even when the file cursor cannot move", function()
	api.nvim_win_set_cursor(0, { 1, 0 })
	keys("gg")
	eq(0, state().target)
	vim.wait(400)
	assert(state().position < 0.001)
	assert(sparks.wukong_action({ kind = "climb", target = 0.5 }))
	vim.wait(150)
	api.nvim_win_set_cursor(0, { 100, 0 })
	keys("G")
	eq(1, state().target)
	vim.wait(400)
	assert(state().position > 0.999)
end)

test("LazyVim expression mappings for j/k and display-line motions climb correctly", function()
	vim.keymap.set("n", "j", "v:count == 0 ? 'gj' : 'j'", { expr = true })
	vim.keymap.set("n", "k", "v:count == 0 ? 'gk' : 'k'", { expr = true })
	keys("j")
	local down = state().target
	keys("k")
	local up = state().target
	vim.keymap.del("n", "j")
	vim.keymap.del("n", "k")
	assert(down > 0.5, "mapped gj did not climb down")
	assert(up < down, "mapped gk did not climb up")
end)

test("reversing direction cancels the previous destination immediately", function()
	keys("20j")
	local before = state().position
	keys("h")
	assert(state().target < before, "h kept moving toward the old downward destination")
end)

test("line-start/end and backward-word extensions preserve native cursor behavior", function()
	keys("$")
	eq("staff", state().action)
	eq(#api.nvim_get_current_line() - 1, api.nvim_win_get_cursor(0)[2])
	assert(state().target > 0.5)
	keys("0")
	eq(0, api.nvim_win_get_cursor(0)[2])
	local top = state().target
	assert(top < 0.5)
	keys("^")
	assert(state().target <= top)
	assert(sparks.wukong_action({ kind = "climb", target = 0.5 }))
	vim.wait(150)
	api.nvim_win_set_cursor(0, { 50, 15 })
	local before = state().target
	keys("ge")
	assert(api.nvim_win_get_cursor(0)[2] < 15)
	assert(state().target < before)
end)

test("mapped motions retain native behavior while macros and normal commands stay quiet", function()
	local start = api.nvim_win_get_cursor(0)
	vim.keymap.set("n", "<F12>", "2j")
	keys("<F12>")
	vim.keymap.del("n", "<F12>")
	eq(start[1] + 2, api.nvim_win_get_cursor(0)[1])
	assert(state().target > 0.5)
	vim.wait(150)
	local target = state().target
	vim.cmd("normal! 2k")
	require("sparks.wukong_actions").flush()
	eq(target, state().target)
	eq("idle", state().action)
	local register = vim.fn.getreg("q")
	vim.fn.setreg("q", "jj")
	keys("@q<Esc>") -- Neovim releases reg_executing() on the next typed key.
	vim.fn.setreg("q", register)
	eq(target, state().target)
	eq("idle", state().action)
end)

test("confirmed search lights the eyes while incremental and canceled searches stay quiet", function()
	api.nvim_win_set_cursor(0, { 50, 0 })
	keys("/needle<CR>")
	eq("search", state().action)
	vim.wait(250)
	keys("n")
	eq("search", state().action)
	vim.wait(250)
	local before = state().target
	keys("/alpha<Esc>")
	eq("idle", state().action)
	eq(before, state().target)
end)

test("search entry and query edits hold a still left-facing lookout, then leave cleanly", function()
	local art = require("sparks.wukong_art")
	local seen, failure = {}, nil
	local group = api.nvim_create_augroup("SparksLookoutSpec", { clear = true })
	api.nvim_create_autocmd({ "CmdlineEnter", "CmdlineChanged" }, {
		group = group,
		callback = function()
			local ok, err = pcall(function()
				vim.wait(100)
				local kind = vim.fn.getcmdtype()
				if kind == "/" or kind == "?" then
					eq("lookout", state().action)
					local surface = assert(state().surfaces.actor)
					local row, position = surface.row, state().position
					vim.wait(80)
					eq(row, assert(state().surfaces.actor).row)
					eq(position, state().position)
					eq(0, clock.stats().jobs)
					seen[kind] = (seen[kind] or 0) + 1
				else
					eq(nil, state().surfaces.actor)
					seen.command = true
				end
			end)
			failure = failure or (not ok and err or nil)
		end,
	})
	keys("j/needleX<BS><Esc>") -- Search entry must stop an already running climb.
	vim.wait(100)
	eq("idle", state().action)
	keys("?needleX<BS><CR>")
	eq("search", state().action)
	vim.wait(250)
	keys(":<Esc>")
	api.nvim_del_augroup_by_id(group)
	assert(not failure, failure)
	assert(seen["/"] >= 4 and seen["?"] >= 4 and seen.command)
	local pose = art.frame("lookout", 0, false, 0, "unicode")
	for phase = 1, 3 do
		eq(pose, art.frame("lookout", phase, false, 0, "unicode"))
	end
	assert(pose[4]:find("╭━o╱◉", 1, true), "unicode lookout needs a one-hand visor shading the eye")
	assert(pose[4]:find("◉", 1, true) < pose[4]:find("◡)", 1, true), "unicode lookout must face left")
	assert(pose[5]:find("│", 1, true) < pose[5]:find("╰─_", 1, true), "unicode lookout needs a raised forearm")
	eq(13, art.width("lookout", "unicode"))
	local ascii_pose = art.frame("lookout", 0, false, 0, "ascii")
	assert(ascii_pose[2]:find(",--o/o@)", 1, true), "ascii lookout needs a one-hand visor shading the eye")
	assert(ascii_pose[2]:find("o", 1, true) < ascii_pose[2]:find("@", 1, true), "ascii lookout must face left")
end)

test("insert and replace hide the actor, escape restores it, and idle stops frame jobs", function()
	vim.cmd("redraw")
	assert(vim.wait(250, function()
		return state().surfaces.actor ~= nil
	end))
	local checked, failure
	_G.sparks_wukong_insert = function()
		local ok, err = pcall(function()
			vim.wait(180)
			eq(nil, state().surfaces.actor)
			eq(0, clock.stats().jobs)
			checked = true
		end)
		if not ok then
			failure = err
		end
	end
	keys("i<Cmd>lua sparks_wukong_insert()<CR><Esc>")
	_G.sparks_wukong_insert = nil
	assert(checked and not failure, failure)
	assert(vim.wait(250, function()
		return state().surfaces.actor ~= nil and clock.stats().jobs == 0
	end))
	local position = state().position
	vim.wait(200)
	eq(position, state().position)
end)

test("each split keeps its height and only the active window owns an actor", function()
	local origin = api.nvim_get_current_win()
	assert(sparks.wukong_action({ kind = "climb", target = 0.2 }))
	vim.wait(150)
	vim.cmd("vsplit")
	local other = api.nvim_get_current_win()
	assert(sparks.wukong_action({ kind = "climb", target = 0.8 }))
	vim.wait(150)
	api.nvim_set_current_win(origin)
	vim.wait(30)
	assert(math.abs(state().position - 0.2) < 0.01)
	local count = 0
	for _, win in ipairs(api.nvim_list_wins()) do
		if vim.b[api.nvim_win_get_buf(win)].sparks_wukong then
			count = count + 1
		end
	end
	eq(1, count)
	api.nvim_win_close(other, true)
end)

test("reminders defer during input and any key dismisses without consuming its movement", function()
	sparks.setup({ wukong = { rest = { enabled = true } }, show_on_insert = false })
	vim.wait(330)
	vim.cmd("SparksRest now")
	assert(vim.wait(150, function()
		return state().rest.playing
	end))
	local cursor = api.nvim_win_get_cursor(0)
	keys("j")
	eq(cursor[1] + 1, api.nvim_win_get_cursor(0)[1])
	eq(false, state().rest.playing)
	local checked
	_G.sparks_wukong_rest = function()
		vim.cmd("SparksRest now")
		vim.wait(350)
		eq(true, state().rest.pending)
		eq(false, state().rest.playing)
		checked = true
	end
	keys("i<Cmd>lua sparks_wukong_rest()<CR><Esc>")
	_G.sparks_wukong_rest = nil
	assert(checked)
	assert(vim.wait(1400, function()
		return state().rest.playing
	end))
	vim.cmd("SparksRest snooze")
	eq(false, state().rest.pending)
	eq(false, state().rest.playing)
	eq(300, state().rest.next_seconds)
	vim.cmd("SparksRest mute")
	eq(true, state().rest.muted)
	vim.cmd("SparksRest resume")
	eq(false, state().rest.muted)
end)

test("focus accounting excludes lost focus and suspend gaps and cleanup releases timers", function()
	sparks.setup()
	local rest = require("sparks.wukong_rest")
	local base = (vim.uv or vim.loop).hrtime() / 1e9
	rest.check(base + 2)
	assert(state().rest.seconds >= 1.9)
	local accumulated = state().rest.seconds
	rest.check(base + 120)
	eq(accumulated, state().rest.seconds)
	api.nvim_exec_autocmds("FocusLost", {})
	rest.check(base + 121)
	eq(accumulated, state().rest.seconds)
	eq("focused", state().rest.timing)
	api.nvim_exec_autocmds("FocusGained", {})
	eq(true, state().rest.focused)
	vim.cmd("SparksWukong off")
	eq(false, state().rest.polling)
	vim.wait(30)
	eq({}, state().surfaces)
	eq(0, clock.stats().jobs)
	vim.cmd("SparksWukong on")
	eq(true, state().enabled)
	sparks.disable()
	eq(false, state().rest.polling)
end)

test("a reduced-motion reminder renders transparently and lingers without a frame loop", function()
	api.nvim_buf_set_lines(0, 0, -1, false, { "" })
	sparks.setup({ wukong = { reduced_motion = true, rest = { duration = 300, language = "en", ascii_text = true } } })
	local win, cursor = api.nvim_get_current_win(), api.nvim_win_get_cursor(0)
	local text, undo = api.nvim_buf_get_lines(0, 0, -1, false), vim.fn.undotree().seq_cur
	vim.cmd("SparksRest now")
	assert(vim.wait(150, function()
		return state().surfaces.rest ~= nil
	end))
	local overlay = state().surfaces.rest.win
	eq(false, api.nvim_win_get_config(overlay).focusable)
	eq(100, vim.wo[overlay].winblend)
	eq(win, api.nvim_get_current_win())
	vim.wait(400)
	eq(0, clock.stats().jobs)
	eq(true, state().rest.playing)
	eq(text, api.nvim_buf_get_lines(0, 0, -1, false))
	eq(cursor, api.nvim_win_get_cursor(0))
	eq(undo, vim.fn.undotree().seq_cur)
	vim.cmd("SparksRest dismiss")
	vim.wait(30)
	eq(nil, state().surfaces.rest)
	eq(false, state().rest.pending)
end)

test("text, selections, popup windows and narrow splits take priority over the actor", function()
	local actor = require("sparks.wukong")
	local width, height = api.nvim_win_get_width(0), api.nvim_win_get_height(0)
	local full = {}
	for row = 1, height do
		full[row] = string.rep("X", width)
	end
	api.nvim_buf_set_lines(0, 0, -1, false, full)
	api.nvim_win_set_cursor(0, { 1, 0 })
	vim.cmd("redraw")
	actor.refresh()
	eq(nil, state().surfaces.actor)
	vim.wait(70) -- Closing an empty actor must not start a WinClosed redraw loop.
	eq(nil, state().surfaces.actor)
	eq(0, clock.stats().jobs)
	api.nvim_buf_set_lines(0, 0, -1, false, { "" })
	vim.cmd("redraw")
	actor.refresh()
	local original = assert(state().surfaces.actor)
	local placement = api.nvim_win_get_config(original.win)
	local popup = api.nvim_open_win(api.nvim_create_buf(false, true), false, {
		relative = "win",
		win = api.nvim_get_current_win(),
		row = placement.row,
		col = placement.col,
		width = placement.width,
		height = placement.height,
		style = "minimal",
		focusable = false,
	})
	actor.refresh()
	eq(nil, state().surfaces.actor)
	api.nvim_win_close(popup, true)
	actor.refresh()
	assert(state().surfaces.actor)
	keys("v")
	actor.refresh()
	eq(nil, state().surfaces.actor)
	keys("<Esc>")
	local origin = api.nvim_get_current_win()
	vim.cmd("vsplit")
	local split = api.nvim_get_current_win()
	api.nvim_win_set_width(split, 8)
	actor.refresh()
	eq(nil, state().surfaces.actor)
	api.nvim_win_close(split, true)
	api.nvim_set_current_win(origin)
end)

test("skill switches and invalid configuration preserve the existing configuration", function()
	sparks.setup({ wukong = { skills = { eyes = false } } })
	eq(false, sparks.wukong_action("search"))
	eq(false, sparks.wukong_action({ kind = "cloud", target = 0 / 0 }))
	local previous = require("sparks.config").options
	eq(false, pcall(sparks.setup, { wukong = { rest = { interval = -1 } } }))
	eq(previous, require("sparks.config").options)
end)

test("Wukong has a left-facing muzzle and ears, with fiery-eye rays only to the left", function()
	local art = require("sparks.wukong_art")
	-- Unicode (default): left-facing side profile with curved inverted-八 plumes and both staff tips
	local idle = art.frame("idle", 0, false, 0, "unicode")
	assert(idle[1]:find("╭╮     ╭╮", 1, true), "unicode curved inverted-八 plume tips must arch outward")
	assert(idle[2]:find("╰╮   ╭╯", 1, true), "unicode curved inverted-八 plume stems must rise from the crown")
	assert(idle[3]:find("╭═╩═╮╱", 1, true), "unicode upper-back staff tip must be visible")
	assert(idle[4]:find("◡)╱", 1, true), "unicode upper-back staff shaft must connect directly below tip")
	assert(idle[7]:find("╱╭╯┻╰╮", 1, true), "unicode lower-front staff tip must be visible")
	local top_tip = vim.fn.strchars(idle[3]:sub(1, assert(vim.fn.stridx(idle[3], "╮╱")))) + 1
	local mid_tip = vim.fn.strchars(idle[4]:sub(1, assert(vim.fn.stridx(idle[4], ")╱")))) + 1
	local bot_tip = vim.fn.strchars(idle[7]:sub(1, assert(vim.fn.stridx(idle[7], "╱"))))
	eq(top_tip - 1, mid_tip)
	eq(top_tip - 4, bot_tip)
	assert(idle[8]:find("     ╱ ╲", 1, true), "unicode legs row must stay clean without a third leg")
	assert(idle[5]:find("╰─_", 1, true), "unicode left-facing monkey snout must be present")
	local eye, ear = idle[4]:find("◉", 1, true), idle[4]:find("◡)", 1, true)
	assert(eye and ear and eye < ear, "the fiery eye must be left of the side-profile monkey ear")
	for phase = 0, 3 do
		local search = art.frame("search", phase, false, 0, "unicode")
		local pupil = assert(search[4]:find("✦", 1, true))
		local ray = search[4]:find("━", 1, true)
		if ray then
			assert(ray < pupil, "unicode fiery-eye rays face right")
		end
		assert(not search[4]:sub(pupil + 1):find("━", 1, true))
	end
	-- ASCII fallback
	local ascii_idle = art.frame("idle", 0, false, 0, "ascii")
	assert(ascii_idle[3]:match("^%s*%("), "ascii rounded muzzle must project left")
	local a_eye, a_ear = ascii_idle[2]:find("o", 1, true), ascii_idle[2]:find("@", 1, true)
	assert(a_eye and a_ear and a_eye < a_ear, "ascii eye must be left of the monkey ear")
	for phase = 0, 3 do
		local search = art.frame("search", phase, false, 0, "ascii")
		local pupil = assert(search[2]:find("O", 1, true))
		local ray = search[2]:find("-", 1, true)
		if ray then
			assert(ray < pupil, "ascii fiery-eye rays face right")
		end
		assert(not search[2]:sub(pupil + 1):find("-", 1, true))
	end
end)

test("effect expansion keeps the body anchored and all Unicode/ASCII poses within compact bounds", function()
	local art = require("sparks.wukong_art")
	local all_kinds = {
		"idle",
		"lookout",
		"climb",
		"word",
		"staff",
		"search",
		"cloud",
		"top",
		"bottom",
		"land",
		"vault",
		"sweep",
		"reverse",
		"stow",
		"sheathe",
		"twirl",
		"embrace",
	}
	for _, style in ipairs({ "unicode", "ascii" }) do
		local crown_char = style == "unicode" and "╭" or "."
		local crown_row = style == "unicode" and 3 or 1
		local max_h = style == "unicode" and 8 or 6
		local max_w = style == "unicode" and 13 or 11
		local idle = art.frame("idle", 0, false, 0, style)
		local crown = assert(vim.fn.stridx(idle[crown_row], crown_char))
		local crown_col = vim.fn.strchars(idle[crown_row]:sub(1, crown))
		for _, kind in ipairs(all_kinds) do
			for phase = 0, (art.phases(kind) or 4) - 1 do
				local lines, masks = art.frame_with_masks(kind, phase, false, 0, style)
				assert(#lines <= max_h and art.width(kind, style) <= max_w)
				for idx, line in ipairs(lines) do
					local display_w = vim.fn.strdisplaywidth(line)
					assert(display_w <= art.width(kind, style), style .. " " .. kind .. " row " .. idx .. " too wide")
					assert(
						vim.fn.strchars(line) == #masks[idx],
						style .. " " .. kind .. " row " .. idx .. " mask mismatch"
					)
					if style == "ascii" then
						assert(not line:find("[^\032-\126]"))
					end
				end
				local band = assert(vim.fn.stridx(lines[crown_row], crown_char))
				local band_col = vim.fn.strchars(lines[crown_row]:sub(1, band))
				eq(crown_col - art.body_width_for(style), band_col - art.width(kind, style))
			end
		end
	end
	local actor = require("sparks.wukong")
	actor.refresh()
	local idle = art.frame("idle", 0, false, 0, "unicode")
	local base_crown = vim.fn.strchars(idle[3]:sub(1, vim.fn.stridx(idle[3], "╭")))
	local base = assert(state().surfaces.actor).col + base_crown
	for _, kind in ipairs({ "search", "cloud", "staff", "vault", "sweep", "reverse", "stow", "twirl" }) do
		assert(sparks.wukong_action(kind))
		actor.refresh()
		local lines = art.frame(kind, 0, false, 0, "unicode")
		local col = vim.fn.strchars(lines[3]:sub(1, vim.fn.stridx(lines[3], "╭")))
		eq(base, assert(state().surfaces.actor).col + col)
	end
end)

test("counted motions climb without staff or delayed stowing, preserving native directions", function()
	for _, case in ipairs({
		{ "5j", 1, "climb" },
		{ "10k", -1, "climb" },
		{ "2w", 1, "word" },
		{ "2b", -1, "word" },
		{ "2gj", 1, "climb" },
		{ "2gk", -1, "climb" },
		{ "2$", 1, "climb" },
		{ "2^", -1, "climb" },
		{ "2<Down>", 1, "climb" },
	}) do
		assert(sparks.wukong_action({ kind = "climb", target = 0.5 }))
		vim.wait(150)
		keys(case[1])
		eq(case[3], state().action)
		assert(case[2] == 1 and state().target > 0.5 or case[2] == -1 and state().target < 0.5)
		vim.wait(200)
		eq("idle", state().action)
		eq(0, clock.stats().jobs)
	end
	keys("20G")
	eq("cloud", state().action)
	keys("20gg")
	eq("cloud", state().action)
end)

test("dd sweeps and successful u reverses without changing their native edit or undo behavior", function()
	local before = api.nvim_buf_get_lines(0, 0, -1, false)
	local mappings = api.nvim_get_keymap("n")
	local position = state().position
	keys("dd")
	eq("sweep", state().action)
	eq(#before - 1, api.nvim_buf_line_count(0))
	eq(before[50] .. "\n", vim.fn.getreg('"'))
	eq(position, state().target)
	keys("u")
	eq("reverse", state().action)
	eq(before, api.nvim_buf_get_lines(0, 0, -1, false))
	eq(position, state().target)
	eq(mappings, api.nvim_get_keymap("n"))
	vim.wait(500)
	eq("idle", state().action)
	eq(0, clock.stats().jobs)
	keys("d<Esc>")
	eq("idle", state().action)
	keys("dw")
	eq("idle", state().action)
end)

test("counted dd merges one sweep while failed edits, undo without history, and macros stay quiet", function()
	keys("2dd")
	eq("sweep", state().action)
	eq(98, api.nvim_buf_line_count(0))
	assert(vim.wait(700, function()
		return state().action == "idle"
	end))
	vim.cmd("enew!") -- A fresh buffer has no undo history.
	keys("u")
	eq("idle", state().action)
	vim.bo.modifiable = false
	keys("dd")
	vim.bo.modifiable = true
	eq("idle", state().action)
	local register = vim.fn.getreg("q")
	vim.fn.setreg("q", "ddu")
	keys("@q<Esc>")
	vim.fn.setreg("q", register)
	eq("idle", state().action)
end)

test("a successful active-buffer save shrinks the staff into the ear and claps, without an edit", function()
	local path = vim.fn.tempname()
	local text = api.nvim_buf_get_lines(0, 0, -1, false)
	local cursor, position = api.nvim_win_get_cursor(0), state().position
	local ok, err = pcall(function()
		keys(":silent write! " .. vim.fn.fnameescape(path) .. "<CR>")
		assert(
			vim.wait(150, function()
				return state().action == "stow"
			end),
			"successful save did not stow the staff"
		)
		eq(text, vim.fn.readfile(path))
		eq(text, api.nvim_buf_get_lines(0, 0, -1, false))
		eq(cursor, api.nvim_win_get_cursor(0))
		eq(position, state().target)
		assert(vim.wait(1000, function()
			return state().action == "idle" and clock.stats().jobs == 0
		end))
	end)
	vim.fn.delete(path)
	assert(ok, err)
end)

test("failed, background-buffer and insert-mode saves do not start or queue a staff gesture", function()
	local path = vim.fn.tempname()
	local insert_path = vim.fn.tempname()
	local other = api.nvim_create_buf(true, false)
	local ok, err = pcall(function()
		keys(":silent! write! " .. vim.fn.fnameescape(path .. "/missing/file") .. "<CR>")
		vim.wait(80)
		assert(state().action == "idle", "failed write started " .. state().action)
		api.nvim_buf_set_name(other, path)
		api.nvim_buf_set_lines(other, 0, -1, false, { "background" })
		api.nvim_buf_call(other, function()
			vim.cmd("silent write!")
		end)
		vim.wait(80)
		assert(state().action == "idle", "background write started " .. state().action)
		api.nvim_buf_set_name(0, insert_path)
		local written, write_error
		_G.sparks_staff_insert_save = function()
			written, write_error = pcall(vim.cmd, "silent write!")
		end
		keys("i<Cmd>lua sparks_staff_insert_save()<CR><Esc>")
		vim.wait(250)
		assert(written and vim.fn.filereadable(insert_path) == 1, write_error)
		assert(state().action == "idle", "insert-mode write started " .. state().action)
		eq(0, clock.stats().jobs)
	end)
	_G.sparks_staff_insert_save = nil
	api.nvim_buf_delete(other, { force = true })
	vim.fn.delete(path)
	vim.fn.delete(insert_path)
	assert(ok, err)
end)

test("staff is enabled by default, can be disabled, and reduced motion settles without a frame loop", function()
	eq(true, require("sparks.config").options.wukong.skills.staff)
	sparks.setup({ wukong = { skills = { staff = false }, rest = { enabled = false } } })
	keys("5j")
	eq("climb", state().action)
	vim.wait(150)
	keys("dd")
	eq("idle", state().action)
	keys("u")
	eq("idle", state().action)
	sparks.setup({ wukong = { reduced_motion = true, rest = { enabled = false } } })
	for _, kind in ipairs({ "vault", "sweep", "reverse", "stow" }) do
		assert(sparks.wukong_action(kind))
		assert(vim.wait(200, function()
			return state().action == "idle" and clock.stats().jobs == 0
		end))
	end
end)

test("yy spins once, then embraces the staff without changing text, undo or height", function()
	local text, tick = api.nvim_buf_get_lines(0, 0, -1, false), api.nvim_buf_get_changedtick(0)
	local undo, cursor, position = vim.fn.undotree().seq_cur, api.nvim_win_get_cursor(0), state().position
	keys('"ayy')
	eq("twirl", state().action)
	eq(text[50] .. "\n", vim.fn.getreg("a"))
	eq("V", vim.fn.getregtype("a"))
	eq(text, api.nvim_buf_get_lines(0, 0, -1, false))
	eq(tick, api.nvim_buf_get_changedtick(0))
	eq(undo, vim.fn.undotree().seq_cur)
	eq(cursor, api.nvim_win_get_cursor(0))
	eq(position, state().target)
	assert(
		vim.wait(600, function()
			return state().action == "embrace"
		end),
		"yy did not end holding the staff"
	)
	assert(vim.wait(500, function()
		return state().action == "idle" and clock.stats().jobs == 0
	end))
end)

test("counted yy twirls for several revolutions, with a bounded duration and an interruptible finish", function()
	keys("3yy")
	eq("twirl", state().action)
	eq(3, #vim.fn.getreg('"', 1, true))
	vim.wait(450)
	eq("twirl", state().action)
	assert(vim.wait(1200, function()
		return state().action == "embrace"
	end))
	assert(vim.wait(500, function()
		return state().action == "idle"
	end))
	assert(sparks.wukong_action({ kind = "twirl", count = 1000000 }))
	assert(
		vim.wait(2200, function()
			return state().action == "idle" and clock.stats().jobs == 0
		end),
		"large count left the staff spinning"
	)
	keys("y2y")
	eq("twirl", state().action)
	eq(2, #vim.fn.getreg('"', 1, true))
	keys("j")
	eq("climb", state().action)
end)

test("canceled and other yanks, macros and independent commands do not start a staff twirl", function()
	keys("y<Esc>")
	eq("idle", state().action)
	keys("yw")
	eq("idle", state().action)
	keys("y0")
	eq(false, require("sparks.wukong_actions").busy())
	vim.cmd("normal! yy")
	require("sparks.wukong_actions").flush()
	eq("idle", state().action)
	local register = vim.fn.getreg("q")
	vim.fn.setreg("q", "yy")
	keys("@q<Esc>")
	vim.fn.setreg("q", register)
	eq("idle", state().action)
	sparks.setup({ wukong = { skills = { staff = false }, rest = { enabled = false } } })
	keys("yy")
	eq("idle", state().action)
	sparks.setup({ wukong = { reduced_motion = true, rest = { enabled = false } } })
	keys("3yy")
	assert(vim.wait(200, function()
		return state().action == "idle" and clock.stats().jobs == 0
	end))
end)

test("all staff openings share a diagonal shaft and fixed grip, while the embrace stays horizontal", function()
	local art = require("sparks.wukong_art")
	for _, style in ipairs({ "unicode", "ascii" }) do
		local ready
		local slash = style == "unicode" and "╲" or "\\"
		for _, kind in ipairs({ "staff", "vault", "sweep", "reverse", "stow", "sheathe", "twirl" }) do
			local lines = art.frame(kind, 0, false, 0, style)
			local h = #lines
			local span = style == "unicode" and 12 or 10
			local lower = {
				vim.fn.strcharpart(lines[h - 2], vim.fn.strchars(lines[h - 2]) - span),
				vim.fn.strcharpart(lines[h - 1], vim.fn.strchars(lines[h - 1]) - span),
				vim.fn.strcharpart(lines[h], vim.fn.strchars(lines[h]) - span),
			}
			if ready then
				eq(ready, lower)
			else
				ready = lower
			end
			local c1 = vim.fn.strchars(lower[1]:sub(1, assert(vim.fn.stridx(lower[1], slash))))
			local c2 = vim.fn.strchars(lower[2]:sub(1, assert(vim.fn.stridx(lower[2], slash))))
			local c3 = vim.fn.strchars(lower[3]:sub(1, assert(vim.fn.stridx(lower[3], slash))))
			assert(c2 == c1 + 2 and c3 == c2 + 2, style .. " " .. kind .. " shaft is not diagonal")
			eq(lines, art.frame(kind, 0, true, 0, style))
		end
		if style == "unicode" then
			assert(art.frame("embrace", 0, false, 0, style)[7]:find("═━━o━━o", 1, true))
		else
			assert(art.frame("embrace", 0, false, 0, style)[5]:find("====o==o", 1, true))
		end
		eq(art.frame("vault", 3, false, 0, style), art.frame("sheathe", 0, false, 0, style))
	end
end)

test("new navigation keys, tracking modes, col_offset, per-char colors, and preview work", function()
	keys("<C-d>")
	eq("cloud", state().action)
	assert(state().target > 0.5)
	keys("<C-u>")
	eq("cloud", state().action)
	keys("}")
	eq("word", state().action)
	keys("{")
	eq("word", state().action)
	keys("x")
	eq("sweep", state().action)
	keys("u")
	eq("reverse", state().action)
	keys("<C-r>")
	eq("reverse", state().action)

	-- Track file mode acts like a living scrollbar
	sparks.setup({
		show_on_insert = false,
		show_on_delete = false,
		enable_sound = false,
		wukong = { track = "file", col_offset = 2, rest = { enabled = false } },
	})
	api.nvim_win_set_cursor(0, { 1, 0 })
	require("sparks.wukong").refresh()
	assert(state().position < 0.05, "file track mode did not move to top")
	api.nvim_win_set_cursor(0, { 100, 0 })
	require("sparks.wukong").refresh()
	assert(state().position > 0.95, "file track mode did not move to bottom")
	local surface = assert(state().surfaces.actor)
	local width = api.nvim_win_get_width(0)
	eq(width - require("sparks.wukong_art").width("idle") - 2, surface.col)

	-- Verify per-character multi-highlight rendering
	local marks = api.nvim_buf_get_extmarks(
		api.nvim_win_get_buf(surface.win),
		api.nvim_get_namespaces()["sparks.wukong.art"],
		0,
		-1,
		{ details = true }
	)
	local hls = {}
	for _, mark in ipairs(marks) do
		hls[mark[4].virt_text[1][2]] = true
	end
	assert(
		hls.SparksWukongGold
			and hls.SparksWukongCrown
			and hls.SparksWukongFace
			and hls.SparksWukongFur
			and hls.SparksWukongEyes
	)

	-- Verify SparksWukong preview starts cleanly
	vim.cmd("SparksWukong preview")
	assert(vim.wait(100, function()
		return clock.stats().jobs > 0
	end))
end)

test("a real terminal displays lookout, climbing, downward strike, twirl, reverse and saving sequences", function()
	local path = vim.fn.tempname()
	local buf = api.nvim_create_buf(false, true)
	local win = api.nvim_open_win(buf, true, {
		relative = "editor",
		row = 0,
		col = 0,
		width = 70,
		height = 18,
		style = "minimal",
	})
	local job = vim.fn.termopen({
		vim.v.progpath,
		"--clean",
		"-u",
		"tests/minimal_init.lua",
		"-i",
		"NONE",
		"+lua require('sparks').setup({show_on_insert=false,wukong={style='unicode',rest={enabled=false}}})",
		"+lua vim.api.nvim_buf_set_lines(0,0,-1,false,vim.fn['repeat']({'alpha beta'},100))",
	})
	local function screen()
		return table.concat(api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
	end
	local ok, err = pcall(function()
		assert(
			vim.wait(2000, function()
				return screen():find("╭═╩═╮", 1, true)
			end),
			"child actor did not appear"
		)
		api.nvim_chan_send(job, "/needle")
		assert(
			vim.wait(1500, function()
				return screen():find("╭━o╱◉", 1, true)
			end),
			"terminal still shows the idle pose"
		)
		api.nvim_chan_send(job, "\b")
		assert(
			vim.wait(500, function()
				return screen():find("/needl", 1, true)
			end),
			"query editing was interrupted"
		)
		assert(screen():find("╭━o╱◉", 1, true), "query edit lost the lookout pose")
		api.nvim_chan_send(job, "\027")
		assert(
			vim.wait(500, function()
				return not screen():find("╭━o╱◉", 1, true)
			end),
			"canceled search kept the lookout"
		)
		api.nvim_chan_send(job, "5j")
		assert(not vim.wait(220, function()
			return screen():find("╲o╯┻╰╮", 1, true) ~= nil
		end), "counted motion displayed a staff")
		api.nvim_chan_send(job, "dd")
		assert(
			vim.wait(500, function()
				return screen():find("░╱╱╱╱╱", 1, true)
			end),
			"terminal missed the triangular ground strike"
		)
		api.nvim_chan_send(job, "u")
		assert(
			vim.wait(500, function()
				return screen():find("◂═════╯┻╰╮", 1, true)
			end),
			"terminal missed the reverse spin"
		)
		api.nvim_chan_send(job, "3yy")
		assert(
			vim.wait(500, function()
				return screen():find("═━━o━━o╯┻╰╮", 1, true)
			end),
			"terminal missed the staff twirl"
		)
		vim.wait(400)
		assert(
			vim.wait(350, function()
				return screen():find("═━━o━━o╯┻╰╮", 1, true)
			end),
			"counted yank did not keep spinning"
		)
		assert(
			vim.wait(1200, function()
				return screen():find("═━━o━━o━═╮", 1, true)
			end),
			"terminal missed the embraced staff"
		)
		api.nvim_chan_send(job, ":silent write! " .. vim.fn.fnameescape(path) .. "\r")
		assert(
			vim.wait(1000, function()
				return screen():find("╱◉ ─◡o", 1, true)
			end),
			"terminal missed the needle entering the ear"
		)
		assert(
			vim.wait(500, function()
				return screen():find("o><o╮", 1, true)
			end),
			"terminal missed the clap after saving"
		)
	end)
	vim.fn.jobstop(job)
	api.nvim_win_close(win, true)
	api.nvim_buf_delete(buf, { force = true })
	vim.fn.delete(path)
	assert(ok, err)
end)

if failures > 0 then
	error(string.format("%d of %d Wukong tests failed", failures, total))
end
io.stdout:write("1.." .. total .. "\n")
