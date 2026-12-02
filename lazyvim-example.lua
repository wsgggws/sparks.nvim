return {
	"wsgggws/sparks.nvim",
	event = "VeryLazy",
	opts = {
		preset = "power",
		position = "right-center",
		render = {
			radius = 6,
		},
		-- Edit feedback, phrase scenes and the companion are enabled by default.
		-- Disable individually with feedback.enabled=false, phrases={}, or companion.enabled=false.
		enable_sound = false,
		integrations = {
			save = { enabled = true, effect = "ripple", intensity = 1 },
			diagnostics_clear = { enabled = true, effect = "firework", intensity = 2 },
		},
	},
}
