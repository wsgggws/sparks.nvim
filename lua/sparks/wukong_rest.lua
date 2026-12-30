local M = {}
local uv = vim.uv or vim.loop
local api = vim.api
local clock = require("sparks.clock")
local view = require("sparks.wukong_view")
local art = require("sparks.wukong_art")
local timer, linger, ready, redraw
local state = {}
local generation = 0
local presentation = 0

local function now()
	return uv.hrtime() / 1e9
end

local function opts()
	return require("sparks.config").options.wukong
end

function M.status()
	return {
		polling = timer ~= nil,
		seconds = state.seconds or 0,
		pending = state.pending or false,
		playing = state.playing or false,
		muted = state.muted or false,
		focused = state.focused ~= false,
		timing = state.focus_events and "focused" or "session",
		next_seconds = state.next or opts().rest.interval * 60,
	}
end

function M.dismiss()
	presentation = presentation + 1
	state.playing = false
	clock.cancel("wukong.rest")
	if linger then
		linger:stop()
		linger:close()
		linger = nil
	end
	local owner, scene = generation, presentation
	vim.schedule(function()
		if owner == generation and scene == presentation then
			view.close("rest")
		end
	end)
end

function M.input()
	if state.playing then
		M.dismiss()
	end
end

function M.close()
	generation = generation + 1
	if timer then
		timer:stop()
		timer:close()
		timer = nil
	end
	M.dismiss()
	state.pending = false
	view.close("rest")
end

local messages = {
	"大圣都歇了，你也歇会儿。",
	"一个筋斗十万八千里，也得停下来看看风景。",
	"火眼金睛也要歇，抬头看看远处吧。",
}

