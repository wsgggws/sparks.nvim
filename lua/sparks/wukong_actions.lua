-- Observe completed native actions. No mappings, returned keys or typed text log.
local M = {}
local api = vim.api
local namespace = api.nvim_create_namespace("sparks.wukong.keys")
local pending, prefix, digits, skip, search, search_origin, notify, on_input
local mapped_input = false
local deletion
local generation, queued = 0, false

local function capture()
	local cursor = api.nvim_win_get_cursor(0)
	return {
		win = api.nvim_get_current_win(),
		buf = api.nvim_get_current_buf(),
		row = cursor[1],
		col = cursor[2],
		tick = api.nvim_buf_get_changedtick(0),
	}
end

function M.busy()
	return prefix ~= "" or digits ~= "" or skip or search ~= nil or deletion ~= nil
end

function M.searching()
	return search ~= nil
end

function M.flush()
	if not pending or api.nvim_get_mode().mode ~= "n" then
		return
	end
	local event = pending
	pending = nil
	local before, after = event.before, capture()
	if before.win ~= after.win or before.buf ~= after.buf then
		return
	end
	if (event.kind == "sweep" or event.kind == "reverse") and before.tick == after.tick then
		return
	end
	if event.kind == "search" and before.row == after.row and before.col == after.col then
		return
	end
	if event.direction == nil then
		event.direction = (after.row < before.row or (after.row == before.row and after.col < before.col)) and -1 or 1
	end
	notify(event)
end

local function defer()
	if queued then
		return
	end
	queued = true
	local owner = generation
	vim.schedule(function()
		if owner == generation then
			queued = false
			M.flush()
		end
	end)
end

local function command(kind, dir, target)
	pending = {
		kind = (kind == "climb" or kind == "word") and digits ~= "" and "vault" or kind,
		motion = kind,
		direction = dir,
		target = target,
		count = tonumber(digits) or 1,
		before = capture(),
	}
	digits, prefix = "", ""
	defer()
end

local single = {
	h = { "climb", -1 },
	k = { "climb", -1 },
	j = { "climb", 1 },
	l = { "climb", 1 },
	["<Left>"] = { "climb", -1 },
	["<Up>"] = { "climb", -1 },
	["<Right>"] = { "climb", 1 },
	["<Down>"] = { "climb", 1 },
	w = { "word", 1 },
	e = { "word", 1 },
	W = { "word", 1 },
	E = { "word", 1 },
	b = { "word", -1 },
	B = { "word", -1 },
	["0"] = { "staff", -1 },
	["^"] = { "staff", -1 },
	["$"] = { "staff", 1 },
	n = { "search" },
	N = { "search" },
	["*"] = { "search" },
	["#"] = { "search" },
}

local function key(raw, typed)
	M.flush() -- The previous native motion is complete, including fast key bursts.
	if typed ~= "" then
		mapped_input = false
		if raw ~= typed and api.nvim_get_mode().mode == "n" then
			local mapping = vim.fn.maparg(vim.fn.keytrans(typed), "n", false, true)
			if mapping.callback or (mapping.rhs and mapping.rhs:lower():find("<cmd>", 1, true)) then
				-- Lua/:normal mappings generate keys with no `typed` value. Follow
				-- this user-triggered batch only, without wrapping the user's mapping.
				mapped_input = true
				prefix, digits, skip = "", "", false
				local owner = generation
				vim.schedule(function()
					if owner == generation then
						mapped_input = false
					end
				end)
			end
		end
	end
	if typed == "" and not mapped_input and not deletion and prefix == "" and digits == "" and not skip then
		return
	end
	on_input()
	local mode = api.nvim_get_mode().mode
	if vim.fn.reg_executing() ~= "" or vim.fn.reg_recording() ~= "" then
		deletion = nil
		pending, prefix, digits, skip = nil, "", "", false
		return
	end
	local key = vim.fn.keytrans(raw)
	if deletion and mode:sub(1, 2) == "no" then
		if key == "d" and vim.v.operator == "d" then
			pending = { kind = "sweep", direction = 0, count = 1, before = deletion }
			defer()
		elseif key:match("^%d$") then
			return -- d2d is one completed linewise deletion, just like 2dd.
		end
		deletion = nil
		return
	end
	deletion = nil
	if mode ~= "n" then
		pending, prefix, digits, skip = nil, "", "", false
		return
	end
	if skip then
		skip = false
		digits = ""
		return
	end
	if prefix == "g" then
		if key == "g" then
			command("cloud", -1, digits == "" and 0 or "line")
		elseif key == "j" or key == "k" then
			command("climb", key == "k" and -1 or 1)
		elseif key == "e" or key == "E" then
			command("word", -1)
		else
			prefix, digits = "", ""
		end
		return
	end
	if key:match("^%d$") and (key ~= "0" or digits ~= "") then
		digits = (digits .. key):sub(-6)
	elseif key == "g" then
		prefix = "g"
	elseif key == "G" then
		command("cloud", 1, digits == "" and 1 or "line")
	elseif key == "d" then
		deletion = capture()
		digits = ""
	elseif key == "u" then
		command("reverse", 0)
	elseif single[key] then
		command(unpack(single[key]))
	elseif key == "/" or key == "?" then
		search_origin = capture()
		digits = ""
	else
		-- Do not interpret the argument of f/m/'/z etc. as a basic movement key.
		skip = vim.tbl_contains({ "f", "F", "t", "T", "m", "'", "`", "z", '"', "@", "q", "r", "[", "]", "<C-W>" }, key)
		prefix, digits = "", ""
	end
end

function M.close()
	generation = generation + 1
	vim.on_key(nil, namespace)
	pending, search, search_origin, queued, prefix, digits, skip = nil, nil, nil, false, "", "", false
	mapped_input = false
	deletion = nil
end

function M.setup(group, callback, input_callback)
	M.close()
	notify, on_input = callback, input_callback
	vim.on_key(key, namespace)
	api.nvim_create_autocmd("CursorMoved", { group = group, callback = M.flush })
	api.nvim_create_autocmd("CmdlineEnter", {
		group = group,
		callback = function()
			local kind = vim.fn.getcmdtype()
			search = (kind == "/" or kind == "?") and (search_origin or capture()) or nil
			search_origin = nil
		end,
	})
	api.nvim_create_autocmd("CmdlineLeave", {
		group = group,
		callback = function()
			local abort = vim.v.event.abort
			if search and abort ~= true and abort ~= 1 then
				pending = { kind = "search", count = 1, before = search }
				defer()
			end
			search = nil
		end,
	})
end

return M
