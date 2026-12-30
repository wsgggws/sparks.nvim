local M = {}
local api = vim.api
local namespace = api.nvim_create_namespace("sparks.nvim")
local particle_highlights = {}
local particle_highlight_count = 0
local content_caches = {}
local occupied_cache = nil

M.state = {
	buf = nil,
	win = nil,
	width = 0,
	height = 0,
	target_win = nil,
	anchor = nil,
	shake_offset = { x = 0, y = 0 },
	target_width = 0,
	target_height = 0,
	placement_signature = nil,
	winblend = nil,
}

local function particle_highlight(group, opacity)
	local level = math.max(0, math.min(8, math.floor((opacity or 1) * 8 + 0.5)))
	if not vim.o.termguicolors then
		level = 8
	end
	local key = group .. ":" .. level
	if particle_highlights[key] then
		return particle_highlights[key]
	end
	local ok, hl = pcall(api.nvim_get_hl, 0, { name = group, link = false })
	if not ok or not next(hl) then
		hl = api.nvim_get_hl(0, { name = "SparksString", link = false })
	end
	hl.blend = 0
	if level < 8 then
		local normal = api.nvim_get_hl(0, { name = "Normal", link = false })
		local fg, bg = hl.fg or normal.fg or 0xffffff, normal.bg or (vim.o.background == "light" and 0xffffff or 0)
		local value = 0
		for _, shift in ipairs({ 16, 8, 0 }) do
			local power = 2 ^ shift
			local a, b = math.floor(fg / power) % 256, math.floor(bg / power) % 256
			value = value + math.floor(b + (a - b) * level / 8) * power
		end
		hl.fg = value
	end
	particle_highlight_count = particle_highlight_count + 1
	local name = "SparksParticle" .. particle_highlight_count
	api.nvim_set_hl(0, name, hl)
	particle_highlights[key] = name
	return name
end

local function target_dimensions(win)
	return api.nvim_win_get_width(win), api.nvim_win_get_height(win)
end

local function overlay_dimensions(config, win)
	local target_width, target_height = target_dimensions(win)
	local width, height
	if config.render.mode == "cursor" then
		local radius = math.max(2, math.floor(config.render.radius))
		width = radius * 4 + 1
		height = radius * 2 + 1
	elseif target_width < 40 then
		width, height = 16, 8
	elseif target_width < 60 then
		width, height = 20, 10
	else
		width, height = 26, 12
	end
	return math.max(1, math.min(width, target_width)), math.max(1, math.min(height, target_height))
end

local function cursor_anchor(win)
	if win == api.nvim_get_current_win() then
		return { row = vim.fn.winline() - 1, col = vim.fn.wincol() - 1 }
	end
	return api.nvim_win_call(win, function()
		return { row = vim.fn.winline() - 1, col = vim.fn.wincol() - 1 }
	end)
end

local function position(config)
	local row, col
	if config.render.mode == "cursor" then
		local anchor = M.state.anchor or { row = 0, col = 0 }
		row = anchor.row - math.floor(M.state.height / 2) + config.render.offset.y
		col = anchor.col - math.floor(M.state.width / 2) + config.render.offset.x
		return {
			row = row + M.state.shake_offset.y,
			col = col + M.state.shake_offset.x,
		}
	else
		local target_width, target_height = target_dimensions(M.state.target_win)
		local bottom = config.position:find("bottom", 1, true) ~= nil
		local right = config.position:find("right", 1, true) ~= nil
		if config.position == "right-center" then
			row = math.floor((target_height - M.state.height) / 2)
		else
			row = bottom and (target_height - M.state.height) or math.min(2, target_height - M.state.height)
		end
		col = right and (target_width - M.state.width - 1) or 1
		row = row + M.state.shake_offset.y
		col = col + M.state.shake_offset.x
		return {
			row = math.max(0, math.min(row, target_height - M.state.height)),
			col = math.max(0, math.min(col, target_width - M.state.width)),
		}
	end
