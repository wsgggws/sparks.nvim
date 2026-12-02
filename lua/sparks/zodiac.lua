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
	rat = { [[ ()_()]], [[ {face}--.]], [[ /|_|\__~]] },
	ox = { [[ \^   ^/]], [[  {face}]], [[ /|___|\]] },
	tiger = { [[ /\___/\]], [[={face}=]], [[ /|#|\_)]] },
	rabbit = { [[ (\   /)]], [[  {face}]], [[  /|_|\]] },
	dragon = { [[  /\_/^]], [[ <{face}>\]], [[ /#___#\~>]] },
	snake = { [[   __]], [[  {face}--<]], [[  /___/~~~]] },
	horse = { [[  /\_/|]], [[ /{face}]], [[ /|_|\~\]] },
	goat = { [[  )\_/(]], [[  {face}]], [[  /|v|\]] },
	monkey = { [[ .-----.]], [[@{face}@]], [[ /|_|\~)]] },
	rooster = { [[  /\/\]], [[ {face}>]], [[ /|_|\~~]] },
	dog = { [[ /\___]], [[{face}_)]], [[ /|_|\__~]] },
	pig = { [[ ^-----^]], [[ {face}]], [[ /|00|\~]] },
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
	local face = mood == "success" and "(^o^)"
		or (mood == "active" and ((phase or 0) % 2 == 0 and "(o.o)" or "(o_o)") or "(-.-)")
	local lines, width = {}, 0
	for row, line in ipairs(assert(sprites[name], "unknown zodiac: " .. tostring(name))) do
		lines[row] = line:gsub("{face}", face)
		width = math.max(width, #lines[row])
	end
	for row, line in ipairs(lines) do
		lines[row] = line .. string.rep(" ", width - #line)
	end
	return lines, width, #lines
end

return M
