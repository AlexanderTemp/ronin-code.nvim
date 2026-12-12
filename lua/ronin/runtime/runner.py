import json
import sys
from typing import *


class ListNode:
    def __init__(self, val=0, next=None):
        self.val, self.next = val, next


class TreeNode:
    def __init__(self, val=0, left=None, right=None):
        self.val, self.left, self.right = val, left, right


def cp_plain(x):
    values = []
    if isinstance(x, ListNode):
        while x and len(values) < 10000:
            values.append(x.val)
            x = x.next
        return values
    if isinstance(x, TreeNode):
        queue = [x]
        for node in queue:
            if len(values) >= 10000:
                break
            values.append(node.val if node else None)
            if node:
                queue += [node.left, node.right]
        return values
    return [cp_plain(item) for item in x] if isinstance(x, (list, tuple)) else x


def cp_show(x):
    return cp_json.dumps(cp_plain(x), separators=(",", ":"))


cp_out = []
cp_json, cp_sys = json, sys

with open("solution.py", encoding="utf-8") as cp_file:
    exec(compile(cp_file.read(), "solution.py", "exec"))

@CASES@

{
    @DISPATCH@
}[cp_sys.argv[1]]()
print("\n@MARK@" + ",".join(cp_out))
