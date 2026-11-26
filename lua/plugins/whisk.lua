return {
	"josstei/whisk.nvim",
	event = "VeryLazy",
	init = function()
		vim.g.whisk_auto_setup = 0
	end,
	opts = {
		cursor = {
			duration = 150,
			easing = "ease-out",
			enabled = true,
		},
		scroll = {
			duration = 200,
			easing = "ease-in-out",
			enabled = true,
		},
		keymaps = {
			cursor = true,
			scroll = true,
		},
	},
}
