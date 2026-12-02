-- A bounded, read-only copy of visible text. The source buffer is never edited.
local M = {}
local api = vim.api
local clock = require("sparks.clock")
local session
local namespace = api.nvim_create_namespace("sparks.showcase")

function M.close()
	local current = session
	if not current then
		return
	end
	session = nil
	if current.group then
		pcall(api.nvim_del_augroup_by_id, current.group)
	end
	clock.cancel("showcase")
	if current.win and api.nvim_win_is_valid(current.win) then
		api.nvim_win_close(current.win, true)
	end
	if api.nvim_win_is_valid(current.origin) then
		api.nvim_set_current_win(current.origin)
	end
	if require("sparks.config").options.companion.enabled then
		require("sparks.companion").setup()
	end
end

function M.open(kind)
	kind = kind or "stars"
	if not vim.tbl_contains({ "stars", "sand", "assemble" }, kind) then
		return false, "unknown_showcase"
	end
	M.close()
	require("sparks.gallery").close()
	local options = require("sparks.config").options
	if not options.enabled or vim.g.sparks_enabled == false or vim.b.sparks_enabled == false then
		return false, "disabled"
	end
	require("sparks").stop()
	require("sparks.companion").close()
	local origin, source = api.nvim_get_current_win(), api.nvim_get_current_buf()
	local width = math.max(1, math.min(vim.o.columns - 4, api.nvim_win_get_width(origin)))
	local height = math.max(1, math.min(vim.o.lines - 5, api.nvim_win_get_height(origin)))
	local particles = {}
	local first, last = vim.fn.line("w0"), vim.fn.line("w$")
	local offset = vim.fn.win_screenpos(origin)
	for row = first, math.min(last, first + height) do
		local line = api.nvim_buf_get_lines(source, row - 1, row, false)[1] or ""
		local byte = 1
		local leftcol = vim.fn.winsaveview().leftcol
		if not vim.wo.wrap and leftcol > 0 then
			byte = math.max(1, vim.fn.virtcol2col(origin, row, leftcol + 1))
		end
		local inspected = 0
		local text = vim.fn.strcharpart(line:sub(byte), 0, width * height)
		for _, char in ipairs(vim.fn.split(text, "\\zs")) do
			if #particles >= 1200 or inspected >= width * height then
				break
			end
			local pos = vim.fn.screenpos(origin, row, byte)
			local x, y = pos.col - offset[2] + 1, pos.row - offset[1] + 1
			if not char:match("^%s+$") and x >= 1 and x <= width and y >= 1 and y <= height then
				particles[#particles + 1] = {
					char = char,
					x = x,
					y = y,
					phase = math.random() * math.pi * 2,
					color = ({ "SparksFunction", "SparksSpecial", "SparksWarning" })[#particles % 3 + 1],
				}
			end
			byte, inspected = byte + #char, inspected + 1
		end
	end
	local buf = api.nvim_create_buf(false, true)
	vim.bo[buf].bufhidden = "wipe"
	vim.b[buf].sparks_showcase = true
	local current = {
		origin = origin,
		width = vim.o.columns,
		height = vim.o.lines,
		group = api.nvim_create_augroup("SparksShowcase", { clear = true }),
	}
	session = current
	current.win = api.nvim_open_win(buf, true, {
		relative = "editor",
		row = 1,
		col = 1,
		width = width,
		height = height,
		style = "minimal",
		border = "rounded",
		zindex = 180,
	})
	vim.wo[current.win].wrap = false
	for _, key in ipairs({ "q", "<Esc>", "<CR>", "i", "a", "I", "A", "o", "O", ":", "/" }) do
		vim.keymap.set("n", key, M.close, { buffer = buf, silent = true, nowait = true })
	end
	api.nvim_create_autocmd("WinClosed", {
		group = current.group,
		pattern = tostring(current.win),
		once = true,
		callback = function()
			if session == current then
				M.close()
			end
		end,
	})
	clock.add("showcase", function(_, elapsed)
		if session ~= current then
			return false
		end
		if
			not options.enabled
			or vim.g.sparks_enabled == false
			or not api.nvim_win_is_valid(origin)
			or api.nvim_get_current_win() ~= current.win
			or elapsed >= 4
			or vim.o.columns ~= current.width
			or vim.o.lines ~= current.height
		then
			M.close()
			return false
		end
		local progress = elapsed / 4
		local grid = {}
		for y = 1, height do
			grid[y] = {}
		end
		for _, particle in ipairs(particles) do
			local x, y = particle.x, particle.y
			if kind == "sand" then
				y = y + (height - y) * math.min(1, (progress * 1.5) ^ 2)
				x = x + math.sin(particle.phase + progress * 3) * progress * 2
			elseif kind == "stars" then
				x = x + math.cos(particle.phase + elapsed) * math.sin(progress * math.pi) * width * 0.15
				y = y + math.sin(particle.phase + elapsed) * math.sin(progress * math.pi) * height * 0.25
			else
				local spread = math.sin(math.min(1, progress / 0.85) * math.pi)
				x = x + math.cos(particle.phase) * spread * width * 0.3
				y = y + math.sin(particle.phase) * spread * height * 0.4
			end
			x, y = math.floor(x + 0.5), math.floor(y + 0.5)
			if x >= 1 and x <= width and y >= 1 and y <= height then
				grid[y][x] = particle
			end
		end
		local lines, marks = {}, {}
		for y = 1, height do
			local chunks, x, byte = {}, 1, 0
			while x <= width do
				local particle = grid[y][x]
				local char = particle and particle.char or " "
				local size = math.max(1, vim.fn.strdisplaywidth(char))
				if x + size - 1 > width then
					char, size = " ", 1
				end
				chunks[#chunks + 1] = char
				if particle then
					marks[#marks + 1] = { y - 1, byte, byte + #char, particle.color }
				end
				x, byte = x + size, byte + #char
			end
			lines[y] = table.concat(chunks)
		end
		vim.bo[buf].modifiable = true
		api.nvim_buf_set_lines(buf, 0, -1, false, lines)
		api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
		for _, mark in ipairs(marks) do
			api.nvim_buf_set_extmark(buf, namespace, mark[1], mark[2], { end_col = mark[3], hl_group = mark[4] })
		end
		vim.bo[buf].modifiable = false
	end)
	return true
end

return M
