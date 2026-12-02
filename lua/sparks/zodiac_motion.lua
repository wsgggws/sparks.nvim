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
	dragon = {
		[1] = { [2] = [[                        __/\_]], [4] = [[                          _/\__]] },
		[2] = {
			[2] = [[         \|/ \|/   _..--'     `-._]],
			[4] = [[         \|/ \|/     _..--'     `-._]],
		},
		[3] = {
			[2] = [[   ___..-' {eye}  `-.' /\/\/\     `-.__]],
			[4] = [[   ___..-' {eye}  `-...' /\/\/\    `-. /\]],
		},
		[4] = {
			[2] = [[  <___  .----.  _.-'      `-.       \_/]],
			[4] = [[  <___  .----.  _.-'      `-.       _>]],
		},
		[5] = { [2] = [[      \_\/\_/ /             `--.___/>]] },
		[7] = { [2] = [[         \/ /__/\__      __/ /]], [4] = [[         \/ /__/\_/ /   __/ /]] },
		[8] = { [2] = [[     ___/ / <__/<_/    _/ / /]], [4] = [[     ___/ / <__/ <_/  _/ / /]] },
	},
	horse = {
		[10] = { [2] = [[         |  / |        | / |]], [4] = [[         |   /|        | / |]] },
		[11] = { [2] = [[         | |   \_      ||   \_]], [4] = [[         |  | |        |  \ /]] },
		[12] = { [2] = [[        /__|          /_|]], [4] = [[        /___|/_/       \__\]] },
	},
	rooster = {
		[1] = { [2] = [[               /\/\/\]], [3] = [[ ]] },
		[2] = { [2] = [[               \____/]], [3] = [[                 /\/\/\]] },
		[3] = { [2] = [[             / ( {eye} )]], [3] = [[              ___\____/]] },
		[4] = { [2] = [[             |     \>]], [3] = [[             /    ( {eye} )]] },
		[5] = { [3] = [[    __      /   |    \>]] },
	},
	dog = {
		[8] = {
			[2] = [[         \  _O_  /   )]],
			[3] = [[         \ /   \ /  ))]],
			[4] = [[         \  ___  /   )]],
		},
		[9] = {
			[2] = [[          \ \_/ /    ))]],
			[3] = [[          |(   )|   ))) ]],
		},
	},
}
local properties = {
	ox = {
		jaw = { [[\_______/]], [[ \_____/ ]], [[\_______/]], [[ \_____/ ]] },
		grass = { [[\|/  ]], [[ \|/ ]], [[  |  ]], [[  v  ]] },
	},
	rabbit = { nose = { "Y", "v", "Y", "^" } },
	dragon = { whisker = { [[\\]], [[//]], [[\\]], [[\/]] } },
	snake = { tongue = { "   ", "--<", "   ", "--<" } },
	horse = { mane = { [[;,]], [[;;]], [[;,]], [[,;]] } },
	goat = { beard = { "V", "\\", "V", "/" } },
	monkey = { scratch = { [[\|/]], [[\||]], [[\|/]], [[||/]] } },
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
	if name == "snake" then
		-- Turn the head and neck together; the coils stay anchored. Mirror the
		-- expanded ASCII, so the fork always grows horizontally from the mouth.
		local mirrored = { ["/"] = "\\", ["\\"] = "/", ["<"] = ">", [">"] = "<", ["'"] = "`", ["`"] = "'" }
		for row = 1, 6 do
			local line = lines[row]:gsub("{eye}", "o"):gsub("{tongue}", variables.tongue)
			if frame >= 3 then
				line = (line .. string.rep(" ", 33 - #line)):reverse():gsub("[/\\<>'`]", mirrored)
			end
			lines[row] = line
		end
	elseif name == "dragon" then
		local floated = {}
		for row = 1, 12 do
			floated[row] = ""
		end
		local down = frame == 3 and 0 or 1
		local drift = frame == 1 and 2 or (frame == 3 and 0 or 1)
		for row = 1, 9 do
			local line = lines[row]
			line = string.rep(" ", drift) .. line
			floated[row + down] = line
		end
		-- Wind and clouds travel opposite the body, giving the ascent a reference.
		floated[11] = string.rep(" ", frame - 1) .. lines[10]
		floated[12] = string.rep(" ", frame - 1) .. lines[11]
		lines = floated
	end
	return lines, variables
end

return M
