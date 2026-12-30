-- Sun Wukong (left-facing side profile): phoenix-wing purple-gold crown with
-- tall inverted-八 sweeping twin pheasant feathers, fiery eye, projecting
-- monkey snout, curved ear, back-curled tail, tiger-skin skirt, and Ruyi Jingu Bang.
-- Supports rich Unicode rendering (default) and a compact pure-ASCII fallback.
-- All poses share a right-anchored body; effects extend into the space on the left.
local M = { body_width = 11, height = 8 }

local palette = {
	G = "SparksWukongGold", -- golden phoenix-wing rim, staff tips, tiger-skin skirt
	P = "SparksWukongCrown", -- royal purple-gold crown body (紫金冠)
	S = "SparksWukongStaff", -- crimson twin pheasant feathers & Ruyi Jingu Bang shaft
	F = "SparksWukongFace", -- peach monkey brow, snout & hands
	B = "SparksWukongFur", -- warm brown fur, monkey ear, curled tail, limbs
	E = "SparksWukongEyes", -- fiery golden-orange eye & gaze rays
	C = "SparksWukongCloud", -- somersault cloud & strike dust
}

local function resolve_style(style)
	if style == "ascii" or style == "unicode" then
		return style
	end
	local ok, cfg = pcall(require, "sparks.config")
	return ok and cfg.options and cfg.options.wukong and cfg.options.wukong.style or "unicode"
end

local function char_count(text)
	return vim.fn.strchars(text)
end

local function pad_left(text, mask, target_width)
	local pad = target_width - char_count(text)
	if pad <= 0 then
		return text, mask
	end
	local spaces = string.rep(" ", pad)
	return spaces .. text, spaces .. mask
end

local function pad_right(text, mask, target_width)
	local pad = target_width - char_count(text)
	if pad <= 0 then
		return text, mask
	end
	local spaces = string.rep(" ", pad)
	return text .. spaces, mask .. spaces
end

-- ============================================================================
-- Unicode side-profile art (body_width = 11, max width = 13, height = 8)
-- ============================================================================
local unicode_idle = {
	{ "╭╮     ╭╮  ", "SS     SS  " },
	{ " ╰╮   ╭╯   ", " SS   SS   " },
	{ "  ╭═╩═╮╱   ", "  GPPPGG   " },
	{ " ╱◉ ◡)╱    ", " FE FBS    " },
	{ "╰─_ ╱│     ", "FFF BB     " },
	{ "   o╱┃╲ ╮  ", "   FBBB B  " },
	{ "   ╱╭╯┻╰╮╯ ", "   SGGGGGB " },
	{ "     ╱ ╲   ", "     B B   " },
}

local unicode_lookout = {
	{ "  ╭╮     ╭╮  ", "  SS     SS  " },
	{ "   ╰╮   ╭╯   ", "   SS   SS   " },
	{ "    ╭═╩═╮╱   ", "    GPPPGG   " },
	{ "╭━o╱◉ ◡)╱    ", "BBFFE FBS    " },
	{ "│ ╰─_ ╱│     ", "B FFF BB     " },
	{ "╰━━━━━╱┃╲ ╮  ", "BBBBBBBBB B  " },
	{ "     ╱╭╯┻╰╮╯ ", "     SGGGGGB " },
	{ "       ╱ ╲   ", "       B B   " },
}

local unicode_ready = {
	{ "   ╲  ╱┃o╲   ", "   G  BBFB   " },
	{ "     ╲o╯┻╰╮  ", "     SFGGGG  " },
	{ "       ╲╱ ╲  ", "       GB B  " },
}

local unicode_vertical = {
	{ "      ┃╱┃o╲  ", "      GBBFB  " },
	{ "      o╯┻╰╮  ", "      FGGGG  " },
	{ "      ┃ ╱ ╲  ", "      G B B  " },
}

local unicode_forward = {
	{ "       ╱┃o╲  ", "       BBFB  " },
	{ "      o╯┻╰╮  ", "      FGGGG  " },
	{ "   ·╱   ╱ ╲  ", "   GS   B B  " },
}

