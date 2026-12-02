local M = {}
local uv = vim.uv or vim.loop
local order = { "rat", "ox", "tiger", "rabbit", "dragon", "snake", "horse", "goat", "monkey", "rooster", "dog", "pig" }
local aliases = {
	["鼠"] = "rat",
	["牛"] = "ox",
	["虎"] = "tiger",
	["兔"] = "rabbit",
	["龙"] = "dragon",
	["蛇"] = "snake",
	["马"] = "horse",
	["羊"] = "goat",
	["猴"] = "monkey",
	["鸡"] = "rooster",
	["狗"] = "dog",
	["猪"] = "pig",
}
local sprites = {
	rat = {
		[[      .--. .-.]],
		[[     (   _|   )]],
		[[     / {eye}    `-.]],
		[[ _.-'           \]],
		[[/                |]],
		[[<o___.._         |]],
		[[  \_m  \____m___/]],
		[[    `-.       \]],
		[[       `-------)]],
		[[     .--------']],
	},
	ox = {
		[[ \       /]],
		[[  \_   _/]],
		[[  __\_/__]],
		[[ / {left}   {right} \_______]],
		[[(   ___   )      `-.]],
		[[ \ (o o) /          \]],
		[[  {jaw}|  _     _  |)]],
		[[ {grass}   | | |   | | |]],
		[[         |_|_|   |_|_|]],
		[[         /_/_/   /_/_/]],
	},
	tiger = {
		[[  .-. .-.      _]],
		[[ (   V   )    /=\]],
		[[  \ {eyes} /____|=|]],
		[[ (== ^ ==) //  \|]],
		[[  \__Y__/ //   |]],
		[[    /   // //  |]],
		[[   |  .------._/]],
		[[   | /| |   | |]],
		[[   | || |   | |]],
		[[  (_/(__)  (_(_)]],
	},
	rabbit = {
		[[        / \       / \]],
		[[       /   \     /   \]],
		[[       | | |     | | |]],
		[[       | | |_____| | |]],
		[[       /   {left}     {right}   \]],
		[[      |       {nose}       |]],
		[[     = \    \_|_/    / =]],
		[[        `-.  |_|  .-']],
		[[        /  `-----'  \]],
		[[       (_/|_______|\_)]],
	},
	dragon = {
		[[    \|/ \|/]],
		[[ __.- {eye}  \_]],
		[[<__ .-._/ /   __]],
		[[   \_\/ / /.-'  `-.]],
		[[    {whisker} / / /\/\   >]],
		[[     / /_.-'   _.-']],
		[[  __/ / / \___/ /]],
		[[ <___/ <__/ <__/]],
		[[ _(_)_ --> _(_)_]],
	},
	snake = {
		[[       _____]],
		[[    .-'  {eye}  `-.]],
		[[{tongue}<__   ____   |]],
		[[        \  \ `--']],
		[[         \  \]],
		[[      _.-'   `-._]],
		[[    .' .-------. `.]],
		[[   / .' .---.  `. \]],
		[[   \ `-'     `--' /]],
		[[    `-.________.-']],
	},
	horse = {
		[[      /\ /\]],
		[[     / {eye}   \{mane}]],
		[[   _/  .---' ;;]],
		[[  (__.-'   /;;___]],
		[[       /  /      `-.]],
		[[      /            \__]],
		[[      |   _______   |/]],
		[[      |  /|     |  /|]],
		[[      | | |     | | |]],
		[[     /__|/_/   /__|/_/]],
	},
	goat = {
		[[    __.--.]],
		[[   / .--. \]],
		[[   \_\  /_/]],
		[[    / {eye} \___]],
		[[   / ._     `-.]],
		[[   \__ /|      \ /]],
		[[      {beard} | .--. |/]],
		[[       /| | | ||]],
		[[      /_|_| |_||]],
		[[      /_/_/ /_/]],
	},
	monkey = {
		[[      .-"""-.]],
		[[ {scratch}.' .---. `.]],
		[[ /  / /   \  \]],
		[[|.-| | {left} {right} | |--.]],
		[[|( | |  _  | |  )]],
		[[|`-\  \(_)/  /-']],
		[[ \  `-.____.-']],
		[[  `--/|    |\]],
		[[     (_|___|_)--@]],
	},
	rooster = {
		[[        /\/\]],
		[[        \__/]],
		[[        ({eye} )>]],
		[[        / V]],
		[[ __    /  |]],
		[[/  \__/   |]],
		[[\ \       /]],
		[[ `-\____.']],
		[[     | |]],
		[[    _|_|_]],
	},
	dog = {
		[[  __         __]],
		[[ /  \_______/  \]],
		[[/ /\  {left}   {right}  /\ \]],
		[[| ||   ___   || |]],
		[[ \__/ /   \ \__/]],
		[[    |   Y   |]],
		[[    \  ___  /]],
		[[     \ \_/ /]],
		[[     /`---'\]],
		[[    (_|___|_)]],
	},
	pig = {
		[[  /\         /\]],
		[[ /  \_______/  \]],
		[[/               \]],
		[[|  {left}         {right}  |]],
		[[|    .-----.    |]],
		[[|   /       \   |{breath}]],
		[[|   | {snout} |   |@]],
		[[ \  \_______/  /-']],
		[[  `-._______.-']],
		[[     /_| |_\]],
	},
}
local session_choice

function M.names()
	return vim.deepcopy(order)
end

function M.valid(value)
	return type(value) == "string"
		and (value == "random" or value == "year" or sprites[value] ~= nil or aliases[value] ~= nil)
end

local function random_choice()
	local directory = vim.fn.stdpath("state") .. "/sparks"
	local path = directory .. "/companion-zodiac"
	local ok, previous = pcall(vim.fn.readfile, path)
	previous = ok and previous[1] or nil
	local candidates = {}
	for _, name in ipairs(order) do
		if name ~= previous then
			candidates[#candidates + 1] = name
		end
	end
	-- Use OS entropy rather than reseeding Lua's RNG used by particle effects.
	local entropy_ok, bytes = pcall(uv.random, 4)
	local value = uv.hrtime() % 0x100000000 + uv.os_getpid()
	if entropy_ok and type(bytes) == "string" and #bytes == 4 then
		local a, b, c, d = bytes:byte(1, 4)
		value = a * 0x1000000 + b * 0x10000 + c * 0x100 + d
	end
	local choice = candidates[value % #candidates + 1]
	-- Best effort: read-only state directories must not prevent plugin startup.
	pcall(function()
		vim.fn.mkdir(directory, "p")
		local temporary = path .. "." .. uv.os_getpid() .. ".tmp"
		local fd = uv.fs_open(temporary, "w", 384)
		if not fd then
			return
		end
		local written = uv.fs_write(fd, choice .. "\n", 0)
		uv.fs_close(fd)
		if not written or not uv.fs_rename(temporary, path) then
			uv.fs_unlink(temporary)
		end
	end)
	return choice
end

function M.choose(value, year)
	value = value or "random"
	if value == "random" then
		session_choice = session_choice or random_choice()
		return session_choice
	elseif value == "year" then
		return order[((year or tonumber(os.date("%Y"))) - 4) % 12 + 1]
	end
	return sprites[value] and value or aliases[value]
end

local bounds = {}
local canvas = { width = 24, height = 10 }
local measured = false

local function pose(name, mood, phase)
	local lines = vim.deepcopy(assert(sprites[name], "unknown zodiac: " .. tostring(name)))
	local variables
	lines, variables = require("sparks.zodiac_motion").apply(name, lines, phase)
	local happy = mood == "success" and name ~= "snake"
	variables.eyes, variables.eye = happy and "^ ^" or "o o", happy and "^" or "o"
	variables.left, variables.right = variables.eyes:sub(1, 1), variables.eyes:sub(3, 3)
	for row, line in ipairs(lines) do
		lines[row] = line:gsub("{([%a_]+)}", function(key)
			return assert(variables[key], "unknown zodiac part: " .. key)
		end):gsub(" +$", "")
	end
	return lines
end

local function measure()
	-- Redrawn for a compact footprint; never crop an animal
	-- or silently grow the shared dock to accommodate an oversized pose.
	for _, name in ipairs(order) do
		local left, right, height = math.huge, 0, 0
		for _, state in ipairs({ "idle", "active", "success" }) do
			for step = 0, 3 do
				local lines = pose(name, state, step)
				height = math.max(height, #lines)
				for _, line in ipairs(lines) do
					if line ~= "" then
						left = math.min(left, #line:match("^ *"))
						right = math.max(right, #line)
					end
				end
			end
		end
		bounds[name] = { left = left, width = right - left, height = height }
		assert(right - left <= canvas.width and height <= canvas.height, "oversized zodiac pose: " .. name)
	end
	measured = true
end

function M.frame(name, mood, phase)
	phase = math.floor(phase or 0) % 4
	if not measured then
		measure()
	end
	local box = assert(bounds[name], "unknown zodiac: " .. tostring(name))
	local art, lines = pose(name, mood, phase), {}
	local top = canvas.height - box.height
	local padding = string.rep(" ", canvas.width - box.width)
	for row = 1, canvas.height do
		local line = padding .. (art[row - top] or ""):sub(box.left + 1)
		lines[row] = line .. string.rep(" ", canvas.width - #line)
	end
	return lines, canvas.width, canvas.height
end

return M
