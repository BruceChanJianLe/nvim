-- LSP Plugins

-- Only suggest after 4 typed chars when typing a plain word, but suggest
-- immediately after a trigger character or on manual <C-Space>
local function min_keyword_length(ctx)
  return ctx.trigger.initial_kind == 'keyword' and 4 or 0
end

return {
  {
    -- `lazydev` configures Lua LSP for your Neovim config, runtime and plugins
    -- used for completion, annotations and signatures of Neovim apis
    'folke/lazydev.nvim',
    ft = 'lua',
    opts = {
      library = {
        -- Load luvit types when the `vim.uv` word is found
        { path = 'luvit-meta/library', words = { 'vim%.uv' } },
      },
    },
  },
  { 'Bilal2453/luvit-meta', lazy = true },
  {
    -- Main LSP Configuration
    'neovim/nvim-lspconfig',
    dependencies = {
      -- Useful status updates for LSP.
      -- NOTE: `opts = {}` is the same as calling `require('fidget').setup({})`
      { 'j-hui/fidget.nvim', opts = {} },
      -- Allows extra capabilities provided by blink.cmp
      'saghen/blink.cmp',
    },
    config = function()
      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('kickstart-lsp-attach', { clear = true }),
        callback = function(event)
          local map = function(keys, func, desc)
            vim.keymap.set('n', keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
          end

          -- Show diagnostics information in floating window
          map('<leader>vd', function() vim.diagnostic.open_float() end, '[V]iew [D]iagnostics')

          -- Jump to the definition of the word under your cursor.
          --  To jump back, press <C-t>.
          map('gd', function() Snacks.picker.lsp_definitions() end, '[G]oto [D]efinition')

          -- Find references for the word under your cursor.
          map('gr', function() Snacks.picker.lsp_references() end, '[G]oto [R]eferences')

          -- Jump to the implementation of the word under your cursor.
          --  Useful when your language has ways of declaring types without an actual implementation.
          map('gI', function() Snacks.picker.lsp_implementations() end, '[G]oto [I]mplementation')

          -- Jump to the type of the word under your cursor.
          --  Useful when you're not sure what type a variable is and you want to see
          --  the definition of its *type*, not where it was *defined*.
          map('<leader>D', function() Snacks.picker.lsp_type_definitions() end, 'Type [D]efinition')

          -- Fuzzy find all the symbols in your current document.
          --  Symbols are things like variables, functions, types, etc.
          map('<leader>ds', function() Snacks.picker.lsp_symbols() end, '[D]ocument [S]ymbols')

          -- Fuzzy find all the symbols in your current workspace.
          --  Similar to document symbols, except searches over your entire project.
          map('<leader>ws', function() Snacks.picker.lsp_workspace_symbols() end, '[W]orkspace [S]ymbols')

          -- Rename the variable under your cursor.
          --  Most Language Servers support renaming across files, etc.
          map('<leader>rn', vim.lsp.buf.rename, '[R]e[n]ame')

          -- Execute a code action, usually your cursor needs to be on top of an error
          -- or a suggestion from your LSP for this to activate.
          map('<leader>ta', vim.lsp.buf.code_action, 'Toggle Code [A]ction list')

          -- WARN: This is not Goto Definition, this is Goto Declaration.
          --  For example, in C this would take you to the header.
          map('gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')

          -- The following two autocommands are used to highlight references of the
          -- word under your cursor when your cursor rests there for a little while.
          --    See `:help CursorHold` for information about when this is executed

          -- When you move your cursor, the highlights will be cleared (the second autocommand).
          local client = vim.lsp.get_client_by_id(event.data.client_id)
          if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight) then
            local highlight_augroup = vim.api.nvim_create_augroup('kickstart-lsp-highlight', { clear = false })
            vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
              buffer = event.buf,
              group = highlight_augroup,
              callback = vim.lsp.buf.document_highlight,
            })

            vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
              buffer = event.buf,
              group = highlight_augroup,
              callback = vim.lsp.buf.clear_references,
            })

            vim.api.nvim_create_autocmd('LspDetach', {
              group = vim.api.nvim_create_augroup('kickstart-lsp-detach', { clear = true }),
              callback = function(event2)
                vim.lsp.buf.clear_references()
                vim.api.nvim_clear_autocmds { group = 'kickstart-lsp-highlight', buffer = event2.buf }
              end,
            })
          end

          -- The following code creates a keymap to toggle inlay hints in your
          -- code, if the language server you are using supports them

          -- This may be unwanted, since they displace some of your code
          if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint) then
            map('<leader>th', function()
              vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf })
            end, '[T]oggle Inlay [H]ints')
          end

          -- Toggle between header and source for C/C++ buffers attached to clangd
          if client and client.name == 'clangd' then
            map('<leader>ts', '<cmd>LspClangdSwitchSourceHeader<CR>', '[T]oggle [S]witch Source/Header')
          end
        end,
      })

      -- LSP servers and clients are able to communicate to each other what features they support.
      --  By default, Neovim doesn't support everything that is in the LSP specification.
      --  blink.cmp adds completion-related capabilities, which we broadcast to the servers.
      local capabilities = require('blink.cmp').get_lsp_capabilities()

      -- Broadcast the extra capabilities to every server
      vim.lsp.config('*', { capabilities = capabilities })

      -- Setup Language servers
      -- ======================
      -- install them on the system yourself (see LSP_SETUP.md).

      -- The value table overrides the defaults that nvim-lspconfig ships for
      -- that server. Available keys are:
      --  - cmd (table): Override the default command used to start the server
      --  - filetypes (table): Override the default list of associated filetypes for the server
      --  - capabilities (table): Override fields in capabilities. Can be used to disable certain LSP features.
      --  - settings (table): Override the default settings passed when initializing the server.
      --        For example, to see the options for `lua_ls`, you could go to: https://luals.github.io/wiki/settings/
      local servers = {
        -- rust_analyzer = {},
        -- gopls = {},
        -- ... etc. See `:help lspconfig-all` for a list of all the pre-configured LSPs

        clangd = {
          cmd = { 'clangd', '--header-insertion=never', '--query-driver=/opt/homebrew/bin/g++-*' },
        },
        cmake = {},
        pylsp = {
          settings = {
            pylsp = {
              plugins = {
                pyflakes = { enabled = false },
                pycodestyle = { enabled = false },
                autopep8 = { enabled = false },
                yapf = { enabled = false },
                mccabe = { enabled = false },
                pylsp_mypy = { enabled = false },
                pylsp_black = { enabled = false },
                pylsp_isort = { enabled = false },
              },
            },
          },
        },
        lua_ls = {
          settings = {
            Lua = {
              completion = {
                callSnippet = 'Replace',
              },
              -- You can toggle below to ignore Lua_LS's noisy `missing-fields` warnings
              -- diagnostics = { disable = { 'missing-fields' } },
            },
          },
        },
      }

      for server_name, server in pairs(servers) do
        vim.lsp.config(server_name, server)
        vim.lsp.enable(server_name)
      end

      -- Customize LSP diagnostics with icons
      local signs = {
        Error = ' ',
        Warn = ' ',
        Hint = '',
        Info = ''
      }

      for type, icon in pairs(signs) do
        local hl = "DiagnosticSign" .. type
        vim.fn.sign_define(hl, { text = icon, texthl = hl, numhl = hl })
      end
    end,
  },

  -- Autocompletion
  {
    'saghen/blink.cmp',
    event = 'InsertEnter',
    -- Pinning a release tag downloads the prebuilt fuzzy-matcher binary;
    -- if unavailable it warns and falls back to the pure-Lua matcher
    version = '1.*',
    dependencies = {
      -- Snippet engine. Unlike the built-in vim.snippet, supports nested.
      {
        'nvim-mini/mini.snippets',
        dependencies = {
          -- Snippet definitions (vscode style)
          'rafamadriz/friendly-snippets',
        },
        config = function()
          local snippets = require('mini.snippets')
          snippets.setup({
            snippets = { snippets.gen_loader.from_lang() },
            mappings = { expand = '', jump_next = '', jump_prev = '' },
          })

          -- Highlight tabstops like the built-in vim.snippet (Visual background)
          -- instead of mini's default double underlines
          local function snippet_hl()
            local active, other = 'SnippetTabstopActive', 'SnippetTabstop'
            vim.api.nvim_set_hl(0, 'MiniSnippetsCurrent', { link = active })
            vim.api.nvim_set_hl(0, 'MiniSnippetsCurrentReplace', { link = active })
            vim.api.nvim_set_hl(0, 'MiniSnippetsFinal', { link = other })
            vim.api.nvim_set_hl(0, 'MiniSnippetsUnvisited', { link = other })
            vim.api.nvim_set_hl(0, 'MiniSnippetsVisited', { link = other })
          end
          snippet_hl()
          vim.api.nvim_create_autocmd('ColorScheme', { callback = snippet_hl })

          -- Reaching $0 ends the snippet and resumes the outer (nested) one,
          -- instead of wrapping around to the first tabstop
          vim.api.nvim_create_autocmd('User', {
            pattern = 'MiniSnippetsSessionJump',
            callback = function(args)
              if args.data.tabstop_to == '0' then snippets.session.stop() end
            end,
          })

          -- Leaving to Normal mode ends all snippets, like the built-in vim.snippet
          vim.api.nvim_create_autocmd('User', {
            pattern = 'MiniSnippetsSessionStart',
            callback = function()
              vim.api.nvim_create_autocmd('ModeChanged', {
                pattern = '*:n',
                once = true,
                callback = function()
                  while snippets.session.get() do
                    snippets.session.stop()
                  end
                end,
              })
            end,
          })
        end,
      },
    },
    opts = {
      snippets = { preset = 'mini_snippets' },

      keymap = {
        -- 'default' preset: <C-n>/<C-p> select, <C-y> accept, <C-Space> menu/docs, <C-e> hide
        preset = 'default',

        -- Scroll the documentation window [b]ack / [f]orward
        ['<C-u>'] = { 'scroll_documentation_up', 'fallback' },
        ['<C-d>'] = { 'scroll_documentation_down', 'fallback' },

        -- Jump through snippet fields, else move the cursor a line down/up
        ['<C-j>'] = {
          'snippet_forward',
          function()
            local cursor = vim.api.nvim_win_get_cursor(0)
            if cursor[1] < vim.api.nvim_buf_line_count(0) then
              vim.api.nvim_win_set_cursor(0, { cursor[1] + 1, cursor[2] })
            end
            return true
          end,
        },
        ['<C-k>'] = {
          'snippet_backward',
          function()
            local cursor = vim.api.nvim_win_get_cursor(0)
            if cursor[1] > 1 then
              vim.api.nvim_win_set_cursor(0, { cursor[1] - 1, cursor[2] })
            end
            return true
          end,
        },
      },

      completion = {
        -- Preselect the first item but only insert on accept (old 'noinsert' behavior)
        list = { selection = { preselect = true, auto_insert = false } },
        documentation = { auto_show = true },
        ghost_text = { enabled = true },
      },

      -- Function signature while typing arguments (was cmp-nvim-lsp-signature-help)
      signature = { enabled = true },

      sources = {
        default = { 'lazydev', 'lsp', 'snippets', 'buffer', 'path' },
        providers = {
          lazydev = { name = 'LazyDev', module = 'lazydev.integrations.blink', score_offset = 100 },
          lsp = { min_keyword_length = min_keyword_length },
          snippets = { min_keyword_length = min_keyword_length },
          buffer = { min_keyword_length = min_keyword_length },
          path = { min_keyword_length = min_keyword_length },
        },
      },
    },
  },

}
