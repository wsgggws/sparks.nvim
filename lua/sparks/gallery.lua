local M = {}
local api = vim.api
local config = require("sparks.config")
local session

function M.close()
	local current = session
	if not current then
		return
	end
	session = nil
	if current.group then
		pcall(api.nvim_del_augroup_by_id, current.group)
	end
	require("sparks").stop()
	config.options = current.original
	require("sparks.clock").configure(current.original)
	for _, win in ipairs({ current.preview, current.win }) do
		if win and api.nvim_win_is_valid(win) then
			api.nvim_win_close(win, true)
		end
	end
	if api.nvim_win_is_valid(current.origin) then
		api.nvim_set_current_win(current.origin)
	end
	if current.original.companion.enabled then
		require("sparks.companion").setup()
	end
end

function M.open()
	if session then
		M.close()
		return
	end
	if vim.o.columns < 60 or vim.o.lines < 20 then
		vim.notify("sparks.nvim: preview needs at least 60 columns and 20 rows", vim.log.levels.INFO)
		return
	end
	if package.loaded["sparks.showcase"] then
		require("sparks.showcase").close()
	end
	local sparks = require("sparks")
	sparks.stop()
	require("sparks.companion").close()
	local original = vim.deepcopy(config.options)
	local current = {
		original = original,
		draft = vim.deepcopy(original),
		origin = api.nvim_get_current_win(),
		effects = require("sparks.particles").effect_names(),
		index = 1,
	}
	session = current
	current.group = api.nvim_create_augroup("SparksGallery", { clear = true })
	current.draft.enabled = true
	local width, height = math.min(100, vim.o.columns - 4), math.min(24, vim.o.lines - 4)
	local left = math.floor(width / 2)
	current.buf = api.nvim_create_buf(false, true)
	vim.bo[current.buf].bufhidden = "wipe"
	vim.b[current.buf].sparks_gallery = true
	current.win = api.nvim_open_win(current.buf, true, {
		relative = "editor",
		row = math.floor((vim.o.lines - height) / 2) - 1,
		col = math.floor((vim.o.columns - width) / 2),
		width = width,
		height = height,
		style = "minimal",
		border = "rounded",
		zindex = 160,
	})
	local preview_buf = api.nvim_create_buf(false, true)
	vim.bo[preview_buf].bufhidden = "wipe"
	vim.b[preview_buf].sparks_gallery = true
	current.preview = api.nvim_open_win(preview_buf, false, {
		relative = "win",
		win = current.win,
		row = 3,
		col = left,
		width = width - left - 1,
		height = height - 10,
		style = "minimal",
		focusable = false,
		zindex = 161,
	})
	local preview_lines = {}
	for row = 1, height - 10 do
		preview_lines[row] = string.rep(" ", width - left - 1)
	end
	api.nvim_buf_set_lines(preview_buf, 0, -1, false, preview_lines)
	api.nvim_win_set_cursor(
		current.preview,
		{ math.max(1, math.floor((height - 10) / 2)), math.floor((width - left - 1) / 2) }
	)
	vim.wo[current.win].cursorline = false
	vim.wo[current.win].wrap = false
	local function redraw()
		if session ~= current or not api.nvim_win_is_valid(current.preview) then
			return
		end
		sparks.stop()
		config.options = vim.deepcopy(current.draft)
		require("sparks.clock").configure(config.options)
		local lines = { " sparks.nvim · 效果画廊", "", " 效果 / Effects" }
		local visible = height - 11
		local first = math.max(1, math.min(current.index - math.floor(visible / 2), #current.effects - visible + 1))
		for index = first, math.min(#current.effects, first + visible - 1) do
			lines[#lines + 1] = (index == current.index and " > " or "   ") .. current.effects[index]
		end
		lines[#lines + 1] = ""
		lines[#lines + 1] = " preset: " .. current.draft.preset .. "  position: " .. current.draft.position
		lines[#lines + 1] = string.format(
			" particles: %d  duration: %dms  speed: %.2fx",
			current.draft.max_particles,
			current.draft.duration,
			current.draft.speed
		)
		lines[#lines + 1] = " j/k 选择  Enter 重播  p 预设  l 位置"
		lines[#lines + 1] = " +/- 粒子  [/] 时长  </> 速度  y 复制配置  q/Esc 退出"
		api.nvim_buf_set_lines(current.buf, 0, -1, false, lines)
		sparks.emit({
			effect = current.effects[current.index],
			text = current.effects[current.index] == "constellation" and "SPARKS" or nil,
			force = true,
			throttle = false,
			win = current.preview,
		})
	end
	local function map(key, callback)
		vim.keymap.set("n", key, callback, { buffer = current.buf, silent = true, nowait = true })
	end
	map("j", function()
		current.index = current.index % #current.effects + 1
		redraw()
	end)
	map("k", function()
		current.index = (current.index - 2) % #current.effects + 1
		redraw()
	end)
	map("<CR>", redraw)
	map("p", function()
		local presets = { "subtle", "power", "zen", "streamer" }
		local index = 1
		for i, value in ipairs(presets) do
			if value == current.draft.preset then
				index = i
			end
		end
		current.draft.preset = presets[index % #presets + 1]
		for key, value in pairs(config.presets[current.draft.preset]) do
			current.draft[key] = key == "render" and vim.tbl_deep_extend("force", current.draft.render, value)
				or vim.deepcopy(value)
		end
		redraw()
	end)
	map("l", function()
		local positions = { "top-right", "right-center", "bottom-right", "cursor" }
		local index = 1
		for i, value in ipairs(positions) do
			if value == current.draft.position then
				index = i
			end
		end
		current.draft.position = positions[index % #positions + 1]
		local cursor = current.draft.position == "cursor"
		current.draft.render.mode = cursor and "cursor" or "fixed"
		current.draft.render.transparent = cursor
		current.draft.render.show_text = not cursor
		current.draft.render.combo_position = cursor and "top" or "center"
		redraw()
	end)
	for key, change in pairs({ ["+"] = 20, ["-"] = -20 }) do
		map(key, function()
			current.draft.max_particles = math.max(10, math.min(1000, current.draft.max_particles + change))
			redraw()
		end)
	end
	for key, change in pairs({ ["]"] = 100, ["["] = -100 }) do
		map(key, function()
			current.draft.duration = math.max(100, math.min(5000, current.draft.duration + change))
			redraw()
		end)
	end
	for key, change in pairs({ [">"] = 0.25, ["<"] = -0.25 }) do
		map(key, function()
			current.draft.speed = math.max(0.25, math.min(3, current.draft.speed + change))
			redraw()
		end)
	end
	map("y", function()
		local draft = current.draft
		local text = 'require("sparks").setup('
			.. vim.inspect({
				preset = draft.preset,
				position = draft.position,
				max_particles = draft.max_particles,
				duration = draft.duration,
				speed = draft.speed,
				default_effect = { current.effects[current.index] },
			})
			.. ")"
		vim.fn.setreg('"', text)
		if vim.fn.has("clipboard") == 1 then
			pcall(vim.fn.setreg, "+", text)
		end
		vim.notify("sparks.nvim: configuration copied to the unnamed register")
	end)
	map("q", M.close)
	map("<Esc>", M.close)
	api.nvim_create_autocmd("BufWipeout", {
		group = current.group,
		buffer = current.buf,
		once = true,
		callback = function()
			if session == current then
				M.close()
			end
		end,
	})
	api.nvim_create_autocmd("VimResized", {
		group = current.group,
		once = true,
		callback = function()
			if session == current then
				M.close()
			end
		end,
	})
	api.nvim_create_autocmd("WinClosed", { group = current.group, pattern = tostring(current.win), callback = M.close })
	redraw()
end

return M