local function draw(elapsed, message_only)
	local options = opts()
	local width, height = vim.o.columns, math.max(1, vim.o.lines - vim.o.cmdheight)
	local blocked = view.obstacles()
	local items = {}
	local duration = options.rest.duration / 1000
	local p = math.min(1, elapsed / duration)
	if not message_only and not options.reduced_motion then
		-- A bounded path across the UI, with sparse clouds around the edges.
		local flight = math.max(0, math.min(1, (p - 0.125) / 0.6))
		local kind = p < 0.125 and "idle" or "cloud"
		local x = math.floor(math.max(0, width - art.width(kind)) * (1 - flight))
		local y = p < 0.125 and math.floor(height / 2) or math.min(2, height - 1)
		local lines, masks = art.frame_with_masks(kind, math.floor(flight * 4), false)
		for row, line in ipairs(lines) do
			items[#items + 1] = { y + row - 1, x, line, art.color(kind, row), masks[row] }
		end
		local cloud_glyph = options.style == "ascii" and "_(_)_" or "╭(◡◡)╮"
		for index = 0, math.min(12, math.floor(width / 12)) do
			local col = (index * 13 + math.floor(p * 9)) % math.max(1, width - 6)
			items[#items + 1] = { height - 1, col, cloud_glyph, "SparksWukongCloud" }
			if p > 0.4 then
				items[#items + 1] =
					{ 0, col, options.style == "ascii" and "--==" or "━━══", "SparksWukongGold" }
			end
		end
	end
	if message_only or p >= 0.6 or options.reduced_motion then
		local english = options.rest.language == "en" or options.rest.ascii_text
		local message = english and "Even Wukong needs a break. Stretch and look away." or messages[state.message or 1]
		local minutes = state.minutes or options.rest.interval
		local detail = english and string.format("Focused %.1f min. Time to rest.", minutes)
			or string.format("已专注 %.1f 分钟，起身活动一下，看看远处。", minutes)
		local hint = english and "[:SparksRest snooze | mute]"
			or "[:SparksRest snooze 稍后5分钟 | mute 本次静音]"
		local text_width =
			math.max(vim.fn.strdisplaywidth(message), vim.fn.strdisplaywidth(detail), vim.fn.strdisplaywidth(hint))
		local left = math.max(0, math.floor((width - text_width) / 2))
		local row, show_hint
		if text_width <= width then
			for y = height - 4, 0, -1 do
				local clear = true
				for dy = 0, 2 do
					for dx = 0, text_width - 1 do
						if blocked(y + dy + 1, left + dx + 1) then
							clear = false
							break
						end
					end
					if not clear then
						break
					end
				end
				if clear then
					row, show_hint = y, true
					break
				end
			end
			if not row then
				local base_width = math.max(vim.fn.strdisplaywidth(message), vim.fn.strdisplaywidth(detail))
				left = math.max(0, math.floor((width - base_width) / 2))
				for y = height - 3, 0, -1 do
					local clear = true
					for dy = 0, 1 do
						for dx = 0, base_width - 1 do
							if blocked(y + dy + 1, left + dx + 1) then
								clear = false
								break
							end
						end
						if not clear then
							break
						end
					end
					if clear then
						row = y
						break
					end
				end
			end
		end
		if row then
			items[#items + 1] = { row, left, message }
			items[#items + 1] = { row + 1, left, detail, "SparksWukongCloud" }
			if show_hint then
				items[#items + 1] = { row + 2, left, hint, "SparksWukongFur" }
			end
		elseif not state.notified then
			state.notified = true
			vim.notify(
				message .. "\n" .. detail .. "\n" .. hint,
				vim.log.levels.INFO,
				{ title = "Sparks · 休息一下" }
			)
		end
	end
	view.draw("rest", { relative = "editor", row = 0, col = 0, width = width, height = height }, items, blocked)
end

function M.check(at, defer_delivery)
	at = at or now()
	local delta = at - (state.last or at)
	state.last = at
	-- Ignore long suspend gaps instead of counting a sleeping laptop as work.
	if state.focused and not state.muted and opts().rest.enabled and delta > 0 and delta <= 10 then
		state.seconds = (state.seconds or 0) + delta
	end
	if state.seconds >= state.next then
		state.pending = true
	end
	if
		state.pending
		and not defer_delivery
		and not state.playing
		and not state.muted
		and opts().rest.enabled
		and ready()
	then
		state.pending, state.playing, state.notified = false, true, false
		state.minutes = state.seconds / 60
		if state.minutes < 0.01 then
			state.minutes = opts().rest.interval
		end
		state.seconds, state.next = 0, opts().rest.interval * 60
		state.message = (state.message or 0) % #messages + 1
		presentation = presentation + 1
		local scene = presentation
		view.close("actor")
		local owner = generation
		clock.add("wukong.rest", function(_, elapsed)
			if owner ~= generation or scene ~= presentation or not state.playing then
				return false
			end
			if not ready(true) then
				M.dismiss()
				return false
			end
			local complete = elapsed >= opts().rest.duration / 1000
			draw(elapsed, complete)
			if complete then
				linger = uv.new_timer()
				linger:start(
					6000,
					0,
					vim.schedule_wrap(function()
						if owner == generation and scene == presentation then
							M.dismiss()
							redraw()
						end
					end)
				)
				return false
			end
		end, M.dismiss)
	end
end

function M.command(action)
	if action == "now" then
		state.pending = true
	elseif action == "snooze" then
		M.dismiss()
		state.seconds, state.next, state.pending = 0, opts().rest.snooze * 60, false
	elseif action == "dismiss" then
		M.dismiss()
		state.seconds, state.next, state.pending = 0, opts().rest.interval * 60, false
	elseif action == "mute" then
		M.dismiss()
		state.muted, state.pending = true, false
	elseif action == "resume" then
		state.muted = false
	else
		return false
	end
	return true
end

function M.setup(group, safe, refresh)
	M.close()
	ready, redraw = safe, refresh
	state =
		{ seconds = 0, next = opts().rest.interval * 60, focused = true, muted = state.muted or false, last = now() }
	api.nvim_create_autocmd({ "FocusGained", "FocusLost" }, {
		group = group,
		callback = function(args)
			M.check(nil, true)
			state.focused, state.focus_events, state.last = args.event == "FocusGained", true, now()
			if not state.focused then
				M.dismiss()
			end
			refresh()
		end,
	})
	if opts().rest.enabled then
		local owner, scheduled = generation, false
		timer = uv.new_timer()
		timer:start(5000, 5000, function()
			if scheduled then
				return
			end
			scheduled = true
			vim.schedule(function()
				scheduled = false
				if owner == generation then
					M.check()
				end
			end)
		end)
	end
end

return M
