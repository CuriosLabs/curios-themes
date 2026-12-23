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
      -- Neovim 0.12 bundles the "core" parsers (c, lua, vim, vimdoc, query, markdown,
      -- markdown_inline) in its runtime, together with their queries. The parsers and
      -- queries that nvim-treesitter installs for these languages use a different
      -- grammar (tree-sitter-grammars) and conflict with the runtime ones, breaking
      -- e.g. noice.nvim cmdline highlighting with:
      --   "Query error ... Impossible pattern: name: (command_name) @_name"
      --   'Invalid node type "lua_statement"'
      -- So we move them aside to always use the runtime parsers/queries for core langs.
      local data = vim.fn.stdpath("data")
      local stamp = os.date("%Y%m%d%H%M%S")
      local core = { "c", "lua", "vim", "vimdoc", "query", "markdown", "markdown_inline" }

      -- stale queries copied to site/queries by old nvim-treesitter versions
      -- (only if not empty: an empty dir may be recreated by nvim-treesitter;
      -- entries may be symlinks, so use readdir instead of glob)
      local site_queries = data .. "/site/queries"
      if vim.fn.isdirectory(site_queries) == 1 and #vim.fn.readdir(site_queries) > 0 then
        local backup = site_queries .. ".bak." .. stamp
        vim.fn.rename(site_queries, backup)
        vim.notify("Moved stale treesitter queries to " .. backup, vim.log.levels.WARN)
      end

      -- core parsers installed by nvim-treesitter in site/parser: Neovim loads ANY
      -- parser/<lang>.so* file (a .bak suffix is still loaded!), so move them OUT of
      -- the parser directory entirely
      local site_parser = data .. "/site/parser"
      local disabled = data .. "/site/parser-disabled"
      for _, lang in ipairs(core) do
        for _, p in ipairs(vim.fn.glob(site_parser .. "/" .. lang .. ".so*", false, true)) do
          vim.fn.mkdir(disabled, "p")
          vim.fn.rename(p, disabled .. "/" .. vim.fs.basename(p) .. "." .. stamp)
        end
      end

      -- NOTE: do NOT move queries inside lazy plugins (lazy/*/queries, lazy/*/runtime/queries):
      -- that creates git "local changes" and breaks `:Lazy update/sync`. Only site/queries
      -- (symlinks created by old nvim-treesitter) needed to be moved aside.

      local parsers = { "html", "javascript", "json", "tsx", "typescript", "yaml" }
      vim.api.nvim_create_autocmd("VimEnter", {
        callback = function()
          local ok, ts = pcall(require, "nvim-treesitter")
          if ok then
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

  -- the Go toolchain is not installed by default: disable gopls so mason-lspconfig
  -- doesn't try (and fail) to install it ("Could not find executable \"go\" in PATH").
  -- nil (Nix LSP) is already provided by the system (CuriOS/nix), so don't let mason
  -- try to compile it with cargo.
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        gopls = { enabled = false, mason = false },
        nil_ls = { mason = false },
      },
    },
  },
}