end

local function close_window()
	if M.state.win and api.nvim_win_is_valid(M.state.win) then
		api.nvim_win_close(M.state.win, true)
	end
	M.state.win = nil
	M.state.buf = nil
end

function M.capture(config, target)
	local current_win = target and api.nvim_win_is_valid(target) and target or api.nvim_get_current_win()
	if M.state.win == current_win and M.state.target_win and api.nvim_win_is_valid(M.state.target_win) then
		current_win = M.state.target_win
	end
	M.state.target_win = current_win
	M.state.locked = target ~= nil
	M.state.anchor = cursor_anchor(current_win)
	M.state.target_width, M.state.target_height = target_dimensions(current_win)
	M.state.width, M.state.height = overlay_dimensions(config, current_win)
	return M.state.width, M.state.height
end

function M.create(config)
	if not M.state.target_win or not api.nvim_win_is_valid(M.state.target_win) then
		M.capture(config)
	end
	local width, height = overlay_dimensions(config, M.state.target_win)
	local needs_rebuild = not M.state.win
		or not api.nvim_win_is_valid(M.state.win)
		or not M.state.buf
		or not api.nvim_buf_is_valid(M.state.buf)
	if not needs_rebuild then
		local existing = api.nvim_win_get_config(M.state.win)
		needs_rebuild = existing.win ~= M.state.target_win
	end
	M.state.width, M.state.height = width, height

	if needs_rebuild then
		close_window()
		M.state.buf = api.nvim_create_buf(false, true)
		vim.b[M.state.buf].sparks_overlay = true
		pcall(api.nvim_buf_set_name, M.state.buf, "sparks://overlay")
		api.nvim_set_option_value("bufhidden", "wipe", { buf = M.state.buf })
		api.nvim_set_option_value("buftype", "nofile", { buf = M.state.buf })
		api.nvim_set_option_value("swapfile", false, { buf = M.state.buf })
		api.nvim_set_option_value("undofile", false, { buf = M.state.buf })
		api.nvim_set_option_value("undolevels", -1, { buf = M.state.buf })
		api.nvim_set_option_value("modifiable", true, { buf = M.state.buf })
		local pos = position(config)
		local zindex = config.render.avoid_completion_menu and 40 or 150
		if M.state.locked then
			local parent = api.nvim_win_get_config(M.state.target_win)
			if parent.relative ~= "" then
				zindex = math.max(zindex, (parent.zindex or 50) + 1)
			end
		end
		M.state.win = api.nvim_open_win(M.state.buf, false, {
			relative = "win",
			win = M.state.target_win,
			width = width,
			height = height,
			row = pos.row,
			col = pos.col,
			style = "minimal",
			border = config.border,
			focusable = false,
			noautocmd = true,
			zindex = zindex,
		})
		M.state.placement_signature = table.concat({ M.state.target_win, width, height, pos.row, pos.col }, ":")
		M.state.winblend = nil
		local background = config.render.transparent and "SparksTransparentFloat" or "SparksFloat"
		api.nvim_set_option_value(
			"winhl",
			"Normal:"
				.. background
				.. ",NormalNC:"
				.. background
				.. ",NormalFloat:"
				.. background
				.. ",FloatBorder:"
				.. background
				.. ",EndOfBuffer:"
				.. background,
			{ win = M.state.win }
		)
	else
		local pos = position(config)
		local signature = table.concat({ M.state.target_win, width, height, pos.row, pos.col }, ":")
		if signature ~= M.state.placement_signature then
			api.nvim_win_set_config(M.state.win, {
				relative = "win",
				win = M.state.target_win,
				width = width,
				height = height,
				row = pos.row,
				col = pos.col,
			})
			M.state.placement_signature = signature
		end
	end
	local blend = config.render.transparent and 100 or config.winblend
	if M.state.winblend ~= blend then
		api.nvim_set_option_value("winblend", blend, { win = M.state.win })
		M.state.winblend = blend
	end
	return width, height
