-- Left profile: projecting muzzle, peach cheek, monkey ear and golden circlet.
-- All poses share a body anchor; only effects extend into the space on its left.
local M = { body_width = 7, height = 6 }
local idle = { [[  .===.]], [[ / o @)]], [[( _   /]], [[   `-\|]], [[    /|o]], [[     /|]] }

function M.width(kind)
	return kind == "search" and 11 or ((kind == "cloud" or kind == "staff") and 10 or M.body_width)
end

function M.color(kind, row)
	if kind == "search" and row == 2 then
		return "SparksWukongEyes"
	end
	if kind == "cloud" and row == 6 then
		return "SparksWukongCloud"
	end
	if kind == "staff" and (row == 4 or row == 5) then
		return "SparksWukongGold"
	end
	return (row == 1 or row == 5) and "SparksWukongGold" or "SparksWukongFace"
end

function M.frame(kind, phase, reduced, direction)
	local lines = vim.deepcopy(idle)
	phase = reduced and 0 or phase % 4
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
	if kind == "search" then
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
