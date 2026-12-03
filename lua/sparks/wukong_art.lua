-- Left profile: projecting muzzle, peach cheek, monkey ear and golden circlet.
-- All poses share a body anchor; only effects extend into the space on its left.
local M = { body_width = 7, height = 6 }
local idle = { [[  .===.]], [[ / o @)]], [[( _   /]], [[   `-\|]], [[    /|o]], [[     /|]] }
-- Palm above the eye, elbow bent at the right and upper arm down to the shoulder.
-- Extra space on the left keeps the hand distinct from the head and circlet.
local lookout = {
	[[      .===.]],
	[[   ___o___)]],
	[[     / o @|]],
	[[    ( _   /]],
	[[       \_/|]],
	[[        /|o]],
}
local widths = {
	lookout = 11,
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
local sequences = { staff = 4, cloud = 4, vault = 4, sweep = 6, reverse = 4, stow = 8, sheathe = 3, twirl = 4 }
-- Lower-body poses are right-aligned with the face. Rods extend to the left.
-- Two cells across per row approximates 45 degrees in typical terminal fonts.
local ready = { [[  \    /o|]], [[    \o_/|o]], [[      \ /|]] }
local vertical = { [[      |/o|]], [[      o/|o]], [[      | /|]] }
local forward = { [[       /o|]], [[      o/|o]], [[   ./   /|]] }
local staff_poses = {
	staff = {
		ready,
		{ [[      `-\|]], [[=====-/|o]], [[        /|]] },
		{ [[   ====/|o]], [[       /|o]], [[        /|]] },
		{ [[      `-\|]], [[ .----/|o]], [[        /|]] },
	},
	vault = {
		ready,
		{ [[     ___/o|]], [[    /   /| ]], [[   /   (_o)]] },
		{ [[      `-\o|]], [[    __(/_o)]], [[   /    \| ]] },
		ready,
	},
	sweep = {
		ready,
		{ [[    ___/o|]], [[======-/|o]], [[        /|]] },
		{ [[      /_o|]], [[   ./// /|o]], [[_/////__/| ]] },
		{ [[   .' /_o|]], [[ .:///. /|o]], [[_/////__/| ]] },
		{ [[      `-\|]], [[ .  :  /|o]], [[__.'___ /|]] },
		{ [[      `-\|]], [[       /|o]], [[        /|]] },
	},
	reverse = {
		ready,
		{ [[      `-\|]], [[<======/|o]], [[        /|]] },
		forward,
		vertical,
	},
	twirl = {
		ready,
		vertical,
		forward,
		{ [[      `-\|]], [[===--o--/|o]], [[        /|]] },
	},
}

function M.width(kind)
	return widths[kind] or M.body_width
end

function M.phases(kind)
	return sequences[kind]
end

function M.color(kind, row)
	if kind == "lookout" and (row == 2 or row == 6) then
		return "SparksWukongGold"
	end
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
	if kind == "lookout" then
		return vim.deepcopy(lookout)
	end
	local lines = vim.deepcopy(idle)
	phase = reduced and 0 or phase % (M.phases(kind) or 4)
	if kind == "climb" or kind == "word" then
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
	local lower = staff_poses[kind] and staff_poses[kind][phase + 1]
		or ((kind == "stow" or kind == "sheathe") and phase == 0 and ready)
	if kind == "embrace" then
		lines[4], lines[5], lines[6] = align([[     .--\|]]), [[====o==o=||]], align([[       / |]])
	elseif lower then
		for index, line in ipairs(lower) do
			lines[index + 3] = align(line)
		end
	elseif kind == "stow" or kind == "sheathe" then
		local step = kind == "sheathe" and ({ 0, 3, 4 })[phase + 1] or phase
		if step == 1 then
			lines[5], lines[6] = align(ready[2]), align(ready[3])
		elseif step == 2 then
			lines[4] = align([[     \o_/|]])
		elseif step == 3 then
			lines[3] = padding .. [[( _ \o/]]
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
	end
	return lines
end

return M
