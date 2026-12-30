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
local saves = {}
local group, running, scheduled, transition, tween, settle, last_win, rest_kick
local generation, last_input = 0, -math.huge
local last_skill = {}
local current_action = "idle"
local vertical_margin = 3

local function cancel_rest_kick()
	if rest_kick then
		rest_kick:stop()
		rest_kick:close()
		rest_kick = nil
	end
end

local function tracked_position(win)
	local track = config.options.wukong.track
	if track == "file" then
		local buf = api.nvim_win_get_buf(win)
		local total = math.max(1, api.nvim_buf_line_count(buf) - 1)
		local row = api.nvim_win_get_cursor(win)[1]
		return math.max(0, math.min(1, (row - 1) / total))
	elseif track == "cursor" then
		local height = math.max(1, api.nvim_win_get_height(win) - 1)
		local line = win == api.nvim_get_current_win() and vim.fn.winline() or api.nvim_win_call(win, vim.fn.winline)
		return math.max(0, math.min(1, (line - 1) / height))
	end
	return nil
end

local function travel(win)
	return math.max(0, api.nvim_win_get_height(win) - art.height_for() - 2 * vertical_margin)
end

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
	if settle and uv.now() - settle.started >= settle.duration then
		settle, current_action = nil, "idle"
	end
	if not tween then
		return
	end
	local t = math.min(1, (uv.now() - tween.started) / tween.duration)
	local smooth = t * t * (3 - 2 * t)
	locations[tween.win] = tween.from + (tween.target - tween.from) * smooth
	if t >= 1 then
		local previous = tween
		tween = nil
		current_action = "idle"
		if previous.kind == "cloud" and not config.options.wukong.reduced_motion then
			settle = {
				started = uv.now(),
				duration = 100,
				kind = previous.target == 0 and "top" or (previous.target == 1 and "bottom" or "land"),
			}
			current_action = "land"
		elseif previous.kind == "vault" and not config.options.wukong.reduced_motion then
			settle = { started = uv.now(), duration = 240, kind = "sheathe" }
			current_action = "sheathe"
		elseif previous.kind == "twirl" and not config.options.wukong.reduced_motion then
			settle = { started = uv.now(), duration = 260, kind = "embrace" }
			current_action = "embrace"
		end
	end
end

function M.refresh()
	if not running then
		return
	end
	local mode = api.nvim_get_mode().mode
	-- Timer/scheduled callbacks also run while expression mappings wait for a
	-- textobject or getchar(). Even writing our own float can raise E565 there
	-- and abort the user's operator. Leave all surfaces untouched until safe.
	if
		mode:sub(1, 2) == "no"
		or ((mode == "n" or mode == "v" or mode == "V" or mode == "\022") and vim.fn.state("m") ~= "")
	then
		return
	end
	local looking = actions.searching() and config.options.wukong.skills.eyes
	if actions.searching() then
		tween, settle, transition = nil, nil, nil
		current_action = looking and "lookout" or "idle"
		clock.cancel("wukong.body")
	elseif current_action == "lookout" then
		current_action = "idle"
	end
	advance()
	if not allowed() or rest.status().playing then
		tween, settle, transition, current_action = nil, nil, nil, "idle"
		view.close("actor")
		return
	end
	local now = uv.now()
	local editing = mode:match("^[iR]") ~= nil
	local visual = mode == "v" or mode == "V" or mode == "\022"
	if visual and config.options.render.avoid_selection then
		view.close("actor")
		return
	end
	if
		mode ~= "n"
		and not visual
		and not (mode == "c" and looking)
		and not (editing and transition and transition.kind == "hide")
	then
		view.close("actor")
		return
	end
	local win = api.nvim_get_current_win()
	local width, height = api.nvim_win_get_width(win), api.nvim_win_get_height(win)
	local actor_height = art.height_for()
	if width < 12 or height < actor_height + 2 * vertical_margin then
		view.close("actor")
		return
	end
	if win ~= last_win then
		last_win, tween, settle, current_action = win, nil, nil, looking and "lookout" or "idle"
	end
	local kind = looking and "lookout" or (tween and tween.kind or (settle and settle.kind or "idle"))
	local phase = tween and math.floor(now / (kind == "word" and 50 or 70)) or 0
	local sequence = tween or settle
	local phases = art.phases(kind)
	if tween and kind == "twirl" then
		phase = math.floor((now - tween.started) / 80) % phases
	elseif sequence and phases then
		phase = math.min(phases - 1, math.floor((now - sequence.started) / sequence.duration * phases))
	end
	local lines, masks =
		art.frame_with_masks(kind, phase, config.options.wukong.reduced_motion, tween and tween.direction or 0)
	if visual or width < 20 then
		local peek = actor_height >= 8 and 5 or 3
		lines = vim.list_slice(lines, 1, peek)
		masks = vim.list_slice(masks, 1, peek)
	end
	local canvas_width = art.width(kind)
	local visible = math.min(canvas_width, width)
	if transition then
		local t = math.min(1, (now - transition.started) / transition.duration)
		visible = math.min(width, math.ceil(canvas_width * (transition.kind == "hide" and (1 - t) or t)))
		if t >= 1 then
			transition = nil
		end
	end
	if visible <= 0 or (editing and not transition) then
		view.close("actor")
		return true
	end
	if not tween and not looking then
		local tracked = tracked_position(win)
		if tracked ~= nil then
			locations[win] = tracked
		end
	end
	local col_offset = config.options.wukong.col_offset or 0
	if width - col_offset < visible then
		col_offset = 0
	end
	local y = vertical_margin + math.floor(location(win) * travel(win) + 0.5)
	local col = math.max(0, width - visible - col_offset)
	local items = {}
	for row, line in ipairs(lines) do
		local text = visible < canvas_width and vim.fn.strcharpart(line, 0, visible) or line
		local mask = visible < canvas_width and masks[row]:sub(1, visible) or masks[row]
		items[#items + 1] = {
			row - 1,
			0,
			text,
			art.color(kind, row),
			mask,
		}
	end
	local win_origin = vim.fn.win_screenpos(win)
	local region = {
		row = win_origin[1] + y,
		col = win_origin[2] + col,
		height = actor_height,
		width = visible,
	}
	return view.draw("actor", {
		relative = "win",
		win = win,
		row = y,
		col = col,
		width = visible,
		height = actor_height,
	}, items, view.obstacles(region))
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
			local changed = M.refresh()
			-- Command-line input otherwise repaints only the prompt, leaving the
			-- old float visible even though its extmarks already contain the pose.
			if changed and api.nvim_get_mode().mode == "c" and actions.searching() then
				vim.cmd("redraw")
			end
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
		return tween ~= nil or settle ~= nil or transition ~= nil
	end, function()
		view.close("actor")
		tween, settle, transition = nil, nil, nil
	end)