end

function M.cursor_cell(config)
	if config.render.mode ~= "cursor" then
		return math.floor((M.state.width + 1) / 2), math.floor((M.state.height + 1) / 2)
	end
	local anchor = M.state.anchor or { row = 0, col = 0 }
	local pos = position(config)
	return anchor.col - pos.col + 1, anchor.row - pos.row + 1
end

function M.emission_cell(config)
	local x, y = math.floor((M.state.width + 1) / 2), math.floor((M.state.height + 1) / 2)
	if config and config.render.prefer_whitespace and config.render.transparent then
		local occupied = M.occupied_cells()
		local best_distance = math.huge
		local center_x, center_y = x, y
		for row = 1, M.state.height do
			for col = 1, M.state.width do
				local distance = (center_x - col) ^ 2 + ((center_y - row) * 2) ^ 2
				if not (occupied[row] and occupied[row][col]) and distance < best_distance then
					x, y, best_distance = col, row, distance
				end
			end
		end
	end
	return x, y
end

-- Read buffer geometry rather than screenstring(): the previous overlay may
-- already cover the screen. Cache expensive screenpos calls between edits.
function M.content_cells(win)
	if not win or not api.nvim_win_is_valid(win) then
		return {}
	end
	local buf = api.nvim_win_get_buf(win)
	local width, height = target_dimensions(win)
	local absolute = vim.fn.win_screenpos(win)
	local view = api.nvim_win_call(win, vim.fn.winsaveview)
	local wrapped = vim.wo[win].wrap
	local signature = table.concat({
		win,
		buf,
		absolute[1],
		absolute[2],
		api.nvim_buf_get_changedtick(buf),
		view.topline,
		view.leftcol,
		view.skipcol or 0,
		width,
		height,
		wrapped and 1 or 0,
	}, ":")
	local cached = content_caches[win]
	if not cached or cached.signature ~= signature then
		local cells = {}
		local last = api.nvim_win_call(win, function()
			return vim.fn.line("w$")
		end)
		local max_row = math.min(last, api.nvim_buf_line_count(buf))
		local buf_lines = api.nvim_buf_get_lines(buf, view.topline - 1, max_row, false)
		local limit = width * height * 2
		for idx, line in ipairs(buf_lines) do
			if line ~= "" and line:find("%S") then
				local row = view.topline + idx - 1
				local byte = 1
				if not wrapped and view.leftcol > 0 then
					byte = math.max(1, vim.fn.virtcol2col(win, row, view.leftcol + 1))
				end
				local inspected = 0
				local text = vim.fn.strcharpart(line:sub(byte), 0, limit)
				for _, char in ipairs(vim.fn.split(text, "\\zs")) do
					if inspected > limit then
						break
					end
					if not char:match("^%s+$") then
						local pos = vim.fn.screenpos(win, row, byte)
						if pos.row > 0 then
							cells[pos.row] = cells[pos.row] or {}
							for col = pos.col, pos.endcol do
								cells[pos.row][col] = true
							end
						end
					end
					byte, inspected = byte + #char, inspected + 1
				end
			end
		end
		cached = { signature = signature, cells = cells }
		content_caches[win] = cached
	end
	return cached.cells
end

function M.clear_cache(win)
	if win then
		content_caches[win] = nil
	else
		content_caches = {}
	end
	occupied_cache = nil
end

