local M = {}

-- Builds a function that renders a LeetCode type in the syntax of a language
local function type_names(names, array, list)
  local function render(type_)
    if type_.of then
      return (type_.kind == "list" and list or array)(render(type_.of), type_)
    end
    return assert(names[type_.kind], "unsupported LeetCode type: " .. type_.kind)
  end
  return render
end

local function wrap(before, after)
  return function(inner)
    return before .. inner .. after
  end
end

local function identity(text)
  return text
end

local function declare_typed(render)
  return function(type_, name, value)
    return ("%s %s = %s;"):format(render(type_), name, value)
  end
end

local function call_on(target, suffix)
  return function(name, arguments)
    return ("%s.%s(%s)%s"):format(target, name, arguments, suffix or "")
  end
end

local function capitalized(name)
  return name:sub(1, 1):upper() .. name:sub(2)
end

local defaults = { comment = "//", string = identity, long = "", dollar = "$" }

local function language(spec)
  return vim.tbl_extend("keep", spec, defaults)
end

local go_type = type_names({
  integer = "int",
  long = "int64",
  double = "float64",
  boolean = "bool",
  character = "byte",
  string = "string",
  listnode = "*ListNode",
  treenode = "*TreeNode",
}, wrap("[]", ""), wrap("[]", ""))

local cpp_type = type_names({
  integer = "int",
  long = "long long",
  double = "double",
  boolean = "bool",
  character = "char",
  string = "string",
  listnode = "ListNode*",
  treenode = "TreeNode*",
}, wrap("vector<", ">"), wrap("vector<", ">"))

local java_names = {
  integer = "int",
  long = "long",
  double = "double",
  boolean = "boolean",
  character = "char",
  string = "String",
  listnode = "ListNode",
  treenode = "TreeNode",
}
local java_boxed = { int = "Integer", long = "Long", double = "Double", boolean = "Boolean", char = "Character" }
local java_type = type_names(java_names, wrap("", "[]"), function(inner)
  return "List<" .. (java_boxed[inner] or inner) .. ">"
end)

local kotlin_primitive = { integer = "Int", long = "Long", double = "Double", boolean = "Boolean", character = "Char" }
local kotlin_type = type_names(
  vim.tbl_extend("error", { string = "String", listnode = "ListNode?", treenode = "TreeNode?" }, kotlin_primitive),
  function(inner, type_)
    return kotlin_primitive[type_.of.kind] and inner .. "Array" or "Array<" .. inner .. ">"
  end,
  wrap("List<", ">")
)

local csharp_type = type_names(
  vim.tbl_extend("force", java_names, { boolean = "bool", string = "string" }),
  wrap("", "[]"),
  wrap("IList<", ">")
)

local rust_type = type_names({
  integer = "i32",
  long = "i64",
  double = "f64",
  boolean = "bool",
  character = "char",
  string = "String",
  listnode = "Option<std::boxed::Box<ListNode>>",
  treenode = "Option<std::rc::Rc<std::cell::RefCell<TreeNode>>>",
}, wrap("Vec<", ">"), wrap("Vec<", ">"))

local function snake_case(name)
  return (name:gsub("(%l)(%u)", "%1_%2"):gsub("(%d)(%u)", "%1_%2"):gsub("(%u)(%u%l)", "%1_%2"):lower())
end

local function rust_arguments(names)
  return (names:gsub("[%w_]+", "cp_arg(&mut %0)"))
end

