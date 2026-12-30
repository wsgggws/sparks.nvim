-- Transparent, non-focusable surfaces shared by the edge actor and rest scene.
local M = {}
local api = vim.api
local art = require("sparks.wukong_art")
local namespace = api.nvim_create_namespace("sparks.wukong.art")
local surfaces = {}
local hl_background = nil

function M.setup_highlights(force)
	local light = vim.o.background == "light"
	if not force and hl_background == light then
		return
	end
	hl_background = light
	api.nvim_set_hl(0, "SparksWukongClear", { bg = "NONE", blend = 100 })
	api.nvim_set_hl(0, "SparksWukongGold", { fg = light and 0x996500 or 0xf2c14e, bg = "NONE", bold = true, blend = 0 })
	api.nvim_set_hl(
		0,
		"SparksWukongCrown",
		{ fg = light and 0x7b2cbf or 0xc77dff, bg = "NONE", bold = true, blend = 0 }
	)
	api.nvim_set_hl(
		0,
		"SparksWukongStaff",
		{ fg = light and 0xa6261b or 0xe05245, bg = "NONE", bold = true, blend = 0 }
	)
	api.nvim_set_hl(0, "SparksWukongFace", { fg = light and 0x9c6236 or 0xe6be9a, bg = "NONE", blend = 0 })
	api.nvim_set_hl(0, "SparksWukongFur", { fg = light and 0x6b4423 or 0xb88454, bg = "NONE", blend = 0 })
	api.nvim_set_hl(0, "SparksWukongEyes", { fg = light and 0xc4340e or 0xff8b3d, bg = "NONE", bold = true, blend = 0 })
	api.nvim_set_hl(0, "SparksWukongCloud", { fg = light and 0x526779 or 0xb2c9db, bg = "NONE", blend = 0 })
end

function M.reset_highlights()
	hl_background = nil
	M.setup_highlights(true)
end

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

local function intersects(a_row, a_col, a_h, a_w, b)
	if not b then
		return true
	end
	return a_row < b.row + b.height and a_row + a_h > b.row and a_col < b.col + b.width and a_col + a_w > b.col
end

-- Coordinates are absolute, one-based screen cells. Text and floating UIs win.
-- Optional `region` ({ row, col, height, width } in 1-based screen coords) culls
-- non-overlapping splits so multi-split setups avoid redundant scanning.
function M.obstacles(region)
	local cells, rectangles = {}, {}
	local options = require("sparks.config").options
	local window_mod = require("sparks.window")
	for _, win in ipairs(api.nvim_list_wins()) do
		local buf = api.nvim_win_get_buf(win)
		if not vim.b[buf].sparks_wukong and not vim.b[buf].sparks_overlay then
			local cfg = api.nvim_win_get_config(win)
			local origin = vim.fn.win_screenpos(win)
			local wh, ww = api.nvim_win_get_height(win), api.nvim_win_get_width(win)
			if cfg.relative ~= "" then
				local rx, ry, rh, rw = origin[1] - 1, origin[2] - 1, wh + 2, ww + 2
				if intersects(rx, ry, rh, rw, region) then
					rectangles[#rectangles + 1] = { rx, ry, rh, rw }
				end
			elseif options.render.avoid_text and intersects(origin[1], origin[2], wh, ww, region) then
				local content = window_mod.content_cells(win, region)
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

-- Each item is {row, col, text, highlight[, mask]}; positions are zero-based in the surface.
-- Returns true when the surface was created, closed, moved, or redrawn.
function M.draw(id, placement, items, blocked)
	M.setup_highlights(false)
	local surface = surfaces[id]
	placement.style, placement.focusable, placement.zindex = "minimal", false, 45
	local created = false
	if not surface or not api.nvim_win_is_valid(surface.win) then
		local buf = api.nvim_create_buf(false, true)
		vim.bo[buf].bufhidden = "wipe"
		vim.b[buf].sparks_wukong = true
		local width = math.max(13, placement.width)
		local height = math.max(8, placement.height)
		local lines = {}
		for row = 1, height do
			lines[row] = string.rep(" ", width)
		end
		api.nvim_buf_set_lines(buf, 0, -1, false, lines)
		placement.noautocmd = true
		surface = {
			buf = buf,
			win = api.nvim_open_win(buf, false, placement),
			width = width,
			height = height,
			placement_sig = nil,
			render_sig = nil,
		}
		surfaces[id] = surface
		vim.wo[surface.win].winblend = 100
		vim.wo[surface.win].winhl = "Normal:SparksWukongClear,EndOfBuffer:SparksWukongClear"
		vim.wo[surface.win].wrap = false
		created = true
	end

	local place_sig = table.concat({
		placement.relative or "",
		placement.win or 0,
		placement.row or 0,
		placement.col or 0,
		placement.width or 0,
		placement.height or 0,
	}, ":")

	local moved = false
	if not created and surface.placement_sig ~= place_sig then
		api.nvim_win_set_config(surface.win, placement)
		moved = true
	end
	surface.placement_sig = place_sig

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
		surface.render_sig = nil
	end

	-- Collect visible cells and merge adjacent same-highlight characters into runs.
	local runs = {}
	local sig_parts = {}
	local count = 0
	for _, item in ipairs(items) do
		local row, col, text, default_color, mask = item[1], item[2], item[3], item[4] or "SparksWukongGold", item[5]
		local chars = vim.fn.split(text, "\\zs")
		local run_col, run_hl, run_buf = nil, nil, nil

		local function flush_run()
			if run_col then
				local chunk = table.concat(run_buf)
				runs[#runs + 1] = { row, run_col, chunk, run_hl }
				sig_parts[#sig_parts + 1] = row .. ":" .. run_col .. ":" .. run_hl .. ":" .. chunk
				run_col, run_hl, run_buf = nil, nil, nil
			end
		end

		for index, char in ipairs(chars) do
			local width = math.max(1, vim.fn.strdisplaywidth(char))
			local clear = row >= 0 and row < placement.height and col >= 0 and col + width <= placement.width
			if clear and blocked then
				for dx = 0, width - 1 do
					if blocked(origin[1] + row, origin[2] + col + dx) then
						clear = false
						break
					end
				end
			end
			if clear and char ~= " " then
				local color = default_color
				if mask then
					local code = mask:sub(index, index)
					if code ~= "" and code ~= " " then
						color = art.highlight_for(code)
					end
				end
				if run_col and run_hl == color then
					run_buf[#run_buf + 1] = char
				else
					flush_run()
					run_col, run_hl, run_buf = col, color, { char }
				end
				count = count + width
			else
				flush_run()
			end
			col = col + width
		end
		flush_run()
	end

	surface.cells, surface.row, surface.col = count, placement.row, placement.col
	if count == 0 then
		M.close(id)
		return true
	end

	local render_sig = table.concat(sig_parts, "|")
	if not created and not moved and surface.render_sig == render_sig then
		return false
	end
	surface.render_sig = render_sig

	api.nvim_buf_clear_namespace(surface.buf, namespace, 0, -1)
	for _, run in ipairs(runs) do
		api.nvim_buf_set_extmark(surface.buf, namespace, run[1], run[2], {
			virt_text = { { run[3], run[4] } },
			virt_text_pos = "overlay",
			hl_mode = "replace",
		})
	end
	return true
end

return M
