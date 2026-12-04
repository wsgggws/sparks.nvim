-- Transparent, non-focusable surfaces shared by the edge actor and rest scene.
local M = {}
local api = vim.api
local namespace = api.nvim_create_namespace("sparks.wukong.art")
local surfaces = {}

function M.close(id)
	local surface = surfaces[id]
	surfaces[id] = nil
	if surface and api.nvim_win_is_valid(surface.win) then
		api.nvim_win_close(surface.win, true)
	end
end

function M.close_all()
	M.close("actor")
	M.close("rest")
end

function M.snapshot()
	local result = {}
	for id, surface in pairs(surfaces) do
		if api.nvim_win_is_valid(surface.win) then
			result[id] = { win = surface.win, cells = surface.cells, row = surface.row, col = surface.col }
		end
	end
	return result
end

-- Coordinates are absolute, one-based screen cells. Text and floating UIs win.
function M.obstacles()
	local cells, rectangles = {}, {}
	local options = require("sparks.config").options
	for _, win in ipairs(api.nvim_list_wins()) do
		local buf = api.nvim_win_get_buf(win)
		local cfg = api.nvim_win_get_config(win)
		if not vim.b[buf].sparks_wukong and not vim.b[buf].sparks_overlay then
			if cfg.relative ~= "" then
				local origin = vim.fn.win_screenpos(win)
				rectangles[#rectangles + 1] =
					{ origin[1] - 1, origin[2] - 1, api.nvim_win_get_height(win) + 2, api.nvim_win_get_width(win) + 2 }
			elseif options.render.avoid_text then
				local content = require("sparks.window").content_cells(win)
				for y, row in pairs(content) do
					cells[y] = cells[y] or {}
					for x in pairs(row) do
						cells[y][x] = true
					end
				end
			end
		end
	end
	return function(y, x)
		if cells[y] and cells[y][x] then
			return true
		end
		for _, rect in ipairs(rectangles) do
			if y >= rect[1] and y < rect[1] + rect[3] and x >= rect[2] and x < rect[2] + rect[4] then
				return true
			end
		end
		return false
	end
end

-- Each item is {row, col, text, highlight}; positions are zero-based in the surface.
function M.draw(id, placement, items, blocked)
	local surface = surfaces[id]
	api.nvim_set_hl(0, "SparksWukongClear", { bg = "NONE", blend = 100 })
	local light = vim.o.background == "light"
	api.nvim_set_hl(0, "SparksWukongGold", { fg = light and 0x865900 or 0xe5b75a, bg = "NONE", blend = 0 })
	api.nvim_set_hl(0, "SparksWukongFace", { fg = light and 0x80542f or 0xd8b08a, bg = "NONE", blend = 0 })
	api.nvim_set_hl(0, "SparksWukongEyes", { fg = light and 0xb33812 or 0xff8748, bg = "NONE", bold = true, blend = 0 })
	api.nvim_set_hl(0, "SparksWukongCloud", { fg = light and 0x526779 or 0xa6baca, bg = "NONE", blend = 0 })
	placement.style, placement.focusable, placement.zindex = "minimal", false, 45
	if not surface or not api.nvim_win_is_valid(surface.win) then
		local buf = api.nvim_create_buf(false, true)
		vim.bo[buf].bufhidden = "wipe"
		vim.b[buf].sparks_wukong = true
		local width = math.max(11, placement.width)
		local lines = {}
		for row = 1, placement.height do
			lines[row] = string.rep(" ", width)
		end
		api.nvim_buf_set_lines(buf, 0, -1, false, lines)
		placement.noautocmd = true
		surface =
			{ buf = buf, win = api.nvim_open_win(buf, false, placement), width = width, height = placement.height }
		surfaces[id] = surface
		vim.wo[surface.win].winblend = 100
		vim.wo[surface.win].winhl = "Normal:SparksWukongClear,EndOfBuffer:SparksWukongClear"
		vim.wo[surface.win].wrap = false
	else
		api.nvim_win_set_config(surface.win, placement)
	end
	local origin = vim.fn.win_screenpos(surface.win)
	-- The canvas contains only spaces. Rewriting it every frame can break
	-- getchar() inside an expression mapping (E565), even in a scratch buffer.
	-- Actor poses all fit the preallocated canvas; only a larger rest UI grows it.
	if placement.width > surface.width or placement.height > surface.height then
		surface.width = math.max(surface.width, placement.width)
		surface.height = math.max(surface.height, placement.height)
		local lines = {}
		for row = 1, surface.height do
			lines[row] = string.rep(" ", surface.width)
		end
		api.nvim_buf_set_lines(surface.buf, 0, -1, false, lines)
	end
	api.nvim_buf_clear_namespace(surface.buf, namespace, 0, -1)
	local count = 0
	for _, item in ipairs(items) do
		local row, col, text, color = item[1], item[2], item[3], item[4] or "SparksWukongGold"
		for _, char in ipairs(vim.fn.split(text, "\\zs")) do
			local width = math.max(1, vim.fn.strdisplaywidth(char))
			local clear = row >= 0 and row < placement.height and col >= 0 and col + width <= placement.width
			for dx = 0, width - 1 do
				if blocked and blocked(origin[1] + row, origin[2] + col + dx) then
					clear = false
				end
			end
			if clear and char ~= " " then
				api.nvim_buf_set_extmark(surface.buf, namespace, row, col, {
					virt_text = { { char, color } },
					virt_text_pos = "overlay",
					hl_mode = "replace",
				})
				count = count + width
			end
			col = col + width
		end
	end
	surface.cells, surface.row, surface.col = count, placement.row, placement.col
	if count == 0 then
		M.close(id)
	end
end

return M
