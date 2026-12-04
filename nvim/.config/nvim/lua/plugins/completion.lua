return {
   "saghen/blink.cmp",
   version = "1.*",
   event = "InsertEnter",
   dependencies = { "abecodes/tabout.nvim" },
   opts = {
      keymap = {
         preset = "enter",
         ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
         ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
         ["<C-y>"] = { "select_and_accept", "fallback" },
      },
      completion = {
         list = { selection = { preselect = false, auto_insert = false } },
         documentation = { auto_show = true },
      },
      sources = {
         default = { "lazydev", "lsp", "path", "snippets", "buffer" },
         providers = {
            -- lazydev's require()/plugin-module completions, ranked above plain LSP ones
            lazydev = { name = "LazyDev", module = "lazydev.integrations.blink", score_offset = 100 },
         },
      },
      signature = { enabled = true },
      -- Uses the prebuilt Rust matcher for the pinned 1.* release (typo resistance + frecency).
      fuzzy = { implementation = "prefer_rust_with_warning" },
   },
}
