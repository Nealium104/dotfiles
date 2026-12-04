return {
   "mrjones2014/smart-splits.nvim",
   -- Multiplexer integrations (tmux, Zellij, WezTerm) need startup detection;
   -- the plugin itself is tiny and loads in <1ms.
   lazy = false,
   opts = {},
   keys = {
      -- Move between Neovim splits and tmux/Zellij/WezTerm panes
      { "<C-h>", function() require("smart-splits").move_cursor_left() end, desc = "Window/pane left" },
      { "<C-j>", function() require("smart-splits").move_cursor_down() end, desc = "Window/pane down" },
      { "<C-k>", function() require("smart-splits").move_cursor_up() end, desc = "Window/pane up" },
      { "<C-l>", function() require("smart-splits").move_cursor_right() end, desc = "Window/pane right" },
      { "<C-\\>", function() require("smart-splits").move_cursor_previous() end, desc = "Previous window/pane" },
      -- Resize splits (Ctrl+Arrows avoids Zellij's Alt+hjkl pane bindings)
      { "<C-Left>", function() require("smart-splits").resize_left() end, desc = "Resize split left" },
      { "<C-Down>", function() require("smart-splits").resize_down() end, desc = "Resize split down" },
      { "<C-Up>", function() require("smart-splits").resize_up() end, desc = "Resize split up" },
      { "<C-Right>", function() require("smart-splits").resize_right() end, desc = "Resize split right" },
   },
}
