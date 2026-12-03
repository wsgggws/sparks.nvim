local M = {}
local api = vim.api
local uv = vim.uv or vim.loop
local config = require("sparks.config")
local clock = require("sparks.clock")
local actions = require("sparks.wukong_actions")
local art = require("sparks.wukong_art")
local view = require("sparks.wukong_view")
local rest = require("sparks.wukong_rest")
local locations = {}
local group, running, scheduled, transition, tween, last_win
local generation, last_input = 0, -math.huge
local last_skill = {}
local current_action = "idle"

local function allowed()
	local options = config.options
	local buf, win = api.nvim_get_current_buf(), api.nvim_get_current_win()
	return running
		and options.enabled
		and options.wukong.enabled
		and vim.g.sparks_enabled ~= false
		and vim.b[buf].sparks_enabled ~= false
		and rest.status().focused
		and api.nvim_win_get_config(win).relative == ""
		and not vim.b[buf].sparks_gallery
		and not vim.b[buf].sparks_showcase
		and not vim.b[buf].sparks_overlay
		and not vim.b[buf].sparks_wukong
		and not vim.tbl_contains(options.excluded_filetypes, vim.bo[buf].filetype)
		and not vim.tbl_contains(options.excluded_buftypes, vim.bo[buf].buftype)
end

local function safe_rest(playing)
	return allowed()
		and api.nvim_get_mode().mode == "n"
		and vim.fn.pumvisible() == 0
		and vim.fn.reg_executing() == ""
		and vim.fn.reg_recording() == ""
		and not actions.busy()
		and (playing or uv.now() - last_input >= 300)
end

local function location(win)
	locations[win] = locations[win] or 0.5
	return locations[win]
end

local function advance()
	if not tween then
		return
	end
	local t = math.min(1, (uv.now() - tween.started) / tween.duration)
	local smooth = t * t * (3 - 2 * t)
	locations[tween.win] = tween.from + (tween.target - tween.from) * smooth
	if t >= 1 then
		tween = nil
		current_action = "idle"
	end
end

function M.refresh()
	if not running then
		return
	end
	advance()
	if not allowed() or rest.status().playing then
		tween, transition, current_action = nil, nil, "idle"
		view.close("actor")
		return
	end
	local mode, now = api.nvim_get_mode().mode, uv.now()
	local editing = mode:match("^[iR]") ~= nil
	local visual = mode == "v" or mode == "V" or mode == "\022"
	if visual and config.options.render.avoid_selection then
		view.close("actor")
		return
	end
	if
		mode ~= "n"
		and mode:sub(1, 2) ~= "no"
		and not visual
		and not (editing and transition and transition.kind == "hide")
	then
		view.close("actor")
		return
	end
	local win = api.nvim_get_current_win()
	local width, height = api.nvim_win_get_width(win), api.nvim_win_get_height(win)
	if width < 12 or height < 7 then
		view.close("actor")
		return
	end
	if win ~= last_win then
		last_win, tween, current_action = win, nil, "idle"
	end
	local kind = tween and tween.kind or "idle"
	local phase = tween and math.floor((kind == "cloud" and (now - tween.started) or now) / 70) or 0
	local lines = art.frame(kind, phase, config.options.wukong.reduced_motion)
	if visual or width < 20 then
		lines = { lines[1], lines[2], lines[3] }
	end
	local canvas_width = 6
	if kind == "search" or kind == "cloud" then
		canvas_width = 10
	end
	local visible = canvas_width
	if transition then
		local t = math.min(1, (now - transition.started) / transition.duration)
		visible = math.ceil(canvas_width * (transition.kind == "hide" and (1 - t) or t))
		if t >= 1 then
			transition = nil
		end
	end
	if visible <= 0 or (editing and not transition) then
		view.close("actor")
		return
	end
	local y = math.floor(location(win) * math.max(0, height - 6))
	local items = {}
	for row, line in ipairs(lines) do
		items[#items + 1] = {
			row - 1,
			0,
			line:sub(1, visible),
			kind == "search" and row == 2 and "SparksWukongEyes" or "SparksWukongGold",
		}
	end
	view.draw("actor", {
		relative = "win",
		win = win,
		row = y,
		col = width - visible,
		width = visible,
		height = math.min(6, height - y),
	}, items, view.obstacles())
end

local function request()
	if scheduled or not running then
		return
	end
	scheduled = true
	local owner = generation
	vim.schedule(function()
		if owner == generation then
			scheduled = false
			M.refresh()
		end
	end)
end

local function animate()
	local owner = generation
	clock.add("wukong.body", function()
		if owner ~= generation or not running then
			return false
		end
		M.refresh()
		return tween ~= nil or transition ~= nil
	end, function()
		view.close("actor")
		tween, transition = nil, nil
	end)
end

local known = { climb = true, word = true, cloud = true, search = true }

