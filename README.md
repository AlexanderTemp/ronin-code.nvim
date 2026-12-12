# ronin-code.nvim

Competitive programming in Neovim: pick a language, paste a Codeforces or LeetCode link, and start solving.

- One solution file on the left, a ready terminal on the right
- Sample test cases imported from the link and judged locally with one shortcut
- LeetCode functions and class-design problems run locally, without login or cookies
- Checks that the language toolchain is installed
- Syntax guide for the current language, one key away

```text
┌──────────────────────────────────┬───────────────────────────┐
│ // 1. Two Sum                    │ Case 1  ACCEPTED  1 ms    │
│ package main                     │ Case 2  ACCEPTED  1 ms    │
│                                  │ Case 3  WRONG  1 ms       │
│ // @leet start                   │   input                   │
│ func twoSum(nums []int, ...      │     [3,3]                 │
│                                  │     6                     │
│ // @leet end                     │ 2/3 passed                │
└──────────────────────────────────┴───────────────────────────┘
```

## Requirements

- Linux (macOS untested), Neovim 0.11+ and `curl`
- The toolchain of each language you use
- A clipboard provider for Codeforces (`:checkhealth vim.provider`)

| Language | Executables |
|---|---|
| Go 1.22+ | `go` |
| C++ 23 | `g++` |
| Python | `python3` |
| Java 11+ | `java`, `javac` |
| Kotlin | `kotlinc`, `java` |
| C# (untested) | `dotnet` |

## Installation

With [lazy.nvim](https://github.com/folke/lazy.nvim), create `~/.config/nvim/lua/plugins/ronin-code.lua`:

```lua
return {
  {
    "AlexanderTemp/ronin-code.nvim",
    opts = { dir = "~/Projects/algorithms-training" },
    cmd = "Ronin",
    keys = {
      { "<leader>oo", function() require("ronin").home() end, desc = "Ronin home" },
      { "<leader>on", function() require("ronin").new() end, desc = "New problem" },
      { "<leader>or", function() require("ronin").run() end, desc = "Run test cases" },
      { "<leader>og", function() require("ronin").guide() end, desc = "Toggle syntax guide" },
    },
  },
}
```

| Option | Default | Meaning |
|---|---|---|
| `dir` | current directory | root folder of the solutions; a folder chosen in the home screen replaces it |

```text
<dir>/
├── codeforces/1-4A.cpp
├── leetcode/1-1.go
└── 1-scratch.py          blank files
```

## Home

`:Ronin` or `<leader>oo` opens the home screen. `nvim +Ronin` starts there directly.

| Key | Action |
|---|---|
| `n` | new problem from a link |
| `b` | blank file |
| `p` | my problems; `✓` marks the ones whose samples all passed |
| `g` | syntax guides |
| `f` | change the problems folder (remembered) |
| `q` | close |

## Usage

1. `<leader>on`: choose a language and paste a link. A link in the clipboard is filled in; an empty one creates a blank file.
   - LeetCode: the problem opens directly.
   - Codeforces: the page opens in the browser. Press Ctrl+A and Ctrl+C there, then Enter in Neovim. The site must be in English.
2. Write the solution.
3. `<leader>or`: save and run every test case. `ronin-run <file>` does the same inside the terminal.
4. `<leader>og`: open the syntax guide in a floating window. Type to filter (`heap`, `map delete`), `Tab` enters the guide to copy code, `Ctrl-e` edits it, `Esc` closes.
5. Submit on the website. For LeetCode, paste the code between `@leet start` and `@leet end`.

- Files are named `<sequence>-<problem id>.<ext>`, numbered separately in each folder.
- Importing the same problem again opens the existing file.
- Files without test cases run interactively.

## Verdicts

| Verdict | Meaning |
|---|---|
| `ACCEPTED` | output matches the sample |
| `WRONG` | output differs |
| `ORDER DIFFERS` | same elements in another order; check whether the problem allows it |
| `CHECK` | LeetCode describes the expected output in prose; compare it by eye |
| `TIME LIMIT` / `OUTPUT LIMIT` | over 10 s / 16 MB |
| `RUNTIME ERROR` | the program crashed |

## Network and privacy

- LeetCode: one HTTPS request with the problem slug to its public GraphQL endpoint.
- Codeforces: no requests from Neovim; the samples come from the page you copy.
- Test cases are stored in `stdpath("data")/ronin`, outside the solutions folder.
- Solutions run with your user permissions, without a sandbox.

## Limitations

- Only the sample test cases are available, not the hidden ones.
- LeetCode problems with a custom judge, such as Linked List Cycle, must run on the website.
- Premium LeetCode problems are not supported.
- The editor may report `ListNode` and `TreeNode` as undefined; the runner provides them.

## Development

```sh
nvim -l tests/run.lua
```

Languages that are not installed are skipped. To add one, extend `lua/ronin/langs.lua`, `lua/ronin/runtime/` and `guides/`.

## License

[MIT](LICENSE)
