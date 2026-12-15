local M = {}

local LOGO = {
  "           ▄▄                                      ",
  "       ▄▄██████▄▄         █▀▀▄ █▀▀█ █▄  █ ▀█▀ █▄  █",
  "   ▄▄██████████████▄▄     █▄▄▀ █  █ █ ▀▄█  █  █ ▀▄█",
  "▄██████████████████████▄  █  █ █▄▄█ █   █ ▄█▄ █   █",
  "     █  ▀▀▄▄  ▄▄▀▀  █                              ",
  "      ▀████████████▀      ▬▬▬╋━━━━━━━━━━━━━━━━━━━━╸",
}
local MENU_WIDTH = 56
local namespace = vim.api.nvim_create_namespace("ronin_home")

local function draw(buf, win, items, status)
  local width, height = vim.api.nvim_win_get_width(win), vim.api.nvim_win_get_height(win)
  local lines, rows = {}, {}
  local function add(text, group, text_width)
    local indent = math.max(0, math.floor((width - (text_width or vim.fn.strdisplaywidth(text))) / 2))
    lines[#lines + 1] = (" "):rep(indent) .. text
    return { row = #lines - 1, col = indent, group = group, size = #text }
  end
  local marks = {}
  for _ = 1, math.max(0, math.floor((height - #LOGO - 2 * #items - 6) / 2)) do
    lines[#lines + 1] = ""
  end
  for _, line in ipairs(LOGO) do
    marks[#marks + 1] = add(line, "Title")
  end
  lines[#lines + 1] = ""
  marks[#marks + 1] = add("浪人 · train alone, one problem at a time", "Comment")
  lines[#lines + 1] = ""
  for _, item in ipairs(items) do
    lines[#lines + 1] = ""
    marks[#marks + 1] = add(("[%s]  %s"):format(item.key, item.label), "Normal", MENU_WIDTH)
    local mark = marks[#marks]
    marks[#marks + 1] = { row = mark.row, col = mark.col, size = 3, group = "Special" }
    rows[#rows + 1] = { line = #lines, col = mark.col, action = item.action }
  end
  lines[#lines + 1] = ""
  lines[#lines + 1] = ""
  marks[#marks + 1] = add(status, "Comment")

  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
  for priority, mark in ipairs(marks) do
    vim.api.nvim_buf_set_extmark(buf, namespace, mark.row, mark.col, {
      end_col = mark.col + mark.size,
      hl_group = mark.group,
      priority = 100 + priority,
    })
  end
  return rows
end

-- items: list of { key, label, action }
function M.open(items, status)
  local previous, win = vim.api.nvim_get_current_buf(), vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_win_set_buf(win, buf)
  vim.bo[buf].filetype = "ronin"
  for option, value in pairs({
    number = false,
    relativenumber = false,
    signcolumn = "no",
    cursorline = false,
    list = false,
    wrap = false,
  }) do
    vim.api.nvim_set_option_value(option, value, { scope = "local", win = win })
  end

  local rows, selected = draw(buf, win, items, status), 1
  local function select(index)
    selected = (index - 1) % #rows + 1
    vim.api.nvim_win_set_cursor(win, { rows[selected].line, rows[selected].col + 1 })
  end
  local function map(keys, action)
    for _, key in ipairs(keys) do
      vim.keymap.set("n", key, action, { buffer = buf, nowait = true, silent = true })
    end
  end
  for _, item in ipairs(items) do
    map({ item.key }, item.action)
  end
  map({ "j", "<Down>", "<Tab>" }, function()
    select(selected + 1)
  end)
  map({ "k", "<Up>", "<S-Tab>" }, function()
    select(selected - 1)
  end)
  map({ "<CR>" }, function()
    rows[selected].action()
  end)
  map({ "q" }, function()
    if vim.api.nvim_buf_is_valid(previous) then
      vim.api.nvim_win_set_buf(win, previous)
    else
      vim.cmd.enew()
    end
  end)
  vim.api.nvim_create_autocmd({ "VimResized", "WinResized" }, {
    group = vim.api.nvim_create_augroup("ronin_home", { clear = true }),
    callback = function()
      if vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == buf then
        rows = draw(buf, win, items, status)
        select(selected)
      end
    end,
  })
  select(1)
end

return M