function M.action(event)
	if type(event) == "string" then
		event = { kind = event, direction = 0 }
	end
	if type(event) ~= "table" or not known[event.kind] then
		return false, "unknown_action"
	end
	for _, key in ipairs({ "direction", "count", "target" }) do
		local value = event[key]
		if value ~= nil and not (key == "target" and value == "line") then
			if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then
				return false, "invalid_action"
			end
		end
	end
	if event.direction ~= nil and event.direction ~= -1 and event.direction ~= 0 and event.direction ~= 1 then
		return false, "invalid_action"
	end
	if not allowed() or api.nvim_get_mode().mode ~= "n" or vim.fn.reg_executing() ~= "" then
		return false, "inactive"
	end
	advance()
	local win, now = api.nvim_get_current_win(), uv.now()
	local from = location(win)
	local kind, dir = event.kind, event.direction or 0
	local skills = config.options.wukong.skills
	local key = kind == "search" and "eyes" or kind
	if not skills[key] then
		if dir ~= 0 and skills.climb then
			kind = "climb"
		else
			return false, "skill_disabled"
		end
	end
	local ratio = ({ climb = 0.03, word = 0.07, cloud = 0.35, search = 0.12 })[kind] or 0
	local count = math.max(1, math.min(1000000, tonumber(event.count) or 1))
	local intensity = ({ subtle = 0.7, balanced = 1, streamer = 1.25 })[config.options.wukong.intensity]
	local target = (tween and tween.win == win and tween.target or from)
		+ dir * math.min(0.7, ratio * count ^ 0.45 * intensity)
	if event.target == "line" then
		target = (api.nvim_win_get_cursor(win)[1] - 1) / math.max(1, api.nvim_buf_line_count(0) - 1)
	elseif type(event.target) == "number" then
		target = event.target
	end
	target = math.max(0, math.min(1, target))
	local cooldown = kind == "search" and 180 or (kind == "cloud" and 300 or 0)
	if now - (last_skill[kind] or -math.huge) < cooldown then
		kind = "climb"
	else
		last_skill[kind] = now
	end
	local duration = config.options.wukong.reduced_motion and 80
		or (kind == "cloud" and 320 or (kind == "climb" and 120 or 220))
	tween = { win = win, from = from, target = target, kind = kind, started = now, duration = duration }
	current_action, last_win = kind, win
	animate()
	return true
end

function M.input()
	last_input = uv.now()
	rest.input()
	request()
end

function M.status()
	local win = api.nvim_get_current_win()
	return {
		enabled = running and config.options.wukong.enabled or false,
		action = current_action,
		position = locations[win] or 0.5,
		target = tween and tween.target or locations[win] or 0.5,
		surfaces = view.snapshot(),
		rest = rest.status(),
	}
end

function M.close()
	generation = generation + 1
	running, scheduled, tween, transition, last_win = false, false, nil, nil, nil
	current_action = "idle"
	actions.close()
	rest.close()
	clock.cancel("wukong.body")
	view.close_all()
	if group then
		pcall(api.nvim_del_augroup_by_id, group)
		group = nil
	end
end

function M.setup()
	M.close()
	if not config.options.enabled or not config.options.wukong.enabled then
		return
	end
	running, last_input, last_skill = true, uv.now() - 1000, {}
	for win in pairs(locations) do
		if not api.nvim_win_is_valid(win) then
			locations[win] = nil
		end
	end
	group = api.nvim_create_augroup("SparksWukong", { clear = true })
	rest.setup(group, safe_rest, request)
	actions.setup(group, M.action, M.input)
	api.nvim_create_autocmd("ModeChanged", {
		group = group,
		callback = function()
			local change = vim.v.event
			if change.new_mode:match("^[iR]") then
				tween, current_action = nil, "idle"
				transition = { kind = "hide", started = uv.now(), duration = 100 }
				animate()
			elseif change.new_mode == "n" and change.old_mode:match("^[iR]") then
				transition = { kind = "show", started = uv.now(), duration = 140 }
				animate()
			else
				transition = nil
			end
			request()
		end,
	})
	api.nvim_create_autocmd({
		"CursorMoved",
		"TextChanged",
		"WinScrolled",
		"WinNew",
		"WinEnter",
		"BufEnter",
		"VimResized",
		"WinResized",
		"ColorScheme",
		"CompleteChanged",
		"CmdlineEnter",
		"CmdlineLeave",
	}, { group = group, callback = request })
	api.nvim_create_autocmd("WinClosed", {
		group = group,
		callback = function(args)
			local win = tonumber(args.match)
			locations[win] = nil
			if api.nvim_win_is_valid(win) and vim.b[api.nvim_win_get_buf(win)].sparks_wukong then
				return
			end
			request()
		end,
	})
	api.nvim_create_autocmd("VimLeavePre", { group = group, callback = M.close })

	request()
end

function M.toggle(value)
	if value == nil then
		value = not config.options.wukong.enabled
	end
	config.options.wukong.enabled = value
	M.setup()
	return config.options.wukong.enabled
end

function M.rest(action)
	if not running or not config.options.wukong.rest.enabled then
		return false, "inactive"
	end
	local ok = rest.command(action)
	if ok then
		rest.check()
		request()
	end
	return ok
end

return M
