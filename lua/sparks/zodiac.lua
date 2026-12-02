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
		[[             .--.  .-.]],
		[[            (    )(   )]],
		[[             \__/  `-']],
		[[           .-'  {eye}    `-.]],
		[[       _.-'              `-.]],
		[[   _.-'                    \]],
		[[ =<o____..--.                |]],
		[[      \_m    \          _   /]],
		[[         `----\_______m/ `-'\]],
		[[                            )]],
		[[       .-------------------']],
		[[       `--------------------.]],
	},
	ox = {
		[[      \          /]],
		[[       \__    __/]],
		[[        __\__/__              __________]],
		[[       /  {eye}     \{ear}_.-----'          `.]],
		[[      /    ___                           \__]],
		[[     |    (o o)                           |  \]],
		[[      \_______/|         ____      ___    |   )]],
		[[               |        /    \    /   |   |  /]],
		[[               |   |   /      |   |   |  /]],
		[[               |___|__/       |___|___|/]],
		[[               /_/ /_/        /_/ /_/]],
	},
	tiger = {
		[[     .-. .-.                        .-.]],
		[[    (   V   )                      / = \]],
		[[     \ {eyes} /`-.___..----..____    | =  |]],
		[[    (== ^ ==)   //  //  //     `---'    /]],
		[[     \__Y__/   //  //  //           .-']],
		[[        /                         /]],
		[[       |     .----._______________/]],
		[[       |    / |  |          |   | |]],
		[[       |   |  |  |          |   | |]],
		[[      (____| (___)         (____|(__)]],
	},
	rabbit = {
		[[        / \       / \]],
		[[       /   \     /   \]],
		[[       | | |     | | |]],
		[[       | | |     | | |]],
		[[       | | |_____| | |]],
		[[       | /         \ |]],
		[[       /   {left}     {right}   \]],
		[[      |       {nose}       |]],
		[[     = \    \_|_/    / =]],
		[[        `-.  |_|  .-']],
		[[        /  `-----'  \]],
		[[       (_/|_______|\_)]],
	},
	dragon = {
		[[         \|/  \|/]],
		[[   ___..-' {eye}   `-.]],
		[[  <___  .----.  _/]],
		[[      \_\/\_/ /   _..------------.]],
		[[        {whisker} / /_.-' /\/\/\/\/\   `-.]],
		[[         \/ /   _/            \_    _>]],
		[[         / /_.-' __..---------'_.-']],
		[[     ___/ /__/\_/  /        _.-']],
		[[    <____/ <__/   <__/     \___>]],
		[[       .--.                 .--.]],
		[[      (____)               (____)]],
	},
	snake = {
		[[                 ______]],
		[[             _.-' {eye}    `-.]],
		[[           .'   _____    __>{tongue}]],
		[[           `---'    /   /]],
		[[                 .'  .']],
		[[                /   /]],
		[[       __..----'   `----..__]],
		[[     .'   .------------.   `.]],
		[[    /   .'   .------.   `.   \]],
		[[    \   `---'        `---'   /]],
		[[     `-._________________.-']],
	},
	horse = {
		[[          /\ /\]],
		[[         /  V  \{mane}]],
		[[        / {eye}     |;;]],
		[[      _/    .---' ;;]],
		[[     (___.-'    /;;____]],
		[[           /   /       `-.]],
		[[       ___/   /           \    _,]],
		[[      /                   |__//]],
		[[      |     __________    |]],
		[[      |    /|        |   /|]],
		[[      |   | |        |  | |]],
		[[     /____|/_/      /___|/_/]],
	},
	goat = {
		[[           __.--.__]],
		[[          /  .--.  \]],
		[[         /__/    \_/]],
		[[            /\_]],
		[[           / {eye} \____]],
		[[          /  ._     `--..____       /]],
		[[          \__  /|            `.   /]],
		[[             {beard} |    ____      | /]],
		[[              /|   /    \     |/]],
		[[             / |  |     |  || |]],
		[[            /__|__|     |__||_|]],
		[[            /_/ /_/     /_/ /_/]],
	},
	monkey = {
		[[         .-""""""-.]],
		[[       .'  .----.  `.]],
		[[      /   /      \   \]],
		[[  .--|   | {left}    {right} |   |--.]],
		[[ (   |   |   __   |   |   )]],
		[[  `--\    \ (__) /    /--']],
		[[      `.   `----'   .']],
		[[        `-.______.-']],
		[[        /|       |\____]],
		[[       (_|_______|_)   @]],
	},
	rooster = {
		[[             /\/\/\]],
		[[             \____/]],
		[[             ( {eye} )>]],
		[[             /  V]],
		[[    __      /   |]],
		[[  _/  \____/    |]],
		[[ /  /           |]],
		[[ \  \          /]],
		[[  `--\______.-']],
		[[        |  |]],
		[[       _|__|_]],
	},
	dog = {
		[[      ____       ____]],
		[[     /    \_____/    \]],
		[[    / / \         / \ \]],
		[[   | |   | {left}   {right} |   | |]],
		[[   | |   |  ___  |   | |]],
		[[    \ \_/ /     \ \_/ /]],
		[[     \___|   Y   |___/]],
		[[         \  ___  /]],
		[[          \ {pant} /]],
		[[          /`---'\]],
		[[         /|     |\]],
		[[        (_|_____|_)]],
	},
	pig = {
		[[      /\             /\]],
		[[     /  \___________/  \]],
		[[    /                   \]],
		[[   /    {left}           {right}    \]],
		[[  |      .---------.      |]],
		[[  |     /           \     |{breath}]],
		[[  |     |  {snout}  |     | @]],
		[[   \    \___________/    /-']],
		[[    `-.               .-']],
		[[       `---._____.---']],
		[[         /_|   |_\]],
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

function M.frame(name, mood, phase)
	phase = math.floor(phase or 0) % 4
	-- Use the union of all poses: moving ears/tails must never move the dock.
	if not bounds[name] then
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
	end
	local box = bounds[name]
	local lines = pose(name, mood, phase)
	for row = 1, box.height do
		local line = (lines[row] or ""):sub(box.left + 1)
		lines[row] = line .. string.rep(" ", box.width - #line)
	end
	return lines, box.width, box.height
end

return M
