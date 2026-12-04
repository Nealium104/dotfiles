return {
   "sphamba/smear-cursor.nvim",
   event = "VeryLazy",
   keys = {
      { "<leader>us", "<cmd>SmearCursorToggle<cr>", desc = "Toggle smear cursor" },
   },
   opts = {
      legacy_computing_symbols_support = true,
      stiffness = 0.9,
      trailing_stiffness = 0.2, -- 0.5
      distance_stop_animating = 0.5, -- 0.1
      damping = 0.95,
      smear_to_cmd = false,
      control_buffer_space = true,
      particles_enabled = true,
      never_draw_over_target = true,
      particles_max_num = 300,
      particles_per_second = 300,
      particle_spread = 0.75,
      min_distance_emit_particles = 3,
   },
}
