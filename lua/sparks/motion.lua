-- Analytic paths make signature effects independent of display frame rate.
local M = {}
M.counts = { ripple = 24, firework = 28, orbit = 12, sakura = 8, constellation = 16, debris = 10 }

function M.init(p, context)
	if not M.counts[p.type] then
		return false
	end
	p.origin_x, p.origin_y = p.x, p.y
	p.angle = (context.index - 1) / math.max(1, context.count) * math.pi * 2
	p.phase = math.random() * math.pi * 2
	p.char = p.type == "sakura" and "✿" or "✦"
	p.color = ({ sakura = "SparksIdentifier", firework = "SparksWarning", ripple = "SparksFunction" })[p.type]
		or "SparksSpecial"
	if p.type == "debris" then
		local chars = vim.fn.split(context.text or "*", "\\zs")
		p.char = chars[(context.index - 1) % math.max(1, #chars) + 1] or "·"
	end
	if p.type == "constellation" then
		local chars = vim.fn.split(context.text or "SPARKS", "\\zs")
		if #chars == 0 then
			chars = { "✦" }
		end
		local width = vim.fn.strdisplaywidth(table.concat(chars))
		local index = (context.index - 1) % #chars + 1
		p.target_x = p.x - width / 2 + vim.fn.strdisplaywidth(table.concat(chars, "", 1, index - 1))
		p.target_char = chars[index]
		p.start_x = p.x + math.cos(p.angle) * 5
		p.start_y = p.y + math.sin(p.angle) * 2
	end
	return true
end

function M.update(p, progress)
	local t = p.age
	if p.type == "ripple" then
		local radius = 0.5 + progress * 7
		p.x = p.origin_x + math.cos(p.angle) * radius
		p.y = p.origin_y + math.sin(p.angle) * radius * 0.45
		p.char = math.abs(math.sin(p.angle)) > 0.7 and "─" or "·"
	elseif p.type == "firework" then
		if progress < 0.3 then
			p.x = p.origin_x
			p.y = p.origin_y + 2 - progress / 0.3 * 4
			p.char = "│"
		else
			local burst = (progress - 0.3) / 0.7
			local radius = 7 * (1 - (1 - burst) ^ 2)
			p.x = p.origin_x + math.cos(p.angle) * radius
			p.y = p.origin_y - 2 + math.sin(p.angle) * radius * 0.4 + 3 * burst ^ 2
			p.char = burst > 0.65 and "·" or "✦"
		end
	elseif p.type == "orbit" then
		local angle = p.angle + t * 5
		local release = math.max(0, progress - 0.65) * 10
		p.x = p.origin_x + math.cos(angle) * 3 - math.sin(angle) * release
		p.y = p.origin_y + (math.sin(angle) * 3 + math.cos(angle) * release) * 0.45
	elseif p.type == "sakura" then
		p.x = p.origin_x + math.cos(p.phase) * 3 + math.sin(t * 3 + p.phase) * 2
		p.y = p.origin_y - 2 + t * 2 + math.sin(p.phase)
	elseif p.type == "debris" then
		p.x = p.origin_x + math.cos(p.angle) * t * 4
		p.y = p.origin_y - math.sin(p.angle) * t * 2 + t * t * 3
	elseif p.type == "constellation" then
		if progress < 0.45 then
			local ease = 1 - (1 - progress / 0.45) ^ 3
			p.x = p.start_x + (p.target_x - p.start_x) * ease
			p.y = p.start_y + (p.origin_y - p.start_y) * ease
			p.char = "·"
		elseif progress < 0.75 then
			p.x, p.y, p.char = p.target_x, p.origin_y, p.target_char
		else
			local release = (progress - 0.75) * 16
			p.x = p.target_x + math.cos(p.angle) * release
			p.y = p.origin_y + math.sin(p.angle) * release * 0.45
			p.char = "✦"
		end
	end
end

return M
