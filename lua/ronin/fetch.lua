local M = {}

local LEETCODE_QUERY = "query q($s:String!){question(titleSlug:$s){questionFrontendId title content metaData "
  .. "exampleTestcaseList codeSnippets{langSlug code}}}"

local entities = { lt = "<", gt = ">", quot = '"', nbsp = " ", amp = "&", ["#39"] = "'", ["#x27"] = "'" }

local function plain(html)
  local text = html:gsub("\r", ""):gsub("<br%s*/?>", "\n"):gsub("</div>", "\n"):gsub("<[^>]+>", "")
  return (text:gsub("&([#%w]+);", entities))
end

function M.parse_url(url)
  local host, path = vim.trim(url or ""):match("^https?://([%w.-]+)(/[^?#]*)")
  if host == "leetcode.com" or host == "www.leetcode.com" then
    local slug = path:match("/problems/([%w-]+)")
    return slug and { site = "leetcode", slug = slug, url = "https://leetcode.com/problems/" .. slug .. "/" }
  elseif host == "codeforces.com" or host == "www.codeforces.com" then
    local contest, index = path:match("^/problemset/problem/(%d+)/(%w+)")
    local kind = "contest"
    if not contest then
      kind, contest, index = path:match("^/(%a+)/(%d+)/problem/(%w+)")
    end
    if kind == "contest" or kind == "gym" then
      local canonical = ("https://codeforces.com/%s/%s/problem/%s"):format(kind, contest, index)
      return { site = "codeforces", id = contest .. index, index = index, url = canonical }
    end
  end
end

local function expected_outputs(content)
  local outputs, position = {}, 1
  while true do
    local _, last = content:find("Output%s*:?%s*</%a+>", position)
    if not last then
      return outputs
    end
    local rest = content:sub(last + 1)
    local stop = #rest + 1
    for _, tag in ipairs({ "<strong", "<b>", "</pre>", "</p>" }) do
      stop = math.min(stop, rest:find(tag, 1, true) or stop)
    end
    outputs[#outputs + 1] = vim.trim(plain(rest:sub(1, stop - 1)))
    position = last + 1
  end
end

function M.parse_leetcode(question)
  local outputs, cases = expected_outputs(question.content), {}
  for i, input in ipairs(question.exampleTestcaseList) do
    cases[i] = { input = input, output = outputs[i] or "" }
  end
  local snippets = {}
  for _, snippet in ipairs(question.codeSnippets) do
    snippets[snippet.langSlug] = snippet.code:gsub("\r", "")
  end
  return {
    id = question.questionFrontendId,
    title = question.questionFrontendId .. ". " .. question.title,
    cases = cases,
    meta = vim.json.decode(question.metaData),
    snippets = snippets,
  }
end

local function curl(args, stdin, done)
  local command = vim.list_extend({ "curl", "-sS", "--fail", "--max-time", "20", "--proto", "=https" }, args)
  vim.system(command, { stdin = stdin, text = true }, vim.schedule_wrap(done))
end

local function leetcode(target, done)
  local body = vim.json.encode({ query = LEETCODE_QUERY, variables = { s = target.slug } })
  local args = { "-H", "Content-Type: application/json", "--data-binary", "@-", "https://leetcode.com/graphql" }
  curl(args, body, function(result)
    if result.code ~= 0 then
      return done(nil, "LeetCode request failed: " .. vim.trim(result.stderr))
    end
    local ok, problem = pcall(function()
      return M.parse_leetcode(vim.json.decode(result.stdout).data.question)
    end)
    if not ok then
      return done(nil, "LeetCode problem not found, premium-only, or in an unknown format: " .. target.slug)
    end
    done(vim.tbl_extend("error", problem, { mode = "leetcode", url = target.url }))
  end)
end

-- Reads the samples from the plain text of a whole problem page copied in the browser
function M.parse_page(text, index)
  local lines = vim.split(text:gsub("\r", ""), "\n")
  local title, cases, field = nil, {}, nil
  local in_samples = false
  for i, raw in ipairs(lines) do
    local line = vim.trim(raw)
    local heading = line:gsub("%s*Copy$", "")
    if not title and lines[i + 1] and vim.trim(lines[i + 1]):match("^time limit per test") then
      title = line
    elseif heading == "Example" or heading == "Examples" then
      in_samples, cases, field = true, {}, nil
    elseif in_samples and (line == "Note" or line:match("^Codeforces %(c%) Copyright")) then
      break
    elseif in_samples and heading == "Input" then
      cases[#cases + 1] = { input = "", output = "" }
      field = "input"
    elseif in_samples and heading == "Output" and #cases > 0 then
      field = "output"
    elseif field and line ~= "Copy" then
      cases[#cases][field] = cases[#cases][field] .. raw .. "\n"
    end
  end
  if not title or title:match("^(%w+)%.") ~= index or #cases == 0 then
    return nil
  end
  for _, case in ipairs(cases) do
    case.input, case.output = vim.trim(case.input) .. "\n", vim.trim(case.output) .. "\n"
  end
  return { title = title, cases = cases }
end

local function ask_page(target, done)
  vim.ui.input({ prompt = "Copy the page (Ctrl+A, Ctrl+C), then press Enter" }, function(answer)
    if not answer then
      return done(nil, "Import cancelled")
    end
    local ok, text = pcall(vim.fn.getreg, "+")
    local problem = ok and M.parse_page(text, target.index)
    if problem then
      return done(problem)
    end
    vim.notify("Clipboard has no samples for " .. target.id, vim.log.levels.WARN)
    vim.schedule(function()
      ask_page(target, done)
    end)
  end)
end

-- Codeforces rejects scripted downloads, so the page is copied by hand
local function codeforces(target, done)
  vim.ui.open(target.url)
  ask_page(target, function(problem, err)
    done(problem and vim.tbl_extend("error", problem, { mode = "stdin", id = target.id, url = target.url }), err)
  end)
end

function M.problem(target, done)
  (target.site == "leetcode" and leetcode or codeforces)(target, done)
end

return M
