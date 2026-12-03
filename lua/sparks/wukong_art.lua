-- Left profile: projecting muzzle, peach cheek, monkey ear and golden circlet.
-- All poses share a body anchor; only effects extend into the space on its left.
local M = { body_width = 7, height = 6 }
local idle = { [[  .===.]], [[ / o @)]], [[( _   /]], [[   `-\|]], [[    /|o]], [[     /|]] }
local widths = {
	search = 11,
	cloud = 10,
	staff = 10,
	vault = 11,
	sweep = 11,
	reverse = 11,
	stow = 11,
	sheathe = 11,
	twirl = 11,
	embrace = 11,
}
local sequences = { cloud = 4, vault = 4, sweep = 6, reverse = 4, stow = 8, sheathe = 3, twirl = 4 }
-- Lower-body poses are right-aligned with the face. Rods extend to the left.
local staff_poses = {
	vault = {
		{ [[      `-\o|]], [[    ====/|o]], [[       _/|]] },
		{ [[     ___/o|]], [[    /   /| ]], [[   /   (_o)]] },
		{ [[      `-\o|]], [[    __(/_o)]], [[   /    \| ]] },
		{ [[      `-\o|]], [[   ====(_o)]], [[       _/|]] },
	},
	sweep = {
		{ [[   \   /o|]], [[    \  /|o]], [[        /|]] },
		{ [[    ___/o|]], [[======-/|o]], [[        /|]] },
		{ [[      /_o|]], [[   ./// /|o]], [[_/////__/| ]] },
		{ [[   .' /_o|]], [[ .:///. /|o]], [[_/////__/| ]] },
		{ [[      `-\|]], [[ .  :  /|o]], [[__.'___ /|]] },
		{ [[      `-\|]], [[       /|o]], [[        /|]] },
	},
	reverse = {
		{ [[      `-\|]], [[   .---/|o]], [[        /|]] },
		{ [[      \ o|]], [[       \|o]], [[        \|]] },
		{ [[      `-\|]], [[<======/|o]], [[        /|]] },
		{ [[       /o|]], [[      /|o]], [[     /  /|]] },
	},
	twirl = {
		{ [[      `-\|]], [[===--o--/|o]], [[        /|]] },
		{ [[   .\ _/o|]], [[     \o/|o]], [[      \ /|]] },
		{ [[      |/o|]], [[      o/|o]], [[      | /|]] },
		{ [[       /o|]], [[      o/|o]], [[   ./   /|]] },
	},
}

function M.width(kind)
	return widths[kind] or M.body_width
end

function M.phases(kind)
	return sequences[kind]
end

function M.color(kind, row)
	if kind == "sweep" and row == 6 then
		return "SparksWukongGold"
	end
	if kind == "search" and row == 2 then
		return "SparksWukongEyes"
	end
	if kind == "cloud" and row == 6 then
		return "SparksWukongCloud"
	end
	if (kind == "staff" or staff_poses[kind] or kind == "stow" or kind == "sheathe") and (row == 4 or row == 5) then
		return "SparksWukongGold"
	end
	return (row == 1 or row == 5) and "SparksWukongGold" or "SparksWukongFace"
end

function M.frame(kind, phase, reduced, direction)
	local lines = vim.deepcopy(idle)
	phase = reduced and 0 or phase % (M.phases(kind) or 4)
	if kind == "lookout" then
		-- A single hand shades the brow; eye, muzzle and gaze all face left.
		lines[2], lines[3], lines[4] = [[o___/\)]], [[( o  @)]], [[ `-\_/|]]
	elseif kind == "climb" or kind == "word" then
		local step = direction == 1 and (3 - phase) or phase
		lines[4] = ({ [[   `-\|]], [[   `-\o]], [[   `-\o]], [[   `-\|]] })[step + 1]
		lines[5] = ({ [[    /|o]], [[    /| ]], [[   _/| ]], [[   _/|o]] })[step + 1]
		lines[6] = ({ [[     /|]], [[    _/|]], [[     \|]], [[     /|]] })[step + 1]
	elseif kind == "cloud" then
		lines[4] = ({ [[   `-\o]], [[  _`-\|]], [[   `-\|]], [[   `-\o]] })[phase + 1]
		lines[5] = ({ [[    /| ]], [[   (/_o]], [[    (_o]], [[   _/| ]] })[phase + 1]
	elseif kind == "top" then
		lines[4], lines[5] = [[   `-\o]], [[    (| ]]
	elseif kind == "bottom" or kind == "land" then
		lines[5], lines[6] = [[   _/|o]], [[  (__/|]]
	end
	local width = M.width(kind)
	local padding = string.rep(" ", width - M.body_width)
	for row, line in ipairs(lines) do
		lines[row] = padding .. line
	end
	local function align(text)
		return string.rep(" ", width - #text) .. text
	end
	if kind == "embrace" or (kind == "twirl" and reduced) then
		lines[4], lines[5], lines[6] = align([[     .--\|]]), [[====o==o=||]], align([[       / |]])
	elseif staff_poses[kind] then
		for index, line in ipairs(staff_poses[kind][phase + 1]) do
			lines[index + 3] = align(line)
		end
	elseif kind == "stow" or kind == "sheathe" then
		local step = kind == "sheathe" and ({ 1, 3, 4 })[phase + 1] or phase
		if step < 4 then
			lines[5] = align(({ "====----/|o", "  ===---/|o", "     ==-/|o", "      -/|o" })[step + 1])
		elseif step == 4 then
			lines[2] = padding .. [[ / o-@o]]
		elseif step == 5 then
			lines[2] = padding .. [[ / o @o]]
		elseif step == 6 then
			lines[5] = align([[      o><o|]])
		else
			lines[5] = align([[     o/ \o|]])
		end
	elseif kind == "search" then
		lines[2] = lines[2]:gsub("o", "O")
		if not reduced then
			local pupil = assert(lines[2]:find("O", 1, true))
			local length = ({ 2, 4, 7, 3 })[phase + 1]
			local start = pupil - length
			lines[2] = lines[2]:sub(1, start - 1) .. "<" .. string.rep("-", length - 1) .. lines[2]:sub(pupil)
		end
	elseif kind == "cloud" then
		local cloud = ({ "_(_)_", "(_(_)_)", ".(_(_)_)", "(_)_.." })[phase + 1]
		lines[6] = string.rep(" ", width - #cloud) .. cloud
	elseif kind == "staff" then
		if phase == 2 then
			lines[4] = "   ====/|o"
		else
			local rod = ({ "===---/|o", "=====-/|o", "", " .----/|o" })[phase + 1]
			lines[5] = string.rep(" ", width - #rod) .. rod
		end
	end
	return lines
end

return M
