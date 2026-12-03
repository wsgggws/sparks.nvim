-- Original ASCII art. The complete body stays behind the imaginary right edge.
local M = {}
local idle = { " .===.", "( /o\\)", " /\\_)", "o/|  ", "  /  " }

function M.frame(kind, phase, reduced)
	local lines = vim.deepcopy(idle)
	phase = reduced and 0 or phase % 4
	if kind == "climb" or kind == "word" then
		lines[4] = ({ "o/|  ", " /|o ", "o/|  ", "o |  " })[phase + 1]
		lines[5] = ({ "  /  ", " /   ", "  \\  ", " /   " })[phase + 1]
	elseif kind == "search" then
		lines[2] = phase % 2 == 0 and "( /O\\)" or "( /O\\)---"
		lines[3] = phase % 2 == 0 and " /\\_) --" or " /\\_)"
	elseif kind == "cloud" then
		lines[4], lines[5], lines[6] = "  /|_", " (_(_)_)", "  `---'"
		if phase == 1 then
			lines = { "  /  ", " _|o ", "( \\o/)", " '==='", " (_(_)_)", "  `---'" }
		elseif phase == 3 then
			lines[4], lines[5] = "o/|_ ", "  (_)_"
		end
	end
	return lines
end

return M
