-- ~/.config/nvim/init.lua
-- Plugin-free config. Works on Neovim 0.10 and 0.12.

local opt = vim.opt
local map = vim.keymap.set

-- Leader (set before any mappings)
vim.g.mapleader = " "

-- General
opt.mouse = "a"
opt.number = true
opt.relativenumber = true
opt.tabstop = 4
opt.shiftwidth = 4
opt.expandtab = true
opt.ignorecase = true
opt.smartcase = true
opt.clipboard = "unnamedplus" -- needs wl-clipboard (Wayland) or xclip (X11)
opt.autoread = true

-- Fuzzy-ish file finding with built-in :find (replaces fzf)
opt.path = { ".", "**" }
opt.wildmenu = true
opt.wildmode = { "longest:full", "full" }
opt.wildignore:append({ "*/.git/*", "*/node_modules/*", "*/build/*", "*.o", "*.pyc" })

-- Netrw (replaces ranger)
vim.g.netrw_banner = 0

-- Tabs: <leader>1..9 jump to tab, <leader>0 last tab
for i = 1, 9 do
  map("", "<leader>" .. i, i .. "gt", { desc = "Go to tab " .. i })
end
map("", "<leader>0", "<cmd>tablast<CR>", { desc = "Last tab" })
map("n", "<C-t><C-n>", "<cmd>tabnew<CR>", { desc = "New tab" })
map("", "<leader>t", "<cmd>tabnew<CR>", { desc = "New tab" })

-- Reopen last buffer in a vertical split
map("n", "<C-S-t>", "<cmd>vsplit | buffer #<CR>", { desc = "Reopen last buffer in split" })

-- File browser (was ranger): <leader>H/L/K/J/E
map("n", "<leader>H", "<cmd>leftabove vsplit | Explore<CR>", { desc = "Explore in left split" })
map("n", "<leader>L", "<cmd>rightbelow vsplit | Explore<CR>", { desc = "Explore in right split" })
map("n", "<leader>K", "<cmd>leftabove split | Explore<CR>", { desc = "Explore in top split" })
map("n", "<leader>J", "<cmd>rightbelow split | Explore<CR>", { desc = "Explore in bottom split" })
map("n", "<leader>E", "<cmd>Explore<CR>", { desc = "Explore here" })

-- Find file: <leader>h/l/k/j/e
-- Uses the fzf program (apt install fzf) in a floating window, no plugin.
-- Inside a git repo it lists git files (like :GFiles), otherwise all files.
-- Falls back to built-in :find if fzf isn't installed.
local function fzf_open(open_cmd, find_fallback)
  if vim.fn.executable("fzf") == 0 then
    vim.api.nvim_feedkeys(":" .. find_fallback, "n", false)
    return
  end

  local tmp = vim.fn.tempname()
  vim.fn.system({ "git", "rev-parse", "--is-inside-work-tree" })
  local source = vim.v.shell_error == 0
      and "git ls-files --cached --others --exclude-standard | "
      or ""
  local shell_cmd = source .. "fzf --layout=reverse > " .. vim.fn.shellescape(tmp)

  local width = math.floor(vim.o.columns * 0.8)
  local height = math.floor(vim.o.lines * 0.8)
  local buf = vim.api.nvim_create_buf(false, true)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    style = "minimal",
    border = "rounded",
  })

  local function on_exit()
    vim.schedule(function()
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_close(win, true)
      end
      if vim.api.nvim_buf_is_valid(buf) then
        vim.api.nvim_buf_delete(buf, { force = true })
      end
      local ok, lines = pcall(vim.fn.readfile, tmp)
      vim.fn.delete(tmp)
      if ok and lines[1] and lines[1] ~= "" then
        vim.cmd(open_cmd .. " " .. vim.fn.fnameescape(lines[1]))
      end
    end)
  end

  if vim.fn.has("nvim-0.11") == 1 then
    vim.fn.jobstart(shell_cmd, { term = true, on_exit = on_exit })
  else
    vim.fn.termopen(shell_cmd, { on_exit = on_exit })
  end
  vim.cmd.startinsert()
end

map("n", "<leader>h", function() fzf_open("leftabove vsplit", "vertical leftabove sfind ") end,
  { desc = "Find file, left split" })
map("n", "<leader>l", function() fzf_open("rightbelow vsplit", "vertical rightbelow sfind ") end,
  { desc = "Find file, right split" })
map("n", "<leader>k", function() fzf_open("leftabove split", "leftabove sfind ") end,
  { desc = "Find file, top split" })
map("n", "<leader>j", function() fzf_open("rightbelow split", "rightbelow sfind ") end,
  { desc = "Find file, bottom split" })
map("n", "<leader>e", function() fzf_open("edit", "find ") end, { desc = "Find file" })

-- Tab line showing tab numbers
function _G.MyTabLine()
  local s = ""
  local cur = vim.fn.tabpagenr()
  local last = vim.fn.tabpagenr("$")
  for i = 1, last do
    local buflist = vim.fn.tabpagebuflist(i)
    local winnr = vim.fn.tabpagewinnr(i)
    local bufnr = buflist[winnr]

    s = s .. "%" .. i .. "T"
    s = s .. (i == cur and "%1*" or "%2*") .. " "
    s = s .. "%#TabNum#" .. i
    s = s .. (i == cur and "%#TabLineSel#" or "%#TabLine#")

    local file = vim.fn.bufname(bufnr)
    if vim.bo[bufnr].buftype == "nofile" then
      file = vim.fn.substitute(file, [[.*\/\ze.]], "", "")
    else
      file = vim.fn.fnamemodify(file, ":p:t")
    end
    if file == "" then
      file = "[No Name]"
    end
    s = s .. " " .. file:gsub("%%", "%%%%") .. " "
  end
  s = s .. "%T%#TabLineFill#%="
  s = s .. (last > 1 and "%999XX" or "X")
  return s
end

opt.tabline = "%!v:lua.MyTabLine()"
opt.showtabline = 1

-- No status line; thin divider lines between splits instead
opt.laststatus = 0
opt.statusline = "%{repeat('─',winwidth(0))}"

-- Highlights (re-applied if the colorscheme changes)
local function set_highlights()
  vim.api.nvim_set_hl(0, "TabNum", { link = "Special" })
  vim.api.nvim_set_hl(0, "Pmenu", { ctermbg = "darkgray", bg = "darkgray" })
  vim.api.nvim_set_hl(0, "StatusLine", { link = "Normal" })
  vim.api.nvim_set_hl(0, "StatusLineNC", { link = "Normal" })
end
set_highlights()
vim.api.nvim_create_autocmd("ColorScheme", { callback = set_highlights })

-- :WP — word-processor mode for prose (buffer-local)
vim.api.nvim_create_user_command("WP", function()
  local buf = { buffer = true }
  map({ "n", "x" }, "j", "gj", buf)
  map({ "n", "x" }, "k", "gk", buf)
  vim.opt_local.formatoptions = "1"
  vim.opt_local.expandtab = false
  vim.opt_local.wrap = true
  vim.opt_local.linebreak = true
  vim.opt_local.spell = true
  vim.opt_local.spelllang = "en_us"
  vim.opt_local.thesaurus:append(vim.fn.stdpath("config") .. "/thesaurus/mthesaur.txt")
  vim.opt_local.complete:append("s")
end, { desc = "Word processor mode" })
