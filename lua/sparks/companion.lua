local M = {}
local api = vim.api
local clock = require("sparks.clock")
local config = require("sparks.config")
local uv = vim.uv or vim.loop
local zodiac = require("sparks.zodiac")
local win, buf, last_draw
local active_at, success_at = -math.huge, -math.huge
local active_buf
local namespace = api.nvim_create_namespace("sparks.companion")

local function hide()
	if win and api.nvim_win_is_valid(win) then
		api.nvim_win_close(win, true)
	end
	win, buf, last_draw = nil, nil, nil
end

function M.pause()
	active_at, active_buf = -math.huge, nil
end

function M.close()
	clock.cancel("companion")
	M.pause()
	success_at = -math.huge
	hide()
end

function M.activity(success)
	if success then
		success_at = uv.now()
	else
		active_at, active_buf = uv.now(), api.nvim_get_current_buf()
	end
end

function M.selected()
	return zodiac.choose(config.options.companion.zodiac)
end

function M.setup()
	M.close()
	if not config.options.companion.enabled or not config.options.enabled then
		return
	end
	M.selected()
	local last_update = -math.huge
	clock.add("companion", function(_, elapsed)
		if not config.options.enabled or not config.options.companion.enabled or vim.g.sparks_enabled == false then
			hide()
			return false
		end
		if elapsed - last_update < 0.2 then
			return
		end
		last_update = elapsed
		local target = api.nvim_get_current_win()
		local mode = api.nvim_get_mode().mode
		if
			vim.b.sparks_overlay
			or vim.b.sparks_gallery
			or vim.b.sparks_showcase
			or vim.b.sparks_enabled == false
			or mode == "v"
			or mode == "V"
			or mode == "\022"
			or vim.tbl_contains(config.options.excluded_buftypes, vim.bo.buftype)
			or vim.tbl_contains(config.options.excluded_filetypes, vim.bo.filetype)
		then
			hide()
			return
		end
		local width, height = api.nvim_win_get_width(target), api.nvim_win_get_height(target)
		if width < 20 or height < 6 then
			hide()
			return
		end
		local now = uv.now()
		local editing = mode:match("^[iR]") ~= nil
		if not editing then
			M.pause()
		end
		local typing = editing and active_buf == api.nvim_get_current_buf() and now - active_at < 900
		local mood = typing and (now - success_at < 1800 and "success" or "active") or "idle"
		local phase = typing and math.floor(elapsed * (mood == "success" and 6 or 4)) or 0
		local lines, sprite_width, sprite_height = zodiac.frame(M.selected(), mood, phase)
		local col = math.max(0, width - sprite_width - config.options.companion.right_padding)
		if width < sprite_width or height < sprite_height + 1 then
			hide()
			return
		end
		local row = height - sprite_height - (mood == "success" and math.floor(elapsed * 5) % 2 or 0)
		local cells = require("sparks.window").content_cells(target)
		local origin = vim.fn.win_screenpos(target)
		local found
		for candidate = row, 0, -1 do
			local empty = true
			for dy = 0, sprite_height - 1 do
				local occupied = cells[origin[1] + candidate + dy] or {}
				for dx = 0, sprite_width - 1 do
					if occupied[origin[2] + col + dx] then
						empty = false
						break
					end
				end
				if not empty then
					break
				end
			end
			if empty then
				row, found = candidate, true
				break
			end
		end
		if not found then
			hide()
			return
		end
		local placement = {
			relative = "win",
			win = target,
			row = row,
			col = col,
			width = sprite_width,
			height = sprite_height,
			style = "minimal",
			focusable = false,
			zindex = 35,
		}
		if not win or not api.nvim_win_is_valid(win) then
			buf = api.nvim_create_buf(false, true)
			vim.bo[buf].bufhidden = "wipe"
			vim.b[buf].sparks_overlay = true
			placement.noautocmd = true
			win = api.nvim_open_win(buf, false, placement)
			vim.wo[win].winblend = 100
			vim.wo[win].winhl = "Normal:SparksTransparentFloat"
		else
			api.nvim_win_set_config(win, placement)
		end
		local signature = table.concat(lines)
		if signature ~= last_draw then
			api.nvim_buf_set_lines(buf, 0, -1, false, lines)
			api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
			for row, line in ipairs(lines) do
				for index = 1, #line do
					if line:sub(index, index) ~= " " then
						api.nvim_buf_set_extmark(
							buf,
							namespace,
							row - 1,
							index - 1,
							{ end_col = index, hl_group = "SparksString" }
						)
					end
				end
			end
			last_draw = signature
		end
	end)
end

function M.toggle()
	config.options.companion.enabled = not config.options.companion.enabled
	M.setup()
	return config.options.companion.enabled
end

function M.select(value)
	if not zodiac.valid(value) then
		return false, "unknown_zodiac"
	end
	config.options.companion.zodiac = value
	config.options.companion.enabled = true
	M.setup()
	return true
end

return M