end

local known = {
	climb = true,
	word = true,
	staff = true,
	cloud = true,
	search = true,
	vault = true,
	sweep = true,
	reverse = true,
	stow = true,
	twirl = true,
}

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
	local motion = event.motion == "word" and "word" or "climb"
	if kind == "vault" and not skills.staff then
		kind = motion
	end
	local key = ({
		search = "eyes",
		staff = "word",
		vault = motion,
		sweep = "staff",
		reverse = "staff",
		stow = "staff",
		twirl = "staff",
	})[kind] or kind
	if not skills[key] or (kind == "staff" and not skills.staff) then
		if dir ~= 0 and skills.climb then
			kind = "climb"
		else
			return false, "skill_disabled"
		end
	end
	settle = nil
	local ratio = ({ climb = 0.03, word = 0.07, staff = 0.12, vault = 0.07, cloud = 0.35, search = 0.12 })[kind] or 0
	local count = math.max(1, math.min(1000000, tonumber(event.count) or 1))
	local intensity = ({ subtle = 0.7, balanced = 1, streamer = 1.25 })[config.options.wukong.intensity]
	-- Quantize destinations to terminal rows so short windows never swallow a key.
	local span = math.max(1, travel(win))
	local minimum = (kind == "word" or kind == "staff" or kind == "vault") and 2 or 1
	local steps = math.max(1, math.floor(math.max(minimum, ratio * span * intensity) * count ^ 0.45 + 0.5))
	-- Reversals start from the visible position, instead of an old destination.
	local base = tween and tween.win == win and tween.direction == dir and tween.target or from
	local target = dir == 0 and from or (math.floor(base * span + 0.5) + dir * steps) / span
	if event.target == "line" then
		target = (api.nvim_win_get_cursor(win)[1] - 1) / math.max(1, api.nvim_buf_line_count(0) - 1)
	elseif type(event.target) == "number" then
		target = event.target
	else
		local tracked = tracked_position(win)
		if tracked ~= nil then
			target = tracked
		end
	end
	target = math.max(0, math.min(1, target))
	local cooldown = kind == "search" and 180 or 0
	if now - (last_skill[kind] or -math.huge) < cooldown then
		kind = "climb"
	else
		last_skill[kind] = now
	end
	local duration = config.options.wukong.reduced_motion and 80
		or ({
			climb = 120,
			word = 160,
			staff = 280,
			cloud = 320,
			search = 220,
			vault = 360,
			sweep = 420,
			reverse = 280,
			stow = 720,
			twirl = 320 * math.max(1, math.min(5, math.floor(count))),
		})[kind]
	tween =
		{ win = win, from = from, target = target, kind = kind, direction = dir, started = now, duration = duration }
	current_action, last_win = kind, win
	animate()
	return true
end

function M.input()
	last_input = uv.now()
	clock.cancel("wukong.preview")
	rest.input()
	request()
end

