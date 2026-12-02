local M = {}
local api = vim.api
local clock = require("sparks.clock")
local config = require("sparks.config")
local uv = vim.uv or vim.loop
local buffers, last_phrase, positions = {}, {}, {}
M.builtins = {
	celebrate = { { effect = "ripple" }, { delay = 350, effect = "firework", text = "PASS" } },
	love = { { effect = "constellation", text = "♥" }, { delay = 1200, effect = "heart" } },
	focus = { { effect = "orbit" }, { delay = 700, effect = "sakura" } },
}

function M.names()
	local names = vim.tbl_keys(vim.tbl_extend("force", M.builtins, config.options.scenes))
	table.sort(names)
	return names
end

function M.play(name)
	local steps = config.options.scenes[name] or M.builtins[name]
	if not steps then
		return false, "unknown_scene"
	end
	local particles = require("sparks.particles")
	for _, step in ipairs(steps) do
		if not particles.has_effect(step.effect) then
			return false, "unknown_effect"
		end
	end
	local win, buf = api.nvim_get_current_win(), api.nvim_get_current_buf()
	local index, due = 1, (steps[1].delay or 0) / 1000
	clock.add("scene", function(_, elapsed)
		if
			not config.options.enabled
			or vim.g.sparks_enabled == false
			or not api.nvim_win_is_valid(win)
			or api.nvim_get_current_win() ~= win
			or api.nvim_win_get_buf(win) ~= buf
			or vim.b[buf].sparks_enabled == false
		then
			return false
		end
		while index <= #steps and elapsed >= due do
			local step = steps[index]
			require("sparks").emit({
				effect = step.effect,
				text = step.text,
				intensity = step.intensity or 1,
				throttle = false,
				win = win,
			})
			index = index + 1
			if steps[index] then
				due = due + (steps[index].delay or 0) / 1000
			end
		end
		return index <= #steps
	end)
	return true
end

function M.input(char, cursor)
	local opts = config.options
	local buf = api.nvim_get_current_buf()
	if
		not opts.enabled
		or vim.g.sparks_enabled == false
		or vim.b.sparks_enabled == false
		or vim.o.paste
		or vim.fn.reg_executing() ~= ""
		or vim.fn.reg_recording() ~= ""
		or vim.tbl_contains(opts.excluded_filetypes, vim.bo.filetype)
		or vim.tbl_contains(opts.excluded_buftypes, vim.bo.buftype)
	then
		return
	end
	if cursor then
		local expected = positions[buf]
		if expected and (cursor[1] ~= expected[1] or cursor[2] ~= expected[2]) then
			buffers[buf] = ""
		end
		positions[buf] = { cursor[1], cursor[2] + #char }
	end
	local text = (buffers[buf] or "") .. char
	buffers[buf] = text:sub(-512)
	local winner
	for phrase in pairs(opts.phrases) do
		if text:sub(-#phrase) == phrase and (not winner or #phrase > #winner) then
			winner = phrase
		end
	end
	if winner and uv.now() - (last_phrase[buf] or -math.huge) >= opts.phrase_cooldown then
		last_phrase[buf] = uv.now()
		M.play(opts.phrases[winner])
		buffers[buf] = ""
	end
end

function M.setup(group)
	buffers, last_phrase, positions = {}, {}, {}
	api.nvim_create_autocmd("InsertCharPre", {
		group = group,
		callback = function()
			M.input(vim.v.char, api.nvim_win_get_cursor(0))
			require("sparks.companion").activity()
		end,
	})
	api.nvim_create_autocmd({ "InsertLeave", "BufLeave", "BufWipeout" }, {
		group = group,
		callback = function(args)
			buffers[args.buf], positions[args.buf] = nil, nil
			require("sparks.companion").pause()
			if args.event == "BufWipeout" then
				last_phrase[args.buf] = nil
			end
		end,
	})
	api.nvim_create_autocmd("TextChangedI", {
		group = group,
		callback = function(args)
			require("sparks.companion").activity()
			-- Break a phrase on deletion, cursor movement, or completion replacement.
			-- Normal input is checked in InsertCharPre; buffer changes never replay text.
			local line = api.nvim_get_current_line()
			local col = api.nvim_win_get_cursor(0)[2]
			local tracked = buffers[args.buf] or ""
			local prefix = line:sub(1, col)
			if tracked ~= "" and prefix:sub(-#tracked) ~= tracked then
				buffers[args.buf] = ""
			end
		end,
	})
end

return M
