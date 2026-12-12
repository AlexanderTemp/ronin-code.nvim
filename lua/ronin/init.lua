local fetch = require("ronin.fetch")
local langs = require("ronin.langs")
local store = require("ronin.store")

local M = {}

local config = { dir = vim.fn.getcwd() }
local state = {}

function M.setup(opts)
  config = vim.tbl_extend("force", config, opts or {})
  config.dir = vim.fs.normalize(config.dir)
end

local function warn(message)
  vim.notify(message, vim.log.levels.WARN)
end

local function window_of(buf)
  local win = buf and vim.fn.bufwinid(buf) or -1
  return win ~= -1 and win or nil
end

local function open_terminal()
  local alive = state.job and vim.fn.jobwait({ state.job }, 0)[1] == -1
  if alive and window_of(state.terminal) then
    return
  end
  local code = vim.api.nvim_get_current_win()
  vim.cmd("botright vsplit")
  if alive then
    vim.api.nvim_win_set_buf(0, state.terminal)
  else
    state.terminal = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_win_set_buf(0, state.terminal)
    state.job = vim.fn.jobstart(vim.o.shell, {
      term = true,
      cwd = config.dir,
      env = { PATH = store.root .. "/bin:" .. vim.env.PATH },
    })
  end
  vim.api.nvim_set_current_win(code)
end

-- Follows the naming already used in the solutions folder: <sequence>-<problem id>.<ext>
local function solution_path(dir, id, ext)
  local last = 0
  for name in vim.fs.dir(dir) do
    if id and name:match("^%d+%-(.+)$") == id .. "." .. ext then
      return vim.fs.joinpath(dir, name)
    end
    last = math.max(last, tonumber(name:match("^(%d+)%-")) or 0)
  end
  return vim.fs.joinpath(dir, ("%d-%s.%s"):format(last + 1, id or "scratch", ext))
end

local function initial_text(lang, problem)
  local lines = {}
  for _, text in ipairs({ problem.title, problem.url }) do
    lines[#lines + 1] = lang.comment .. " " .. vim.trim(text:gsub("%c", " "))
  end
  if #lines > 0 then
    lines[#lines + 1] = ""
  end
  if problem.mode == "leetcode" then
    vim.list_extend(lines, lang.header)
    lines[#lines + 1] = lang.comment .. " @leet start"
    vim.list_extend(lines, vim.split(problem.snippets[lang.slug], "\n"))
    lines[#lines + 1] = lang.comment .. " @leet end"
  else
    vim.list_extend(lines, vim.split(lang.template, "\n"))
  end
  return table.concat(lines, "\n") .. "\n"
end

local function open_problem(lang, problem, site)
  if problem.mode == "leetcode" and not problem.snippets[lang.slug] then
    return warn("LeetCode does not offer this problem in " .. lang.name)
  end
  local dir = site and vim.fs.joinpath(config.dir, site) or config.dir
  vim.fn.mkdir(dir, "p")
  local path = solution_path(dir, problem.id and problem.id:gsub("%W", ""), lang.ext)
  local exists = vim.uv.fs_stat(path) ~= nil
  if not exists then
    store.write(path, initial_text(lang, problem))
  end
  local record = { mode = problem.mode, url = problem.url, meta = problem.meta, cases = problem.cases }
  store.save(vim.uv.fs_realpath(path), record)
  if vim.bo.buftype == "terminal" then
    vim.cmd("topleft vsplit")
  end
  vim.cmd.edit(vim.fn.fnameescape(path))
  state.solution = path
  if not exists then
    vim.fn.cursor(1, 1)
    vim.fn.search([[^\s\+$]], "c")
    vim.cmd("normal! $")
  end
  open_terminal()
  vim.notify(("%s: %d test cases"):format(vim.fs.basename(path), #problem.cases))
end

local function ask_link(lang)
  local ok, clipboard = pcall(vim.fn.getreg, "+")
  local default = ok and fetch.parse_url(clipboard) and vim.trim(clipboard) or ""
  vim.ui.input({ prompt = "Problem link (empty = blank file): ", default = default }, function(link)
    if not link then
      return
    elseif vim.trim(link) == "" then
      return open_problem(lang, { mode = "stdin", cases = {} })
    end
    local target = fetch.parse_url(link)
    if not target then
      return warn("Not a Codeforces or LeetCode problem link")
    end
    fetch.problem(target, function(problem, err)
      if not problem then
        return warn(err)
      end
      open_problem(lang, problem, target.site)
    end)
  end)
end

function M.new()
  vim.ui.select(langs.list, {
    prompt = "Language",
    format_item = function(lang)
      return lang.name .. (#langs.missing(lang) > 0 and " (not installed)" or "")
    end,
  }, function(lang)
    if not lang then
      return
    end
    local missing = langs.missing(lang)
    if #missing > 0 then
      return warn(("%s needs %s: %s"):format(lang.name, table.concat(missing, ", "), lang.install))
    end
    ask_link(lang)
  end)
end

local function current_solution()
  local path = vim.api.nvim_buf_get_name(0)
  if vim.bo.buftype == "" and langs.by_ext[vim.fn.fnamemodify(path, ":e")] then
    state.solution = path
  end
  return state.solution
end

function M.run()
  local path = current_solution()
  if not path then
    return warn("Open a solution first")
  end
  vim.cmd("silent wall")
  open_terminal()
  vim.api.nvim_chan_send(state.job, "clear; ronin-run " .. vim.fn.shellescape(path) .. "\r")
  local win = window_of(state.terminal)
  vim.api.nvim_win_set_cursor(win, { vim.api.nvim_buf_line_count(state.terminal), 0 })
end

function M.guide()
  if window_of(state.guide) then
    return vim.api.nvim_win_close(window_of(state.guide), false)
  end
  local path = current_solution()
  if not path then
    return warn("Open a solution first")
  end
  local code, terminal = vim.api.nvim_get_current_win(), window_of(state.terminal)
  if terminal then
    vim.api.nvim_set_current_win(terminal)
  end
  vim.cmd(terminal and "aboveleft split" or "botright vsplit")
  vim.cmd.edit(vim.fn.fnameescape(("%s/guides/%s.md"):format(store.root, vim.fn.fnamemodify(path, ":e"))))
  state.guide = vim.api.nvim_get_current_buf()
  vim.api.nvim_set_current_win(code)
end

return M
