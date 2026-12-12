local store = require("ronin.store")

local M = {}

local FADE_STEPS, FADE_INTERVAL_MS = 8, 15
local HINTS = " type to filter · ↑↓ scroll · Tab enter guide · Ctrl-e edit · Esc close "
local namespace = vim.api.nvim_create_namespace("ronin_guide")
local ui

function M.sections(text)
  local sections = {}
  for _, line in ipairs(vim.split(vim.trim(text), "\n")) do
    if line:match("^## ") then
      sections[#sections + 1] = { title = line:lower(), lines = {} }
    end
    if #sections > 0 then
      table.insert(sections[#sections].lines, line)
    end
  end
  return sections
end

local function contains(text, words)
  for _, word in ipairs(words) do
    if not text:find(word, 1, true) then
      return false
    end
  end
  return true
end

-- Sections matching every word, with title matches first
function M.filter(sections, query)
  local words = vim.split(query:lower(), "%s+", { trimempty = true })
  local titles, bodies = {}, {}
  for _, section in ipairs(sections) do
    if contains(section.title, words) then
      titles[#titles + 1] = section
    elseif contains(table.concat(section.lines, "\n"):lower(), words) then
      bodies[#bodies + 1] = section
    end
  end
  return vim.list_extend(titles, bodies), words
end

local function highlight(lines, words)
  for row, line in ipairs(lines) do
    if line:match("^## ") then
      vim.api.nvim_buf_set_extmark(ui.content_buf, namespace, row - 1, 0, { end_col = 3, conceal = "" })
      vim.api.nvim_buf_set_extmark(ui.content_buf, namespace, row - 1, 0, { end_col = #line, hl_group = "Title" })
    end
    for _, word in ipairs(words) do
      local first, last = line:lower():find(word, 1, true)
      while first do
        vim.api.nvim_buf_set_extmark(ui.content_buf, namespace, row - 1, first - 1, {
          end_col = last,
          hl_group = "Search",
        })
        first, last = line:lower():find(word, last + 1, true)
      end
    end
  end
end

local function render()
  local found, words = M.filter(ui.sections, vim.api.nvim_buf_get_lines(ui.search_buf, 0, 1, false)[1])
  local lines = {}
  for _, section in ipairs(found) do
    vim.list_extend(lines, section.lines)
    if lines[#lines] ~= "" then
      lines[#lines + 1] = ""
    end
  end
  if #found == 0 then
    lines = { "No matches" }
  end
  vim.bo[ui.content_buf].modifiable = true
  vim.api.nvim_buf_set_lines(ui.content_buf, 0, -1, false, lines)
  vim.bo[ui.content_buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(ui.content_buf, namespace, 0, -1)
  highlight(lines, words)
  vim.api.nvim_win_set_cursor(ui.content, { 1, 0 })
end

function M.close()
  if not ui then
    return
  end
  local closing = ui
  ui = nil
  vim.cmd.stopinsert()
  for _, win in ipairs({ closing.search, closing.content }) do
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
  end
  if vim.api.nvim_win_is_valid(closing.origin) then
    vim.api.nvim_set_current_win(closing.origin)
  end
end

local function fade_in(windows)
  local step = 0
  local timer = assert(vim.uv.new_timer())
  timer:start(0, FADE_INTERVAL_MS, vim.schedule_wrap(function()
    if timer:is_closing() then
      return
    end
    step = step + 1
    local blend = math.floor(100 * (1 - step / FADE_STEPS) ^ 3)
    for _, win in ipairs(windows) do
      if vim.api.nvim_win_is_valid(win) then
        vim.wo[win].winblend = blend
      end
    end
    if step >= FADE_STEPS then
      timer:close()
    end
  end))
end

local function open_float(enter, options)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  local win = vim.api.nvim_open_win(buf, enter, vim.tbl_extend("error", options, {
    relative = "editor",
    style = "minimal",
    border = "rounded",
    title_pos = "center",
  }))
  vim.wo[win].winblend = 100
  return buf, win
end

local function set_keys(path)
  local function map(modes, buf, keys, action)
    for _, key in ipairs(keys) do
      vim.keymap.set(modes, key, action, { buffer = buf, nowait = true, silent = true })
    end
  end
  local function scroll(key)
    return function()
      vim.api.nvim_win_call(ui.content, function()
        vim.cmd("normal! " .. vim.keycode(key))
      end)
    end
  end
  local function edit()
    M.close()
    vim.cmd.split(vim.fn.fnameescape(path))
  end
  local both = { "n", "i" }
  map(both, ui.search_buf, { "<Esc>" }, M.close)
  map(both, ui.search_buf, { "<Tab>", "<CR>" }, function()
    vim.cmd.stopinsert()
    vim.api.nvim_set_current_win(ui.content)
  end)
  map(both, ui.search_buf, { "<Down>" }, scroll("3<C-e>"))
  map(both, ui.search_buf, { "<Up>" }, scroll("3<C-y>"))
  map(both, ui.search_buf, { "<C-d>", "<PageDown>" }, scroll("<C-d>"))
  map(both, ui.search_buf, { "<C-u>", "<PageUp>" }, scroll("<C-u>"))
  map(both, ui.search_buf, { "<C-e>" }, edit)
  map("n", ui.content_buf, { "<Esc>", "q" }, M.close)
  map("n", ui.content_buf, { "<C-e>" }, edit)
  map("n", ui.content_buf, { "<Tab>", "/", "i" }, function()
    vim.api.nvim_set_current_win(ui.search)
    vim.cmd("startinsert!")
  end)
end

function M.toggle(lang)
  if ui then
    return M.close()
  end
  local path = ("%s/guides/%s.md"):format(store.root, lang.ext)
  local width = math.min(90, vim.o.columns - 4)
  local height = math.max(5, math.floor(vim.o.lines * 0.8) - 5)
  local row, col = math.floor((vim.o.lines - height - 5) / 2), math.floor((vim.o.columns - width) / 2)
  ui = { origin = vim.api.nvim_get_current_win(), sections = M.sections(store.read(path)) }
  ui.content_buf, ui.content = open_float(false, {
    row = row + 3,
    col = col,
    width = width,
    height = height,
    footer = HINTS,
    footer_pos = "center",
    title = "",
  })
  ui.search_buf, ui.search = open_float(true, {
    row = row,
    col = col,
    width = width,
    height = 1,
    title = (" %s guide "):format(lang.name),
  })
  vim.b[ui.search_buf].completion = false
  vim.b[ui.search_buf].minipairs_disable = true
  pcall(vim.treesitter.start, ui.content_buf, "markdown")
  vim.wo[ui.content].conceallevel = 2
  vim.wo[ui.content].concealcursor = "nvic"
  vim.wo[ui.content].spell = false

  set_keys(path)
  vim.api.nvim_create_autocmd({ "TextChangedI", "TextChanged" }, { buffer = ui.search_buf, callback = render })
  for _, win in ipairs({ ui.search, ui.content }) do
    vim.api.nvim_create_autocmd("WinClosed", {
      pattern = tostring(win),
      once = true,
      callback = vim.schedule_wrap(function()
        if ui and (ui.search == win or ui.content == win) then
          M.close()
        end
      end),
    })
  end
  render()
  fade_in({ ui.search, ui.content })
  vim.cmd.startinsert()
end

return M
