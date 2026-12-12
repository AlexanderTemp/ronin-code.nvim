local M = {}

M.root = vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(vim.uv.fs_realpath(debug.getinfo(1, "S").source:sub(2)))))

function M.read(path)
  local file = assert(io.open(path, "rb"))
  local text = file:read("*a")
  file:close()
  return text
end

function M.write(path, text)
  local file = assert(io.open(path, "wb"))
  file:write(text)
  file:close()
end

-- Test cases live outside the solutions folder, so each problem stays a single file
local function data_path(name)
  local dir = vim.fs.joinpath(vim.fn.stdpath("data"), "ronin")
  vim.fn.mkdir(dir, "p")
  return vim.fs.joinpath(dir, name .. ".json")
end

local function problem_path(solution)
  return data_path((solution:gsub("/", "%%")))
end

function M.save_settings(settings)
  M.write(data_path("settings"), vim.json.encode(settings))
end

function M.settings()
  local path = data_path("settings")
  return vim.uv.fs_stat(path) and vim.json.decode(M.read(path)) or {}
end

function M.save(solution, problem)
  M.write(problem_path(solution), vim.json.encode(problem))
end

function M.load(solution)
  local path = problem_path(solution)
  return vim.uv.fs_stat(path) and vim.json.decode(M.read(path)) or { mode = "stdin", cases = {} }
end

return M
