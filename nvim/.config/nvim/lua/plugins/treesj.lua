return {
   "Wansmer/treesj",
   dependencies = { "nvim-treesitter/nvim-treesitter" },
   keys = {
      { "<leader>cm", "<cmd>TSJToggle<cr>", desc = "Toggle split/join" },
      { "<leader>cj", "<cmd>TSJJoin<cr>", desc = "Join code block" },
      { "<leader>cJ", "<cmd>TSJSplit<cr>", desc = "Split code block" },
   },
   opts = {
      use_default_keymaps = false,
      max_join_length = 120,
   },
}
