local root = vim.fs.dirname(vim.fs.dirname(vim.uv.fs_realpath(arg[0])))
package.path = root .. "/lua/?.lua;" .. root .. "/lua/?/init.lua;" .. package.path
local tmp = vim.fn.tempname()
vim.fn.mkdir(tmp, "p")
vim.env.XDG_DATA_HOME, vim.env.XDG_CACHE_HOME = tmp .. "/data", tmp .. "/cache"

local fetch, judge, langs, store = require("ronin.fetch"), require("ronin.judge"), require("ronin.langs"), require("ronin.store")

local function equal(got, expected)
  assert(vim.deep_equal(got, expected), ("expected %s, got %s"):format(vim.inspect(expected), vim.inspect(got)))
end

-- Links
equal(fetch.parse_url("https://codeforces.com/problemset/problem/4/A").url, "https://codeforces.com/contest/4/problem/A")
equal(fetch.parse_url(" https://codeforces.com/contest/1900/problem/B2?x=1 ").id, "1900B2")
equal(fetch.parse_url("https://leetcode.com/problems/two-sum/description/").slug, "two-sum")
equal(fetch.parse_url("https://evil.com/leetcode.com/problems/two-sum"), nil)
equal(fetch.parse_url("https://leetcode.com.evil.com/problems/two-sum"), nil)

-- Guide search: title matches first, every word required
local guide = require("ronin.guide")
local sections = guide.sections("# Go\n\n## Map / set\nheap[k]\n\n## Heap\nPush(h, x)\n")
local function found(query)
  return vim.tbl_map(function(section)
    return section.title
  end, (guide.filter(sections, query)))
end
equal(found(""), { "## map / set", "## heap" })
equal(found("HEAP"), { "## heap", "## map / set" })
equal(found("heap push"), { "## heap" })
equal(found("("), { "## heap" })
equal(found("zzz"), {})

-- Rust method names
local rust = langs.by_ext.rs
equal(rust.solve("reverseKGroup", "a1, a2"), "Solution::reverse_k_group(cp_arg(&mut a1), cp_arg(&mut a2));")
equal(rust.solve("isNStraightHand", ""), "Solution::is_n_straight_hand();")

