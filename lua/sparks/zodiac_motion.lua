-- Articulated species-specific poses. Eyes are not used as the motion driver.
local M = {}
local poses = {
	rat = {
		[10] = { [2] = [[                         .-']], [4] = [[                       __/]] },
		[11] = {
			[2] = [[              .----------']],
			[3] = [[       .------------------']],
			[4] = [[       .--------------']],
		},
		[12] = { [2] = [[       .------']], [3] = [[       `----------.]], [4] = [[       `-----------------.]] },
	},
	tiger = {
		[1] = { [2] = [[     .-. .-.                         __]], [4] = [[     .-. .-.                     __]] },
		[2] = { [2] = [[    (   V   )                       / =\]], [4] = [[    (   V   )                    /= /]] },
		[3] = {
			[2] = [[     \ {eyes} /`-.___..----..____     | = |]],
			[4] = [[     \ {eyes} /`-.___..----..____   | = /]],
		},
	},
	rabbit = {
		[1] = { [2] = [[        / \        __]], [4] = [[       __         / \]] },
		[2] = { [2] = [[       /   \      / /]], [4] = [[       \ \       /   \]] },
		[3] = { [2] = [[       | | |     / /]], [4] = [[        \ \      | | |]] },
	},
	horse = {
		[10] = { [2] = [[      |   / |        |  / |]], [4] = [[      |    /|        |  / |]] },
		[11] = { [2] = [[      |   |  \_      |  |  \_]], [4] = [[      |   | |        |   \ /]] },
		[12] = { [2] = [[     /____|         /___|]], [4] = [[     /____|/_/       \__\]] },
	},
	monkey = {
		[8] = { [2] = [[   \|/  `-.______.-']], [3] = [[  \|/   `-.______.-']] },
		[9] = { [2] = [[    \___/|       |\____]], [3] = [[   /____/|       |\____]] },
		[10] = {
			[2] = [[       (_|_______|_)   o]],
			[3] = [[       (_|_______|_)   @]],
			[4] = [[       (_|_______|_)   O]],
		},
	},
	rooster = {
		[1] = { [2] = [[               /\/\/\]], [3] = [[ ]] },
		[2] = { [2] = [[               \____/]], [3] = [[                 /\/\/\]] },
		[3] = { [2] = [[             / ( {eye} )]], [3] = [[              ___\____/]] },
		[4] = { [2] = [[             |     \>]], [3] = [[             /    ( {eye} )]] },
		[5] = { [3] = [[    __      /   |    \>]] },
	},
	dog = {
		[10] = {
			[1] = [[          /`---'\       /]],
			[2] = [[          /`---'\      |]],
			[3] = [[          /`---'\      \]],
			[4] = [[          /`---'\      |]],
		},
		[11] = {
			[1] = [[         /|     |\____/]],
			[2] = [[         /|     |\____|]],
			[3] = [[         /|     |\____/]],
			[4] = [[         /|     |\____|]],
		},
	},
}
local properties = {
	ox = { ear = { [[(__)]], [[(/\)]], [[(__)]], [[(\/)]] } },
	rabbit = { nose = { "Y", "v", "Y", "^" } },
	dragon = { whisker = { [[\\]], [[//]], [[\\]], [[\/]] } },
	snake = { tongue = { "   ", "-  ", "--<", "-< " } },
	horse = { mane = { [[;,]], [[;;]], [[;,]], [[,;]] } },
	goat = { beard = { "V", "\\", "V", "/" } },
	dog = { pant = { "_", "U", "U", "_" } },
	pig = { snout = { "O     O", "o     o", "O     O", "o     o" }, breath = { "", " .", " o", " ." } },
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
		for row = 1, 12 do
			floated[row] = ""
		end
		local down = (frame == 2 or frame == 3) and 1 or 0
		for row = 1, 9 do
			local line = lines[row]
			if frame == 2 then
				line = " " .. line
			elseif frame == 4 then
				line = line:sub(2)
			end
			floated[row + down] = line
		end
		floated[11], floated[12] = lines[10], lines[11]
		lines = floated
	end
	return lines, variables
end

return M