function M.preview()
	if not allowed() then
		vim.notify("sparks.nvim: Wukong is inactive in this window", vim.log.levels.INFO)
		return false
	end
	local steps = {
		{ kind = "climb", direction = -1, label = "climb up" },
		{ kind = "word", direction = 1, label = "word leap" },
		{ kind = "search", direction = 0, label = "fiery eyes" },
		{ kind = "cloud", target = 0, label = "somersault cloud" },
		{ kind = "staff", direction = 1, label = "staff thrust" },
		{ kind = "sweep", direction = 0, label = "staff sweep (dd)" },
		{ kind = "reverse", direction = 0, label = "reverse spin (u)" },
		{ kind = "twirl", direction = 0, count = 2, label = "staff twirl (yy)" },
		{ kind = "stow", direction = 0, label = "stow into ear (:w)" },
	}
	local index, next_at, owner = 1, 0, generation
	clock.add("wukong.preview", function(_, elapsed)
		if owner ~= generation or not allowed() or api.nvim_get_mode().mode ~= "n" then
			return false
		end
		if elapsed >= next_at then
			local step = steps[index]
			if not step then
				return false
			end
			M.action(step)
			index = index + 1
			next_at = elapsed + (step.kind == "twirl" and 1.1 or (step.kind == "stow" and 0.9 or 0.65))
		end
		return index <= #steps
	end)
	return true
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
	running, scheduled, tween, settle, transition, last_win = false, false, nil, nil, nil, nil
	current_action = "idle"
	saves = {}
	cancel_rest_kick()
	actions.close()
	rest.close()
	clock.cancel("wukong.body")
	clock.cancel("wukong.preview")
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
	view.setup_highlights(true)
	running, last_input, last_skill = true, uv.now() - 1000, {}
	for win in pairs(locations) do
		if not api.nvim_win_is_valid(win) then
			locations[win] = nil
		end
	end
	group = api.nvim_create_augroup("SparksWukong", { clear = true })
	rest.setup(group, safe_rest, request)
	actions.setup(group, M.action, M.input)
	api.nvim_create_autocmd("BufWritePre", {
		group = group,
		callback = function(args)
			saves[args.buf] = nil
			local mode = api.nvim_get_mode().mode
			if
				not allowed()
				or not config.options.wukong.skills.staff
				or args.buf ~= api.nvim_get_current_buf()
				or (mode ~= "n" and not (mode == "c" and vim.fn.getcmdtype() == ":"))
				or vim.fn.reg_executing() ~= ""
				or vim.fn.reg_recording() ~= ""
			then
				return
			end
			saves[args.buf] = { win = api.nvim_get_current_win(), counter = vim.fn.undotree().save_last }
		end,
	})
	api.nvim_create_autocmd("BufWritePost", {
		group = group,
		callback = function(args)
			local saved = saves[args.buf]
			saves[args.buf] = nil
			-- BufWritePost also runs after some failed writes. Neovim advances
			-- the undo save counter only after saving the buffer's own file.
			if not saved or args.buf ~= api.nvim_get_current_buf() or vim.fn.undotree().save_last <= saved.counter then
				return
			end
			local owner, win, buf = generation, saved.win, args.buf
			vim.schedule(function()
				if owner == generation and win == api.nvim_get_current_win() and buf == api.nvim_get_current_buf() then
					M.action("stow")
				end
			end)
		end,
	})
	api.nvim_create_autocmd("BufWipeout", {
		group = group,
		callback = function(args)
			saves[args.buf] = nil
		end,
	})
	api.nvim_create_autocmd("ModeChanged", {
		group = group,
		callback = function()
			local change = vim.v.event
			if change.new_mode:match("^[iR]") then
				tween, settle, current_action = nil, nil, "idle"
				transition = { kind = "hide", started = uv.now(), duration = 100 }
				animate()
			elseif change.new_mode == "n" and change.old_mode:match("^[iR]") then
				transition = { kind = "show", started = uv.now(), duration = 140 }
				animate()
				if rest.status().pending then
					cancel_rest_kick()
					local owner = generation
					rest_kick = uv.new_timer()
					rest_kick:start(
						350,
						0,
						vim.schedule_wrap(function()
							cancel_rest_kick()
							if owner == generation then
								rest.check()
							end
						end)
					)
				end
			else
				transition = nil
			end
			request()
		end,
	})
	api.nvim_create_autocmd("ColorScheme", {
		group = group,
		callback = function()
			view.reset_highlights()
			request()
		end,
	})
	api.nvim_create_autocmd("OptionSet", {
		group = group,
		pattern = "background",
		callback = function()
			view.reset_highlights()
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
		"CompleteChanged",
		"CmdlineEnter",
		"CmdlineChanged",
		"CmdlineLeave",
	}, { group = group, callback = request })
	api.nvim_create_autocmd("WinClosed", {
		group = group,
		callback = function(args)
			local win = tonumber(args.match)
			locations[win] = nil
			require("sparks.window").clear_cache(win)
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
