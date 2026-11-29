return {
   {
      "mfussenegger/nvim-dap",
      dependencies = {
         -- UI panels
         { "rcarriga/nvim-dap-ui", dependencies = { "nvim-neotest/nvim-nio" } },
         -- Inline text showing variable values next to your code
         "theHamsta/nvim-dap-virtual-text",
         -- Installs debug adapter binary (vscode-php-debug)
         { "jay-babu/mason-nvim-dap.nvim", dependencies = { "mason-org/mason.nvim" } },
      },
      -- Loads on the first debug key instead of at startup: mason-nvim-dap's
      -- adapter mappings alone took ~500ms of a ~570ms startup.
      keys = {
         -- Everything is under <leader>d…; function keys are kept as extras for
         -- keyboards that have them.
         { "<F5>", function() require("dap").continue() end, desc = "DAP: Continue / Start" },
         { "<F10>", function() require("dap").step_over() end, desc = "DAP: Step Over" },
         { "<F11>", function() require("dap").step_into() end, desc = "DAP: Step Into" },
         { "<F12>", function() require("dap").step_out() end, desc = "DAP: Step Out" },
         { "<leader>dn", function() require("dap").step_over() end, desc = "Step over (next line)" },
         { "<leader>di", function() require("dap").step_into() end, desc = "Step into" },
         { "<leader>do", function() require("dap").step_out() end, desc = "Step out" },
         { "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "Toggle breakpoint" },
         {
            "<leader>dB",
            function() require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: ")) end,
            desc = "Conditional breakpoint",
         },
         { "<leader>dc", function() require("dap").continue() end, desc = "Continue / Start" },
         { "<leader>dt", function() require("dap").terminate() end, desc = "Terminate session" },
         { "<leader>dr", function() require("dap").repl.open() end, desc = "Open REPL" },
         { "<leader>du", function() require("dapui").toggle() end, desc = "Toggle DAP UI" },
      },
      config = function()
         local dap = require("dap")
         local dapui = require("dapui")

         require("mason-nvim-dap").setup({
            ensure_installed = { "php", "js" },
            automatic_installation = true,
            handlers = {},
         })

         -- Tell DAP how to start a PHP debug session.
         dap.configurations.php = {
            {
               type = "php",
               request = "launch",
               name = "Listen for Xdebug",
               -- Xdebug 3 connects to 9003
               port = 9003,
               -- For Docker/VM/remote host, map the path the server sees to local checkout
               -- pathMappings = { ["/var/www/html"] = "${workspaceFolder}" },
            },
         }

         -- JavaScript/TypeScript via vscode-js-debug (mason: js-debug-adapter).
         -- mason-nvim-dap has no handler for it, so the adapter is defined here.
         dap.adapters["pwa-node"] = {
            type = "server",
            host = "localhost",
            port = "${port}",
            executable = {
               command = vim.fn.stdpath("data") .. "/mason/bin/js-debug-adapter",
               args = { "${port}" },
            },
         }

         -- Runs the current test file with the project's vitest or jest, or
         -- else Node's built-in runner (node:test); an optional name narrows
         -- it to tests whose name contains that text.
         -- The current file if it is a test (foo.test.js, foo.spec.ts, ...);
         -- otherwise asks, offering the test named after the current file.
         local function test_file(root)
            local file = vim.fn.expand("%:p")
            if file:match("%.test%.[cm]?[jt]sx?$") or file:match("%.spec%.[cm]?[jt]sx?$") then return file end
            local base = vim.fn.expand("%:t:r")
            local guess = ""
            local skip = function(dir) return dir ~= "node_modules" and not dir:match("^%.") end
            for rel, kind in vim.fs.dir(root, { depth = 8, skip = skip }) do
               local name = vim.fs.basename(rel)
               if kind == "file" and (name:find(base .. ".test.", 1, true) == 1 or name:find(base .. ".spec.", 1, true) == 1) then
                  guess = rel
                  break
               end
            end
            local answer = vim.fn.input("Test file: ", guess, "file")
            if answer == "" then error("no test file given") end
            return vim.fs.abspath(answer:sub(1, 1) == "/" and answer or vim.fs.joinpath(root, answer))
         end

         local function test_args()
            local root = vim.fn.getcwd()
            local file = test_file(root)
            local name = vim.fn.input("Test name (empty = whole file): ")
            local args
            if vim.uv.fs_stat(root .. "/node_modules/vitest/vitest.mjs") then
               args = { root .. "/node_modules/vitest/vitest.mjs", "run", file, "--no-file-parallelism" }
               if name ~= "" then vim.list_extend(args, { "-t", name }) end
            elseif vim.uv.fs_stat(root .. "/node_modules/jest/bin/jest.js") then
               args = { root .. "/node_modules/jest/bin/jest.js", "--runInBand", file }
               if name ~= "" then vim.list_extend(args, { "-t", name }) end
            else
               -- node:test runs a test file's tests when node runs the file itself
               args = { file }
               if name ~= "" then
                  -- the pattern is a regex: escape it so the name matches literally
                  local pattern = name:gsub("[%.%*%+%?%^%$%{%}%(%)%|%[%]\\/]", "\\%0")
                  table.insert(args, 1, "--test-name-pattern=" .. pattern)
               end
            end
            return args
         end

         local js_configs = {
            {
               type = "pwa-node",
               request = "launch",
               name = "Debug a test (vitest/jest/node:test)",
               runtimeArgs = test_args,
               cwd = "${workspaceFolder}",
               autoAttachChildProcesses = true, -- test workers run in child processes
               smartStep = true,
               skipFiles = { "<node_internals>/**", "**/node_modules/**" },
               console = "integratedTerminal",
            },
            {
               type = "pwa-node",
               request = "launch",
               name = "Run current file with node",
               program = "${file}",
               cwd = "${workspaceFolder}",
               skipFiles = { "<node_internals>/**" },
               console = "integratedTerminal",
            },
            {
               type = "pwa-node",
               request = "attach",
               name = "Attach to node --inspect process",
               processId = require("dap.utils").pick_process,
               cwd = "${workspaceFolder}",
               skipFiles = { "<node_internals>/**" },
            },
         }
         for _, ft in ipairs({ "javascript", "javascriptreact", "typescript", "typescriptreact" }) do
            dap.configurations[ft] = js_configs
         end

         dapui.setup()
         require("nvim-dap-virtual-text").setup()

         -- Open the UI automatically when a session starts, close it when it ends.
         dap.listeners.before.attach.dapui_config = function() dapui.open() end
         dap.listeners.before.launch.dapui_config = function() dapui.open() end
         dap.listeners.before.event_terminated.dapui_config = function() dapui.close() end
         dap.listeners.before.event_exited.dapui_config = function() dapui.close() end

         -- A clearer breakpoint marker in the sign column.
         vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError", numhl = "" })
      end,
   },
}
