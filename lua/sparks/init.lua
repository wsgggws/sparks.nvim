local M = {}
M.version = "1.0.0"

local api = vim.api
local config = require("sparks.config")
local particles = require("sparks.particles")
local sound = require("sparks.sound")
local window = require("sparks.window")
local clock = require("sparks.clock")
local uv = vim.uv or vim.loop

local state = {
	input_only = false,
	last_trigger = 0,
	last_activity = 0,
	combo_count = 0,
	active_text = nil,
	diagnostic_errors = {},
	heat = 0,
	heat_at = 0,
	last_milestone = -math.huge,
	rendering = false,
	start_pending = false,
	generation = 0,
	shake_until = 0,
	shaking = false,
}

local function close_timer()
	clock.cancel("particles")
	state.rendering = false
end

local function reset_runtime()
	state.generation = state.generation + 1
	state.start_pending = false
	state.input_only = false
	close_timer()
	window.close()
	particles.clear()
	state.last_trigger = 0
	state.last_activity = 0
	state.combo_count = 0
	state.active_text = nil
	state.heat = 0
	state.heat_at = uv.now()
	state.last_milestone = -math.huge
	state.shake_until, state.shaking = 0, false
end

local function cooled_heat(now)
	local cooling_since = math.max(state.heat_at, state.last_activity + config.options.combo_timeout)
	return math.max(0, state.heat - math.max(0, now - cooling_since) / 1000 * 0.6)
end

