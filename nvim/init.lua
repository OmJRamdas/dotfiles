-- options
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.termguicolors = true
vim.opt.showmode = false -- lualine already shows the mode

-- pick up changes made outside nvim (e.g. by Claude Code): unmodified buffers
-- reload on focus/buffer switch; modified ones get a warning, never overwritten
vim.opt.autoread = true
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold" }, {
  command = "checktime",
})

-- clipboard: no xclip/xsel/wl-copy installed, so use OSC52 (terminal escape
-- codes) instead. WezTerm supports OSC52 natively, so yanks reach the real
-- system clipboard with no external dependency, even over SSH.
vim.g.clipboard = {
  name = "OSC 52",
  copy = {
    ["+"] = require("vim.ui.clipboard.osc52").copy("+"),
    ["*"] = require("vim.ui.clipboard.osc52").copy("*"),
  },
  paste = {
    ["+"] = require("vim.ui.clipboard.osc52").paste("+"),
    ["*"] = require("vim.ui.clipboard.osc52").paste("*"),
  },
}

-- transparent background: let the terminal's background/theme (e.g. WezTerm) show through
local function set_transparent_bg()
  for _, group in ipairs({
    "Normal", "NormalNC", "NormalFloat", "SignColumn", "EndOfBuffer",
    "LineNr", "CursorLineNr", "FoldColumn", "GitSignsAdd", "GitSignsChange", "GitSignsDelete",
  }) do
    vim.api.nvim_set_hl(0, group, { bg = "none" })
  end
end
set_transparent_bg()
vim.api.nvim_create_autocmd("ColorScheme", { callback = set_transparent_bg })

-- keymaps
vim.g.mapleader = " "

