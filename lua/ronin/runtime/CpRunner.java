import java.util.*;

class ListNode {
    int val;
    ListNode next;
    ListNode() {}
    ListNode(int val) { this.val = val; }
    ListNode(int val, ListNode next) { this.val = val; this.next = next; }
}

class TreeNode {
    int val;
    TreeNode left, right;
    TreeNode() {}
    TreeNode(int val) { this.val = val; }
    TreeNode(int val, TreeNode left, TreeNode right) { this.val = val; this.left = left; this.right = right; }
}

class CpRunner {
    static final List<String> OUT = new ArrayList<>();

    static String show(Object x) {
        if (x instanceof String || x instanceof Character) {
            return "\"" + x.toString().replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n") + "\"";
        }
        List<String> parts = new ArrayList<>();
        if (x instanceof ListNode) {
            for (ListNode n = (ListNode) x; n != null && parts.size() < 10000; n = n.next) parts.add("" + n.val);
        } else if (x instanceof TreeNode) {
            Deque<Optional<TreeNode>> pending = new ArrayDeque<>(List.of(Optional.of((TreeNode) x)));
            while (!pending.isEmpty() && parts.size() < 10000) {
                TreeNode node = pending.poll().orElse(null);
                parts.add(node == null ? "null" : "" + node.val);
                if (node != null) {
                    pending.add(Optional.ofNullable(node.left));
                    pending.add(Optional.ofNullable(node.right));
                }
            }
        } else if (x instanceof Iterable<?>) {
            for (Object item : (Iterable<?>) x) parts.add(show(item));
        } else if (x != null && x.getClass().isArray()) {
            for (int i = 0; i < java.lang.reflect.Array.getLength(x); i++) parts.add(show(java.lang.reflect.Array.get(x, i)));
        } else {
            return String.valueOf(x);
        }
        return "[" + String.join(",", parts) + "]";
    }

@CASES@

    public static void main(String[] args) throws Exception {
    @DISPATCH@
        System.out.println("\n@MARK@" + String.join(",", OUT));
    }
}
