local M = {}
local api = vim.api
local uv = vim.uv or vim.loop
local clock = require("sparks.clock")
local config = require("sparks.config")
local namespace = api.nvim_create_namespace("sparks.feedback")
local key_namespace = api.nvim_create_namespace("sparks.feedback.keys")
local active = {}
local watched = {}
local pending

local function allowed(buf)
	local options = config.options
	return options.enabled
		and options.feedback.enabled
		and vim.g.sparks_enabled ~= false
		and vim.b[buf].sparks_enabled ~= false
		and not vim.tbl_contains(options.excluded_filetypes, vim.bo[buf].filetype)
		and not vim.tbl_contains(options.excluded_buftypes, vim.bo[buf].buftype)
		and not (options.ignore_paste and vim.o.paste)
		and not (options.disable_on_macro and (vim.fn.reg_recording() ~= "" or vim.fn.reg_executing() ~= ""))
end

local function clear_buffer(buf)
	clock.cancel("feedback:" .. buf)
	if api.nvim_buf_is_valid(buf) then
		api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
	end
	active[buf] = nil
end

function M.clear()
	for buf in pairs(active) do
		clear_buffer(buf)
	end
	vim.on_key(nil, key_namespace)
	watched, pending = {}, nil
end

function M.highlight(range)
	range = range or {}
	if type(range) ~= "table" then
		return false, "invalid_range"
	end
	if
		range.duration ~= nil
		and (
			type(range.duration) ~= "number"
			or range.duration ~= range.duration
			or range.duration <= 0
			or range.duration > 5000
		)
	then
		return false, "invalid_range"
	end
	if range.group ~= nil and type(range.group) ~= "string" then
		return false, "invalid_range"
	end
	if range.style ~= nil and not vim.tbl_contains({ "fade", "pulse", "sweep" }, range.style) then
		return false, "invalid_range"
	end
	local buf = range.buf or api.nvim_get_current_buf()
	if type(buf) ~= "number" then
		return false, "invalid_range"
	end
	if not api.nvim_buf_is_valid(buf) or not allowed(buf) then
		return false, "excluded"
	end
	local start, finish = range.start, range.finish
	if
		type(start) ~= "table"
		or type(finish) ~= "table"
		or type(start[1]) ~= "number"
		or type(start[2]) ~= "number"
		or type(finish[1]) ~= "number"
		or type(finish[2]) ~= "number"
	then
		return false, "invalid_range"
	end
	local last_row = math.min(finish[1], api.nvim_buf_line_count(buf) - 1)
	for _, value in ipairs({ start[1], start[2], finish[1], finish[2] }) do
		if value ~= value or value % 1 ~= 0 or value < 0 then
			return false, "invalid_range"
		end
	end
	if start[1] < 0 or start[2] < 0 or last_row < start[1] then
		return false, "invalid_range"
	end
	local rows, remaining = {}, config.options.feedback.max_cells
	for row = start[1], math.min(last_row, start[1] + remaining) do
		local line = api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ""
		local first = row == start[1] and math.min(#line, start[2]) or 0
		local last = row == finish[1] and math.min(#line, finish[2]) or #line
		if last > first then
			local text = line:sub(first + 1, last)
			local length = math.min(vim.fn.strchars(text), remaining)
			local limit = vim.fn.byteidx(text, length)
			rows[#rows + 1] = {
				row = row,
				first = first,
				last = first + (limit < 0 and #text or limit),
				text = text,
				length = length,
			}
			remaining = remaining - length
		end
		if remaining <= 0 then
			break
		end
	end
	if #rows == 0 then
		return false, "empty_range"
	end
	clear_buffer(buf)
	active[buf] = true
	local tick = api.nvim_buf_get_changedtick(buf)
	local duration = (range.duration or config.options.feedback.duration) / 1000
	local style = range.style or "fade"
	local group = range.group or "SparksFunction"
	local hl = api.nvim_get_hl(0, { name = group, link = false })
	local normal = api.nvim_get_hl(0, { name = "Normal", link = false })
	local foreground, background = hl.fg or 0x80b0d0, normal.bg or (vim.o.background == "light" and 0xffffff or 0)
	local prefix = "SparksFeedback" .. foreground .. "_"
	for level = 0, 8 do
		local color = 0
		for _, shift in ipairs({ 16, 8, 0 }) do
			local power = 2 ^ shift
			local a, b = math.floor(foreground / power) % 256, math.floor(background / power) % 256
			color = color + math.floor(b + (a - b) * level / 16) * power
		end
		api.nvim_set_hl(0, prefix .. level, { bg = color, ctermbg = level > 3 and 24 or nil, default = false })
	end
	clock.add("feedback:" .. buf, function(_, elapsed)
		if
			not api.nvim_buf_is_valid(buf)
			or not allowed(buf)
			or api.nvim_buf_get_changedtick(buf) ~= tick
			or elapsed >= duration
		then
			clear_buffer(buf)
			return false
		end
		api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
		local progress = elapsed / duration
		local strength = style == "pulse" and math.sin(progress * math.pi) or (1 - progress)
		local level = math.max(0, math.min(8, math.floor(strength * 8)))
		for _, row in ipairs(rows) do
			local last = row.last
			if style == "sweep" then
				local offset = vim.fn.byteidx(row.text, math.max(1, math.floor(row.length * progress)))
				last = math.min(last, row.first + (offset < 0 and #row.text or offset))
			end
			if last > row.first then
				api.nvim_buf_set_extmark(
					buf,
					namespace,
					row.row,
					row.first,
					{ end_col = last, hl_group = prefix .. level, priority = 150, strict = false }
				)
			end
		end
	end)
	return true
end

local function changed_range(style)
	local first, last = api.nvim_buf_get_mark(0, "["), api.nvim_buf_get_mark(0, "]")
	if first[1] < 1 or last[1] < first[1] then
		return
	end
	local line = api.nvim_buf_get_lines(0, last[1] - 1, last[1], false)[1] or ""
	local tail = line:sub(last[2] + 1)
	local char = vim.fn.strcharpart(tail, 0, 1)
	M.highlight({ start = { first[1] - 1, first[2] }, finish = { last[1] - 1, last[2] + #char }, style = style })
end

function M.setup(group)
	local options = config.options.feedback
	if not options.enabled then
		return
	end
	if options.yank then
		api.nvim_create_autocmd("TextYankPost", {
			group = group,
			callback = function()
				if vim.v.event.operator == "y" then
					changed_range("fade")
				end
			end,
		})
	end
	if options.paste then
		vim.on_key(function(key)
			if api.nvim_get_mode().mode == "n" and (key == "p" or key == "P") then
				pending = { buf = api.nvim_get_current_buf(), at = uv.now() }
			end
		end, key_namespace)
	end
	if options.paste or options.undo then
		local function remember()
			local tree = vim.fn.undotree()
			watched[api.nvim_get_current_buf()] = { current = tree.seq_cur, last = tree.seq_last }
		end
		api.nvim_create_autocmd({ "BufEnter", "InsertLeave" }, { group = group, callback = remember })
		remember()
		api.nvim_create_autocmd("TextChanged", {
			group = group,
			callback = function()
				local buf, tree = api.nvim_get_current_buf(), vim.fn.undotree()
				local previous = watched[buf]
				if
					options.undo
					and previous
					and tree.seq_last == previous.last
					and tree.seq_cur ~= previous.current
				then
					changed_range("pulse")
				elseif options.paste and pending and pending.buf == buf and uv.now() - pending.at < 500 then
					changed_range("sweep")
				end
				pending = nil
				remember()
			end,
		})
	end
	if options.search then
		local previous = api.nvim_win_get_cursor(0)
		api.nvim_create_autocmd("CursorMoved", {
			group = group,
			callback = function()
				local cursor = api.nvim_win_get_cursor(0)
				if vim.v.hlsearch == 1 and not vim.deep_equal(previous, cursor) and vim.fn.getreg("/") ~= "" then
					local line = api.nvim_get_current_line()
					local ok, match = pcall(vim.fn.matchstrpos, line, vim.fn.getreg("/"), cursor[2])
					if ok and match[2] == cursor[2] and match[3] > match[2] then
						M.highlight({
							start = { cursor[1] - 1, match[2] },
							finish = { cursor[1] - 1, match[3] },
							style = "pulse",
						})
					end
				end
				previous = cursor
			end,
		})
	end
	api.nvim_create_autocmd("BufWipeout", {
		group = group,
		callback = function(args)
			clear_buffer(args.buf)
			watched[args.buf] = nil
		end,
	})
end

return M