-- lazy.nvim bootstrap
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({ "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git", lazypath })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  { "nvim-telescope/telescope.nvim", dependencies = { "nvim-lua/plenary.nvim" }, cond = vim.fn.has("nvim-0.11") == 1 },
  { "neovim/nvim-lspconfig", cond = vim.fn.has("nvim-0.10") == 1 },
  { "williamboman/mason.nvim", cond = vim.fn.has("nvim-0.10") == 1 },
  { "williamboman/mason-lspconfig.nvim", cond = vim.fn.has("nvim-0.10") == 1 },
  {
    -- completion popup fed by the LSP servers below
    "saghen/blink.cmp",
    version = "1.*",
    opts = {
      keymap = { preset = "super-tab" }, -- C-space open, Tab accept, C-n/C-p select
      sources = { default = { "lsp", "path", "buffer" } },
    },
  },
  { "nvim-treesitter/nvim-treesitter", build = ":TSUpdate" },
  {
    "rebelot/kanagawa.nvim",
    priority = 1000,
    config = function()
      require("kanagawa").setup({ transparent = true })
      vim.cmd.colorscheme("kanagawa")
    end,
  },
  {
    -- renders markdown inline (headings, code blocks, tables, checkboxes);
    -- the line under the cursor stays raw so it's easy to edit
    "MeanderingProgrammer/render-markdown.nvim",
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
    ft = { "markdown" },
    opts = {},
  },
  {
    -- inline image display in markdown (and other filetypes) using the Kitty
    -- graphics protocol. Works when nvim runs directly in WezTerm; disabled
    -- inside herdr/tmux (they don't pass image protocols through).
    -- Deps: sudo apt install luarocks imagemagick
    "3rd/image.nvim",
    -- only load when running directly in WezTerm, not through a multiplexer
    cond = not (vim.env.TMUX or vim.env.HERDR or vim.env.HERDR_WORKSPACE),
    ft = { "markdown" },
    opts = {
      backend = "kitty",
      processor = "magick_cli", -- uses `convert` CLI, no luarock needed
      integrations = {
        markdown = {
          enabled = true,
          clear_in_insert_mode = true,  -- hide images while typing
          only_render_image_at_cursor = false,
        },
      },
      max_width = 80,
      max_height = 30,
      max_width_window_percentage = 60,
      editor_only_render_when_focused = true,
    },
  },
  { "aklt/plantuml-syntax", ft = "plantuml" },
  {
    "nvim-tree/nvim-tree.lua",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      require("nvim-tree").setup()
    end,
  },
  {
    "NeogitOrg/neogit",
    dependencies = { "nvim-lua/plenary.nvim", "nvim-tree/nvim-web-devicons" },
    config = function()
      require("neogit").setup()
    end,
  },
  {
    "lewis6991/gitsigns.nvim",
    config = function()
      require("gitsigns").setup({
        current_line_blame = true,
      })
    end,
  },
  {
    "sindrets/diffview.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function()
      require("diffview").setup()
    end,
  },
  {
    -- config style borrowed from LazyVim's lualine spec (lua/lazyvim/plugins/ui.lua),
    -- adapted since we don't have LazyVim's icons/root_dir/Snacks/noice/dap helpers
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      -- start from kanagawa's own lualine theme, then punch up the "a" section
      -- (mode indicator) with stronger, more saturated colors per mode.
      local ok, theme = pcall(require, "lualine.themes.kanagawa")
      if not ok then
        theme = require("lualine.themes.auto")
      end
      local strong = {
        normal = "#7e9cd8",
        insert = "#ff9e3b", -- orange
        visual = "#957fb8",
        replace = "#e46876",
        command = "#e6c384",
        terminal = "#98bb6c",
      }
      for mode, color in pairs(strong) do
        if theme[mode] and theme[mode].a then
          theme[mode].a.bg = color
          theme[mode].a.gui = "bold"
        end
      end

      require("lualine").setup({
        options = {
          theme = theme,
          globalstatus = true,
        },
        sections = {
          lualine_a = {
            {
              -- pad every mode name to the same width so sections to the
              -- right don't shift when switching NORMAL/INSERT/VISUAL/etc.
              "mode",
              fmt = function(str) return string.format("%-8s", str) end,
            },
          },
          lualine_b = {
            "branch",
            {
              -- repo name (git toplevel dir), e.g. "tetramem-work"
              function()
                local dict = vim.b.gitsigns_status_dict
                if dict and dict.root then
                  return vim.fn.fnamemodify(dict.root, ":t")
                end
                return ""
              end,
              icon = "",
            },
          },
          lualine_c = {
            -- current working directory (LazyVim calls this "root_dir")
            { function() return vim.fn.fnamemodify(vim.fn.getcwd(), ":~") end, icon = "" },
            {
              "diagnostics",
              symbols = { error = " ", warn = " ", info = " ", hint = " " },
            },
            { "filetype", icon_only = true, separator = "", padding = { left = 1, right = 0 } },
            { "filename", path = 1 },
          },
          lualine_x = {
            {
              "diff",
              symbols = { added = "+", modified = "~", removed = "-" },
              source = function()
                local gitsigns = vim.b.gitsigns_status_dict
                if gitsigns then
                  return { added = gitsigns.added, modified = gitsigns.changed, removed = gitsigns.removed }
                end
              end,
            },
          },
          lualine_y = {
            { "progress", separator = " ", padding = { left = 1, right = 0 } },
            { "location", padding = { left = 0, right = 1 } },
          },
          lualine_z = {
            function() return " " .. os.date("%R") end,
          },
        },
        extensions = { "nvim-tree", "lazy" },
      })
    end,
  },
})

-- mason + lsp (requires nvim 0.10+)
if vim.fn.has("nvim-0.10") == 1 then
  require("mason").setup()
  require("mason-lspconfig").setup({ ensure_installed = { "lua_ls", "pyright", "clangd" } })
  vim.lsp.config("*", { capabilities = require("blink.cmp").get_lsp_capabilities() })
  vim.lsp.enable({ "lua_ls", "pyright", "clangd" })
end

-- lsp keymaps (buffer-local, only set where an LSP client is attached)
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local opts = { buffer = args.buf }
    vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
    vim.keymap.set("n", "gD", vim.lsp.buf.declaration, opts)
    vim.keymap.set("n", "gr", vim.lsp.buf.references, opts)
    vim.keymap.set("n", "gi", vim.lsp.buf.implementation, opts)
    vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)
    vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)
    vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, opts)
    vim.keymap.set("n", "[d", vim.diagnostic.goto_prev, opts)
    vim.keymap.set("n", "]d", vim.diagnostic.goto_next, opts)
    vim.keymap.set("n", "<leader>de", vim.diagnostic.open_float, opts)
  end,
})