-- The first problem asks for a folder, then continues with the language
local ronin, input, select = require("ronin"), vim.ui.input, vim.ui.select
local asked = {}
vim.ui.input = function(_, done)
  asked[#asked + 1] = "folder"
  done(tmp .. "/problems")
end
vim.ui.select = function()
  asked[#asked + 1] = "language"
end
ronin.setup({})
ronin.new()
ronin.blank()
vim.ui.input, vim.ui.select = input, select
equal(asked, { "folder", "language", "language" })
equal(vim.fn.isdirectory(tmp .. "/problems"), 1)
equal(store.settings().dir, vim.fs.normalize(tmp .. "/problems"))

-- Verdicts
equal(judge.compare_tokens("1  2\n", "1 2"), "ACCEPTED")
equal(judge.compare_tokens("0.3333333", "0.33333334"), "ACCEPTED")
equal(judge.compare_tokens("1000001", "1000000"), "WRONG")
equal(judge.compare_json("[1,0]", "[0,1]"), "ORDER DIFFERS")
equal(judge.compare_json("[1,0]", "[0,2]"), "WRONG")
equal(judge.compare_json("1024", "1024.00000"), "ACCEPTED")
equal(judge.compare_json("2", "2, nums = [1,2,_]"), "CHECK")

-- Copied Codeforces page: statement headings are skipped, "Copy" may share the heading line or follow it
local page = "Problemset\nA. X\ntime limit per test1 second\nInput\nOne number.\nOutput\nA word.\nExamples\n"
  .. "InputCopy\n2\n1 2\n\n3 4\nOutputCopy\nYES\nInput\nCopy\n5\nOutput\nCopy\nNO\n"
local samples = { { input = "2\n1 2\n\n3 4\n", output = "YES\n" }, { input = "5\n", output = "NO\n" } }
for _, ending in ipairs({ "", "Note\nBla", "\nCodeforces (c) Copyright 2010-2026\nServer time" }) do
  equal(fetch.parse_page(page .. ending, "A"), { title = "A. X", cases = samples })
end
equal(fetch.parse_page(page, "B"), nil)
equal(fetch.parse_page("unrelated text", "A"), nil)

-- One LeetCode problem using every type, one tree, one class and one stdin program per language
local function param(type_)
  return { name = "x", type = type_ }
end
local types = { "ListNode", "string[]", "character[][]", "double", "long", "boolean", "list<list<integer>>" }
local every_input = '[1,2]\n["a\\"$b\\\\"]\n[["x","\'"]]\n2.00000\n5000000000\ntrue\n[[1,-2],[]]'
local problems = {
  every = {
    meta = { name = "every", params = vim.tbl_map(param, types), ["return"] = param("list<list<integer>>") },
    cases = { { input = every_input, output = "[[1,-2],[]]" } },
  },
  tree = {
    meta = { name = "tree", params = { param("TreeNode") }, ["return"] = param("TreeNode") },
    cases = { { input = "[1,null,2,3]", output = "[1,null,2,3]" }, { input = "[]", output = "[]" } },
  },
  text = {
    meta = { name = "text", params = { param("string[]") }, ["return"] = param("string[]") },
    cases = { { input = '["a\\"$b\\\\"]', output = '["a\\"$b\\\\"]' } },
  },
  fill = {
    meta = { name = "fill", params = { param("character[]") }, ["return"] = param("void") },
    cases = { { input = '["a","b"]', output = '["z","b"]' } },
  },
  class = {
    meta = {
      classname = "Box",
      constructor = { params = { param("integer[]") } },
      methods = {
        { name = "get", params = { param("integer") }, ["return"] = param("integer") },
        { name = "put", params = { param("integer"), param("integer") }, ["return"] = param("void") },
      },
    },
    cases = { { input = '["Box","put","get"]\n[[[1,2]],[0,7],[0]]', output = "[null,null,7]" } },
  },
}

local solutions = {
  go = {
    every = "func every(a *ListNode, b []string, c [][]byte, d float64, e int64, f bool, g [][]int) [][]int { return g }",
    tree = "func tree(r *TreeNode) *TreeNode { return r }",
    text = "func text(a []string) []string { return a }",
    fill = "func fill(a []byte) { a[0] = 'z' }",
    class = "type Box struct{ v []int }\nfunc Constructor(v []int) Box { return Box{v} }\n"
      .. "func (b *Box) Get(i int) int { return b.v[i] }\nfunc (b *Box) Put(i int, x int) { b.v[i] = x }",
  },
  cpp = {
    every = "class Solution { public: vector<vector<int>> every(ListNode* a, vector<string>& b, vector<vector<char>>& c,"
      .. " double d, long long e, bool f, vector<vector<int>>& g) { return g; } };",
    tree = "class Solution { public: TreeNode* tree(TreeNode* r) { return r; } };",
    text = "class Solution { public: vector<string> text(vector<string>& a) { return a; } };",
    fill = "class Solution { public: void fill(vector<char>& a) { a[0] = 'z'; } };",
    class = "class Box { vector<int> v; public: Box(vector<int>& v) : v(v) {} int get(int i) { return v[i]; }"
      .. " void put(int i, int x) { v[i] = x; } };",
  },
  rs = {
    every = "impl Solution { pub fn every(a: Option<Box<ListNode>>, b: Vec<String>, c: Vec<Vec<char>>, d: f64, e: i64,"
      .. " f: bool, g: Vec<Vec<i32>>) -> Vec<Vec<i32>> { g } }",
    tree = "use std::rc::Rc;\nuse std::cell::RefCell;\nimpl Solution { pub fn tree(r: Option<Rc<RefCell<TreeNode>>>)"
      .. " -> Option<Rc<RefCell<TreeNode>>> { r } }",
    text = "impl Solution { pub fn text(a: Vec<String>) -> Vec<String> { a } }",
    fill = "impl Solution { pub fn fill(a: &mut Vec<char>) { a[0] = 'z'; } }",
    class = "struct Box { v: Vec<i32> }\nimpl Box { fn new(v: Vec<i32>) -> Self { Self { v } }"
      .. " fn get(&self, i: i32) -> i32 { self.v[i as usize] }"
      .. " fn put(&mut self, i: i32, x: i32) { self.v[i as usize] = x; } }",
  },
  py = {
    every = "class Solution:\n    def every(self, a: Optional[ListNode], b, c, d, e, f, g) -> List[List[int]]:\n        return g",
    tree = "class Solution:\n    def tree(self, r: TreeNode | None):\n        return r",
    text = "class Solution:\n    def text(self, a):\n        return a",
    fill = "class Solution:\n    def fill(self, a):\n        a[0] = 'z'",
    class = "class Box:\n    def __init__(self, v):\n        self.v = v\n    def get(self, i):\n        return self.v[i]\n"
      .. "    def put(self, i, x):\n        self.v[i] = x",
  },
  java = {
    every = "class Solution { public List<List<Integer>> every(ListNode a, String[] b, char[][] c, double d, long e,"
      .. " boolean f, List<List<Integer>> g) { return g; } }",
    tree = "class Solution { public TreeNode tree(TreeNode r) { return r; } }",
    text = "class Solution { public String[] text(String[] a) { return a; } }",
    fill = "class Solution { public void fill(char[] a) { a[0] = 'z'; } }",
    class = "class Box { int[] v; public Box(int[] v) { this.v = v; } public int get(int i) { return v[i]; }"
      .. " public void put(int i, int x) { v[i] = x; } }",
  },
  kt = {
    every = "class Solution { fun every(a: ListNode?, b: Array<String>, c: Array<CharArray>, d: Double, e: Long,"
      .. " f: Boolean, g: List<List<Int>>): List<List<Int>> { return g } }",
    tree = "class Solution { fun tree(r: TreeNode?): TreeNode? { return r } }",
    text = "class Solution { fun text(a: Array<String>): Array<String> { return a } }",
    fill = "class Solution { fun fill(a: CharArray): Unit { a[0] = 'z' } }",
    class = "class Box(val v: IntArray) { fun get(i: Int): Int = v[i]\n fun put(i: Int, x: Int) { v[i] = x } }",
  },
  cs = {
    every = "public class Solution { public IList<IList<int>> Every(ListNode a, string[] b, char[][] c, double d, long e,"
      .. " bool f, IList<IList<int>> g) { return g; } }",
    tree = "public class Solution { public TreeNode Tree(TreeNode r) { return r; } }",
    text = "public class Solution { public string[] Text(string[] a) { return a; } }",
    fill = "public class Solution { public void Fill(char[] a) { a[0] = 'z'; } }",
    class = "public class Box { int[] v; public Box(int[] v) { this.v = v; } public int Get(int i) { return v[i]; }"
      .. " public void Put(int i, int x) { v[i] = x; } }",
  },
}

local failed = {}
local function check(lang, name, problem, code)
  local path = ("%s/1-%s.%s"):format(tmp, name, lang.ext)
  store.write(path, code)
  store.save(vim.uv.fs_realpath(path), problem)
  print(("== %s %s"):format(lang.name, name))
  if judge.main(path) ~= 0 then
    failed[#failed + 1] = lang.name .. " " .. name
  end
end

for _, lang in ipairs(langs.list) do
  if #langs.missing(lang) > 0 then
    print("== SKIPPED " .. lang.name .. ": not installed")
  else
    check(lang, "stdin", { mode = "stdin", cases = { { input = "7\n", output = "7\n" } } }, lang.template)
    for name, problem in pairs(problems) do
      problem.mode = "leetcode"
      check(lang, name, problem, table.concat(lang.header, "\n") .. "\n" .. solutions[lang.ext][name])
    end
  end
end
vim.fs.rm(tmp, { recursive = true, force = true })
print(#failed == 0 and "ALL PASSED" or "FAILED: " .. table.concat(failed, ", "))
os.exit(#failed == 0 and 0 or 1)
