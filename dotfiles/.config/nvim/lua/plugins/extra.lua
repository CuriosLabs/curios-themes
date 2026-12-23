-- every spec file under the "plugins" directory will be loaded automatically by lazy.nvim
--
-- In your plugin files, you can:
-- * add extra plugins
-- * disable/enabled LazyVim plugins
-- * override the configuration of LazyVim plugins
return {
  -- add any tools you want to have installed below
  {
    "mason-org/mason.nvim",
    opts = {
      ensure_installed = {
        "stylua",
        "shellcheck",
        "shfmt",
        "flake8",
      },
    },
  },

  -- add more treesitter parsers (Neovim 0.12+)
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    build = ":TSUpdate",
    config = function()
      require("nvim-treesitter").setup({
        auto_install = true,
      })
    end,
    -- In 0.12, ensure_installed is handled via the new TSInstall command or system packages.
    -- We can automate it here for a better OOTB experience.
    init = function()
      -- Remove stale treesitter queries copied to site/queries by old nvim-treesitter
      -- versions: they override the runtime queries and break with the Neovim 0.12
      -- grammars (e.g. noice.nvim cmdline: "Query error ... Impossible pattern:
      -- name: (command_name) @_name").
      local site_queries = vim.fn.stdpath("data") .. "/site/queries"
      -- only move it if it is not empty (an empty dir may be recreated by nvim-treesitter);
      -- entries may be symlinks to lazy/nvim-treesitter/runtime/queries, so use readdir
      if vim.fn.isdirectory(site_queries) == 1 and #vim.fn.readdir(site_queries) > 0 then
        local backup = site_queries .. ".bak." .. os.date("%Y%m%d%H%M%S")
        vim.fn.rename(site_queries, backup)
        vim.notify("Moved stale treesitter queries to " .. backup, vim.log.levels.WARN)
      end

      local parsers = { "html", "javascript", "json", "tsx", "typescript", "vim", "vimdoc", "yaml" }
      vim.api.nvim_create_autocmd("VimEnter", {
        callback = function()
          local ok, ts = pcall(require, "nvim-treesitter")
          if ok then
            -- keep the vim/vimdoc parsers in sync with the Neovim 0.12 grammars
            -- (needed by noice.nvim to highlight the cmdline)
            vim.cmd("TSUpdate vim vimdoc")
            local installed = ts.get_installed()
            local is_installed = {}
            for _, lang in ipairs(installed) do
              is_installed[lang] = true
            end
            for _, lang in ipairs(parsers) do
              if not is_installed[lang] then
                vim.cmd("TSInstall " .. lang)
              end
            end
          end
        end,
      })
    end,
  },

  -- add DiffViewOpen
  { "sindrets/diffview.nvim" },
}