-- treesitter highlighting (main branch API: install parsers, then enable
-- highlighting per filetype via core vim.treesitter.start())
local ts_filetypes = { "markdown", "lua", "python", "bash", "c", "cpp", "rust" }
require("nvim-treesitter").install({ "markdown_inline", unpack(ts_filetypes) })
vim.api.nvim_create_autocmd("FileType", {
  pattern = ts_filetypes,
  callback = function(args)
    local lang = vim.treesitter.language.get_lang(args.match) or args.match
    local ok, loaded = pcall(vim.treesitter.language.add, lang)
    if ok and loaded then
      vim.treesitter.start()
    end
  end,
})

-- telescope keymaps
if vim.fn.has("nvim-0.11") == 1 then
  local t = require("telescope.builtin")
  vim.keymap.set("n", "<leader>ff", t.find_files)
  vim.keymap.set("n", "<leader>fg", t.live_grep)
  vim.keymap.set("n", "<leader>fb", t.buffers)
end

-- nvim-tree keymaps
vim.keymap.set("n", "<leader>e", "<cmd>NvimTreeToggle<CR>")

-- neogit keymaps
vim.keymap.set("n", "<leader>g", "<cmd>Neogit<CR>")

-- diffview keymaps (merge conflict resolution)
vim.keymap.set("n", "<leader>do", "<cmd>DiffviewOpen<CR>")
vim.keymap.set("n", "<leader>dc", "<cmd>DiffviewClose<CR>")
vim.keymap.set("n", "<leader>dh", "<cmd>DiffviewFileHistory %<CR>")

