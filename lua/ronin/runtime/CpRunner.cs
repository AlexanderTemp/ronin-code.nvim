using System;
using System.Collections;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;

public class ListNode {
    public int val;
    public ListNode next;
    public ListNode(int val = 0, ListNode next = null) { this.val = val; this.next = next; }
}

public class TreeNode {
    public int val;
    public TreeNode left, right;
    public TreeNode(int val = 0, TreeNode left = null, TreeNode right = null) { this.val = val; this.left = left; this.right = right; }
}

static class CpRunner {
    static readonly List<string> Out = new List<string>();

    static string Join(IEnumerable<string> parts) => "[" + string.Join(",", parts) + "]";

    static string Show(ListNode node) {
        var parts = new List<string>();
        for (; node != null && parts.Count < 10000; node = node.next) parts.Add(node.val.ToString());
        return Join(parts);
    }

    static string Show(TreeNode root) {
        var parts = new List<string>();
        var pending = new Queue<TreeNode>();
        if (root != null) pending.Enqueue(root);
        while (pending.Count > 0 && parts.Count < 10000) {
            var node = pending.Dequeue();
            parts.Add(node == null ? "null" : node.val.ToString());
            if (node == null) continue;
            pending.Enqueue(node.left);
            pending.Enqueue(node.right);
        }
        return Join(parts);
    }

    static string Show(object x) => x switch {
        null => "null",
        string or char => "\"" + x.ToString().Replace("\\", "\\\\").Replace("\"", "\\\"").Replace("\n", "\\n") + "\"",
        bool flag => flag ? "true" : "false",
        ListNode node => Show(node),
        TreeNode node => Show(node),
        IEnumerable items => Join(items.Cast<object>().Select(Show)),
        _ => Convert.ToString(x, CultureInfo.InvariantCulture),
    };

@CASES@

    static void Main(string[] args) {
    @DISPATCH@
        Console.WriteLine("\n@MARK@" + string.Join(",", Out));
    }
}