local unicode_staff_poses = {
	staff = {
		unicode_ready,
		{
			{ "      ╱┃╲    ", "      BBB    " },
			{ " ═━━━━═╯┻╰╮  ", " GSSSSGGGGG  " },
			{ "      ╯ ╱ ╲  ", "      B B B  " },
		},
		{
			{ "   ═━━━╱┃o   ", "   GSSSBBF   " },
			{ "     ╭╯┻╰╮   ", "     GGGGG   " },
			{ "     ╯ ╱ ╲   ", "     B B B   " },
		},
		{
			{ "      ╱┃╲    ", "      BBB    " },
			{ "  ·━━━━╯┻╰╮  ", "  CSSSSGGGG  " },
			{ "      ╯ ╱ ╲  ", "      B B B  " },
		},
	},
	vault = {
		unicode_ready,
		{
			{ "     ━━━╱o╲  ", "     GSSBFB  " },
			{ "    ╱  ╭╯┻╰╮ ", "    S  GGGGG " },
			{ "   ╱   ╯(_o) ", "   G   BBBFB " },
		},
		{
			{ "      ╱┃╲o   ", "      BBBF   " },
			{ "    ━━(╯┻╰o) ", "    GSFGGGGF " },
			{ "   ╱    ╱ ╲  ", "   G    B B  " },
		},
		unicode_ready,
	},
	sweep = {
		unicode_ready,
		{
			{ "    ━━━╱┃o╲  ", "    GSSBBFB  " },
			{ " ═━━━━═╯┻╰╮  ", " GSSSSGGGGG  " },
			{ "      ╯ ╱ ╲  ", "      B B B  " },
		},
		{
			{ "      ╱_o╲   ", "      GBFB   " },
			{ "   ·╱╱╱╭╯┻╰╮ ", "   CSSSGGGGG " },
			{ " ░╱╱╱╱╱━━╱╲  ", " CGGSSSGGGB  " },
		},
		{
			{ "   ·' ╱_o╲   ", "   CC GBFB   " },
			{ " ·░╱╱╱·╭╯┻╰╮ ", " CCSSSCGGGGG " },
			{ " ░╱╱╱╱╱━━╱╲  ", " CGGSSSGGGB  " },
		},
		{
			{ "      ╱┃╲    ", "      BBB    " },
			{ " ·  ░  ╭╯┻╰╮ ", " C  C  GGGGG " },
			{ " ━━·'━━ ╱ ╲  ", " GGCCGG B B  " },
		},
		{
			{ "      ╱┃╲    ", "      BBB    " },
			{ "     ╭╯┻╰╮   ", "     GGGGG   " },
			{ "     ╯ ╱ ╲   ", "     B B B   " },
		},
	},
	reverse = {
		unicode_ready,
		{
			{ "      ╱┃╲    ", "      BBB    " },
			{ " ◂═════╯┻╰╮  ", " GSSSSSGGGG  " },
			{ "      ╯ ╱ ╲  ", "      B B B  " },
		},
		unicode_forward,
		unicode_vertical,
	},
	twirl = {
		unicode_ready,
		unicode_vertical,
		unicode_forward,
		{
			{ "      ╱┃╲    ", "      BBB    " },
			{ " ═━━o━━o╯┻╰╮ ", " GSSFGSSGGGG " },
			{ "      ╯ ╱ ╲  ", "      B B B  " },
		},
	},
}

-- ============================================================================
-- ASCII fallback (body_width = 7, max width = 11, height = 6, pure 0x20-0x7E)
-- ============================================================================
local ascii_idle = {
	{ [[  .===.]], [[  GPPPG]] },
	{ [[ / o @)]], [[ F E FB]] },
	{ [[( _   /]], [[FFF   B]] },
	{ [[ , `-\|]], [[ B FGBB]] },
	{ [[ `- /|o]], [[ BB GGF]] },
	{ [[     /|]], [[     BB]] },
}