function M.occupied_cells()
	local win = M.state.target_win
	if not win or not api.nvim_win_is_valid(win) then
		return {}
	end
	local buf = api.nvim_win_get_buf(win)
	local absolute = vim.fn.win_screenpos(win)
	local pos = position(require("sparks.config").options)
	local view = api.nvim_win_call(win, vim.fn.winsaveview)
	local wrapped = vim.wo[win].wrap
	local signature = table.concat({
		win,
		buf,
		absolute[1],
		absolute[2],
		api.nvim_buf_get_changedtick(buf),
		view.topline,
		view.leftcol,
		view.skipcol or 0,
		pos.row,
		pos.col,
		M.state.width,
		M.state.height,
		wrapped and 1 or 0,
	}, ":")
	if occupied_cache and occupied_cache.signature == signature then
		return occupied_cache.occupied
	end

	local top_screen = absolute[1] + pos.row
	local bottom_screen = top_screen + M.state.height - 1
	local left_screen = absolute[2] + pos.col
	local right_screen = left_screen + M.state.width - 1
	local occupied = {}
	for y = 1, M.state.height do
		occupied[y] = {}
	end

	local line_count = api.nvim_buf_line_count(buf)
	local win_last = api.nvim_win_call(win, function()
		return vim.fn.line("w$")
	end)
	local first_row = view.topline
	local last_row = math.min(win_last, line_count)
	local textoff = (vim.fn.getwininfo(win)[1] or {}).textoff or 0

	if first_row <= last_row then
		local buf_lines = api.nvim_buf_get_lines(buf, first_row - 1, last_row, false)
		local limit = M.state.width * M.state.height * 2
		for idx, line in ipairs(buf_lines) do
			if line ~= "" and line:find("%S") then
				local row = first_row + idx - 1
				local head = vim.fn.screenpos(win, row, 1)
				if head.row > bottom_screen then
					break
				end
				if head.row > 0 and (wrapped or head.row >= top_screen) then
					local byte = 1
					if not wrapped then
						local start_vcol = view.leftcol + pos.col - textoff
						if start_vcol > 1 then
							byte = math.max(1, vim.fn.virtcol2col(win, row, start_vcol))
						end
					end
					local inspected = 0
					local max_chars = not wrapped and (M.state.width + 4) or limit
					local text = vim.fn.strcharpart(line:sub(byte), 0, max_chars)
					for _, char in ipairs(vim.fn.split(text, "\\zs")) do
						if inspected > max_chars then
							break
						end
						if not char:match("^%s+$") then
							local cell = vim.fn.screenpos(win, row, byte)
							if cell.row >= top_screen and cell.row <= bottom_screen then
								local oy = cell.row - top_screen + 1
								for col = math.max(cell.col, left_screen), math.min(cell.endcol, right_screen) do
									occupied[oy][col - left_screen + 1] = true
								end
							elseif cell.row > bottom_screen then
								break
							end
						end
						byte, inspected = byte + #char, inspected + 1
					end
				end
			end
		end
	end
	occupied_cache = { signature = signature, occupied = occupied }
	return occupied
end

function M.protect(grid, config)
	if not config.render.transparent then
		return
	end
	local occupied = config.render.avoid_text and M.occupied_cells() or {}
	local mode = api.nvim_get_mode().mode
	if config.render.avoid_selection and (mode == "v" or mode == "V" or mode == "\022") then
		local win = M.state.target_win
		if win == api.nvim_get_current_win() then
			local first, last = vim.fn.getpos("v"), vim.fn.getpos(".")
			local a = vim.fn.screenpos(win, first[2], first[3])
			local b = vim.fn.screenpos(win, last[2], last[3])
			if a.row > 0 and b.row > 0 then
				local origin, pos = vim.fn.win_screenpos(win), position(config)
				if a.row > b.row or (a.row == b.row and a.col > b.col) then
					a, b = b, a
				end
				for y = 1, M.state.height do
					local row = origin[1] + pos.row + y - 1
					if row >= a.row and row <= b.row then
						occupied[y] = occupied[y] or {}
						for x = 1, M.state.width do
							local col = origin[2] + pos.col + x - 1
							local selected = mode == "V"
								or (mode == "\022" and col >= math.min(a.col, b.col) and col <= math.max(
									a.endcol,
									b.endcol
								))
								or (mode == "v" and (row > a.row or col >= a.col) and (row < b.row or col <= b.endcol))
							if selected then
								occupied[y][x] = true
							end
						end
					end
				end
			end
		end
	end
	for y, row in ipairs(grid) do
		for x, cell in pairs(row) do
			for col = x, x + math.max(1, vim.fn.strdisplaywidth(cell.char)) - 1 do
				if occupied[y] and occupied[y][col] then
					row[x] = nil
					break
				end
			end
		end
	end
