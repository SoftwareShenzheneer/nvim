local function format_css()
    local bufname = vim.api.nvim_buf_get_name(0)
    if bufname == "" then
        print("No file to format")
        return
    end

    vim.fn.jobstart({ "prettier", "--write", bufname }, {
        on_exit = function(_, exit_code)
            if exit_code == 0 then
                print("Formatted:", bufname)
                vim.api.nvim_buf_call(0, function()
                    vim.cmd("edit!")
                end)
            else
                print("Prettier failed on:", bufname)
            end
        end
    })
end

local function format_helper(filetypes, lsp_filter)
    vim.api.nvim_create_autocmd("FileType", {
        pattern = filetypes,
        callback = function()
            local function format_range(start_line, start_char, end_line, end_char)
                vim.lsp.buf.format({
                    async = true,
                    filter = lsp_filter, -- optional filter function
                    range = {
                        start = { line = start_line, character = start_char },
                        ["end"] = { line = end_line, character = end_char },
                    },
                })
            end

            -- Normal mode: current line
            -- For normal mode, just use "==" instead

            -- Visual mode: selection
            vim.keymap.set("v", "=", function()
                local start_pos = vim.fn.getpos("'<")
                local end_pos = vim.fn.getpos("'>")
                format_range(
                    start_pos[2] - 1, start_pos[3] - 1,
                    end_pos[2] - 1, end_pos[3]
                )
            end, { noremap = true, silent = true, buffer = 0 })
        end,
    })
end

local function cmd_helper(cmd)
    local mason_bin = vim.fn.stdpath("data") .. "/mason/bin/"
    return { mason_bin .. cmd, "--stdio" }
end

return {
  "williamboman/mason.nvim",
  dependencies = {
    { "williamboman/mason-lspconfig.nvim" },
    -- Autocompletion
    {'hrsh7th/nvim-cmp'},         -- Required
    {'hrsh7th/cmp-nvim-lsp'},     -- Required
    {'hrsh7th/cmp-buffer'},       -- Optional
    {'hrsh7th/cmp-path'},         -- Optional
    {'saadparwaiz1/cmp_luasnip'}, -- Optional
    {'hrsh7th/cmp-nvim-lua'},     -- Optional

    -- Snippets
    {'L3MON4D3/LuaSnip'},             -- Required
    {'rafamadriz/friendly-snippets'}, -- Optional
  },
  config = function()
    require("mason").setup()
    require("mason-lspconfig").setup {
      ensure_installed = { "clangd", "pyright", "bashls", "marksman", "html", "cssls" },
      automatic_installation = true,
    }

    -- C/C++
    vim.lsp.config["clangd"] = {
      cmd = { "clangd" },
      filetypes = { "c", "cpp" },
      root_markers = { "compile_commands.json", ".git" },
    }
    vim.lsp.enable("clangd")

    -- clangd's semantic tokens conflict with tree-sitter highlighting
    vim.api.nvim_create_autocmd("LspAttach", {
      callback = function(args)
        local client = vim.lsp.get_client_by_id(args.data.client_id)
        if client and client.name == "clangd" then
          client.server_capabilities.semanticTokensProvider = nil
        end
      end,
    })

    -- Python
    vim.lsp.config["pyright"] = {
        cmd = cmd_helper("pyright-langserver"),
        filetypes = { "python" },
        root_markers = { "pyproject.toml", "setup.py", ".git" },
    }
    vim.lsp.enable("pyright")

    -- HTML
    vim.lsp.config["html"] = {
        cmd = cmd_helper("vscode-html-language-server"),
        filetypes = { "html" },
        root_markers = { ".git" },
    }

    -- CSS
    vim.lsp.config["cssls"] = {
        cmd = cmd_helper("vscode-css-language-server"),
        filetypes = { "css" },
        root_markers = { ".git" },
    }

    -- JavaScript / TypeScript
    vim.lsp.config["ts_ls"] = {
        cmd = cmd_helper("typescript-language-server"),
        filetypes = { "typescript", "typescriptreact", "javascript", "javascriptreact" },
        root_markers = { "package.json", ".git" },
    }

    -- Currently unused since my LSP's don't provide formatter -> for css use prettier
    -- format_helper({ "css", "scss", "less" }, function(client)
    --     return client.name == "cssls"
    -- end)
    -- format_helper({ "html" }, function(client)
    --     return client.name == "html"
    -- end)
    -- format_helper({ "javascript", "typescript" }, function(client)
    --     return client.name == "tsserver"
    -- end)
    format_helper({ "c", "cpp" }, function(client)
        return client.name == "clangd"
    end)

    vim.diagnostic.config({
      virtual_text = false,
      signs = false,
      underline = false,
      update_in_insert = false,
    })

    -- Snippet Keybindings (Tab and Shift-Tab for placeholder navigation)
    local luasnip = require('luasnip')
    local cmp = require('cmp')

    -- Set up nvim-cmp with LuaSnip integration
    cmp.setup({
      snippet = {
        expand = function(args)
          require('luasnip').lsp_expand(args.body)  -- Expand the LSP completion item with Luasnip
        end,
      },
      mapping = {
        -- Confirm completion with Enter
        ['<CR>'] = cmp.mapping.confirm({ select = true }),
        -- Tab to trigger snippet expansion or jump
        ['<Tab>'] = cmp.mapping(function(fallback)
          if luasnip.expand_or_jumpable() then
            luasnip.expand_or_jump()  -- Jump to the next placeholder or expand the snippet
          else
            fallback()  -- If not jumpable, fall back to regular completion
          end
        end, {'i', 's'}),

        -- Shift+Tab to jump backward through placeholders
        ['<S-Tab>'] = cmp.mapping(function(fallback)
          if luasnip.jumpable(-1) then
            luasnip.jump(-1)  -- Jump backward through placeholders
          else
            fallback()  -- If not jumpable, fall back to regular completion
          end
        end, {'i', 's'}),

        -- Regular completion item selection
        ['<C-n>'] = cmp.mapping.select_next_item(),
        ['<C-p>'] = cmp.mapping.select_prev_item(),
      },
      sources = {
        { name = 'nvim_lsp' },
        { name = 'luasnip' },  -- Include LuaSnip for snippet completion
      },
    })

    vim.api.nvim_create_user_command("Formatcss", format_css, { desc = "Format current buffer with Prettier" })
  end,
}

