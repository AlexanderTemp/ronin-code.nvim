local langs = require("ronin.langs")
local runner = require("ronin.runner")
local store = require("ronin.store")

local M = {}

local TIMEOUT_MS = 10000
local MAX_OUTPUT = 16 * 1024 * 1024
local colors = { red = 31, green = 32, yellow = 33, dim = 90 }

-- print() escapes color codes under `nvim -l`
local function say(text)
  io.stdout:write(text, "\n")
  io.stdout:flush()
end

local function paint(color, text)
  return ("\27[%dm%s\27[0m"):format(colors[color], text)
end

local function close_enough(a, b)
  return a == b or math.abs(a - b) <= 1e-5 * math.max(1, math.abs(b))
end

local function same(a, b)
  if type(a) == "number" and type(b) == "number" then
    return close_enough(a, b)
  elseif type(a) ~= "table" or type(b) ~= "table" then
    return a == b
  elseif #a ~= #b then
    return false
  end
  for i = 1, #a do
    if not same(a[i], b[i]) then
      return false
    end
  end
  return true
end

local function sorted_form(value)
  if type(value) ~= "table" then
    return vim.json.encode(value)
  end
  local items = vim.tbl_map(sorted_form, value)
  table.sort(items)
  return "[" .. table.concat(items, ",") .. "]"
end

function M.compare_tokens(got, expected)
  local a, b = vim.split(vim.trim(got), "%s+"), vim.split(vim.trim(expected), "%s+")
  if #a ~= #b then
    return "WRONG"
  end
  for i, token in ipairs(a) do
    local x, y = tonumber(token), tonumber(b[i])
    local decimal = x and y and b[i]:find(".", 1, true)
    if token ~= b[i] and not (decimal and close_enough(x, y)) then
      return "WRONG"
    end
  end
  return "ACCEPTED"
end

function M.compare_json(got, expected)
  local ok_expected, want = pcall(vim.json.decode, expected)
  local ok_got, have = pcall(vim.json.decode, got)
  -- shortcut: prose outputs such as "2, nums = [1,2,_]" need a visual check, parse them if they become frequent
  if not ok_expected or not ok_got then
    return "CHECK"
  elseif same(have, want) then
    return "ACCEPTED"
  end
  return sorted_form(have) == sorted_form(want) and "ORDER DIFFERS" or "WRONG"
end

local function execute(command, dir, stdin)
  local chunks, size, process, flooded = {}, 0, nil, false
  local start = vim.uv.hrtime()
  process = vim.system(command, {
    cwd = dir,
    stdin = stdin,
    timeout = TIMEOUT_MS,
    stdout = function(_, data)
      if data and size < MAX_OUTPUT then
        chunks[#chunks + 1] = data
        size = size + #data
      elseif data and not flooded then
        flooded = true
        process:kill("sigkill")
      end
    end,
  })
  local result = process:wait()
  local elapsed = math.floor((vim.uv.hrtime() - start) / 1e6)
  return { code = result.code, signal = result.signal, stderr = result.stderr or "", elapsed = elapsed, flooded = flooded },
    table.concat(chunks)
end

local function section(label, text)
  text = vim.trim(text)
  if text ~= "" then
    say(paint("dim", "  " .. label))
    say("    " .. (text:sub(1, 1000):gsub("\n", "\n    ")))
  end
end

local function judge_case(problem, lang, dir, index)
  local case = problem.cases[index]
  local leetcode = problem.mode == "leetcode"
  local command = vim.list_extend({}, lang.run(dir, leetcode))
  if leetcode then
    command[#command + 1] = tostring(index)
  end
  local result, stdout = execute(command, dir, not leetcode and case.input or nil)
  local got, logs = stdout, ""
  if leetcode then
    logs, got = stdout:match("^(.*)\n" .. runner.MARK .. "([^\n]*)")
    logs, got = logs or stdout, runner.normalize(problem.meta, got or "")
  end

  local verdict
  if result.flooded then
    verdict = "OUTPUT LIMIT"
  elseif result.code == 124 then
    verdict = "TIME LIMIT"
  elseif result.code ~= 0 or result.signal ~= 0 then
    verdict = "RUNTIME ERROR"
  else
    verdict = (leetcode and M.compare_json or M.compare_tokens)(got, case.output)
  end
  local color = verdict == "ACCEPTED" and "green"
    or (verdict == "CHECK" or verdict == "ORDER DIFFERS") and "yellow"
    or "red"
  say(("Case %d  %s  %s"):format(index, paint(color, verdict), paint("dim", result.elapsed .. " ms")))
  if verdict ~= "ACCEPTED" then
    section("input", case.input)
    section("expected", case.output)
    section("got", got)
  end
  section("stdout", logs)
  section("stderr", result.stderr)
  return verdict == "ACCEPTED"
end

function M.main(path)
  local solution = path and vim.uv.fs_realpath(path)
  local lang = solution and langs.by_ext[vim.fn.fnamemodify(solution, ":e")]
  if not lang then
    say("usage: ronin-run <solution." .. table.concat(vim.tbl_keys(langs.by_ext), "|") .. ">")
    return 2
  end
  local missing = langs.missing(lang)
  if #missing > 0 then
    say(paint("red", "Missing: " .. table.concat(missing, ", ")) .. "  install: " .. lang.install)
    return 2
  end

  local problem = store.load(solution)
  local leetcode = problem.mode == "leetcode"
  if leetcode and problem.meta.manual then
    say(paint("yellow", "LeetCode uses a custom judge for this problem; run it on the website:"))
    say(problem.url)
    return 2
  end

  local dir = vim.fs.joinpath(vim.fn.stdpath("cache"), "ronin", lang.ext)
  vim.fs.rm(dir, { recursive = true, force = true })
  vim.fn.mkdir(dir, "p")
  store.write(vim.fs.joinpath(dir, leetcode and lang.solution or lang.program), store.read(solution))
  if leetcode then
    store.write(vim.fs.joinpath(dir, lang.runner), runner.generate(lang, problem.meta, problem.cases))
  end

  if lang.build then
    local built = vim.system(lang.build(dir, leetcode), { cwd = dir, text = true }):wait()
    local messages = vim.trim((built.stdout or "") .. (built.stderr or ""))
    if built.code ~= 0 then
      say(paint("red", "COMPILE ERROR") .. "\n" .. messages)
      return 1
    elseif messages ~= "" then
      say(paint("dim", messages))
    end
  end

  if #problem.cases == 0 then
    say(paint("dim", "No test cases: type the input (Ctrl-D ends it)"))
    local command = table.concat(vim.tbl_map(vim.fn.shellescape, lang.run(dir, false)), " ")
    vim.uv.chdir(dir)
    return os.execute(command) == 0 and 0 or 1
  end
  local passed = 0
  for index = 1, #problem.cases do
    passed = passed + (judge_case(problem, lang, dir, index) and 1 or 0)
  end
  local all = passed == #problem.cases
  if all and not problem.solved then
    problem.solved = true
    store.save(solution, problem)
  end
  say(paint(all and "green" or "red", ("%d/%d passed"):format(passed, #problem.cases)))
  return all and 0 or 1
end

return M
