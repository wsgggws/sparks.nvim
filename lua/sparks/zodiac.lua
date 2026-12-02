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
		[[       /  {eye}     \______.-----'          `.]],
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
		[[      |       Y       |]],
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
		[[        \\ / /_.-' /\/\/\/\/\   `-.]],
		[[         \/ /   _/            \_    _>]],
		[[         / /_.-' __..---------'_.-']],
		[[     ___/ /__/\_/  /        _.-']],
		[[    <____/ <__/   <__/     \___>]],
		[[       .--.                 .--.]],
		[[      (____)               (____)]],
	},
	snake = {
		[[           .-""""-.]],
		[[          /  {left}  {right}  \]],
		[[          \   __   /--<]],
		[[           `-.  .-']],
		[[             |  |]],
		[[        .----'  `----.]],
		[[      .'   .------.   `.]],
		[[     /   .'  .--.  `.   \]],
		[[     \   `---'  `---'   /]],
		[[      `-.____________.-']],
	},
	horse = {
		[[          ,/\_]],
		[[         / {eye}  \;,]],
		[[    ____/  /|   |;;        ____]],
		[[   /___  _/ |   /;;______/_____\_]],
		[[   \___\/  /   /;;|  o  o  o   `-.     __]],
		[[       o--/   /===|====+====+====  \___//]],
		[[        \/   /___|____/\____/\____/___/]],
		[[        /   /  /   /    |  |  |  |]],
		[[       /___/  /___/    /__/  /__/]],
	},
	goat = {
		[[           __.--.__]],
		[[          /  .--.  \]],
		[[         /__/    \_/]],
		[[            /\_]],
		[[           / {eye} \____]],
		[[          /  ._     `--..____       /]],
		[[          \__  /|            `.   /]],
		[[             V |    ____      | /]],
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
		[[          \ \_/ /]],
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
		[[  |     /           \     |]],
		[[  |     |  O     O  |     | @]],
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

function M.frame(name, mood, phase)
	local eyes = mood == "success" and "^ ^"
		or (mood == "active" and ((phase or 0) % 2 == 0 and "o o" or "o -") or "- -")
	local eye = mood == "success" and "^" or (mood == "active" and ((phase or 0) % 2 == 0 and "o" or "-") or "-")
	local lines, width, indent = {}, 0, math.huge
	for row, line in ipairs(assert(sprites[name], "unknown zodiac: " .. tostring(name))) do
		lines[row] =
			line:gsub("{eyes}", eyes):gsub("{eye}", eye):gsub("{left}", eyes:sub(1, 1)):gsub("{right}", eyes:sub(3, 3))
		lines[row] = lines[row]:gsub(" +$", "")
		if lines[row] ~= "" then
			indent = math.min(indent, #lines[row]:match("^ *"))
		end
	end
	-- Report the ink bounding box, excluding shared template indentation.
	indent = indent == math.huge and 0 or indent
	for row, line in ipairs(lines) do
		lines[row] = line:sub(indent + 1)
		width = math.max(width, #lines[row])
	end
	for row, line in ipairs(lines) do
		lines[row] = line .. string.rep(" ", width - #line)
	end
	return lines, width, #lines
end

return M
