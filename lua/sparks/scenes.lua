local M = {}
local api = vim.api
local clock = require("sparks.clock")
local config = require("sparks.config")
M.builtins = {
	celebrate = { { effect = "ripple" }, { delay = 350, effect = "firework", text = "PASS" } },
	love = { { effect = "constellation", text = "♥" }, { delay = 1200, effect = "heart" } },
	focus = { { effect = "orbit" }, { delay = 700, effect = "sakura" } },
}

function M.names()
	local names = vim.tbl_keys(vim.tbl_extend("force", M.builtins, config.options.scenes))
	table.sort(names)
	return names
end

function M.play(name)
	local steps = config.options.scenes[name] or M.builtins[name]
	if not steps then
		return false, "unknown_scene"
	end
	local particles = require("sparks.particles")
	for _, step in ipairs(steps) do
		if not particles.has_effect(step.effect) then
			return false, "unknown_effect"
		end
	end
	local win, buf = api.nvim_get_current_win(), api.nvim_get_current_buf()
	local index, due = 1, (steps[1].delay or 0) / 1000
	clock.add("scene", function(_, elapsed)
		if
			not config.options.enabled
			or vim.g.sparks_enabled == false
			or not api.nvim_win_is_valid(win)
			or api.nvim_get_current_win() ~= win
			or api.nvim_win_get_buf(win) ~= buf
			or vim.b[buf].sparks_enabled == false
		then
			return false
		end
		while index <= #steps and elapsed >= due do
			local step = steps[index]
			require("sparks").emit({
				effect = step.effect,
				text = step.text,
				intensity = step.intensity or 1,
				throttle = false,
				win = win,
			})
			index = index + 1
			if steps[index] then
				due = due + (steps[index].delay or 0) / 1000
			end
		end
		return index <= #steps
	end)
	return true
end

return M