local function effect_from_default()
	local value = config.options.default_effect
	if type(value) == "table" then
		return value[math.random(#value)]
	end
	return value
end

local function is_excluded()
	local options = config.options
	return vim.g.sparks_enabled == false
		or vim.b.sparks_enabled == false
		or vim.tbl_contains(options.excluded_filetypes, vim.bo.filetype)
		or vim.tbl_contains(options.excluded_buftypes, vim.bo.buftype)
		or (options.ignore_paste and vim.o.paste)
		or (options.disable_on_macro and (vim.fn.reg_recording() ~= "" or vim.fn.reg_executing() ~= ""))
end

local function current_heat_mode()
	local selected_threshold, selected_mode = -1, nil
	for threshold, mode in pairs(config.options.heat_map or {}) do
		if
			(config.options.combo.smooth and state.heat * 20 or state.combo_count) >= threshold
			and threshold > selected_threshold
		then
			selected_threshold, selected_mode = threshold, mode
		end
	end
	return selected_mode
end

local function combo_visible()
	return state.active_text
		and config.options.enable_combo
		and config.options.render.combo_position ~= "none"
		and state.combo_count >= config.options.combo_threshold
end

local function has_overlay_text()
	return state.active_text and (config.options.render.show_text or combo_visible())
end

local function protect_cursor(grid)
	if config.options.render.mode ~= "cursor" then
		return
	end
	local center_x, center_y = window.cursor_cell(config.options)
	local safe_radius = config.options.render.safe_radius
	local minimum_x = center_x - safe_radius.x
	local maximum_x = center_x + safe_radius.x
	for y = math.max(1, center_y - safe_radius.y), math.min(particles.height, center_y + safe_radius.y) do
		for x, cell in pairs(grid[y]) do
			local width = math.max(1, vim.fn.strdisplaywidth(cell.char or ""))
			if x <= maximum_x and x + width - 1 >= minimum_x then
				grid[y][x] = nil
			end
		end
	end
end

local function render_text_parts(grid, parts, y)
	local total_width = 0
	for index, part in ipairs(parts) do
		total_width = total_width + vim.fn.strdisplaywidth(part.text)
		if index < #parts then
			total_width = total_width + 1
		end
	end
	local x = math.max(1, math.floor((particles.width - total_width) / 2) + 1)
	for _, part in ipairs(parts) do
		grid[y][x] = { char = part.text, color = part.color }
		x = x + math.max(1, vim.fn.strdisplaywidth(part.text)) + 1
	end
end

local function overlay_text(grid)
	local render = config.options.render
	local center_y = math.floor((particles.height + 1) / 2)
	local show_combo = combo_visible()
	if render.show_text and state.active_text then
		local parts = { { text = state.active_text, color = "SparksString" } }
		if show_combo and render.combo_position == "center" then
			table.insert(parts, { text = "x" .. state.combo_count, color = "SparksWarning" })
		end
		render_text_parts(grid, parts, center_y)
	end
	if show_combo and (not render.show_text or render.combo_position ~= "center") then
		local rows = { top = 1, center = center_y, bottom = particles.height }
		render_text_parts(
			grid,
			{ { text = "x" .. state.combo_count, color = "SparksWarning" } },
			rows[render.combo_position]
		)
	end
end

local function editing()
	return api.nvim_get_mode().mode:match("^[iR]") ~= nil
end

local function is_textlock_error(err)
	return type(err) == "string" and err:find("E565", 1, true) ~= nil
end

local function call_ui(fn, ...)
	local ok, a, b = pcall(fn, ...)
	if ok then
		return true, a, b
	end
	if is_textlock_error(a) then
		return false
	end
	error(a)
end

local function start_animation()
	if state.rendering or not config.options.enabled then
		return
	end
	if state.input_only and not editing() then
		reset_runtime()
		return
	end
	local ok, width, height = call_ui(window.create, config.options)
	if not ok then
		if not state.start_pending then
			state.start_pending = true
			local generation = state.generation
			vim.defer_fn(function()
				if state.generation ~= generation then
					return
				end
				state.start_pending = false
				start_animation()
			end, 20)
		end
		return
	end
	state.rendering = true
	particles.resize(width, height)
	clock.add("particles", function(dt)
		local target_buf = window.state.target_win
			and api.nvim_win_is_valid(window.state.target_win)
			and api.nvim_win_get_buf(window.state.target_win)
		if
			not config.options.enabled
			or (state.input_only and not editing())
			or vim.g.sparks_enabled == false
			or (target_buf and vim.b[target_buf].sparks_enabled == false)
		then
			if not call_ui(reset_runtime) then
				return
			end
			return false
		end
		local updated, new_width, new_height = call_ui(window.check_and_update, config.options)
		if not updated then
			return
		end
		if uv.now() < state.shake_until then
			if not call_ui(window.shake, config.options.shake_intensity, config.options) then
				return
			end
			state.shaking = true
		elseif state.shaking then
			if not call_ui(window.shake, 0, config.options) then
				return
			end
			state.shaking = false
		end
		particles.resize(new_width, new_height)
		local has_particles = particles.update(dt)
		state.heat = cooled_heat(uv.now())
		state.heat_at = uv.now()
		if state.active_text and uv.now() - state.last_activity > config.options.combo_timeout then
			state.active_text = nil
			state.combo_count = 0
		end
		if not has_particles and not has_overlay_text() then
			if not call_ui(window.close) then
				return
			end
			close_timer()
			return false
		end
		if config.options.render.avoid_completion_menu and vim.fn.pumvisible() ~= 0 then
			call_ui(window.render_grid, {})
			return
		end
		local grid = particles.generate_grid()
		overlay_text(grid)
		protect_cursor(grid)
		window.protect(grid, config.options)
		call_ui(window.render_grid, grid)
	end, reset_runtime)
end

local function normalize_event(event)
	if type(event) == "string" then
		return { effect = event }
	end
	return vim.deepcopy(event or {})
end

function M.emit(event)
	if event ~= nil and type(event) ~= "string" and type(event) ~= "table" then
		return false, "invalid_event"
	end
	event = normalize_event(event)
	if not config.options.enabled or vim.g.sparks_enabled == false or vim.b.sparks_enabled == false then
		return false, "disabled"
	end
	if event.text ~= nil and type(event.text) ~= "string" then
		return false, "invalid_event"
	end
	if
		event.intensity ~= nil
		and (
			type(event.intensity) ~= "number"
			or event.intensity ~= event.intensity
			or math.abs(event.intensity) == math.huge
		)
	then
		return false, "invalid_event"
	end
	if event.win and (type(event.win) ~= "number" or not api.nvim_win_is_valid(event.win)) then
		return false, "invalid_window"
	end
	local effect = event.effect or effect_from_default()
	if not particles.has_effect(effect) then
		return false, "unknown_effect"
	end
	if is_excluded() and not event.force then
		return false, "excluded"
	end
	local now = uv.now()
	state.heat = cooled_heat(now)
	state.heat_at = now
	if event.throttle ~= false and now - state.last_trigger < config.options.throttle then
		return false, "throttled"
	end
	local width, height = window.capture(config.options, event.win)
	particles.resize(width, height)
	state.last_trigger = now
	-- Public API and previews may be used explicitly outside insert mode.
	state.input_only = false
	local kind = event.kind or "event"
	if kind == "insert" then
		if now - state.last_activity > config.options.combo_timeout then
			state.combo_count = 0
		end
		state.combo_count = state.combo_count + 1
		state.heat = math.min(1, state.heat + 0.055)
		state.active_text = event.text
	elseif kind == "delete" then
		state.combo_count = 0
		state.heat = state.heat * 0.8
		state.active_text = nil
	elseif event.text then
		state.active_text = event.text
	end
	state.last_activity = now

	local intensity = math.min(10, math.max(0, tonumber(event.intensity) or 1))
	local quality = clock.stats().quality
	local boost = kind == "insert" and config.options.enable_combo and (1 + state.heat * 0.5) or 1
	local count = math.max(
		0,
		math.floor(particles.default_count(effect) * config.options.particle_multiplier * intensity * quality * boost)
	)
	local center_x, center_y = window.emission_cell(config.options)
	if count > 0 then
		particles.spawn(center_x, center_y, count, effect, event.text or "*", current_heat_mode())
	end

	if
		kind == "insert"
		and config.options.enable_combo
		and state.combo_count > 0
		and state.combo_count % 10 == 0
		and now - state.last_milestone >= config.options.combo.cooldown
	then
		state.last_milestone = now
		particles.spawn(center_x, center_y, math.floor(28 * quality), "firework", "*", nil)
		if config.options.enable_shake then
			state.shake_until = now + 50
		end
	elseif kind == "delete" and config.options.enable_shake then
		state.shake_until = now + 50
	end

	if kind == "insert" or kind == "delete" then
		sound.play(kind, config.options)
	end
	-- InsertCharPre holds textlock: opening a window must wait for the next turn.
	-- A burst queues only one start, invalidated by stop/setup/disable.
	if not state.rendering and not state.start_pending then
		state.start_pending = true
		local generation = state.generation
		vim.schedule(function()
			if state.generation ~= generation then
				return
			end
			state.start_pending = false
			start_animation()
		end)
	end
	return true
end

function M.status()
	return vim.tbl_extend("force", clock.stats(), {
		enabled = config.options.enabled,
		combo = state.combo_count,
		heat = cooled_heat(uv.now()),
		particles = #particles.particles,
		wukong = package.loaded["sparks.wukong"] and require("sparks.wukong").status() or nil,
	})
end

-- Used by the gallery to isolate a preview and restore the active configuration.
function M.stop()
	clock.cancel("scene")
	clock.cancel("tour")
	reset_runtime()
end

function M.register_effect(name, definition)
	return particles.register_effect(name, definition)
end

function M.enable()
	local options = vim.deepcopy(config.options)
	options.enabled = true
	M.setup(options)
	return true
end

function M.disable()
	if package.loaded["sparks.gallery"] then
		require("sparks.gallery").close()
	end
	if package.loaded["sparks.showcase"] then
		require("sparks.showcase").close()
	end
	config.options.enabled = false
	if package.loaded["sparks.wukong"] then
		require("sparks.wukong").close()
	end
	state.diagnostic_errors = {}
	clock.clear()
	reset_runtime()
	return false
end

function M.toggle()
	if config.options.enabled then
		return M.disable()
	end
	return M.enable()
end

local function create_highlights()
	api.nvim_set_hl(0, "SparksFloat", { bg = "NONE", fg = "NONE" })
	local normal = api.nvim_get_hl(0, { name = "Normal", link = false })
	api.nvim_set_hl(0, "SparksTransparentFloat", { bg = "NONE", fg = normal.fg or 0xffffff, blend = 100 })
	local links = {
		SparksComment = "Comment",
		SparksConstant = "Constant",
		SparksError = "Error",
		SparksFunction = "Function",
		SparksIdentifier = "Identifier",
		SparksNumber = "Number",
		SparksSpecial = "Special",
		SparksString = "String",
		SparksTitle = "Title",
		SparksType = "Type",
		SparksWarning = "WarningMsg",
	}
	for name, base in pairs(links) do
		local hl = api.nvim_get_hl(0, { name = base, link = false })
		api.nvim_set_hl(0, name, { fg = hl.fg, bg = "NONE", bold = hl.bold, italic = hl.italic, blend = 0 })
	end
	window.reset_highlights()
end

local function emit_input(event)
	if editing() and M.emit(event) then
		state.input_only = true
	end
end

local function setup_input_events(group)
	if config.options.show_on_insert then
		api.nvim_create_autocmd("InsertCharPre", {
			group = group,
			callback = function()
				local effect = config.options.triggers[vim.v.char]
				emit_input({ effect = effect, kind = "insert", text = vim.v.char })
			end,
		})
	end
	if config.options.show_on_delete then
		local previous = {}
		local max_diff_len = 2048
		local function snapshot()
			local cursor = api.nvim_win_get_cursor(0)
			local line = api.nvim_get_current_line()
			previous = {
				changedtick = vim.b.changedtick,
				line_count = api.nvim_buf_line_count(0),
				line = #line <= max_diff_len and line or nil,
				line_len = #line,
				row = cursor[1],
			}
		end
		api.nvim_create_autocmd({ "InsertEnter", "InsertCharPre" }, { group = group, callback = snapshot })
		api.nvim_create_autocmd("CursorMovedI", {
			group = group,
			callback = function()
				if previous.changedtick == vim.b.changedtick then
					snapshot()
				end
			end,
		})
		api.nvim_create_autocmd("TextChangedI", {
			group = group,
			callback = function()
				if not editing() then
					return
				end
				local line_count = api.nvim_buf_line_count(0)
				local cursor = api.nvim_win_get_cursor(0)
				local line = api.nvim_get_current_line()
				local deleted = previous.changedtick
					and vim.b.changedtick ~= previous.changedtick
					and (
						line_count < previous.line_count
						or (cursor[1] == previous.row and #line < (previous.line_len or 0))
					)
				if deleted then
					local removed = ""
					if cursor[1] == previous.row and previous.line and #line <= max_diff_len then
						local before, after = vim.fn.split(previous.line, "\\zs"), vim.fn.split(line, "\\zs")
						local first, last = 1, #before
						while first <= #after and before[first] == after[first] do
							first = first + 1
						end
						local tail = #after
						while last >= first and tail >= first and before[last] == after[tail] do
							last, tail = last - 1, tail - 1
						end
						removed = table.concat(before, "", first, math.min(last, first + 31))
					end
					emit_input({
						effect = removed ~= "" and "debris" or "explode",
						kind = "delete",
						text = removed ~= "" and removed or "X",
					})
				end
				snapshot()
			end,
		})
	end
	api.nvim_create_autocmd("InsertLeave", {
		group = group,
		callback = function()
			state.active_text = nil
			state.combo_count = 0
			if state.input_only then
				reset_runtime()
			end
		end,
	})
end

local function count_errors(buf)
	local severity = vim.diagnostic.severity.ERROR
	return #vim.diagnostic.get(buf, { severity = severity })
end

local function emit_integration(integration)
	local payload = { effect = integration.effect, intensity = integration.intensity, force = true }
	if integration.only_in_insert == false then
		M.emit(payload)
	else
		emit_input(payload)
	end
end

local function setup_integrations(group)
	local integrations = config.options.integrations
	if integrations.save.enabled then
		api.nvim_create_autocmd("BufWritePost", {
			group = group,
			callback = function()
				emit_integration(integrations.save)
			end,
		})
	end
	if integrations.diagnostics_clear.enabled then
		for _, buf in ipairs(api.nvim_list_bufs()) do
			if api.nvim_buf_is_loaded(buf) then
				state.diagnostic_errors[buf] = count_errors(buf)
			end
		end
		api.nvim_create_autocmd("DiagnosticChanged", {
			group = group,
			callback = function(args)
				local before = state.diagnostic_errors[args.buf] or 0
				local after = count_errors(args.buf)
				state.diagnostic_errors[args.buf] = after
				if before > 0 and after == 0 and args.buf == api.nvim_get_current_buf() then
					emit_integration(integrations.diagnostics_clear)
				end
			end,
		})
	end
	if integrations.test_success.enabled then
		for _, pattern in ipairs(integrations.test_success.user_events) do
			api.nvim_create_autocmd("User", {
				group = group,
				pattern = pattern,
				callback = function()
					emit_integration(integrations.test_success)
				end,
			})
		end
	end
end

local function preview()
	local effects = particles.effect_names()
	local index, next_at, win = 1, 0, api.nvim_get_current_win()
	clock.add("tour", function(_, elapsed)
		if not config.options.enabled or not api.nvim_win_is_valid(win) or api.nvim_get_current_win() ~= win then
			return false
		end
		if elapsed >= next_at then
			M.emit({ effect = effects[index], text = effects[index], intensity = 1.5, force = true, throttle = false })
			index, next_at = index + 1, elapsed + 1.4
		end
		return index <= #effects
	end)
end

function M.setup(options)
	if package.loaded["sparks.gallery"] then
		require("sparks.gallery").close()
	end
	if package.loaded["sparks.showcase"] then
		require("sparks.showcase").close()
	end
	local previous_options = config.options
	config.setup(options)
	local validation_error
	local configured_effects = type(config.options.default_effect) == "table" and config.options.default_effect
		or { config.options.default_effect }
	for _, effect in ipairs(configured_effects) do
		if not particles.has_effect(effect) then
			validation_error = "sparks.nvim: unknown default effect '" .. tostring(effect) .. "'"
			break
		end
	end
	if not validation_error then
		for _, steps in pairs(config.options.scenes) do
			for _, step in ipairs(steps) do
				if not particles.has_effect(step.effect) then
					validation_error = "sparks.nvim: unknown scene effect '" .. step.effect .. "'"
				end
			end
		end
	end
	if not validation_error then
		for key, effect in pairs(config.options.triggers) do
			if not particles.has_effect(effect) then
				validation_error = string.format("sparks.nvim: trigger %q uses unknown effect %q", key, effect)
				break
			end
		end
	end
	if not validation_error then
		for name, integration in pairs(config.options.integrations) do
			if integration.enabled and not particles.has_effect(integration.effect) then
				validation_error =
					string.format("sparks.nvim: integration %q uses unknown effect %q", name, integration.effect)
				break
			end
		end
	end
	if validation_error then
		config.options = previous_options
		error(validation_error, 2)
	end
	clock.clear()
	reset_runtime()
	state.diagnostic_errors = {}
	clock.configure(config.options)
	create_highlights()
	local group = api.nvim_create_augroup("Sparks", { clear = true })
	api.nvim_create_autocmd("ColorScheme", { group = group, callback = create_highlights })
	setup_input_events(group)
	setup_integrations(group)
	require("sparks.wukong").setup()
	api.nvim_create_user_command("SparksToggle", function()
		vim.notify("Sparks: " .. (M.toggle() and "enabled" or "disabled"))
	end, { force = true })
	api.nvim_create_user_command("SparksTest", preview, { force = true })
	api.nvim_create_user_command("SparksPreview", function()
		require("sparks.gallery").open()
	end, { force = true })
	api.nvim_create_user_command("SparksWukong", function(args)
		local wukong = require("sparks.wukong")
		if args.args == "on" or args.args == "off" then
			wukong.toggle(args.args == "on")
		elseif args.args == "status" then
			local state = wukong.status()
			vim.notify(
				string.format(
					"Wukong: %s; action=%s; height=%.0f%% -> %.0f%%; visible=%s; rest=%s",
					state.enabled and "on" or "off",
					state.action,
					(1 - state.position) * 100,
					(1 - state.target) * 100,
					state.surfaces.actor and "yes" or "no",
					state.rest.timing
				),
				vim.log.levels.INFO
			)
		elseif args.args == "preview" then
			wukong.preview()
		elseif args.args == "" or args.args == "toggle" then
			wukong.toggle()
		else
			vim.notify("sparks.nvim: SparksWukong expects on, off, toggle, status or preview", vim.log.levels.INFO)
		end
	end, {
		nargs = "?",
		force = true,
		complete = function()
			return { "on", "off", "toggle", "status", "preview" }
		end,
	})
	api.nvim_create_user_command("SparksRest", function(args)
		if not require("sparks.wukong").rest(args.args ~= "" and args.args or "now") then
			vim.notify("sparks.nvim: rest reminder inactive or unknown action", vim.log.levels.INFO)
		end
	end, {
		nargs = "?",
		force = true,
		complete = function()
			return { "now", "snooze", "dismiss", "mute", "resume" }
		end,
	})
	api.nvim_create_user_command("SparksScene", function(args)
		local ok, reason = M.play(args.args)
		if not ok then
			vim.notify("sparks.nvim: " .. reason, vim.log.levels.WARN)
		end
	end, {
		nargs = 1,
		force = true,
		complete = function()
			return require("sparks.scenes").names()
		end,
	})
	api.nvim_create_user_command("SparksShowcase", function(args)
		require("sparks.showcase").open(args.args ~= "" and args.args or "stars")
	end, {
		nargs = "?",
		force = true,
		complete = function()
			return { "stars", "sand", "assemble" }
		end,
	})

	return M
end

function M.play(name)
	if not config.options.enabled or is_excluded() then
		return false, "disabled_or_excluded"
	end
	return require("sparks.scenes").play(name)
end

function M.wukong_action(kind)
	return require("sparks.wukong").action(kind)
end

return M
