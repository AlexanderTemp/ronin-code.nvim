local fetch = require("ronin.fetch")
local langs = require("ronin.langs")
local store = require("ronin.store")

local M = {}

local config = {}
local state = {}

function M.setup(opts)
  -- A folder chosen in the home screen wins over the one in the configuration
  config = vim.tbl_extend("force", config, opts or {}, store.settings())
  config.dir = config.dir and vim.fs.normalize(config.dir)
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
    if config.dir then
      vim.fn.mkdir(config.dir, "p")
    end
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

local function open_solution(path)
  if vim.bo.buftype == "terminal" then
    vim.cmd("topleft vsplit")
  end
  vim.cmd.edit(vim.fn.fnameescape(path))
  state.solution = path
  open_terminal()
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
  local real = vim.uv.fs_realpath(path)
  store.save(real, {
    mode = problem.mode,
    title = problem.title,
    url = problem.url,
    meta = problem.meta,
    cases = problem.cases,
    solved = exists and store.load(real).solved or nil,
  })
  open_solution(path)
  if not exists then
    vim.fn.cursor(1, 1)
    vim.fn.search([[^\s\+$]], "c")
    vim.cmd("normal! $")
  end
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

local function ask_language(done)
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
    done(lang)
  end)
end

local function with_folder(action)
  if config.dir then
    return action()
  end
  M.folder(action)
end

function M.new()
  with_folder(function()
    ask_language(ask_link)
  end)
end

function M.blank()
  with_folder(function()
    ask_language(function(lang)
      open_problem(lang, { mode = "stdin", cases = {} })
    end)
  end)
end

local function solutions()
  local found = {}
  if not config.dir then
    return found
  end
  for _, folder in ipairs({ "leetcode", "codeforces", "." }) do
    local dir = vim.fs.normalize(vim.fs.joinpath(config.dir, folder))
    for name, kind in vim.fs.dir(dir) do
      if kind == "file" and name:match("^%d+%-") and langs.by_ext[vim.fn.fnamemodify(name, ":e")] then
        local path = vim.fs.joinpath(dir, name)
        local problem = store.load(vim.uv.fs_realpath(path))
        found[#found + 1] = {
          path = path,
          solved = problem.solved,
          label = vim.fs.normalize(vim.fs.joinpath(folder, name)),
          title = problem.title or "",
        }
      end
    end
  end
  return found
end

function M.problems()
  local found = solutions()
  if #found == 0 then
    return warn("No problems yet" .. (config.dir and " in " .. config.dir or ""))
  end
  vim.ui.select(found, {
    prompt = "My problems",
    format_item = function(item)
      return ("%s %s  %s"):format(item.solved and "✓" or "·", item.label, item.title)
    end,
  }, function(item)
    if item then
      open_solution(item.path)
    end
  end)
end

function M.folder(done)
  local prompt = done and "Choose a folder to save all your problems: " or "Problems folder: "
  local options = { prompt = prompt, default = config.dir or "", completion = "dir" }
  vim.ui.input(options, function(answer)
    if not answer or vim.trim(answer) == "" then
      return
    end
    local dir = vim.fs.normalize(vim.fn.fnamemodify(vim.fs.normalize(vim.trim(answer)), ":p"))
    if not pcall(vim.fn.mkdir, dir, "p") or vim.fn.isdirectory(dir) == 0 then
      return warn("Cannot use this folder: " .. dir)
    end
    config.dir = dir
    store.save_settings({ dir = dir })
    if vim.bo.filetype == "ronin" then
      M.home()
    end
    if done then
      done()
    end
  end)
end

function M.home()
  local found = solutions()
  local solved = #vim.tbl_filter(function(item)
    return item.solved
  end, found)
  local folder = config.dir and vim.fn.fnamemodify(config.dir, ":~") or "not set"
  require("ronin.home").open({
    { key = "n", label = "New problem from a LeetCode or Codeforces link", action = M.new },
    { key = "b", label = "Blank file", action = M.blank },
    { key = "p", label = "My problems", action = M.problems },
    { key = "g", label = "Syntax guides", action = M.guide },
    { key = "f", label = "Problems folder: " .. folder, action = function()
      M.folder()
    end },
  }, ("%d problems · %d solved · q closes"):format(#found, solved))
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
  local path = vim.bo.filetype ~= "ronin" and current_solution()
  if path then
    return require("ronin.guide").toggle(langs.by_ext[vim.fn.fnamemodify(path, ":e")])
  end
  vim.ui.select(langs.list, {
    prompt = "Syntax guide",
    format_item = function(lang)
      return lang.name
    end,
  }, function(lang)
    if lang then
      require("ronin.guide").toggle(lang)
    end
  end)
end

return M
