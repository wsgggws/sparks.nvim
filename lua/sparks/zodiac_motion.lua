-- Articulated species-specific poses. Eyes are not used as the motion driver.
local M = {}
local poses = {
	rat = {
		[8] = { [2] = [[    `-.      _/]], [4] = [[    `-.     _/]] },
		[9] = {
			[2] = [[       `----']],
			[3] = [[       `------.]],
			[4] = [[       `---']],
		},
		[10] = { [2] = [[     .-----']], [3] = [[     `--------']], [4] = [[     `------.]] },
	},
	tiger = {
		[1] = { [2] = [[  .-. .-.       _]], [4] = [[  .-. .-.     __]] },
		[2] = { [2] = [[ (   V   )     /=\]], [4] = [[ (   V   )   /=/]] },
		[3] = { [2] = [[  \ {eyes} /_____|=|]], [4] = [[  \ {eyes} /___|=/]] },
		[4] = { [2] = [[ (== ^ ==) //   \|]], [4] = [[ (== ^ ==) // \|]] },
	},
	rabbit = {
		[1] = { [2] = [[        / \        __]], [4] = [[       __         / \]] },
		[2] = { [2] = [[       /   \      / /]], [4] = [[       \ \       /   \]] },
		[3] = { [2] = [[       | | |     / /]], [4] = [[        \ \      | | |]] },
	},
	dragon = {
		[3] = { [2] = [[<__ .-._/ /    _]], [4] = [[<__ .-._/ / __]] },
		[4] = { [2] = [[   \_\/ / /_.-' `-.]] },
		[5] = { [2] = [[    {whisker} / / /\/\  _>]], [4] = [[    {whisker} / / /\/\  \>]] },
		[6] = { [2] = [[     / /_.-'  _.-']], [4] = [[     / /_.-'    _/]] },
		[7] = { [2] = [[  __/ / /\____/ /]] },
		[8] = { [2] = [[ <___/ <_/<___/]] },
	},
	horse = {
		[8] = { [2] = [[      | / |     | / |]], [4] = [[      |  /|     | / |]] },
		[9] = { [2] = [[      ||   \_   ||  \_]], [4] = [[      | | |     |  \/]] },
		[10] = { [2] = [[     /_|       /_|]], [4] = [[     /__|/_/     \__\]] },
	},
	rooster = {
		[1] = { [2] = [[         /\/\]], [3] = [[ ]] },
		[2] = { [2] = [[         \__/]], [3] = [[          /\/\]] },
		[3] = { [2] = [[        /({eye} )]], [3] = [[        __\__/]] },
		[4] = { [2] = [[        |   \>]], [3] = [[       /  ({eye} )]] },
		[5] = { [3] = [[ __   /   |  \>]] },
	},
	dog = {
		[7] = {
			[2] = [[    \  _O_  / )]],
			[3] = [[    \ /   \ /  ))]],
			[4] = [[    \  ___  / )]],
		},
		[8] = {
			[2] = [[     \ \_/ /  ))]],
			[3] = [[     |(   )|  ))) ]],
		},
	},
}
local properties = {
	ox = {
		jaw = { [[\_____/]], [[ \___/ ]], [[\_____/]], [[ \___/ ]] },
		grass = { [[\|/  ]], [[ \|/ ]], [[  |  ]], [[  v  ]] },
	},
	rabbit = { nose = { "Y", "v", "Y", "^" } },
	dragon = { whisker = { [[\\]], [[//]], [[\\]], [[\/]] } },
	snake = { tongue = { "   ", "  -", ">--", " >-" } },
	horse = { mane = { [[;,]], [[;;]], [[;,]], [[,;]] } },
	goat = { beard = { "V", "\\", "V", "/" } },
	monkey = { scratch = { [[\|/]], [[\||]], [[\|/]], [[||/]] } },
	pig = { snout = { "O   O", "o   o", "O   O", "o   o" }, breath = { "", " .", " o", " ." } },
}

function M.apply(name, lines, phase)
	local frame = phase % 4 + 1
	for row, variants in pairs(poses[name] or {}) do
		lines[row] = variants[frame] or lines[row]
	end
	local variables = {}
	for key, variants in pairs(properties[name] or {}) do
		variables[key] = variants[frame]
	end
	if name == "dragon" then
		local floated = {}
		for row = 1, 10 do
			floated[row] = ""
		end
		local down = frame == 3 and 0 or 1
		for row = 1, 8 do
			floated[row + down] = lines[row]
		end
		-- Moving wind and clouds give the airborne body's ascent a reference.
		floated[10] = string.rep(" ", frame % 2) .. lines[9]
		lines = floated
	end
	return lines, variables
end

return M
