-- ==================== OPTIONS ==================== {{{1
vim.o.termguicolors = true
vim.o.shiftwidth = 2
vim.o.showtabline = 2
vim.o.tabstop = 2
vim.o.expandtab = true
vim.o.softtabstop = 2
vim.o.breakindent = true
vim.o.number = true
vim.o.relativenumber = true
vim.o.signcolumn = "yes"
vim.o.clipboard = "unnamedplus"
vim.o.scrolloff = 8
vim.o.wrap = false
vim.o.mouse = "a"
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.hlsearch = true
vim.o.inccommand = "split"
vim.o.undofile = true
vim.o.updatetime = 250
vim.o.list = true
vim.o.cursorline = true
vim.o.winborder = "rounded"
vim.o.completeopt = "menuone,noselect,popup"
vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }

-- ==================== GLOBALS ==================== {{{1
vim.g.netrw_preview = 1
vim.g.netrw_liststyle = 3
vim.g.netrw_winsize = 30
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- ==================== PLUGINS ==================== {{{1
vim.pack.add({
  "https://github.com/Shatur/neovim-ayu",
  { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
  "https://github.com/neovim/nvim-lspconfig",
  "https://github.com/mason-org/mason.nvim",
  "https://github.com/mason-org/mason-lspconfig.nvim",
  "https://github.com/ibhagwan/fzf-lua",
  "https://github.com/stevearc/oil.nvim",
  "https://github.com/ray-x/go.nvim",
  "https://github.com/lewis6991/gitsigns.nvim",
})

-- ==================== EDITOR KEYMAPS ==================== {{{1
local map = vim.keymap.set

map('n', "<ESC>", "<cmd>nohl<CR>")

map('n', '<leader>cr', '<cmd>update<bar>source<CR>', { desc = "Save + source config" })

-- native LSP completion is enabled per-buffer on LspAttach (autotrigger off)
map('i', '<C-Space>', function() vim.lsp.completion.get() end, { desc = "Trigger completion" })

-- FORCE MYSELF TO USE hjkl FOR NAV
map('n', '<left>', '<cmd>echo "Use h to move left!"<CR>')
map('n', '<right>', '<cmd>echo "Use l to move right!"<CR>')
map('n', '<up>', '<cmd>echo "Use k to move up!"<CR>')
map('n', '<down>', '<cmd>echo "Use j to move down!"<CR>')

-- ==================== DIAGNOSTICS ==================== {{{1
-- See `:help vim.diagnostic.*` for documentation on any of the below functions
map('n', '<leader>e', vim.diagnostic.open_float)
map('n', '<leader>q', vim.diagnostic.setloclist)

local virt_lines_ns = vim.api.nvim_create_namespace 'on_diagnostic_jump'
--- @param diagnostic? vim.Diagnostic
--- @param bufnr integer
local function on_jump(diagnostic, bufnr)
  if not diagnostic then return end
  vim.diagnostic.show(
    virt_lines_ns,
    bufnr,
    { diagnostic },
    { virtual_lines = { current_line = true }, virtual_text = true }
  )
end
vim.diagnostic.config({ jump = { on_jump = on_jump } })

-- ==================== PLUGIN SETUP ==================== {{{1
-- --- colorscheme (ayu) ---
require("ayu").colorscheme()

-- --- treesitter ---
require("nvim-treesitter").setup()
local treesitter_langs = { "lua", "vim", "go", "hcl", "python", "yaml", "c", "javascript", "zig", "odin", "typescript" }
-- only fetch parsers we don't already have (install() never updates existing ones)
local installed = require("nvim-treesitter").get_installed()
local missing = vim.tbl_filter(function(lang)
  return not vim.tbl_contains(installed, lang)
end, treesitter_langs)
if #missing > 0 then
  require("nvim-treesitter").install(missing)
end
vim.api.nvim_create_autocmd('FileType', {
  pattern = treesitter_langs,
  group = vim.api.nvim_create_augroup("treesitter_start", { clear = true }),
  callback = function() vim.treesitter.start() end,
})

-- --- oil.nvim ---
require("oil").setup({
  view_options = {
    show_hidden = true,
  },
  keymaps = {
    ["cp"] = "actions.copy_to_system_clipboard",
    ["pp"] = "actions.paste_from_system_clipboard",
  },
})
map("n", "-", "<CMD>Oil<CR>", { desc = "Open parent directory" })

-- --- go.nvim ---
-- disable go.nvim's global inlay-hint takeover (it enables hints for every LSP client)
require("go").setup({ lsp_inlay_hints = { enable = false } })

-- Run gofmt + goimports on save
local format_sync_grp = vim.api.nvim_create_augroup("goimports", {})
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = "*.go",
  callback = function()
    require('go.format').goimports()
  end,
  group = format_sync_grp,
})

-- --- fzf-lua ---
local fzf = require("fzf-lua")
fzf.setup({ ui_select = {} }) -- ui_select = {} registers fzf-lua as vim.ui.select
map("n", "<leader>ff", fzf.files, { desc = "Find files" })
map("n", "<leader>fg", fzf.live_grep, { desc = "Live grep" })
map("n", "<leader>fb", fzf.buffers, { desc = "Buffers" })
map("n", "<leader>fh", fzf.helptags, { desc = "Help tags" })

-- --- gitsigns ---
require("gitsigns").setup({
  on_attach = function(bufnr)
    local gs = require("gitsigns")
    local function gmap(lhs, rhs, desc)
      map("n", lhs, rhs, { buffer = bufnr, desc = desc })
    end
    -- hunk navigation (fall through to Vim's default in diff mode)
    gmap("]c", function()
      if vim.wo.diff then vim.cmd.normal({ "]c", bang = true }) else gs.nav_hunk("next") end
    end, "Next hunk")
    gmap("[c", function()
      if vim.wo.diff then vim.cmd.normal({ "[c", bang = true }) else gs.nav_hunk("prev") end
    end, "Prev hunk")
    -- actions
    gmap("<leader>hs", gs.stage_hunk, "Stage hunk")
    gmap("<leader>hr", gs.reset_hunk, "Reset hunk")
    gmap("<leader>hp", gs.preview_hunk, "Preview hunk")
    gmap("<leader>hb", function() gs.blame_line({ full = true }) end, "Blame line")
    gmap("<leader>tb", gs.toggle_current_line_blame, "Toggle line blame")
  end,
})

-- ==================== LSP ==================== {{{1
vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup("lsp_attach", { clear = true }),
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client ~= nil and client:supports_method('textDocument/completion') then
      vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
    end

    -- fuzzy LSP pickers (buffer-local; override the 0.11 defaults with fzf-lua UIs)
    local function pmap(lhs, fn, desc)
      map("n", lhs, fn, { buffer = ev.buf, desc = desc })
    end
    pmap("gd", fzf.lsp_definitions, "Definitions")
    pmap("grr", fzf.lsp_references, "References")
    pmap("gri", fzf.lsp_implementations, "Implementations")
    pmap("grt", fzf.lsp_typedefs, "Type definitions")
    pmap("gO", fzf.lsp_document_symbols, "Document symbols")
    pmap("<leader>fd", fzf.diagnostics_document, "Document diagnostics")
  end,
})

-- Register server configs BEFORE anything enables them.
vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      workspace = {
        library = vim.api.nvim_get_runtime_file("", true)
      }
    }
  }
})

require("mason").setup()

-- mason-lspconfig auto-enables (vim.lsp.enable) every installed server, so no
-- manual vim.lsp.enable() is needed. gopls also powers go.nvim's goimports-on-save.
local lsps = { "lua_ls", "bashls", "jsonls", "yamlls", "zls", "autotools_ls", "terraformls", "clangd", "gopls" }
require("mason-lspconfig").setup({
  ensure_installed = lsps,
})

map('n', '<leader>lf', vim.lsp.buf.format, { desc = "LSP format" })

-- vim: foldmethod=marker foldlevel=99