end

function M.check_and_update(config)
	if not M.state.win or not api.nvim_win_is_valid(M.state.win) then
		return M.create(config)
	end
	if not M.state.target_win or not api.nvim_win_is_valid(M.state.target_win) then
		M.capture(config)
	end
	local current_win = api.nvim_get_current_win()
	if not M.state.locked and current_win ~= M.state.win and current_win ~= M.state.target_win then
		M.capture(config)
		M.state.placement_signature = nil
	end
	local target_width, target_height = target_dimensions(M.state.target_win)
	if target_width ~= M.state.target_width or target_height ~= M.state.target_height then
		M.state.target_width, M.state.target_height = target_width, target_height
		M.state.placement_signature = nil
	end
	return M.create(config)
end

function M.shake(intensity, config)
	intensity = math.max(0, math.floor(intensity or 0))
	if intensity == 0 then
		M.state.shake_offset = { x = 0, y = 0 }
	else
		M.state.shake_offset = {
			x = math.random(-intensity, intensity),
			y = math.random(-intensity, intensity),
		}
	end
	if M.state.win and api.nvim_win_is_valid(M.state.win) then
		M.create(config or require("sparks.config").options)
	end
end

local function render_row(row, width)
	local chunks, marks = {}, {}
	local display_col, byte_col = 1, 0
	while display_col <= width do
		local cell = row and row[display_col]
		if cell and cell.char and cell.char ~= "" then
			local char = tostring(cell.char)
			local char_width = math.max(1, vim.fn.strdisplaywidth(char))
			if display_col + char_width - 1 <= width then
				table.insert(chunks, char)
				if cell.color then
					table.insert(
						marks,
						{ start_col = byte_col, end_col = byte_col + #char, color = cell.color, opacity = cell.opacity }
					)
				end
				byte_col = byte_col + #char
				display_col = display_col + char_width
			else
				table.insert(chunks, " ")
				byte_col = byte_col + 1
				display_col = display_col + 1
			end
		else
			table.insert(chunks, " ")
			byte_col = byte_col + 1
			display_col = display_col + 1
		end
	end
	return table.concat(chunks), marks
end

function M.render_grid(grid)
	if not M.state.win or not api.nvim_win_is_valid(M.state.win) then
		return
	end
	local lines, row_marks = {}, {}
	for y = 1, M.state.height do
		lines[y], row_marks[y] = render_row(grid[y], M.state.width)
	end
	api.nvim_buf_set_lines(M.state.buf, 0, -1, false, lines)
	api.nvim_buf_clear_namespace(M.state.buf, namespace, 0, -1)
	for y, marks in ipairs(row_marks) do
		for _, mark in ipairs(marks) do
			api.nvim_buf_set_extmark(M.state.buf, namespace, y - 1, mark.start_col, {
				end_col = mark.end_col,
				hl_group = particle_highlight(mark.color, mark.opacity),
				strict = false,
			})
		end
	end
end

function M.reset_highlights()
	particle_highlights = {}
	particle_highlight_count = 0
	content_caches = {}
	occupied_cache = nil
end

function M.close()
	close_window()
	M.state.target_win = nil
	M.state.anchor = nil
	M.state.width = 0
	M.state.height = 0
	M.state.shake_offset = { x = 0, y = 0 }
	M.state.target_width = 0
	M.state.target_height = 0
	M.state.placement_signature = nil
	M.state.winblend = nil
	M.state.locked = false
	content_caches = {}
	occupied_cache = nil
end

function M.is_valid()
	return M.state.win ~= nil and api.nvim_win_is_valid(M.state.win)
end

return M