local ascii_lookout = {
	{ [[      .===.]], [[      GPPPG]] },
	{ [[   ,--o/o@)]], [[   BBFFFEFB]] },
	{ [[   |( _  / ]], [[   BFFF  B ]] },
	{ [[   `--\|   ]], [[   BBBBB   ]] },
	{ [[      /|o  ]], [[      GGF  ]] },
	{ [[       /|  ]], [[       BB  ]] },
}

local ascii_ready = {
	{ [[  \    /o|]], [[  G    BFB]] },
	{ [[    \o_/|o]], [[    SFBGGF]] },
	{ [[      \ /|]], [[      G BB]] },
}

local ascii_vertical = {
	{ [[      |/o|]], [[      GBFB]] },
	{ [[      o/|o]], [[      FSGF]] },
	{ [[      | /|]], [[      G BB]] },
}

local ascii_forward = {
	{ [[       /o|]], [[       BFB]] },
	{ [[      o/|o]], [[      FGGF]] },
	{ [[   ./   /|]], [[   GS   BB]] },
}

local ascii_staff_poses = {
	staff = {
		ascii_ready,
		{
			{ [[      `-\|]], [[      FGBB]] },
			{ [[=====-/|o ]], [[GSSSSGGGF ]] },
			{ [[        /|]], [[        BB]] },
		},
		{
			{ [[   ====/|o]], [[   GSSSGGF]] },
			{ [[       /|o]], [[       GGF]] },
			{ [[        /|]], [[        BB]] },
		},
		{
			{ [[      `-\|]], [[      FGBB]] },
			{ [[ .----/|o ]], [[ CSSSSGGF ]] },
			{ [[        /|]], [[        BB]] },
		},
	},
	vault = {
		ascii_ready,
		{
			{ [[     ___/o|]], [[     GSSBFB]] },
			{ [[    /   /| ]], [[    S   GG ]] },
			{ [[   /   (_o)]], [[   G   BBFB]] },
		},
		{
			{ [[      `-\o|]], [[      FGBFB]] },
			{ [[    __(/_o)]], [[    GSFBFFB]] },
			{ [[   /    \| ]], [[   G    BB ]] },
		},
		ascii_ready,
	},
	sweep = {
		ascii_ready,
		{
			{ [[    ___/o|]], [[    GSSBFB]] },
			{ [[======-/|o]], [[GSSSSSGGGF]] },
			{ [[        /|]], [[        BB]] },
		},
		{
			{ [[      /_o|]], [[      GBFB]] },
			{ [[   ./// /|o]], [[   CSSS GGF]] },
			{ [[_/////__/| ]], [[CGGSSSGGGB ]] },
		},
		{
			{ [[   .' /_o|]], [[   CC GBFB]] },
			{ [[ .:///. /|o]], [[ CCSSSC GGF]] },
			{ [[_/////__/| ]], [[CGGSSSGGGB ]] },
		},
		{
			{ [[      `-\|]], [[      FGBB]] },
			{ [[ .  :  /|o]], [[ C  C  GGF]] },
			{ [[__.'___ /|]], [[GGCCGGG BB]] },
		},
		{
			{ [[      `-\|]], [[      FGBB]] },
			{ [[       /|o]], [[       GGF]] },
			{ [[        /|]], [[        BB]] },
		},
	},
	reverse = {
		ascii_ready,
		{
			{ [[      `-\|]], [[      FGBB]] },
			{ [[<======/|o]], [[GSSSSSSGGF]] },
			{ [[        /|]], [[        BB]] },
		},
		ascii_forward,
		ascii_vertical,
	},
	twirl = {
		ascii_ready,
		ascii_vertical,
		ascii_forward,
		{
			{ [[      `-\|]], [[      FGBB]] },
			{ [[===--o--/|o]], [[GSSFFSSSGGF]] },
			{ [[        /|]], [[        BB]] },
		},
	},
}

local widths = {
	lookout = 13,
	search = 13,
	cloud = 13,
	staff = 13,
	vault = 13,
	sweep = 13,
	reverse = 13,
	stow = 13,
	sheathe = 13,
	twirl = 13,
	embrace = 13,
}

local ascii_widths = {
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

function M.palette()
	return palette
end

function M.highlight_for(code)
	return palette[code] or "SparksWukongGold"
end

function M.body_width_for(style)
	return resolve_style(style) == "ascii" and 7 or M.body_width
end

function M.height_for(style)
	return resolve_style(style) == "ascii" and 6 or M.height
end

function M.width(kind, style)
	if resolve_style(style) == "ascii" then
		return ascii_widths[kind] or 7
	end
	return widths[kind] or M.body_width
end

function M.phases(kind)
	return sequences[kind]
end

function M.color(kind, row)
	if kind == "lookout" and (row == 3 or row == 7) then
		return "SparksWukongGold"
	end
	if kind == "sweep" and (row == 7 or row == 8) then
		return "SparksWukongGold"
	end
	if kind == "search" and (row == 3 or row == 4) then
		return "SparksWukongEyes"
	end
	if kind == "cloud" and (row == 7 or row == 8) then
		return "SparksWukongCloud"
	end
	if
		(kind == "staff" or unicode_staff_poses[kind] or kind == "stow" or kind == "sheathe")
		and (row == 6 or row == 7)
	then
		return "SparksWukongGold"
	end
	return (row == 3 or row == 7) and "SparksWukongGold" or "SparksWukongFace"
end

local function build_unicode(kind, phase, reduced, direction)
	if kind == "lookout" then
		local lines, masks = {}, {}
		for i, pair in ipairs(unicode_lookout) do
			lines[i], masks[i] = pair[1], pair[2]
		end
		return lines, masks
	end
	local lines, masks = {}, {}
	for i, pair in ipairs(unicode_idle) do
		lines[i], masks[i] = pair[1], pair[2]
	end
	phase = reduced and 0 or phase % (M.phases(kind) or 4)
	if kind == "climb" or kind == "word" then
		local step = direction == 1 and (3 - phase) or phase
		local r1 = {
			{ "╭╮     ╭╮  ", "SS     SS  " },
			{ "~╮     ╭~  ", "SS     SS  " },
			{ "╭╮     ╭~  ", "SS     SS  " },
			{ "╭╮     ╭╮  ", "SS     SS  " },
		}
		local r6 = {
			{ "   o╱┃╲ ╮  ", "   FBBB B  " },
			{ "  o ╱┃╲ ╰  ", "  F BBB B  " },
			{ "   ╱┃o╲ ╮  ", "   BBFB B  " },
			{ "   o╱┃╲ ╮  ", "   FBBB B  " },
		}
		local r7 = {
			{ "   ╱╭╯┻╰╮╯ ", "   SGGGGGB " },
			{ "   ╱╭╯┻╰╮╯ ", "   SGGGGGB " },
			{ "   ╱╭╯┻╰╮╰ ", "   SGGGGGB " },
			{ "   ╱╭╯┻╰╮╯ ", "   SGGGGGB " },
		}
		local r8 = {
			{ "     ╱ ╲   ", "     B B   " },
			{ "     ╱ ┃   ", "     B B   " },
			{ "     ┃ ╲   ", "     B B   " },
			{ "     ╱ ╲   ", "     B B   " },
		}
		lines[1], masks[1] = r1[step + 1][1], r1[step + 1][2]
		lines[6], masks[6] = r6[step + 1][1], r6[step + 1][2]
		lines[7], masks[7] = r7[step + 1][1], r7[step + 1][2]
		lines[8], masks[8] = r8[step + 1][1], r8[step + 1][2]
	elseif kind == "cloud" then
		local r1 = {
			{ "╭╮     ╭╮  ", "SS     SS  " },
			{ "~╮     ╭~  ", "SS     SS  " },
			{ "╭╮     ╭~  ", "SS     SS  " },
			{ "~╮     ╭╮  ", "SS     SS  " },
		}
		local r6 = {
			{ "   o╱┃╲╱╮  ", "   FBBBSB  " },
			{ "  o╱ ┃╲╱╰  ", "  FB BBSB  " },
			{ "   o╱┃╲╱╮  ", "   FBBBSB  " },
			{ "   o╱┃ ╲╮  ", "   FBB BB  " },
		}
		local r7 = {
			{ "   ╱╭╯┻╰╮╯ ", "   SGGGGGB " },
			{ "  ╱╭╯┻╰╮╯  ", "  SGGGGGB  " },
			{ "   ╱╭╯┻╰╮╯ ", "   SGGGGGB " },
			{ "    ╱╭╯┻╰╮ ", "    SGGGGG " },
		}
		lines[1], masks[1] = r1[phase + 1][1], r1[phase + 1][2]
		lines[6], masks[6] = r6[phase + 1][1], r6[phase + 1][2]
		lines[7], masks[7] = r7[phase + 1][1], r7[phase + 1][2]
	elseif kind == "top" then
		lines[6], masks[6] = "  o ╱┃╲o╮  ", "  F BBBFB  "
		lines[7], masks[7] = "   ╱╭╯┻╰╮╯ ", "   SGGGGGB "
	elseif kind == "bottom" or kind == "land" then
		lines[7], masks[7] = "   ╱╭╯┻╰╮╯ ", "   SGGGGGB "
		lines[8], masks[8] = "    ╰━━╱╲  ", "    BGGGB  "
	end

	local width = M.width(kind, "unicode")
	local pad_n = width - M.body_width
	local padding = string.rep(" ", pad_n)
	for row = 1, M.height do
		lines[row] = padding .. lines[row]
		masks[row] = padding .. masks[row]
	end

	local is_staff = unicode_staff_poses[kind] ~= nil or kind == "stow" or kind == "sheathe" or kind == "embrace"
	if is_staff then
		-- Staff is drawn in hand instead of tucked behind the shoulder.
		lines[3], masks[3] = padding .. "  ╭═╩═╮    ", padding .. "  GPPPG    "
		lines[4], masks[4] = padding .. " ╱◉ ◡)     ", padding .. " FE FB     "
		lines[5], masks[5] = padding .. "╰─_ ╱│     ", padding .. "FFF BB     "
	end

	local lower = unicode_staff_poses[kind] and unicode_staff_poses[kind][phase + 1]
		or ((kind == "stow" or kind == "sheathe") and phase == 0 and unicode_ready)

	if kind == "embrace" then
		lines[6], masks[6] = pad_right("      ╱┃╲  ", "      BBB  ", width)
		lines[7], masks[7] = pad_right(" ═━━o━━o━═╮", " GSSFSSFGGF", width)
		lines[8], masks[8] = pad_right("      ╯ ╱ ╲", "      B B B", width)
	elseif lower then
		for index, pair in ipairs(lower) do
			lines[index + 5], masks[index + 5] = pad_right(pair[1], pair[2], width)
		end
	elseif kind == "stow" or kind == "sheathe" then
		local step = kind == "sheathe" and ({ 0, 3, 4 })[phase + 1] or phase
		if step == 1 then
			lines[7], masks[7] = pad_right(unicode_ready[2][1], unicode_ready[2][2], width)
			lines[8], masks[8] = pad_right(unicode_ready[3][1], unicode_ready[3][2], width)
		elseif step == 2 then
			lines[6], masks[6] = pad_right("     ╲o─╱┃ ", "     GFBBB ", width)
		elseif step == 3 then
			lines[5], masks[5] = padding .. "╰─_ ╱│o    ", padding .. "FFF BBG    "
		elseif step == 4 then
			lines[4], masks[4] = padding .. " ╱◉ ─◡o    ", padding .. " FE GFF    "
		elseif step == 5 then
			lines[4], masks[4] = padding .. " ╱◉ ◡)o    ", padding .. " FE FBF    "
		elseif step == 6 then
			lines[7], masks[7] = pad_right("     o><o╮ ", "     FGGFB ", width)
		else
			lines[7], masks[7] = pad_right("    o╱ ╲o╮ ", "    FG GFB ", width)
		end
	elseif kind == "search" then
		-- Replace eye with a fiery star and cast golden-red rays strictly to the left.
		local chars = vim.fn.split(lines[4], "\\zs")
		local mchars = vim.fn.split(masks[4], "\\zs")
		local first_eye
		for i, c in ipairs(chars) do
			if c == "◉" then
				chars[i] = "✦"
				mchars[i] = "E"
				if not first_eye then
					first_eye = i
				end
			end
		end
		if first_eye and not reduced then
			local length = ({ 2, 4, 5, 3 })[phase + 1]
			local start = math.max(1, first_eye - length)
			chars[start] = "◂"
			mchars[start] = "E"
			for i = start + 1, first_eye - 1 do
				chars[i] = "━"
				mchars[i] = "E"
			end
		end
		lines[4] = table.concat(chars)
		masks[4] = table.concat(mchars)
	elseif kind == "cloud" then
		local clouds = {
			{ "   ╭(◡◡)╮    ", "   CCCCCC    " },
			{ "  ~(◡◡◡)~    ", "  CCCCCCC    " },
			{ "  ·(◡◡◡)~    ", "  CCCCCCC    " },
			{ "  ~(◡◡)··    ", "  CCCCCCC    " },
		}
		local c = clouds[phase + 1]
		lines[8], masks[8] = pad_right(c[1], c[2], width)
	end
	return lines, masks
end

local function build_ascii(kind, phase, reduced, direction)
	if kind == "lookout" then
		local lines, masks = {}, {}
		for i, pair in ipairs(ascii_lookout) do
			lines[i], masks[i] = pair[1], pair[2]
		end
		return lines, masks
	end
	local lines, masks = {}, {}
	for i, pair in ipairs(ascii_idle) do
		lines[i], masks[i] = pair[1], pair[2]
	end
	phase = reduced and 0 or phase % (M.phases(kind) or 4)
	if kind == "climb" or kind == "word" then
		local step = direction == 1 and (3 - phase) or phase
		local r4 = {
			{ [[ , `-\|]], [[ B FGBB]] },
			{ [[ , `-\o]], [[ B FGBF]] },
			{ [[ ` `-\o]], [[ B FGBF]] },
			{ [[ , `-\|]], [[ B FGBB]] },
		}
		local r5 = {
			{ [[ `- /|o]], [[ BB GGF]] },
			{ [[ `- /| ]], [[ BB GG ]] },
			{ [[ `-/|  ]], [[ BBGG  ]] },
			{ [[ `-_/|o]], [[ BBBGGF]] },
		}
		local r6 = {
			{ [[     /|]], [[     BB]] },
			{ [[    _/|]], [[    BBB]] },
			{ [[     \|]], [[     BB]] },
			{ [[     /|]], [[     BB]] },
		}
		lines[4], masks[4] = r4[step + 1][1], r4[step + 1][2]
		lines[5], masks[5] = r5[step + 1][1], r5[step + 1][2]
		lines[6], masks[6] = r6[step + 1][1], r6[step + 1][2]
	elseif kind == "cloud" then
		local r4 = {
			{ [[ , `-\o]], [[ B FGBF]] },
			{ [[  _`-\|]], [[  BFGBB]] },
			{ [[ , `-\|]], [[ B FGBB]] },
			{ [[ ` `-\o]], [[ B FGBF]] },
		}
		local r5 = {
			{ [[ `- /| ]], [[ BB GG ]] },
			{ [[ `-(/_o]], [[ BBGGBF]] },
			{ [[    (_o]], [[    GBF]] },
			{ [[ `-_/| ]], [[ BBBGG ]] },
		}
		lines[4], masks[4] = r4[phase + 1][1], r4[phase + 1][2]
		lines[5], masks[5] = r5[phase + 1][1], r5[phase + 1][2]
	elseif kind == "top" then
		lines[4], masks[4] = [[ , `-\o]], [[ B FGBF]]
		lines[5], masks[5] = [[ `- (| ]], [[ BB GG ]]
	elseif kind == "bottom" or kind == "land" then
		lines[5], masks[5] = [[ `-_/|o]], [[ BBBGGF]]
		lines[6], masks[6] = [[  (__/|]], [[  BGGGB]]
	end

	local width = M.width(kind, "ascii")
	local padding = string.rep(" ", width - 7)
	for row = 1, 6 do
		lines[row] = padding .. lines[row]
		masks[row] = padding .. masks[row]
	end

	local lower = ascii_staff_poses[kind] and ascii_staff_poses[kind][phase + 1]
		or ((kind == "stow" or kind == "sheathe") and phase == 0 and ascii_ready)

	if kind == "embrace" then
		lines[4], masks[4] = pad_left([[     .--\|]], [[     BFFBB]], width)
		lines[5], masks[5] = [[====o==o=||]], [[GSSFSSFGGFB]]
		lines[6], masks[6] = pad_left([[       / |]], [[       B B]], width)
	elseif lower then
		for index, pair in ipairs(lower) do
			lines[index + 3], masks[index + 3] = pad_left(pair[1], pair[2], width)
		end
	elseif kind == "stow" or kind == "sheathe" then
		local step = kind == "sheathe" and ({ 0, 3, 4 })[phase + 1] or phase
		if step == 1 then
			lines[5], masks[5] = pad_left(ascii_ready[2][1], ascii_ready[2][2], width)
			lines[6], masks[6] = pad_left(ascii_ready[3][1], ascii_ready[3][2], width)
		elseif step == 2 then
			lines[4], masks[4] = pad_left([[     \o_/|]], [[     GFBFB]], width)
		elseif step == 3 then
			lines[3], masks[3] = padding .. [[( _ \o/]], padding .. [[FFF GFG]]
		elseif step == 4 then
			lines[2], masks[2] = padding .. [[ / o-@o]], padding .. [[ F EGBF]]
		elseif step == 5 then
			lines[2], masks[2] = padding .. [[ / o @o]], padding .. [[ F E FB]]
		elseif step == 6 then
			lines[5], masks[5] = pad_left([[      o><o|]], [[      FGGFB]], width)
		else
			lines[5], masks[5] = pad_left([[     o/ \o|]], [[     FG GFB]], width)
		end
	elseif kind == "search" then
		local eye_pos = assert(lines[2]:find("o", 1, true))
		lines[2] = lines[2]:sub(1, eye_pos - 1) .. "O" .. lines[2]:sub(eye_pos + 1)
		masks[2] = masks[2]:sub(1, eye_pos - 1) .. "E" .. masks[2]:sub(eye_pos + 1)
		if not reduced then
			local length = ({ 2, 4, 7, 3 })[phase + 1]
			local start = math.max(1, eye_pos - length)
			local ray = "<" .. string.rep("-", eye_pos - start - 1)
			lines[2] = lines[2]:sub(1, start - 1) .. ray .. lines[2]:sub(eye_pos)
			masks[2] = masks[2]:sub(1, start - 1) .. string.rep("E", #ray) .. masks[2]:sub(eye_pos)
		end
	elseif kind == "cloud" then
		local clouds = {
			{ "_(_)_", "CCCCC" },
			{ "(_(_)_)", "CCCCCCC" },
			{ ".(_(_)_)", "CCCCCCCC" },
			{ "(_)_..", "CCCCCC" },
		}
		local c = clouds[phase + 1]
		lines[6], masks[6] = pad_left(c[1], c[2], width)
	end
	return lines, masks
end

function M.frame_with_masks(kind, phase, reduced, direction, style)
	if resolve_style(style) == "ascii" then
		return build_ascii(kind, phase, reduced, direction)
	end
	return build_unicode(kind, phase, reduced, direction)
end

function M.frame(kind, phase, reduced, direction, style)
	local lines = M.frame_with_masks(kind, phase, reduced, direction, style)
	return lines
end

return M