-- copy "path:line" (normal mode) or "path:startLine-endLine" (visual mode)
-- to the system clipboard, e.g. to paste into a Claude prompt as a reference.
local function yank_file_line_ref()
  -- absolute path of the current file, then made relative to the git root
  -- (falling back to cwd) so the ref is stable regardless of nvim's cwd.
  local abs = vim.fn.expand("%:p")
  local root = vim.fn.systemlist({ "git", "-C", vim.fn.expand("%:p:h"), "rev-parse", "--show-toplevel" })[1]
  local base = (vim.v.shell_error == 0 and root ~= "" and root) or vim.fn.getcwd()
  local path = abs
  if abs:sub(1, #base + 1) == base .. "/" then
    path = abs:sub(#base + 2)
  end
  local mode = vim.fn.mode()
  local ref
  if mode == "v" or mode == "V" or mode == "\22" then
    vim.cmd("normal! \27") -- exit visual mode so '< '> marks are set
    local s = vim.fn.line("'<")
    local e = vim.fn.line("'>")
    ref = (s == e) and (path .. ":" .. s) or (path .. ":" .. s .. "-" .. e)
  else
    ref = path .. ":" .. vim.fn.line(".")
  end
  vim.fn.setreg("+", ref)
  vim.notify("Copied " .. ref)
end
vim.keymap.set({ "n", "v" }, "<leader>cl", yank_file_line_ref)

-- gitsigns keymaps
vim.keymap.set("n", "<leader>hb", function() require("gitsigns").blame_line({ full = true }) end)
vim.keymap.set("n", "<leader>tb", function() require("gitsigns").toggle_current_line_blame() end)

-- toggle scrollbind/cursorbind (e.g. to scroll diffview panels independently)
vim.keymap.set("n", "<leader>sb", "<cmd>set scb! crb!<CR>", { desc = "Toggle scrollbind/cursorbind" })

-- markdown: wrap at word boundaries and indent wrapped lines under text
vim.api.nvim_create_autocmd("FileType", {
  pattern = "markdown",
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
    vim.opt_local.breakindent = true
  end,
})

-- toggle inline markdown rendering
vim.keymap.set("n", "<leader>mt", "<cmd>RenderMarkdown toggle<CR>", { desc = "Toggle markdown rendering" })

-- ── Markdown image preview ──────────────────────────────────────────────
-- <leader>mi  peek at the image link on the current line (wezterm imgcat
--             in a new window, same pattern as PumlShow; works through herdr)
-- <leader>mp  render the whole file to self-contained HTML (images embedded)
--             and open in the default browser — the VS Code preview equivalent
--             (needs `pandoc` on PATH: sudo apt install pandoc)

local function md_image_peek()
  local line = vim.api.nvim_get_current_line()
  local img_path = line:match("!%[.-%]%((.-)%)")
  if not img_path then
    return vim.notify("No image link on this line  (expected ![…](path))", vim.log.levels.WARN)
  end
  if img_path:match("^https?://") then
    return vim.notify("URL image — download it first", vim.log.levels.WARN)
  end
  -- resolve relative paths against the markdown file's directory
  if not img_path:match("^/") then
    img_path = vim.fn.expand("%:p:h") .. "/" .. img_path
  end
  img_path = vim.fn.resolve(img_path)
  if vim.fn.filereadable(img_path) == 0 then
    return vim.notify("Image not found: " .. img_path, vim.log.levels.ERROR)
  end
  local show = "wezterm imgcat " .. vim.fn.shellescape(img_path) .. "; read -n1 -s; exit"
  vim.fn.jobstart(
    { "wezterm", "start", "--always-new-process", "--", "bash", "-c", show },
    { detach = true }
  )
end

local function md_preview()
  local src = vim.fn.expand("%:p")
  if src == "" then
    return vim.notify("MdPreview: buffer has no file", vim.log.levels.ERROR)
  end
  vim.cmd("silent update")
  if vim.fn.executable("pandoc") == 0 then
    return vim.notify("MdPreview: pandoc not found (sudo apt install pandoc)", vim.log.levels.ERROR)
  end
  local outdir = vim.fn.stdpath("cache") .. "/mdpreview"
  vim.fn.mkdir(outdir, "p")
  local html = outdir .. "/" .. vim.fn.expand("%:t:r") .. ".html"
  local res = vim.fn.system({
    "pandoc", src,
    "-o", html,
    "--standalone",
    "--embed-resources",
    "--metadata", "title=" .. vim.fn.expand("%:t:r"),
    "--resource-path=" .. vim.fn.expand("%:p:h"),
  })
  if vim.v.shell_error ~= 0 then
    return vim.notify("MdPreview: pandoc failed\n" .. res, vim.log.levels.ERROR)
  end
  vim.fn.jobstart({ "xdg-open", html }, { detach = true })
  vim.notify("Preview opened in browser")
end

vim.api.nvim_create_autocmd("FileType", {
  pattern = "markdown",
  callback = function(args)
    vim.keymap.set("n", "<leader>mi", md_image_peek, { buffer = args.buf, desc = "Peek image under cursor (wezterm)" })
    vim.keymap.set("n", "<leader>mp", md_preview, { buffer = args.buf, desc = "Preview markdown in browser" })
  end,
})

-- plantuml: render the current file to PNG and show it inline via WezTerm's
-- imgcat in a new WezTerm window (needs `plantuml` and `wezterm` on PATH).
vim.filetype.add({ extension = { puml = "plantuml", plantuml = "plantuml", pu = "plantuml" } })

local function puml_show()
  local src = vim.fn.expand("%:p")
  if src == "" then
    return vim.notify("PumlShow: buffer has no file", vim.log.levels.ERROR)
  end
  vim.cmd("silent update")
  local outdir = vim.fn.stdpath("cache") .. "/puml"
  vim.fn.mkdir(outdir, "p")
  local res = vim.fn.system({ "plantuml", "-tpng", "-o", outdir, src })
  if vim.v.shell_error ~= 0 then
    return vim.notify("PumlShow: plantuml failed\n" .. res, vim.log.levels.ERROR)
  end
  local png = outdir .. "/" .. vim.fn.expand("%:t:r") .. ".png"
  -- :! has no controlling tty (imgcat fails with ENXIO), so show the image in
  -- its own WezTerm window; any key closes it. `wezterm start` is used rather
  -- than `wezterm cli` because tmux can hold a stale WEZTERM_UNIX_SOCKET.
  local show = "wezterm imgcat " .. vim.fn.shellescape(png) .. "; read -n1 -s; exit"
  -- (herdr panes don't pass image protocols through, so no pane variant)
  vim.fn.jobstart({ "wezterm", "start", "--always-new-process", "--", "bash", "-c", show }, { detach = true })
end
vim.api.nvim_create_user_command("PumlShow", puml_show, {})
vim.api.nvim_create_autocmd("FileType", {
  pattern = "plantuml",
  callback = function(args)
    vim.keymap.set("n", "<leader>pv", puml_show, { buffer = args.buf, desc = "Render PlantUML" })
  end,
})

-- modules
-- require("config.keymaps")
-- require("config.autocmds")