M.list = {
  language({
    name = "Go",
    ext = "go",
    slug = "golang",
    bins = { "go" },
    install = "https://go.dev/doc/install",
    program = "solution.go",
    solution = "solution.go",
    runner = "runner.go",
    runtime = "runner.go",
    header = { "package main", "" },
    template = [[
package main

import (
	"bufio"
	"fmt"
	"os"
)

func main() {
	in := bufio.NewReader(os.Stdin)
	out := bufio.NewWriter(os.Stdout)
	defer out.Flush()

	var n int
	fmt.Fscan(in, &n)
	
	fmt.Fprintln(out, n)
}]],
    build = function(_, leetcode)
      return { "go", "build", "-o", "run", "solution.go", leetcode and "runner.go" or nil }
    end,
    run = function(dir)
      return { dir .. "/run" }
    end,
    null = "nil",
    declare = function(type_, name, value)
      return ("var %s %s = %s"):format(name, go_type(type_), value)
    end,
    sequence = function(type_, items)
      return go_type(type_) .. "{" .. items .. "}"
    end,
    list = function(value, next_)
      return ("&ListNode{%s, %s}"):format(value, next_)
    end,
    tree = function(value, left, right)
      return ("&TreeNode{%s, %s, %s}"):format(value, left, right)
    end,
    solve = function(name, arguments)
      return ("%s(%s)"):format(name, arguments)
    end,
    construct = function(_, arguments)
      return ("obj := Constructor(%s)"):format(arguments)
    end,
    method = function(name, arguments)
      return ("obj.%s(%s)"):format(capitalized(name), arguments)
    end,
    emit = function(expression)
      return ("cpEmit(%s)"):format(expression)
    end,
    emit_null = 'cpOut = append(cpOut, "null")',
    case = function(index, body)
      return ("func cpCase%d() {\n    %s\n}"):format(index, body)
    end,
    dispatch = function(index)
      return ('case "%d":\n        cpCase%d()'):format(index, index)
    end,
  }),
  language({
    name = "C++",
    ext = "cpp",
    slug = "cpp",
    bins = { "g++" },
    install = "https://gcc.gnu.org/install/binaries.html",
    program = "solution.cpp",
    solution = "solution.cpp",
    runner = "runner.cpp",
    runtime = "runner.cpp",
    header = { "#include <bits/stdc++.h>", "using namespace std;", "" },
    template = [[
#include <bits/stdc++.h>
using namespace std;

int main() {
    ios::sync_with_stdio(false);
    cin.tie(nullptr);

    int n;
    cin >> n;
    
    cout << n << '\n';
}]],
    build = function(_, leetcode)
      local source = leetcode and "runner.cpp" or "solution.cpp"
      return { "g++", "-std=c++23", "-O2", "-Wall", "-D_GLIBCXX_ASSERTIONS", "-o", "run", source }
    end,
    run = function(dir)
      return { dir .. "/run" }
    end,
    null = "nullptr",
    string = wrap("string(", ")"),
    long = "LL",
    declare = declare_typed(cpp_type),
    sequence = function(type_, items)
      return cpp_type(type_) .. "{" .. items .. "}"
    end,
    list = function(value, next_)
      return ("new ListNode(%s, %s)"):format(value, next_)
    end,
    tree = function(value, left, right)
      return ("new TreeNode(%s, %s, %s)"):format(value, left, right)
    end,
    solve = call_on("Solution()", ";"),
    construct = function(class, arguments)
      return ("auto* obj = new %s(%s);"):format(class, arguments)
    end,
    method = function(name, arguments)
      return ("obj->%s(%s);"):format(name, arguments)
    end,
    emit = function(expression)
      return ("cpOut.push_back(cpShow(%s));"):format((expression:gsub(";$", "")))
    end,
    emit_null = 'cpOut.push_back("null");',
    case = function(index, body)
      return ("void cpCase%d() {\n    %s\n}"):format(index, body)
    end,
    dispatch = function(index)
      return ('if (string(argv[1]) == "%d") cpCase%d();'):format(index, index)
    end,
  }),
  language({
    name = "Rust",
    ext = "rs",
    slug = "rust",
    bins = { "rustc" },
    install = "https://rustup.rs",
    program = "solution.rs",
    solution = "solution.rs",
    runner = "runner.rs",
    runtime = "runner.rs",
    header = { "use std::collections::*;", "" },
    template = [[
use std::io::{self, Write};

fn main() {
    let input = io::read_to_string(io::stdin()).unwrap();
    let mut input = input.split_ascii_whitespace();
    let mut out = io::BufWriter::new(io::stdout().lock());

    let n: i64 = input.next().unwrap().parse().unwrap();
    
    writeln!(out, "{n}").unwrap();
}]],
    build = function(_, leetcode)
      local source = leetcode and "runner.rs" or "solution.rs"
      return { "rustc", "--edition", "2024", "-O", "-C", "overflow-checks=on", "-o", "run", source }
    end,
    run = function(dir)
      return { dir .. "/run" }
    end,
    null = "None",
    string = wrap("String::from(", ")"),
    declare = function(type_, name, value)
      return ("let mut %s: %s = %s;"):format(name, rust_type(type_), value)
    end,
    sequence = function(_, items)
      return "vec![" .. items .. "]"
    end,
    list = function(value, next_)
      return ("Some(std::boxed::Box::new(ListNode { val: %s, next: %s }))"):format(value, next_)
    end,
    tree = function(value, left, right)
      local node = ("TreeNode { val: %s, left: %s, right: %s }"):format(value, left, right)
      return ("Some(std::rc::Rc::new(std::cell::RefCell::new(%s)))"):format(node)
    end,
    solve = function(name, arguments)
      return ("Solution::%s(%s);"):format(snake_case(name), rust_arguments(arguments))
    end,
    construct = function(class, arguments)
      return ("let mut obj = %s::new(%s);"):format(class, rust_arguments(arguments))
    end,
    method = function(name, arguments)
      return ("obj.%s(%s);"):format(snake_case(name), rust_arguments(arguments))
    end,
    emit = function(expression)
      return ("cp_out.push(%s.cp_show());"):format((expression:gsub(";$", "")))
    end,
    emit_null = 'cp_out.push("null".to_string());',
    case = function(index, body)
      return ("fn cp_case%d(cp_out: &mut Vec<String>) {\n    %s\n}"):format(index, body)
    end,
    dispatch = function(index)
      return ('    Some("%d") => cp_case%d(&mut cp_out),'):format(index, index)
    end,
  }),
  language({
    name = "Python",
    ext = "py",
    slug = "python3",
    comment = "#",
    bins = { "python3" },
    install = "https://www.python.org/downloads/",
    program = "solution.py",
    solution = "solution.py",
    runner = "runner.py",
    runtime = "runner.py",
    header = {
      "from collections import *",
      "from functools import *",
      "from heapq import *",
      "from itertools import *",
      "from math import *",
      "from typing import *",
      "",
    },
    template = [[
import sys

input = sys.stdin.readline


def main():
    n = int(input())
    
    print(n)


main()]],
    run = function(_, leetcode)
      return { "python3", leetcode and "runner.py" or "solution.py" }
    end,
    null = "None",
    booleans = { [true] = "True", [false] = "False" },
    declare = function(_, name, value)
      return name .. " = " .. value
    end,
    sequence = function(_, items)
      return "[" .. items .. "]"
    end,
    list = function(value, next_)
      return ("ListNode(%s, %s)"):format(value, next_)
    end,
    tree = function(value, left, right)
      return ("TreeNode(%s, %s, %s)"):format(value, left, right)
    end,
    solve = call_on("Solution()"),
    construct = function(class, arguments)
      return ("obj = %s(%s)"):format(class, arguments)
    end,
    method = call_on("obj"),
    emit = function(expression)
      return ("cp_out.append(cp_show(%s))"):format(expression)
    end,
    emit_null = 'cp_out.append("null")',
    case = function(index, body)
      return ("def cp_case%d():\n    %s\n"):format(index, body)
    end,
    dispatch = function(index)
      return ('"%d": cp_case%d,'):format(index, index)
    end,
  }),
  language({
    name = "Java",
    ext = "java",
    slug = "java",
    bins = { "java", "javac" },
    install = "https://adoptium.net",
    program = "Main.java",
    solution = "Solution.java",
    runner = "CpRunner.java",
    runtime = "CpRunner.java",
    header = { "import java.util.*;", "import java.util.stream.*;", "" },
    template = [[
import java.io.*;
import java.util.*;

class Main {
    public static void main(String[] args) throws IOException {
        BufferedReader in = new BufferedReader(new InputStreamReader(System.in));
        StringTokenizer st = new StringTokenizer(in.readLine());
        int n = Integer.parseInt(st.nextToken());
        
        System.out.println(n);
    }
}]],
    build = function(_, leetcode)
      local sources = leetcode and { "Solution.java", "CpRunner.java" } or { "Main.java" }
      return vim.list_extend({ "javac", "-encoding", "UTF-8", "-d", "." }, sources)
    end,
    run = function(dir, leetcode)
      return { "java", "-Xss64m", "-cp", dir, leetcode and "CpRunner" or "Main" }
    end,
    null = "null",
    long = "L",
    declare = declare_typed(java_type),
    sequence = function(type_, items)
      if type_.kind == "array" then
        return ("new %s{%s}"):format(java_type(type_), items)
      end
      return ("new Array%s(Arrays.asList(%s))"):format(java_type(type_), items)
    end,
    list = function(value, next_)
      return ("new ListNode(%s, %s)"):format(value, next_)
    end,
    tree = function(value, left, right)
      return ("new TreeNode(%s, %s, %s)"):format(value, left, right)
    end,
    solve = call_on("new Solution()", ";"),
    construct = function(class, arguments)
      return ("%s obj = new %s(%s);"):format(class, class, arguments)
    end,
    method = call_on("obj", ";"),
    emit = function(expression)
      return ("OUT.add(show(%s));"):format((expression:gsub(";$", "")))
    end,
    emit_null = 'OUT.add("null");',
    case = function(index, body)
      return ("    static void case%d() throws Exception {\n    %s\n    }"):format(index, body)
    end,
    dispatch = function(index)
      return ('if (args[0].equals("%d")) case%d();'):format(index, index)
    end,
  }),
  language({
    name = "Kotlin",
    ext = "kt",
    slug = "kotlin",
    bins = { "kotlinc", "java" },
    install = "https://kotlinlang.org/docs/command-line.html",
    program = "Solution.kt",
    solution = "Solution.kt",
    runner = "Runner.kt",
    runtime = "Runner.kt",
    header = { "import java.util.*", "" },
    template = [[
import java.util.*

fun main() {
    val n = readln().trim().toInt()
    
    println(n)
}]],
    build = function(_, leetcode)
      return { "kotlinc", "-include-runtime", "-d", "run.jar", "Solution.kt", leetcode and "Runner.kt" or nil }
    end,
    run = function(dir)
      return { "java", "-Xss64m", "-jar", dir .. "/run.jar" }
    end,
    null = "null",
    long = "L",
    dollar = "\\$",
    declare = function(type_, name, value)
      return ("val %s: %s = %s"):format(name, kotlin_type(type_), value)
    end,
    sequence = function(type_, items)
      local primitive = type_.kind == "array" and kotlin_primitive[type_.of.kind]
      if primitive then
        return ("%sArrayOf(%s)"):format(primitive:lower(), items)
      end
      return ("%sOf<%s>(%s)"):format(type_.kind, kotlin_type(type_.of), items)
    end,
    list = function(value, next_)
      return ("cpList(%s, %s)"):format(value, next_)
    end,
    tree = function(value, left, right)
      return ("cpTree(%s, %s, %s)"):format(value, left, right)
    end,
    solve = call_on("Solution()"),
    construct = function(class, arguments)
      return ("val obj = %s(%s)"):format(class, arguments)
    end,
    method = call_on("obj"),
    emit = function(expression)
      return ("cpOut.add(cpShow(%s))"):format(expression)
    end,
    emit_null = 'cpOut.add("null")',
    case = function(index, body)
      return ("fun cpCase%d() {\n    %s\n}"):format(index, body)
    end,
    dispatch = function(index)
      return ('if (args[0] == "%d") cpCase%d()'):format(index, index)
    end,
  }),
  language({
    name = "C#",
    ext = "cs",
    slug = "csharp",
    bins = { "dotnet" },
    install = "https://dotnet.microsoft.com/download",
    program = "Solution.cs",
    solution = "Solution.cs",
    runner = "CpRunner.cs",
    runtime = "CpRunner.cs",
    header = { "using System;", "using System.Collections.Generic;", "using System.Linq;", "using System.Text;", "" },
    template = [[
using System;
using System.Collections.Generic;
using System.Linq;

class Program {
    static void Main() {
        int n = int.Parse(Console.ReadLine());
        
        Console.WriteLine(n);
    }
}]],
    build = function(dir)
      local version = vim.system({ "dotnet", "--version" }, { text = true }):wait().stdout:match("^%d+%.%d+")
      require("ronin.store").write(
        dir .. "/run.csproj",
        ([[<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <OutputType>Exe</OutputType>
    <TargetFramework>net%s</TargetFramework>
    <InvariantGlobalization>true</InvariantGlobalization>
  </PropertyGroup>
</Project>
]]):format(assert(version, "dotnet SDK not found"))
      )
      return { "dotnet", "build", "-c", "Release", "-o", "out", "--nologo", "-v", "q", "-clp:NoSummary" }
    end,
    run = function(dir)
      return { "dotnet", dir .. "/out/run.dll" }
    end,
    null = "null",
    long = "L",
    declare = declare_typed(csharp_type),
    sequence = function(type_, items)
      local name = csharp_type(type_)
      return ("new %s{%s}"):format(type_.kind == "list" and name:sub(2) or name, items)
    end,
    list = function(value, next_)
      return ("new ListNode(%s, %s)"):format(value, next_)
    end,
    tree = function(value, left, right)
      return ("new TreeNode(%s, %s, %s)"):format(value, left, right)
    end,
    solve = function(name, arguments)
      return ("new Solution().%s(%s);"):format(capitalized(name), arguments)
    end,
    construct = function(class, arguments)
      return ("var obj = new %s(%s);"):format(class, arguments)
    end,
    method = function(name, arguments)
      return ("obj.%s(%s);"):format(capitalized(name), arguments)
    end,
    emit = function(expression)
      return ("Out.Add(Show(%s));"):format((expression:gsub(";$", "")))
    end,
    emit_null = 'Out.Add("null");',
    case = function(index, body)
      return ("    static void Case%d() {\n    %s\n    }"):format(index, body)
    end,
    dispatch = function(index)
      return ('if (args[0] == "%d") Case%d();'):format(index, index)
    end,
  }),
}

M.by_ext = {}
for _, lang in ipairs(M.list) do
  M.by_ext[lang.ext] = lang
end

function M.missing(lang)
  return vim.tbl_filter(function(bin)
    return vim.fn.executable(bin) == 0
  end, lang.bins)
end

return M
