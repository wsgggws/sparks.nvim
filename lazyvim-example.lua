return {
	"wsgggws/sparks.nvim",
	event = "VeryLazy",
	opts = {
		preset = "power",
		position = "right-center",
		render = {
			radius = 6,
			avoid_text = true,
			avoid_selection = true,
			prefer_whitespace = true,
		},
		-- Automatic particles play only while editing. Avoidance defaults to on.
		enable_sound = false,
		wukong = { enabled = true, rest = { enabled = true, interval = 30 } },
		integrations = {
			save = { enabled = true, effect = "ripple", intensity = 1 },
			diagnostics_clear = { enabled = true, effect = "firework", intensity = 2 },
		},
	},
}
