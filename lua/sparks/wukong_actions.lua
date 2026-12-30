-- Observe completed native actions. No mappings, returned keys or typed text log.
local M = {}
local api = vim.api
local namespace = api.nvim_create_namespace("sparks.wukong.keys")
local pending, prefix, digits, skip, search, search_origin, notify, on_input
local mapped_input = false
local operator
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
	return prefix ~= "" or digits ~= "" or skip or search ~= nil or operator ~= nil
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
	if event.kind == "twirl" and not event.confirmed then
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
		kind = kind == "staff" and digits ~= "" and "climb" or kind,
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
	["{"] = { "word", -1 },
	["}"] = { "word", 1 },
	["%"] = { "word" },
	H = { "word", -1 },
	M = { "word" },
	L = { "word", 1 },
	["<C-O>"] = { "word" },
	["<C-I>"] = { "word" },
	["<C-U>"] = { "cloud", -1 },
	["<C-D>"] = { "cloud", 1 },
	["0"] = { "staff", -1 },
	["^"] = { "staff", -1 },
	["$"] = { "staff", 1 },
	x = { "sweep", 0 },
	X = { "sweep", 0 },
	D = { "sweep", 0 },
	["<C-R>"] = { "reverse", 0 },
	n = { "search" },
	N = { "search" },
	["*"] = { "search" },
	["#"] = { "search" },
}

local function key(raw, typed)
	if typed ~= "" or mapped_input then
		M.flush() -- The previous native motion is complete, including fast key bursts.
	end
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
	if typed == "" and not mapped_input and not operator and prefix == "" and digits == "" and not skip then
		return
	end
	on_input()
	local mode = api.nvim_get_mode().mode
	if vim.fn.reg_executing() ~= "" or vim.fn.reg_recording() ~= "" then
		operator = nil
		pending, prefix, digits, skip = nil, "", "", false
		return
	end
	local key = vim.fn.keytrans(raw)
	if operator and mode:sub(1, 2) == "no" then
		if key == operator.key and vim.v.operator == operator.key then
			pending = {
				kind = key == "d" and "sweep" or "twirl",
				direction = 0,
				count = operator.count * (tonumber(operator.inner) or 1),
				before = operator.before,
			}
			defer()
		elseif key:match("^%d$") and (key ~= "0" or operator.inner ~= "") then
			operator.inner = (operator.inner .. key):sub(-6)
			return -- d2d/y2y are single linewise commands, like 2dd/2yy.
		end
		operator = nil
		return
	end
	operator = nil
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
	elseif key == "d" or key == "y" then
		operator = { key = key, before = capture(), count = tonumber(digits) or 1, inner = "" }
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
	operator = nil
end

function M.setup(group, callback, input_callback)
	M.close()
	notify, on_input = callback, input_callback
	vim.on_key(key, namespace)
	api.nvim_create_autocmd("CursorMoved", { group = group, callback = M.flush })
	api.nvim_create_autocmd("TextYankPost", {
		group = group,
		callback = function()
			-- Observe success without copying or retaining the register contents.
			if pending and pending.kind == "twirl" and vim.v.event.operator == "y" and vim.v.event.regtype == "V" then
				pending.confirmed = true
			end
		end,
	})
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
