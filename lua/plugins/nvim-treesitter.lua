return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    build = ":TSUpdate",
    lazy = false,
    config = function()
      require("nvim-treesitter").setup()

      -- Install parsers (no-op if already installed). `auto_install` no longer
      -- exists; add new languages here or run `:TSInstall <lang>`.
      -- Building parsers needs the `tree-sitter` CLI (>= 0.26.1), so skip the
      -- auto-install silently when it isn't available.
      if vim.fn.executable("tree-sitter") == 1 then
        require("nvim-treesitter").install({
          "c", "javascript", "typescript", "lua", "vim", "vimdoc",
          "query", "markdown", "markdown_inline", "bash", "html", "css",
        })
      end

      -- Highlighting is now provided by Neovim itself via vim.treesitter.start().
      vim.api.nvim_create_autocmd("FileType", {
        callback = function()
          pcall(vim.treesitter.start)
        end,
      })
    end,
  },
  {
    "nvim-treesitter/nvim-treesitter-context",
    config = function()
      require("treesitter-context").setup({
        enable = true, -- Enable context display
        max_lines = 0, -- Always show all context lines
        trim_scope = "outer", -- Trim context lines that exceed window width
      })
    end,
  },
}
