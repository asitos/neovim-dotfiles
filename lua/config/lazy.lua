require("lazy").setup({
	{ import = "plugins.arduino" },
	{ import = "plugins.barbar" },
	{ import = "plugins.cmp" },
	{ import = "plugins.core" },
	{ import = "plugins.dashboard" },
	{ import = "plugins.flash" },
	{ import = "plugins.lazygit" },
	{ import = "plugins.lsp" },
	{ import = "plugins.lualine" },
	-- { import = "plugins.obsidian" },
	{ import = "plugins.render-markdown" },
	{ import = "plugins.oil" },
	{ import = "plugins.telescope" },
	{ import = "plugins.toggleterm" },
	{ import = "plugins.treesitter" },
	{ import = "plugins.treesj" },
	{ import = "plugins.twilight" },
	{ import = "plugins.leetcode" },
	{ import = "plugins.mermaid" },
	{ import = "plugins.marks" },
	{ import = "plugins.whisk" },

	{
		"catppuccin/nvim",
		name = "catppuccin",
		priority = 1000,
		opts = {
			transparent_background = true,
		},
		config = function(_, opts)
			require("catppuccin").setup(opts)
			vim.g.transparent_background = true
			local ok = pcall(vim.cmd.colorscheme, "jalpari")
			if not ok then
				vim.cmd.colorscheme("catppuccin")
			end
		end,
	},
})
