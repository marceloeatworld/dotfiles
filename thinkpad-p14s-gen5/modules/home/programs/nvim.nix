# Neovim configuration - Beginner-friendly LazyVim-style setup
# Optimized for polyglot development with intelligent auto-completion
{ pkgs, config, ... }:

let
  # $EDITOR for shells and tools running inside a Neovim terminal. The file
  # opens in the surrounding Neovim (flatten.nvim) and the caller (sops,
  # Claude Code Ctrl+G, ...) waits until that buffer is closed.
  nvimWait = pkgs.writeShellScript "nvim-wait" ''
    exec ${config.programs.neovim.finalPackage}/bin/nvim --cmd "let g:flatten_wait=1" "$@"
  '';
in
{
  # vim.loader caches compiled Lua keyed by file path and validated by mtime
  # and size. Plugins sit behind the stable ~/.local/share/nvim/site/pack/hm
  # path, every store file has mtime 1, and a new store hash keeps the size,
  # so a plugin that embeds a store path (copilot.lua and its language
  # server) kept running the previous generation's path after an update.
  home.activation.resetNvimLuaCache = config.lib.dag.entryAfter [ "writeBoundary" ] ''
    $DRY_RUN_CMD rm -rf "$HOME/.cache/nvim/luac"
  '';

  programs.neovim = {
    enable = true;
    package = pkgs.neovim-unwrapped;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    vimdiffAlias = true;
    withPython3 = true;
    withRuby = true;

    plugins = with pkgs.vimPlugins; [
      # ══════════════════════════════════════════════════════════════════
      # CORE & UI
      # ══════════════════════════════════════════════════════════════════
      plenary-nvim                 # Lua utilities (required by many plugins)
      lualine-nvim                 # Status line

      # Colorscheme
      monokai-pro-nvim
      catppuccin-nvim
      tokyonight-nvim
      nord-nvim

      # Dashboard - Welcome screen with shortcuts
      alpha-nvim

      # UI Components
      noice-nvim                   # Beautiful command line & messages
      nui-nvim                     # UI component library
      nvim-notify                  # Notification manager
      dressing-nvim                # Better UI for inputs/selects
      nvim-web-devicons            # File icons

      # Status line & Buffer line
      bufferline-nvim              # Buffer tabs at top
      indent-blankline-nvim        # Indent guides

      # Help & Navigation
      which-key-nvim               # Keybinding popup (shows available keys)

      # ══════════════════════════════════════════════════════════════════
      # FILE NAVIGATION
      # ══════════════════════════════════════════════════════════════════
      neo-tree-nvim                # File explorer sidebar
      telescope-nvim               # Fuzzy finder (files, grep, etc.)
      telescope-fzf-native-nvim    # Faster telescope search
      oil-nvim                     # Edit filesystem like a buffer
      flash-nvim                   # Jump anywhere in 2-3 keystrokes
      harpoon2                     # Quick marks for favorite files
      aerial-nvim                  # Code outline panel (right sidebar, VSCode-like)

      # ══════════════════════════════════════════════════════════════════
      # GIT INTEGRATION
      # ══════════════════════════════════════════════════════════════════
      gitsigns-nvim                # Git signs in gutter (+/-/~)
      lazygit-nvim                 # LazyGit integration
      vim-fugitive                 # Git commands
      diffview-nvim                # Beautiful git diff viewer
      neogit                       # Magit-like git interface

      # ══════════════════════════════════════════════════════════════════
      # LSP & COMPLETION (Intelligent Auto-completion)
      # ══════════════════════════════════════════════════════════════════
      nvim-lspconfig               # LSP configurations
      lsp_signature-nvim           # Function signature help while typing
      trouble-nvim                 # Diagnostics list

      # Completion engine
      nvim-cmp                     # Main completion engine
      cmp-nvim-lsp                 # LSP completion source
      cmp-nvim-lsp-signature-help  # Signature help in completion
      cmp-buffer                   # Buffer words completion
      cmp-path                     # File path completion
      cmp-cmdline                  # Command line completion
      cmp_luasnip                  # Snippet completion
      lspkind-nvim                 # VSCode-like icons in completion

      # Snippets
      luasnip                      # Snippet engine
      friendly-snippets            # Collection of useful snippets

      # Formatting & Linting
      conform-nvim                 # Format runner (format on save)
      nvim-lint                    # Linter runner

      # ══════════════════════════════════════════════════════════════════
      # TREESITTER (Syntax Highlighting & Code Understanding)
      # ══════════════════════════════════════════════════════════════════
      nvim-treesitter.withAllGrammars
      nvim-treesitter-context      # Shows current function/class at top

      # ══════════════════════════════════════════════════════════════════
      # CODE INTELLIGENCE
      # ══════════════════════════════════════════════════════════════════
      nvim-autopairs               # Auto close brackets (){}[]
      comment-nvim                 # Smart commenting (gc)
      nvim-surround                # Surround text objects
      todo-comments-nvim           # Highlight TODO/FIXME/etc.
      vim-repeat                   # Repeat plugin commands with .
      vim-illuminate               # Highlight word under cursor
      nvim-hlslens                 # Better search highlighting with count

      # Code folding
      nvim-ufo                     # Modern code folding
      promise-async                # Required by nvim-ufo

      # ══════════════════════════════════════════════════════════════════
      # AI ASSISTANCE
      # ══════════════════════════════════════════════════════════════════
      copilot-lua                  # GitHub Copilot
      codecompanion-nvim           # AI chat & inline (local LLM via llama-cpp)
      claudecode-nvim              # Claude Code IDE integration (runs claude-crew)

      # ══════════════════════════════════════════════════════════════════
      # GITHUB INTEGRATION
      # ══════════════════════════════════════════════════════════════════
      octo-nvim                    # GitHub PRs, issues, reviews in Neovim

      # ══════════════════════════════════════════════════════════════════
      # UTILITIES
      # ══════════════════════════════════════════════════════════════════
      toggleterm-nvim              # Better terminal integration
      flatten-nvim                 # `nvim file` in a terminal opens here, not nested
      persistence-nvim             # Session persistence
      nvim-spectre                 # Search and replace across files
      nvim-colorizer-lua           # Show colors inline (#ff0000)
      nvim-bqf                     # Better quickfix window
      nvim-scrollbar               # Scrollbar with diagnostics
      markdown-preview-nvim        # Markdown preview

      # Mini.nvim suite
      mini-nvim                    # Swiss army knife of small plugins
    ];

    extraPackages = with pkgs; [
      # NOTE: nil, pyright, clang-tools, typescript-language-server, gcc
      # are provided globally via development.nix home.packages

      # ══════════════════════════════════════════════════════════════════
      # LSP SERVERS (nvim-specific)
      # ══════════════════════════════════════════════════════════════════
      lua-language-server
      ruff                         # Fast Python linter/formatter
      rust-analyzer
      vscode-langservers-extracted  # HTML/CSS/JSON
      bash-language-server
      gopls
      yaml-language-server
      marksman                     # Markdown

      # ══════════════════════════════════════════════════════════════════
      # FORMATTERS
      # ══════════════════════════════════════════════════════════════════
      nixpkgs-fmt
      alejandra
      stylua
      black
      isort
      prettierd
      shfmt
      rustfmt

      # ══════════════════════════════════════════════════════════════════
      # LINTERS
      # ══════════════════════════════════════════════════════════════════
      statix
      deadnix
      shellcheck
      eslint_d

      # ══════════════════════════════════════════════════════════════════
      # TOOLS
      # ══════════════════════════════════════════════════════════════════
      nodejs-slim_22               # Required by Copilot; keep npm/npx out of PATH
      tree-sitter                  # Treesitter CLI
      curl                         # Required by codecompanion
      gh                           # Required by octo.nvim
    ];

    initLua = ''
      -- ════════════════════════════════════════════════════════════════════
      -- LEADER KEY (must be set before plugins read it)
      -- ════════════════════════════════════════════════════════════════════
      vim.g.mapleader = " "
      vim.g.maplocalleader = "\\"
      vim.g.loaded_netrw = 1
      vim.g.loaded_netrwPlugin = 1

      if vim.loader then
        vim.loader.enable()
      end

      -- Runs first: a Neovim started from a terminal of this Neovim hands its
      -- files to this instance and quits instead of nesting. Headless runs
      -- (scripts, checks) stay separate processes.
      require("flatten").setup({
        window = { open = "alternate" },
        hooks = {
          should_nest = function()
            return vim.tbl_contains(vim.v.argv, "--headless")
          end,
        },
      })
      vim.env.EDITOR = "${nvimWait}"
      vim.env.VISUAL = "${nvimWait}"

      -- ════════════════════════════════════════════════════════════════════
      -- VIM OPTIONS
      -- ════════════════════════════════════════════════════════════════════
      local opt = vim.opt

      -- Line numbers
      opt.number = true              -- Show line numbers
      opt.relativenumber = true      -- Relative line numbers (easier jumps)

      -- Tabs & Indentation
      opt.tabstop = 2                -- 2 spaces for tab
      opt.shiftwidth = 2             -- 2 spaces for indent
      opt.expandtab = true           -- Use spaces instead of tabs
      opt.smartindent = true         -- Auto indent new lines
      opt.breakindent = true         -- Wrapped lines keep indentation

      -- Search
      opt.ignorecase = true          -- Ignore case when searching
      opt.smartcase = true           -- Unless uppercase is used
      opt.hlsearch = true            -- Highlight search results
      opt.inccommand = "split"       -- Preview substitutions

      -- Appearance
      opt.termguicolors = true       -- True color support
      opt.cursorline = true          -- Highlight current line
      opt.signcolumn = "yes"         -- Always show sign column
      opt.colorcolumn = "100"        -- Show column guide at 100 chars
      opt.pumheight = 12             -- Keep completion menu compact
      opt.shortmess:append({ W = true, I = true, c = true, C = true })

      -- Behavior
      opt.mouse = "a"                -- Enable mouse support
      opt.clipboard = "unnamedplus"  -- Use system clipboard
      opt.wrap = false               -- Don't wrap lines
      opt.confirm = true             -- Ask before closing unsaved buffers
      opt.completeopt = { "menu", "menuone", "noselect" }
      opt.scrolloff = 8              -- Keep 8 lines above/below cursor
      opt.sidescrolloff = 8          -- Keep 8 columns left/right of cursor
      opt.splitright = true          -- Open vertical splits to the right
      opt.splitbelow = true          -- Open horizontal splits below

      -- Performance
      opt.updatetime = 150           -- Faster completion
      opt.timeoutlen = 350           -- Time to wait for mapping (for which-key)
      opt.redrawtime = 10000
      opt.maxmempattern = 20000

      -- Persistence
      opt.undofile = true            -- Persistent undo
      opt.swapfile = false           -- No swap files
      opt.backup = false
      opt.writebackup = false
      opt.undolevels = 10000
      opt.sessionoptions = { "buffers", "curdir", "folds", "help", "tabpages", "winsize", "localoptions" }

      -- Folding (with nvim-ufo)
      opt.foldcolumn = "1"
      opt.foldlevel = 99
      opt.foldlevelstart = 99
      opt.foldenable = true

      -- Disable deprecation warnings
      vim.g.deprecation_warnings = false

      -- Big files: avoid expensive diagnostics, folding and undo churn.
      local bigfile_group = vim.api.nvim_create_augroup("BigFile", { clear = true })
      vim.api.nvim_create_autocmd("BufReadPre", {
        group = bigfile_group,
        callback = function(args)
          local uv = vim.uv or vim.loop
          local ok, stat = pcall(uv.fs_stat, args.file)
          if ok and stat and stat.size > 1024 * 1024 then
            vim.b[args.buf].bigfile = true
            vim.opt_local.swapfile = false
            vim.opt_local.undofile = false
            vim.opt_local.foldmethod = "manual"
            vim.opt_local.spell = false
            vim.schedule(function()
              pcall(vim.diagnostic.enable, false, { bufnr = args.buf })
            end)
          end
        end,
      })

      vim.api.nvim_create_autocmd("LspAttach", {
        group = bigfile_group,
        callback = function(args)
          if vim.b[args.buf].bigfile and args.data and args.data.client_id then
            pcall(vim.lsp.buf_detach_client, args.buf, args.data.client_id)
          end
        end,
      })

      local general_group = vim.api.nvim_create_augroup("GeneralUX", { clear = true })

      vim.api.nvim_create_autocmd("TextYankPost", {
        group = general_group,
        callback = function()
          vim.highlight.on_yank({ higroup = "IncSearch", timeout = 200 })
        end,
      })

      -- Reload buffers changed on disk (Claude Code, git, formatters).
      -- autoread only reacts when something runs :checktime.
      vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold", "TermLeave", "TermClose" }, {
        group = general_group,
        callback = function()
          if vim.fn.mode() ~= "c" and vim.fn.getcmdwintype() == "" then
            vim.cmd("checktime")
          end
        end,
      })

      -- Terminals: no editor gutters, and typing works as soon as the window
      -- is entered. Ctrl+Space leaves terminal mode to scroll or yank.
      vim.api.nvim_create_autocmd("TermOpen", {
        group = general_group,
        callback = function(args)
          if vim.api.nvim_get_current_buf() ~= args.buf then
            return
          end
          vim.opt_local.number = false
          vim.opt_local.relativenumber = false
          vim.opt_local.signcolumn = "no"
          vim.opt_local.foldcolumn = "0"
          vim.opt_local.colorcolumn = ""
        end,
      })
      vim.api.nvim_create_autocmd({ "TermOpen", "BufEnter" }, {
        group = general_group,
        pattern = "term://*",
        callback = function(args)
          if vim.api.nvim_get_current_buf() == args.buf and vim.bo[args.buf].buftype == "terminal" then
            vim.cmd("startinsert")
          end
        end,
      })

      vim.api.nvim_create_autocmd("BufReadPost", {
        group = general_group,
        callback = function()
          local mark = vim.api.nvim_buf_get_mark(0, '"')
          local line_count = vim.api.nvim_buf_line_count(0)
          if mark[1] > 0 and mark[1] <= line_count then
            pcall(vim.api.nvim_win_set_cursor, 0, mark)
          end
        end,
      })

      vim.api.nvim_create_autocmd("BufWritePre", {
        group = general_group,
        callback = function(args)
          if args.match:match("^%w+://") then
            return
          end

          local dir = vim.fn.fnamemodify(args.match, ":p:h")
          if dir ~= "" and vim.fn.isdirectory(dir) == 0 then
            vim.fn.mkdir(dir, "p")
          end
        end,
      })

      vim.api.nvim_create_autocmd("FileType", {
        group = general_group,
        pattern = { "help", "man", "qf", "lspinfo", "notify", "checkhealth" },
        callback = function(args)
          vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = args.buf, silent = true, desc = "Close window" })
        end,
      })

      vim.api.nvim_create_autocmd("FileType", {
        group = general_group,
        pattern = { "gitcommit", "markdown", "text" },
        callback = function()
          vim.opt_local.wrap = true
          vim.opt_local.linebreak = true
          vim.opt_local.spell = true
        end,
      })

      -- ════════════════════════════════════════════════════════════════════
      -- COLORSCHEME
      -- ════════════════════════════════════════════════════════════════════
      local nvim_scheme = "${config.theme.appearance.nvimColorscheme}"
      local nvim_flavor = "${config.theme.appearance.nvimFlavor}"

      if nvim_scheme == "catppuccin" then
        require("catppuccin").setup({
          flavour = nvim_flavor ~= "" and nvim_flavor or "mocha",
          transparent_background = false,
          integrations = {
            gitsigns = true,
            neotree = true,
            notify = true,
            telescope = true,
            treesitter = true,
            which_key = true,
          },
        })
        vim.cmd([[colorscheme catppuccin]])
      elseif nvim_scheme == "tokyonight" then
        require("tokyonight").setup({
          style = nvim_flavor ~= "" and nvim_flavor or "night",
          transparent = false,
          terminal_colors = true,
          styles = {
            comments = { italic = true },
            keywords = { italic = false },
          },
        })
        vim.cmd([[colorscheme tokyonight]])
      elseif nvim_scheme == "nord" then
        vim.g.nord_contrast = true
        vim.g.nord_borders = true
        vim.g.nord_disable_background = false
        vim.g.nord_italic = false
        vim.cmd([[colorscheme nord]])
      else
        require("monokai-pro").setup({
          filter = nvim_flavor ~= "" and nvim_flavor or "ristretto",
          transparent_background = false,
          devicons = true,
          styles = {
            comment = { italic = true },
            keyword = { italic = false },
          },
          background_clear = { "toggleterm", "telescope", "which-key", "neo-tree" },
        })
        vim.cmd([[colorscheme monokai-pro]])
      end

      -- ════════════════════════════════════════════════════════════════════
      -- ALPHA (Dashboard)
      -- ════════════════════════════════════════════════════════════════════
      local alpha_ok, alpha = pcall(require, "alpha")
      if alpha_ok then
        local dashboard = require("alpha.themes.dashboard")

        dashboard.section.header.val = {
          [[                                                                            ]],
          [[  ██████╗██╗   ██╗████████╗███████╗██████╗  █████╗ ████████╗ █████╗         ]],
          [[ ██╔════╝██║   ██║╚══██╔══╝██╔════╝██╔══██╗██╔══██╗╚══██╔══╝██╔══██╗        ]],
          [[ ██║     ██║   ██║   ██║   █████╗  ██║  ██║███████║   ██║   ███████║        ]],
          [[ ██║     ██║   ██║   ██║   ██╔══╝  ██║  ██║██╔══██║   ██║   ██╔══██║        ]],
          [[ ╚██████╗╚██████╔╝   ██║   ███████╗██████╔╝██║  ██║   ██║   ██║  ██║        ]],
          [[  ╚═════╝ ╚═════╝    ╚═╝   ╚══════╝╚═════╝ ╚═╝  ╚═╝   ╚═╝   ╚═╝  ╚═╝        ]],
          [[                                                                            ]],
        }

        dashboard.section.buttons.val = {
          dashboard.button("f", "  Find file", ":Telescope find_files <CR>"),
          dashboard.button("r", "  Recent files", ":Telescope oldfiles <CR>"),
          dashboard.button("g", "  Find text", ":Telescope live_grep <CR>"),
          dashboard.button("e", "  File explorer", ":Neotree toggle <CR>"),
          dashboard.button("c", "  Configuration", ":e ~/dotfiles/thinkpad-p14s-gen5/modules/home/programs/nvim.nix <CR>"),
          dashboard.button("s", "  Restore session", ":lua require('persistence').load() <CR>"),
          dashboard.button("q", "  Quit", ":qa <CR>"),
        }

        dashboard.section.footer.val = {
          "",
          "  Quick tips: <Space> = Leader | <Space>? = Show all keybinds",
          "  <Space>e = Explorer | <Space>ff = Find file | <Space>fg = Search",
        }

        alpha.setup(dashboard.config)
      end

      -- ════════════════════════════════════════════════════════════════════
      -- LUALINE (Status Line)
      -- ════════════════════════════════════════════════════════════════════
      require('lualine').setup({
        options = {
          theme = 'auto',
          icons_enabled = true,
          component_separators = { left = "", right = ""},
          section_separators = { left = "", right = ""},
          globalstatus = true,
        },
        sections = {
          lualine_a = { 'mode' },
          lualine_b = { 'branch', 'diff', 'diagnostics' },
          lualine_c = { { 'filename', path = 1 } },
          lualine_x = {
            { -- Show active LSP
              function()
                local clients = vim.lsp.get_clients({ bufnr = 0 })
                if #clients > 0 then
                  return " " .. clients[1].name
                end
                return ""
              end,
            },
            'encoding',
            'filetype',
          },
          lualine_y = { 'progress' },
          lualine_z = { 'location' },
        },
      })

      -- ════════════════════════════════════════════════════════════════════
      -- BUFFERLINE (Buffer Tabs)
      -- ════════════════════════════════════════════════════════════════════
      require("bufferline").setup({
        options = {
          mode = "buffers",
          numbers = "ordinal",
          diagnostics = "nvim_lsp",
          diagnostics_indicator = function(count, level)
            local icon = level:match("error") and " " or " "
            return " " .. icon .. count
          end,
          show_buffer_close_icons = true,
          show_close_icon = false,
          separator_style = "thin",
          offsets = {
            { filetype = "neo-tree", text = "File Explorer", text_align = "center" },
          },
        },
      })

      -- ════════════════════════════════════════════════════════════════════
      -- WHICH-KEY (Keybinding Help)
      -- ════════════════════════════════════════════════════════════════════
      local wk = require("which-key")
      wk.setup({
        preset = "modern",
        delay = 300,  -- Show popup after 300ms
        icons = {
          breadcrumb = "»",
          separator = "➜",
          group = "+",
        },
      })

      -- ════════════════════════════════════════════════════════════════════
      -- NEO-TREE (File Explorer)
      -- ════════════════════════════════════════════════════════════════════
      require("neo-tree").setup({
        close_if_last_window = true,
        popup_border_style = "rounded",
        filesystem = {
          follow_current_file = { enabled = true },
          hijack_netrw_behavior = "open_current",
          use_libuv_file_watcher = true,
          filtered_items = {
            visible = true,
            hide_dotfiles = false,
            hide_gitignored = false,
          },
        },
        window = {
          width = 35,
          mappings = {
            ["<space>"] = "none",  -- Don't conflict with leader
          },
        },
      })

      -- ════════════════════════════════════════════════════════════════════
      -- TELESCOPE (Fuzzy Finder)
      -- ════════════════════════════════════════════════════════════════════
      local telescope = require('telescope')
      local actions = require('telescope.actions')

      telescope.setup({
        defaults = {
          prompt_prefix = "   ",
          selection_caret = " ",
          path_display = { "truncate" },
          file_ignore_patterns = { "node_modules", ".git/", "dist/", "build/", "__pycache__" },
          vimgrep_arguments = {
            "rg",
            "--color=never",
            "--no-heading",
            "--with-filename",
            "--line-number",
            "--column",
            "--smart-case",
            "--hidden",
            "--glob", "!**/.git/*",
            "--glob", "!**/node_modules/*",
            "--glob", "!**/dist/*",
            "--glob", "!**/build/*",
            "--glob", "!**/.direnv/*",
          },
          mappings = {
            i = {
              ["<C-j>"] = actions.move_selection_next,
              ["<C-k>"] = actions.move_selection_previous,
              ["<Esc>"] = actions.close,
            },
          },
          layout_config = {
            horizontal = { preview_width = 0.5 },
          },
        },
        pickers = {
          find_files = {
            hidden = true,
            find_command = {
              "rg",
              "--files",
              "--hidden",
              "--glob", "!**/.git/*",
              "--glob", "!**/node_modules/*",
              "--glob", "!**/dist/*",
              "--glob", "!**/build/*",
              "--glob", "!**/.direnv/*",
            },
          },
        },
      })
      telescope.load_extension('fzf')

      -- ════════════════════════════════════════════════════════════════════
      -- LSP CONFIGURATION (Neovim 0.11+ native API)
      -- ════════════════════════════════════════════════════════════════════
      local capabilities = require('cmp_nvim_lsp').default_capabilities()

      -- Diagnostic configuration
      vim.diagnostic.config({
        virtual_text = {
          prefix = "●",
          spacing = 4,
        },
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = " ",
            [vim.diagnostic.severity.WARN] = " ",
            [vim.diagnostic.severity.HINT] = "󰌵 ",
            [vim.diagnostic.severity.INFO] = " ",
          },
        },
        underline = true,
        update_in_insert = false,
        severity_sort = true,
        float = {
          border = "rounded",
          source = "always",
        },
      })

      -- LSP servers configuration using vim.lsp.config (Neovim 0.11+)
      local servers = {
        nil_ls = {},  -- Nix
        lua_ls = {
          settings = {
            Lua = {
              runtime = { version = 'LuaJIT' },
              diagnostics = { globals = { 'vim' } },
              workspace = { library = vim.api.nvim_get_runtime_file("", true) },
              telemetry = { enable = false },
            },
          },
        },
        pyright = {},
        rust_analyzer = {
          settings = {
            ["rust-analyzer"] = {
              checkOnSave = { command = "clippy" },
            },
          },
        },
        gopls = {},
        clangd = {},
        yamlls = {},
        marksman = {},
        html = {},
        cssls = {},
        jsonls = {},
        bashls = {},
      }

      -- TypeScript is opt-in here. VS Code is the default TypeScript owner;
      -- otherwise each Neovim terminal can spawn its own tsserver per repo.
      if vim.env.NVIM_ENABLE_TS_LSP == "1" then
        servers.ts_ls = {}
      end

      -- Configure each LSP server using the new native API
      for server, config in pairs(servers) do
        config.capabilities = capabilities
        vim.lsp.config[server] = config
      end

      -- Enable all configured servers
      vim.lsp.enable(vim.tbl_keys(servers))

      -- LSP Signature (show function params while typing)
      require("lsp_signature").setup({
        bind = true,
        hint_enable = true,
        hint_prefix = "󰏪 ",
        handler_opts = { border = "rounded" },
        floating_window = true,
        floating_window_above_cur_line = true,
      })

      -- ════════════════════════════════════════════════════════════════════
      -- NVIM-CMP (Auto-completion)
      -- ════════════════════════════════════════════════════════════════════
      local cmp = require('cmp')
      local luasnip = require('luasnip')
      local lspkind = require('lspkind')

      -- Load snippets
      require("luasnip.loaders.from_vscode").lazy_load()

      cmp.setup({
        snippet = {
          expand = function(args)
            luasnip.lsp_expand(args.body)
          end,
        },
        window = {
          completion = cmp.config.window.bordered(),
          documentation = cmp.config.window.bordered(),
        },
        formatting = {
          format = lspkind.cmp_format({
            mode = 'symbol_text',
            maxwidth = 50,
            ellipsis_char = '...',
            symbol_map = { CodeCompanion = "󱚣" },
            before = function(entry, vim_item)
              vim_item.menu = ({
                nvim_lsp = "[LSP]",
                luasnip = "[Snippet]",
                codecompanion = "[LLM]",
                buffer = "[Buffer]",
                path = "[Path]",
              })[entry.source.name]
              return vim_item
            end,
          }),
        },
        mapping = cmp.mapping.preset.insert({
          -- Navigation
          ['<C-b>'] = cmp.mapping.scroll_docs(-4),
          ['<C-f>'] = cmp.mapping.scroll_docs(4),
          ['<C-j>'] = cmp.mapping.select_next_item(),
          ['<C-k>'] = cmp.mapping.select_prev_item(),

          -- Trigger & Confirm
          ['<C-Space>'] = cmp.mapping.complete(),
          ['<C-e>'] = cmp.mapping.abort(),
          ['<CR>'] = cmp.mapping.confirm({ select = true }),

          -- Tab completion
          ['<Tab>'] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_next_item()
            elseif luasnip.expand_or_jumpable() then
              luasnip.expand_or_jump()
            else
              fallback()
            end
          end, { 'i', 's' }),
          ['<S-Tab>'] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_prev_item()
            elseif luasnip.jumpable(-1) then
              luasnip.jump(-1)
            else
              fallback()
            end
          end, { 'i', 's' }),

          -- Escape handling
          ['<Esc>'] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.close()
            end
            fallback()
          end, { 'i', 's' }),
        }),
        sources = cmp.config.sources({
          { name = 'nvim_lsp', priority = 1000 },
          { name = 'codecompanion', priority = 850 },
          { name = 'luasnip', priority = 750 },
          { name = 'nvim_lsp_signature_help', priority = 700 },
          { name = 'buffer', priority = 500, keyword_length = 3 },
          { name = 'path', priority = 250 },
        }),
      })

      -- Cmdline completion
      cmp.setup.cmdline(':', {
        mapping = cmp.mapping.preset.cmdline(),
        sources = cmp.config.sources({
          { name = 'path' },
          { name = 'cmdline' },
        }),
      })

      cmp.setup.cmdline('/', {
        mapping = cmp.mapping.preset.cmdline(),
        sources = { { name = 'buffer' } },
      })

      -- ════════════════════════════════════════════════════════════════════
      -- CONFORM (Formatting)
      -- ════════════════════════════════════════════════════════════════════
      require("conform").setup({
        formatters_by_ft = {
          nix = { "nixpkgs_fmt" },
          lua = { "stylua" },
          python = { "isort", "black" },
          javascript = { "prettierd" },
          typescript = { "prettierd" },
          typescriptreact = { "prettierd" },
          javascriptreact = { "prettierd" },
          json = { "prettierd" },
          html = { "prettierd" },
          css = { "prettierd" },
          markdown = { "prettierd" },
          yaml = { "prettierd" },
          sh = { "shfmt" },
          bash = { "shfmt" },
          rust = { "rustfmt" },
          go = { "gofmt" },
        },
        format_on_save = function(bufnr)
          if vim.b[bufnr].bigfile then
            return
          end

          return {
            timeout_ms = 800,
            lsp_format = "fallback",
          }
        end,
      })

      -- ════════════════════════════════════════════════════════════════════
      -- NVIM-LINT (Linting)
      -- ════════════════════════════════════════════════════════════════════
      require("lint").linters_by_ft = {
        nix = { "statix", "deadnix" },
        sh = { "shellcheck" },
        bash = { "shellcheck" },
        javascript = { "eslint_d" },
        typescript = { "eslint_d" },
      }

      local lint_group = vim.api.nvim_create_augroup("Lint", { clear = true })
      vim.api.nvim_create_autocmd("BufWritePost", {
        group = lint_group,
        callback = function(args)
          if vim.b[args.buf].bigfile then
            return
          end

          require("lint").try_lint()
        end,
      })

      -- ════════════════════════════════════════════════════════════════════
      -- TREESITTER
      -- ════════════════════════════════════════════════════════════════════
      -- Grammars come from nvim-treesitter.withAllGrammars; the configs module
      -- is only used to disable highlight/indent on big files.
      vim.treesitter.language.register('bash', 'zsh')

      -- nvim-treesitter (main branch) installs parsers only; highlighting is
      -- started here for every filetype that has one. Folding is nvim-ufo's.
      vim.api.nvim_create_autocmd("FileType", {
        group = bigfile_group,
        callback = function(args)
          if not vim.b[args.buf].bigfile then
            pcall(vim.treesitter.start, args.buf)
          end
        end,
      })

      -- Treesitter context (shows function name at top)
      require("treesitter-context").setup({
        enable = true,
        max_lines = 3,
        on_attach = function(bufnr)
          return not vim.b[bufnr].bigfile
        end,
      })

      -- ════════════════════════════════════════════════════════════════════
      -- GIT INTEGRATION
      -- ════════════════════════════════════════════════════════════════════
      require('gitsigns').setup({
        signs = {
          add = { text = '│' },
          change = { text = '│' },
          delete = { text = '_' },
          topdelete = { text = '‾' },
          changedelete = { text = '~' },
        },
        current_line_blame = false,  -- Toggle with <leader>gb
        on_attach = function(bufnr)
          local gs = package.loaded.gitsigns
          local function map(mode, l, r, opts)
            opts = opts or {}
            opts.buffer = bufnr
            vim.keymap.set(mode, l, r, opts)
          end

          -- Navigation
          map('n', ']c', function()
            if vim.wo.diff then return ']c' end
            vim.schedule(function() gs.next_hunk() end)
            return '<Ignore>'
          end, { expr = true, desc = "Next git hunk" })

          map('n', '[c', function()
            if vim.wo.diff then return '[c' end
            vim.schedule(function() gs.prev_hunk() end)
            return '<Ignore>'
          end, { expr = true, desc = "Previous git hunk" })
        end,
      })

      require("neogit").setup({})
      require("diffview").setup({})

      -- ════════════════════════════════════════════════════════════════════
      -- CODE INTELLIGENCE PLUGINS
      -- ════════════════════════════════════════════════════════════════════
      require('nvim-autopairs').setup({})
      require('Comment').setup({})
      require("todo-comments").setup({})
      require("nvim-surround").setup({})

      -- Illuminate (highlight word under cursor)
      require("illuminate").configure({
        delay = 200,
        large_file_cutoff = 2000,
      })

      -- HLSlens (better search)
      require('hlslens').setup({})

      -- UFO (Code folding)
      require('ufo').setup({
        provider_selector = function()
          return { 'treesitter', 'indent' }
        end,
      })

      -- ════════════════════════════════════════════════════════════════════
      -- UI PLUGINS
      -- ════════════════════════════════════════════════════════════════════
      require("noice").setup({
        lsp = {
          override = {
            ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
            ["vim.lsp.util.stylize_markdown"] = true,
            ["cmp.entry.get_documentation"] = true,
          },
        },
        presets = {
          bottom_search = true,
          command_palette = true,
          long_message_to_split = true,
          lsp_doc_border = true,
        },
      })

      require("ibl").setup({
        indent = { char = "│" },
        scope = { enabled = true, show_start = false, show_end = false },
      })

      require('colorizer').setup({})

      -- nvim-scrollbar v2 schema (v1 `handle`/`color` keys abort setup and,
      -- with it, the rest of init.lua).
      require("scrollbar").setup({
        marks = {
          Search = { highlight = { fg = "${config.theme.colors.orange}" } },
          Error = { highlight = { fg = "${config.theme.colors.red}" } },
          Warn = { highlight = { fg = "${config.theme.colors.yellow}" } },
          Info = { highlight = { fg = "${config.theme.colors.cyan}" } },
          Hint = { highlight = { fg = "${config.theme.colors.green}" } },
          Misc = { highlight = { fg = "${config.theme.colors.magenta}" } },
        },
        scrollbar = {
          thumb = { highlight = { bg = "${config.theme.colors.surface}" } },
        },
      })

      require('notify').setup({
        background_colour = "${config.theme.colors.background}",
        timeout = 3000,
      })

      -- ════════════════════════════════════════════════════════════════════
      -- OTHER PLUGINS
      -- ════════════════════════════════════════════════════════════════════
      require("flash").setup({})
      require("harpoon"):setup({})
      require("oil").setup({
        columns = { "icon" },
        view_options = { show_hidden = true },
      })
      require("spectre").setup({})
      require('bqf').setup({})
      require("persistence").setup({})
      require("trouble").setup({})

      require("toggleterm").setup({
        open_mapping = [[<C-\>]],
        direction = "horizontal",
        size = function(term)
          if term.direction == "vertical" then
            return math.floor(vim.o.columns * 0.4)
          end
          return 15
        end,
        float_opts = { border = "rounded" },
      })

      -- Aerial (code outline panel on the right, VSCode-like)
      require("aerial").setup({
        layout = {
          default_direction = "right",
          placement = "edge",
          min_width = 30,
          max_width = { 40, 0.2 },
        },
        attach_mode = "global",
        close_on_select = false,
        show_guides = true,
        filter_kind = false,  -- Show all symbol kinds
      })

      -- GitHub Copilot
      require("copilot").setup({
        suggestion = { enabled = true, auto_trigger = true },
        panel = { enabled = true },
      })

      -- Start the local llama.cpp API when CodeCompanion is first used (same
      -- helper as `llm local`, a no-op when it already runs); the model
      -- loads while the prompt is typed.
      vim.api.nvim_create_autocmd("User", {
        pattern = { "CodeCompanionChatCreated", "CodeCompanionInlineStarted" },
        callback = function()
          vim.fn.jobstart({ "llm-local" }, { detach = true })
        end,
      })

      -- CodeCompanion (local LLM via llama-cpp + Copilot)
      require("codecompanion").setup({
        adapters = {
          llama_cpp = function()
            return require("codecompanion.adapters").extend("openai_compatible", {
              name = "llama-cpp",
              env = {
                url = "http://127.0.0.1:8080",
              },
              schema = {
                model = {
                  default = "local-model",
                },
              },
            })
          end,
        },
        strategies = {
          chat = {
            adapter = "llama_cpp",
          },
          inline = {
            adapter = "llama_cpp",
          },
          cmd = {
            adapter = "llama_cpp",
          },
        },
      })

      -- Claude Code inside Neovim: Claude sees the open file and selection,
      -- and proposes edits as diffs. The terminal does not load zsh aliases,
      -- so `claude-crew` is spelled out: headroom-claude with CLAUDE_GPT=1.
      require("claudecode").setup({
        terminal_cmd = "headroom-claude",
        env = { CLAUDE_GPT = "1" },
      })
      -- Leader keys cannot work while typing in the Claude terminal, so the
      -- show/hide key is a chord that also works in terminal mode.
      vim.keymap.set({ "n", "i", "x", "t" }, "<C-,>", "<cmd>ClaudeCodeFocus<CR>", { desc = "Show/hide Claude Code" })

      -- Octo.nvim (GitHub PRs, issues, reviews)
      require("octo").setup({
        suppress_missing_scope = { projects_v2 = true },
      })

      -- Mini.nvim modules
      require('mini.ai').setup({})
      require('mini.bufremove').setup({})

      -- ════════════════════════════════════════════════════════════════════
      -- KEYMAPS
      -- ════════════════════════════════════════════════════════════════════
      local keymap = vim.keymap.set

      -- ─────────────────────────────────────────────────────────────
      -- Basic keymaps
      -- ─────────────────────────────────────────────────────────────
      keymap("n", "<Esc>", "<cmd>noh<CR><Esc>", { desc = "Clear search highlight" })
      keymap("i", "jk", "<Esc>", { desc = "Exit insert mode" })
      keymap("i", "kj", "<Esc>", { desc = "Exit insert mode (alt)" })

      -- Better window navigation
      keymap("n", "<C-h>", "<C-w>h", { desc = "Go to left window" })
      keymap("n", "<C-j>", "<C-w>j", { desc = "Go to lower window" })
      keymap("n", "<C-k>", "<C-w>k", { desc = "Go to upper window" })
      keymap("n", "<C-l>", "<C-w>l", { desc = "Go to right window" })

      -- Same keys from inside a terminal (shell, Claude Code). The program in
      -- the terminal no longer receives them: clear with `clear`, not Ctrl+L.
      keymap("t", "<C-h>", [[<C-\><C-n><C-w>h]], { desc = "Go to left window" })
      keymap("t", "<C-j>", [[<C-\><C-n><C-w>j]], { desc = "Go to lower window" })
      keymap("t", "<C-k>", [[<C-\><C-n><C-w>k]], { desc = "Go to upper window" })
      keymap("t", "<C-l>", [[<C-\><C-n><C-w>l]], { desc = "Go to right window" })
      keymap("t", "<C-Space>", [[<C-\><C-n>]], { desc = "Terminal: normal mode (i to type again)" })

      -- Resize windows
      keymap("n", "<C-Up>", "<cmd>resize +2<CR>", { desc = "Increase window height" })
      keymap("n", "<C-Down>", "<cmd>resize -2<CR>", { desc = "Decrease window height" })
      keymap("n", "<C-Left>", "<cmd>vertical resize -2<CR>", { desc = "Decrease window width" })
      keymap("n", "<C-Right>", "<cmd>vertical resize +2<CR>", { desc = "Increase window width" })

      -- Move lines
      keymap("n", "<A-j>", "<cmd>m .+1<CR>==", { desc = "Move line down" })
      keymap("n", "<A-k>", "<cmd>m .-2<CR>==", { desc = "Move line up" })
      keymap("x", "<A-j>", ":m '>+1<CR>gv=gv", { desc = "Move selection down" })
      keymap("x", "<A-k>", ":m '<-2<CR>gv=gv", { desc = "Move selection up" })

      -- Better indenting
      keymap("x", "<", "<gv", { desc = "Indent left" })
      keymap("x", ">", ">gv", { desc = "Indent right" })

      -- Better paste
      keymap("x", "p", '"_dP', { desc = "Paste without yanking" })

      -- Buffer navigation with Alt+number
      keymap("n", "<A-1>", "<cmd>BufferLineGoToBuffer 1<CR>", { desc = "Go to buffer 1" })
      keymap("n", "<A-2>", "<cmd>BufferLineGoToBuffer 2<CR>", { desc = "Go to buffer 2" })
      keymap("n", "<A-3>", "<cmd>BufferLineGoToBuffer 3<CR>", { desc = "Go to buffer 3" })
      keymap("n", "<A-4>", "<cmd>BufferLineGoToBuffer 4<CR>", { desc = "Go to buffer 4" })
      keymap("n", "<A-5>", "<cmd>BufferLineGoToBuffer 5<CR>", { desc = "Go to buffer 5" })
      keymap("n", "<A-6>", "<cmd>BufferLineGoToBuffer 6<CR>", { desc = "Go to buffer 6" })
      keymap("n", "<A-7>", "<cmd>BufferLineGoToBuffer 7<CR>", { desc = "Go to buffer 7" })
      keymap("n", "<A-8>", "<cmd>BufferLineGoToBuffer 8<CR>", { desc = "Go to buffer 8" })
      keymap("n", "<A-9>", "<cmd>BufferLineGoToBuffer 9<CR>", { desc = "Go to buffer 9" })

      -- Diagnostic navigation
      keymap("n", "[d", function() vim.diagnostic.jump({ count = -1 }) end, { desc = "Previous diagnostic" })
      keymap("n", "]d", function() vim.diagnostic.jump({ count = 1 }) end, { desc = "Next diagnostic" })

      -- HLSlens (search)
      keymap('n', 'n', [[<Cmd>execute('normal! ' . v:count1 . 'n')<CR><Cmd>lua require('hlslens').start()<CR>]], { desc = "Next search result" })
      keymap('n', 'N', [[<Cmd>execute('normal! ' . v:count1 . 'N')<CR><Cmd>lua require('hlslens').start()<CR>]], { desc = "Previous search result" })
      keymap('n', '*', [[*<Cmd>lua require('hlslens').start()<CR>]], { desc = "Search word under cursor" })

      -- ─────────────────────────────────────────────────────────────
      -- Which-key organized keymaps
      -- ─────────────────────────────────────────────────────────────
      wk.add({
        -- Quick actions (no prefix)
        { "<leader>w", "<cmd>w<CR>", desc = "Save" },
        { "<leader>q", "<cmd>q<CR>", desc = "Quit" },
        { "<leader>Q", "<cmd>qa<CR>", desc = "Quit all" },
        { "<leader>e", "<cmd>Neotree toggle<CR>", desc = "Explorer" },
        { "<leader>E", "<cmd>Neotree focus<CR>", desc = "Explorer focus" },
        { "<leader>?", "<cmd>WhichKey<CR>", desc = "Show all keybinds" },

        -- ═══════════════════════════════════════════════════════════
        -- [f]ind / [f]ile
        -- ═══════════════════════════════════════════════════════════
        { "<leader>f", group = "Find/File" },
        { "<leader>ff", "<cmd>Telescope find_files<CR>", desc = "Find file" },
        { "<leader>fg", "<cmd>Telescope live_grep<CR>", desc = "Find text (grep)" },
        { "<leader>fb", "<cmd>Telescope buffers<CR>", desc = "Find buffer" },
        { "<leader>fr", "<cmd>Telescope oldfiles<CR>", desc = "Recent files" },
        { "<leader>fc", "<cmd>Telescope commands<CR>", desc = "Commands" },
        { "<leader>fh", "<cmd>Telescope help_tags<CR>", desc = "Help tags" },
        { "<leader>fk", "<cmd>Telescope keymaps<CR>", desc = "Keymaps" },
        { "<leader>fw", "<cmd>Telescope grep_string<CR>", desc = "Find word under cursor" },
        { "<leader>fn", "<cmd>Telescope notify<CR>", desc = "Notifications" },

        -- ═══════════════════════════════════════════════════════════
        -- [b]uffer
        -- ═══════════════════════════════════════════════════════════
        { "<leader>b", group = "Buffer" },
        { "<leader>bd", "<cmd>lua require('mini.bufremove').delete(0, false)<CR>", desc = "Delete buffer" },
        { "<leader>bD", "<cmd>lua require('mini.bufremove').delete(0, true)<CR>", desc = "Delete buffer (force)" },
        { "<leader>bn", "<cmd>bnext<CR>", desc = "Next buffer" },
        { "<leader>bp", "<cmd>bprevious<CR>", desc = "Previous buffer" },
        { "<leader>bb", "<cmd>e #<CR>", desc = "Switch to other buffer" },
        { "<leader>bo", "<cmd>BufferLineCloseOthers<CR>", desc = "Close other buffers" },

        -- ═══════════════════════════════════════════════════════════
        -- [g]it
        -- ═══════════════════════════════════════════════════════════
        { "<leader>g", group = "Git" },
        { "<leader>gg", "<cmd>LazyGit<CR>", desc = "LazyGit" },
        { "<leader>gn", "<cmd>Neogit<CR>", desc = "Neogit" },
        { "<leader>gd", "<cmd>DiffviewOpen<CR>", desc = "Diff view" },
        { "<leader>gD", "<cmd>DiffviewClose<CR>", desc = "Close diff view" },
        { "<leader>gh", "<cmd>DiffviewFileHistory %<CR>", desc = "File history" },
        { "<leader>gH", "<cmd>DiffviewFileHistory<CR>", desc = "Branch history" },
        { "<leader>gb", "<cmd>Gitsigns toggle_current_line_blame<CR>", desc = "Toggle line blame" },
        { "<leader>gp", "<cmd>Gitsigns preview_hunk<CR>", desc = "Preview hunk" },
        { "<leader>gr", "<cmd>Gitsigns reset_hunk<CR>", desc = "Reset hunk" },
        { "<leader>gR", "<cmd>Gitsigns reset_buffer<CR>", desc = "Reset buffer" },
        { "<leader>gs", "<cmd>Gitsigns stage_hunk<CR>", desc = "Stage hunk" },
        { "<leader>gS", "<cmd>Gitsigns stage_buffer<CR>", desc = "Stage buffer" },

        -- ═══════════════════════════════════════════════════════════
        -- [c]ode
        -- ═══════════════════════════════════════════════════════════
        { "<leader>c", group = "Code" },
        { "<leader>ca", vim.lsp.buf.code_action, desc = "Code action" },
        { "<leader>cr", vim.lsp.buf.rename, desc = "Rename symbol" },
        { "<leader>cf", function() require("conform").format() end, desc = "Format file" },
        { "<leader>cd", vim.diagnostic.open_float, desc = "Line diagnostics" },
        { "<leader>cs", "<cmd>Telescope lsp_document_symbols<CR>", desc = "Document symbols" },
        { "<leader>cS", "<cmd>Telescope lsp_workspace_symbols<CR>", desc = "Workspace symbols" },

        -- ═══════════════════════════════════════════════════════════
        -- [l]sp
        -- ═══════════════════════════════════════════════════════════
        { "<leader>l", group = "LSP" },
        { "<leader>li", "<cmd>LspInfo<CR>", desc = "LSP info" },
        { "<leader>lr", "<cmd>LspRestart<CR>", desc = "LSP restart" },
        { "<leader>ll", "<cmd>LspLog<CR>", desc = "LSP log" },

        -- ═══════════════════════════════════════════════════════════
        -- [x] diagnostics/trouble
        -- ═══════════════════════════════════════════════════════════
        { "<leader>x", group = "Diagnostics" },
        { "<leader>xx", "<cmd>Trouble diagnostics toggle<CR>", desc = "Diagnostics (all)" },
        { "<leader>xX", "<cmd>Trouble diagnostics toggle filter.buf=0<CR>", desc = "Diagnostics (buffer)" },
        { "<leader>xl", "<cmd>Trouble loclist toggle<CR>", desc = "Location list" },
        { "<leader>xq", "<cmd>Trouble qflist toggle<CR>", desc = "Quickfix list" },
        { "<leader>xt", "<cmd>Trouble todo toggle<CR>", desc = "TODOs" },

        -- ═══════════════════════════════════════════════════════════
        -- [s]earch
        -- ═══════════════════════════════════════════════════════════
        { "<leader>s", group = "Search" },
        { "<leader>sg", "<cmd>Telescope live_grep<CR>", desc = "Grep" },
        { "<leader>sr", "<cmd>lua require('spectre').open()<CR>", desc = "Search & Replace" },
        { "<leader>sw", "<cmd>lua require('spectre').open_visual({ select_word = true })<CR>", desc = "Search word" },
        { "<leader>sh", "<cmd>Telescope help_tags<CR>", desc = "Help" },
        { "<leader>sm", "<cmd>Telescope marks<CR>", desc = "Marks" },
        { "<leader>sc", "<cmd>Telescope command_history<CR>", desc = "Command history" },

        -- ═══════════════════════════════════════════════════════════
        -- [u]i toggles
        -- ═══════════════════════════════════════════════════════════
        { "<leader>u", group = "UI Toggles" },
        { "<leader>un", "<cmd>set number!<CR>", desc = "Toggle line numbers" },
        { "<leader>ur", "<cmd>set relativenumber!<CR>", desc = "Toggle relative numbers" },
        { "<leader>uw", "<cmd>set wrap!<CR>", desc = "Toggle word wrap" },
        { "<leader>us", "<cmd>set spell!<CR>", desc = "Toggle spell check" },
        { "<leader>uc", "<cmd>set cursorline!<CR>", desc = "Toggle cursor line" },
        { "<leader>ud", function() vim.diagnostic.enable(not vim.diagnostic.is_enabled()) end, desc = "Toggle diagnostics" },
        { "<leader>uh", function() vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled()) end, desc = "Toggle inlay hints" },
        { "<leader>uo", "<cmd>AerialToggle!<CR>", desc = "Toggle outline (right panel)" },

        -- ═══════════════════════════════════════════════════════════
        -- [v]im learning - Cheatsheet and practice
        -- ═══════════════════════════════════════════════════════════
        { "<leader>v", group = "Vim Learning" },
        { "<leader>vc", function()
          local cheatsheet = [[
╔══════════════════════════════════════════════════════════════════════╗
║                     VIM CHEATSHEET - ESSENTIALS                      ║
╠══════════════════════════════════════════════════════════════════════╣
║ MODES (press Esc to go back to Normal mode)                          ║
║   i     → Insert mode (type text)     a → Insert after cursor        ║
║   v     → Visual mode (select)        V → Select whole lines         ║
║   :     → Command mode                / → Search mode                ║
║   jk    → Exit insert (custom)        Esc → Return to Normal         ║
╠══════════════════════════════════════════════════════════════════════╣
║ MOVEMENT (Normal mode)                                               ║
║   h j k l → Left/Down/Up/Right        w → Next word   b → Back word  ║
║   0     → Start of line               $ → End of line                ║
║   gg    → Top of file                 G → Bottom of file             ║
║   Ctrl+d → Page down                  Ctrl+u → Page up               ║
║   {  }  → Previous/Next paragraph     %  → Jump to matching bracket  ║
║   f{c}  → Jump to char {c}            F{c} → Jump back to char       ║
╠══════════════════════════════════════════════════════════════════════╣
║ EDITING (Normal mode)                                                ║
║   x     → Delete character            dd → Delete line               ║
║   yy    → Copy (yank) line            p  → Paste after cursor        ║
║   u     → Undo                        Ctrl+r → Redo                  ║
║   .     → Repeat last command         o  → New line below            ║
║   O     → New line above              A  → Insert at end of line     ║
║   ciw   → Change inner word           diw → Delete inner word        ║
║   cc    → Change whole line           C  → Change to end of line     ║
╠══════════════════════════════════════════════════════════════════════╣
║ VISUAL MODE (select text, then act)                                  ║
║   v     → Start selecting             V  → Select lines              ║
║   y     → Copy selection              d  → Delete selection          ║
║   >     → Indent right                <  → Indent left               ║
║   gc    → Toggle comment              gw → Format selection          ║
╠══════════════════════════════════════════════════════════════════════╣
║ SEARCH & REPLACE                                                     ║
║   /text → Search forward              ?text → Search backward        ║
║   n     → Next result                 N  → Previous result           ║
║   *     → Search word under cursor    :%s/old/new/g → Replace all    ║
╠══════════════════════════════════════════════════════════════════════╣
║ WINDOWS & BUFFERS                                                    ║
║   Ctrl+w v → Split vertical           Ctrl+w s → Split horizontal    ║
║   Ctrl+h/j/k/l → Navigate windows     Space bd → Close buffer        ║
║   Alt+1-9 → Go to buffer by number    Space bb → Switch buffer       ║
╠══════════════════════════════════════════════════════════════════════╣
║ YOUR LEADER KEYS (Space = Leader)                                    ║
║   Space ?  → Show ALL keybinds        Space e  → File explorer       ║
║   Space ff → Find file                Space fg → Find text (grep)    ║
║   Space w  → Save                     Space q  → Quit                ║
║   Space gg → LazyGit                  Space ca → Code actions        ║
║   gd       → Go to definition         K        → Show documentation  ║
║   grr      → References               grn      → Rename symbol       ║
╠══════════════════════════════════════════════════════════════════════╣
║ AI - LOCAL LLM (llama-cpp :8080)                                     ║
║                                                                      ║
║ Neovim (CodeCompanion):                                              ║
║   Space ac → Toggle AI chat          Space aa → Actions menu         ║
║   Space ai → Inline prompt           Space ap → Add selection (vis)  ║
║                                                                      ║
║ The model starts by itself on the first AI chat (manual: llm local)  ║
║ OpenCode: opencode-local (starts the model, agent "local")           ║
║ Terminal: llm "prompt" → Chat   llm-switch mellum/qwythos/bolt      ║
╠══════════════════════════════════════════════════════════════════════╣
║ AI - CLAUDE CODE (claude-crew)                                       ║
║   Ctrl+, → Show / hide Claude        Space af → Same (normal mode)   ║
║   Space as → Send selection (vis)    Space ab → Add current file     ║
║   Space ay → Accept diff             Space an → Reject diff          ║
║ Terminals: Ctrl+h/j/k/l → Leave     Ctrl+Space → Scroll (i = type)   ║
║   Space t1/t2/t3 → Terminals         Space ts → Send line to term    ║
╠══════════════════════════════════════════════════════════════════════╣
║ GITHUB (Octo.nvim)                                                   ║
║   Space opl → List PRs               Space opc → Create PR          ║
║   Space oil → List issues            Space oic → Create issue       ║
║   Space or  → Start review                                          ║
╚══════════════════════════════════════════════════════════════════════╝
          ]]
          -- Show in a floating window
          local buf = vim.api.nvim_create_buf(false, true)
          local lines = vim.split(cheatsheet, "\n")
          vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
          local width = 76
          local height = #lines
          local win = vim.api.nvim_open_win(buf, true, {
            relative = "editor",
            width = width,
            height = height,
            col = math.floor((vim.o.columns - width) / 2),
            row = math.floor((vim.o.lines - height) / 2),
            style = "minimal",
            border = "rounded",
          })
          vim.bo[buf].modifiable = false
          vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = buf, silent = true })
          vim.keymap.set("n", "<Esc>", "<cmd>close<CR>", { buffer = buf, silent = true })
        end, desc = "Show Vim Cheatsheet" },
        { "<leader>vt", "<cmd>Tutor<CR>", desc = "Start Vim Tutor" },
        { "<leader>vh", "<cmd>help<CR>", desc = "Open Vim Help" },
        { "<leader>vk", "<cmd>Telescope keymaps<CR>", desc = "Search Keymaps" },

        -- ═══════════════════════════════════════════════════════════
        -- [a]i (CodeCompanion)
        -- ═══════════════════════════════════════════════════════════
        { "<leader>a", group = "AI" },
        { "<leader>ac", "<cmd>CodeCompanionChat Toggle<CR>", desc = "Toggle chat" },
        { "<leader>aa", "<cmd>CodeCompanionActions<CR>", desc = "Actions menu" },
        { "<leader>ai", "<cmd>CodeCompanion<CR>", desc = "Inline prompt" },
        { "<leader>ap", "<cmd>CodeCompanionChat Add<CR>", mode = "x", desc = "Add selection to chat" },
        -- Claude Code (claude-crew)
        { "<leader>af", "<cmd>ClaudeCodeFocus<CR>", desc = "Claude: show/hide" },
        { "<leader>as", "<cmd>ClaudeCodeSend<CR>", mode = "x", desc = "Claude: send selection" },
        { "<leader>ab", "<cmd>ClaudeCodeAdd %<CR>", desc = "Claude: add current file" },
        { "<leader>ay", "<cmd>ClaudeCodeDiffAccept<CR>", desc = "Claude: accept diff" },
        { "<leader>an", "<cmd>ClaudeCodeDiffDeny<CR>", desc = "Claude: reject diff" },

        -- ═══════════════════════════════════════════════════════════
        -- [o]cto (GitHub)
        -- ═══════════════════════════════════════════════════════════
        { "<leader>o", group = "GitHub (Octo)" },
        { "<leader>opl", "<cmd>Octo pr list<CR>", desc = "List PRs" },
        { "<leader>opc", "<cmd>Octo pr create<CR>", desc = "Create PR" },
        { "<leader>oil", "<cmd>Octo issue list<CR>", desc = "List issues" },
        { "<leader>oic", "<cmd>Octo issue create<CR>", desc = "Create issue" },
        { "<leader>or", "<cmd>Octo review start<CR>", desc = "Start review" },

        -- ═══════════════════════════════════════════════════════════
        -- [t]erminal
        -- ═══════════════════════════════════════════════════════════
        { "<leader>t", group = "Terminal" },
        { "<leader>tt", "<cmd>ToggleTerm<CR>", desc = "Toggle terminal" },
        { "<leader>tf", "<cmd>ToggleTerm direction=float<CR>", desc = "Float terminal" },
        { "<leader>th", "<cmd>ToggleTerm direction=horizontal<CR>", desc = "Horizontal terminal" },
        { "<leader>tv", "<cmd>ToggleTerm direction=vertical<CR>", desc = "Vertical terminal" },
        { "<leader>t1", "<cmd>1ToggleTerm<CR>", desc = "Terminal 1" },
        { "<leader>t2", "<cmd>2ToggleTerm<CR>", desc = "Terminal 2" },
        { "<leader>t3", "<cmd>3ToggleTerm<CR>", desc = "Terminal 3" },
        { "<leader>ts", "<cmd>ToggleTermSendCurrentLine<CR>", desc = "Send line to terminal" },
        { "<leader>ts", ":ToggleTermSendVisualSelection<CR>", mode = "x", desc = "Send selection to terminal" },
        -- One lazygit terminal, reused on every press
        { "<leader>tg", (function()
          local term
          return function()
            term = term or require("toggleterm.terminal").Terminal:new({ cmd = "lazygit", direction = "float", hidden = true })
            term:toggle()
          end
        end)(), desc = "LazyGit (terminal)" },

        -- ═══════════════════════════════════════════════════════════
        -- [S]ession (persistence.nvim saves one per folder on exit)
        -- ═══════════════════════════════════════════════════════════
        { "<leader>S", group = "Session" },
        { "<leader>Ss", function() require("persistence").load() end, desc = "Restore session (this folder)" },
        { "<leader>Sl", function() require("persistence").load({ last = true }) end, desc = "Restore last session" },

        -- ═══════════════════════════════════════════════════════════
        -- [h]arpoon (quick file marks)
        -- ═══════════════════════════════════════════════════════════
        { "<leader>h", group = "Harpoon" },
        { "<leader>ha", function() require("harpoon"):list():add() end, desc = "Add file" },
        { "<leader>hh", function() require("harpoon").ui:toggle_quick_menu(require("harpoon"):list()) end, desc = "Toggle menu" },
        { "<leader>h1", function() require("harpoon"):list():select(1) end, desc = "File 1" },
        { "<leader>h2", function() require("harpoon"):list():select(2) end, desc = "File 2" },
        { "<leader>h3", function() require("harpoon"):list():select(3) end, desc = "File 3" },
        { "<leader>h4", function() require("harpoon"):list():select(4) end, desc = "File 4" },
        { "<leader>hp", function() require("harpoon"):list():prev() end, desc = "Previous file" },
        { "<leader>hn", function() require("harpoon"):list():next() end, desc = "Next file" },

        -- ═══════════════════════════════════════════════════════════
        -- [n]otifications
        -- ═══════════════════════════════════════════════════════════
        { "<leader>n", group = "Notifications" },
        { "<leader>nd", "<cmd>lua require('notify').dismiss()<CR>", desc = "Dismiss notifications" },
        { "<leader>nh", "<cmd>Telescope notify<CR>", desc = "Notification history" },

        -- ═══════════════════════════════════════════════════════════
        -- [<tab>] tabs
        -- ═══════════════════════════════════════════════════════════
        { "<leader><tab>", group = "Tabs" },
        { "<leader><tab>n", "<cmd>tabnew<CR>", desc = "New tab" },
        { "<leader><tab>d", "<cmd>tabclose<CR>", desc = "Close tab" },
        { "<leader><tab>]", "<cmd>tabnext<CR>", desc = "Next tab" },
        { "<leader><tab>[", "<cmd>tabprevious<CR>", desc = "Previous tab" },

        -- ═══════════════════════════════════════════════════════════
        -- Flash (jump navigation)
        -- ═══════════════════════════════════════════════════════════
        { "s", mode = { "n", "x", "o" }, function() require("flash").jump() end, desc = "Flash jump" },
        { "S", mode = { "n", "o" }, function() require("flash").treesitter() end, desc = "Flash Treesitter" },
        { "r", mode = "o", function() require("flash").remote() end, desc = "Flash remote" },

        -- ═══════════════════════════════════════════════════════════
        -- Oil (filesystem editor)
        -- ═══════════════════════════════════════════════════════════
        { "-", "<cmd>Oil<CR>", desc = "Open parent directory (Oil)" },

        -- ═══════════════════════════════════════════════════════════
        -- UFO (code folding)
        -- ═══════════════════════════════════════════════════════════
        { "zR", function() require('ufo').openAllFolds() end, desc = "Open all folds" },
        { "zM", function() require('ufo').closeAllFolds() end, desc = "Close all folds" },
        { "zK", function() require('ufo').peekFoldedLinesUnderCursor() end, desc = "Peek fold" },
      })

      -- ─────────────────────────────────────────────────────────────
      -- LSP keymaps (on attach)
      -- ─────────────────────────────────────────────────────────────
      vim.api.nvim_create_autocmd('LspAttach', {
        callback = function(args)
          local opts = { buffer = args.buf }
          keymap('n', 'gd', vim.lsp.buf.definition, vim.tbl_extend('force', opts, { desc = "Go to definition" }))
          keymap('n', 'gD', vim.lsp.buf.declaration, vim.tbl_extend('force', opts, { desc = "Go to declaration" }))
          keymap('n', 'K', vim.lsp.buf.hover, vim.tbl_extend('force', opts, { desc = "Hover documentation" }))
        end,
      })

      -- ─────────────────────────────────────────────────────────────
      -- Auto commands
      -- ─────────────────────────────────────────────────────────────
      -- Yank highlight, cursor restore and q-close live in the GeneralUX augroup above

      -- Auto-open neo-tree on the left when opening a real file
      vim.api.nvim_create_autocmd("VimEnter", {
        callback = function()
          if vim.fn.argc() == 1 then
            local arg = vim.fn.argv(0)
            if type(arg) == "string" and vim.fn.filereadable(arg) == 1 then
              vim.schedule(function()
                vim.cmd("Neotree show")
                vim.cmd("wincmd p")
              end)
            end
          end
        end,
      })

    '';
  };
}
