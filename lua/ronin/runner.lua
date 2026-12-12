local store = require("ronin.store")

local M = { MARK = "@@cp " }

local function parse_type(text)
  text = text:lower():gsub("%s", "")
  local item = text:match("^(.*)%[%]$")
  if item then
    return { kind = "array", of = parse_type(item) }
  end
  item = text:match("^list<(.*)>$")
  if item then
    return { kind = "list", of = parse_type(item) }
  end
  return { kind = text }
end

-- Metadata comes from the network and ends up in generated code
local function identifier(name)
  return assert(type(name) == "string" and name:match("^[%a_][%w_]*$"), "unexpected name in LeetCode metadata")
end

local escapes = { ["\\"] = "\\\\", ['"'] = '\\"', ["'"] = "\\'", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }

local function tree(lang, values)
  local nodes = {}
  for i, value in ipairs(values) do
    nodes[i] = value ~= vim.NIL and { value = value } or false
  end
  local child = 2
  for _, node in ipairs(nodes) do
    if node then
      node.left, node.right = nodes[child], nodes[child + 1]
      child = child + 2
    end
  end
  local function expression(node)
    if not node then
      return lang.null
    end
    return lang.tree(("%d"):format(node.value), expression(node.left), expression(node.right))
  end
  return expression(nodes[1])
end

-- shortcut: JSON numbers lose precision above 2^53, switch to raw tokens if a problem needs larger examples
local scalars = {
  integer = function(_, value)
    return ("%d"):format(value)
  end,
  long = function(lang, value)
    return ("%d"):format(value) .. lang.long
  end,
  double = function(_, value)
    local text = ("%.17g"):format(value)
    return text:find("[.e]") and text or text .. ".0"
  end,
  boolean = function(lang, value)
    return lang.booleans and lang.booleans[value] or tostring(value)
  end,
  string = function(lang, value)
    return lang.string('"' .. value:gsub('[\\"\n\r\t]', escapes):gsub("%$", lang.dollar) .. '"')
  end,
  character = function(_, value)
    return "'" .. value:gsub("[\\'\n\r\t]", escapes) .. "'"
  end,
  listnode = function(lang, values)
    local expression = lang.null
    for i = #values, 1, -1 do
      expression = lang.list(("%d"):format(values[i]), expression)
    end
    return expression
  end,
  treenode = tree,
}

local function literal(lang, type_, value)
  if type_.of then
    local items = vim.tbl_map(function(item)
      return literal(lang, type_.of, item)
    end, value)
    return lang.sequence(type_, table.concat(items, ", "))
  end
  local convert = assert(scalars[type_.kind], "unsupported LeetCode type: " .. type_.kind)
  return value == vim.NIL and lang.null or convert(lang, value)
end

local function declare(lang, lines, params, values, prefix)
  local names = {}
  for i, param in ipairs(params) do
    local type_ = parse_type(param.type)
    names[i] = prefix .. i
    lines[#lines + 1] = lang.declare(type_, names[i], literal(lang, type_, values[i]))
  end
  return names
end

local function function_case(lang, meta, values)
  local lines = {}
  local names = declare(lang, lines, meta.params, values, "a")
  local call = lang.solve(identifier(meta.name), table.concat(names, ", "))
  if meta["return"].type == "void" then
    lines[#lines + 1] = call
  else
    lines[#lines + 1] = lang.emit(call)
  end
  if meta.output or meta["return"].type == "void" then
    lines[#lines + 1] = lang.emit(names[(meta.output and meta.output.paramindex or 0) + 1])
  end
  return lines
end

local function class_case(lang, meta, operations, arguments)
  local methods = {}
  for _, method in ipairs(meta.methods) do
    methods[method.name] = method
  end
  local lines = {}
  local names = declare(lang, lines, meta.constructor.params or {}, arguments[1], "a1_")
  lines[#lines + 1] = lang.construct(identifier(meta.classname), table.concat(names, ", "))
  lines[#lines + 1] = lang.emit_null
  for i = 2, #operations do
    local method = assert(methods[operations[i]], "unknown method in example")
    names = declare(lang, lines, method.params or {}, arguments[i], ("a%d_"):format(i))
    local call = lang.method(identifier(method.name), table.concat(names, ", "))
    local void = method["return"].type == "void"
    lines[#lines + 1] = void and call or lang.emit(call)
    lines[#lines + 1] = void and lang.emit_null or nil
  end
  return lines
end

function M.generate(lang, meta, cases)
  local functions, dispatch = {}, {}
  for index, case in ipairs(cases) do
    local values = vim.tbl_map(vim.json.decode, vim.split(vim.trim(case.input), "\n"))
    local lines = meta.classname and class_case(lang, meta, values[1], values[2]) or function_case(lang, meta, values)
    functions[index] = lang.case(index, table.concat(lines, "\n    "))
    dispatch[index] = lang.dispatch(index)
  end
  local template = store.read(vim.fs.joinpath(store.root, "lua/ronin/runtime", lang.runtime))
  local parts = { CASES = table.concat(functions, "\n"), DISPATCH = table.concat(dispatch, "\n    "), MARK = M.MARK }
  return (template:gsub("@(%u+)@", parts))
end

local function mentions_tree(meta)
  return vim.json.encode(meta):lower():find("treenode", 1, true) ~= nil
end

function M.normalize(meta, output)
  local previous
  while mentions_tree(meta) and output ~= previous do
    previous, output = output, output:gsub(",null%]", "]"):gsub("%[null%]", "[]")
  end
  if meta.classname then
    return "[" .. output .. "]"
  end
  local is_node = meta["return"].type == "ListNode" or meta["return"].type == "TreeNode"
  return is_node and output == "null" and "[]" or output
end

return M
