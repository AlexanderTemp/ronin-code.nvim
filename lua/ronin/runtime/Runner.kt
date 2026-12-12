class ListNode(var `val`: Int) {
    var next: ListNode? = null
}

class TreeNode(var `val`: Int) {
    var left: TreeNode? = null
    var right: TreeNode? = null
}

val cpOut = mutableListOf<String>()

fun cpList(value: Int, rest: ListNode?) = ListNode(value).apply { next = rest }

fun cpTree(value: Int, l: TreeNode?, r: TreeNode?) = TreeNode(value).apply { left = l; right = r }

fun cpJoin(parts: Iterable<String>) = parts.joinToString(",", "[", "]")

fun cpShow(x: ListNode?) = cpJoin(generateSequence(x) { it.next }.take(10000).map { it.`val`.toString() }.asIterable())

fun cpShow(x: TreeNode?): String {
    val parts = mutableListOf<String>()
    val pending = ArrayDeque<TreeNode?>()
    if (x != null) pending.add(x)
    while (pending.isNotEmpty() && parts.size < 10000) {
        val node = pending.removeFirst()
        parts.add(node?.`val`?.toString() ?: "null")
        if (node != null) {
            pending.add(node.left)
            pending.add(node.right)
        }
    }
    return cpJoin(parts)
}

fun cpShow(x: Any?): String = when (x) {
    is String, is Char -> "\"" + x.toString().replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n") + "\""
    is ListNode -> cpShow(x as ListNode?)
    is TreeNode -> cpShow(x as TreeNode?)
    is Iterable<*> -> cpJoin(x.map { cpShow(it) })
    is Array<*> -> cpJoin(x.map { cpShow(it) })
    is IntArray -> cpShow(x.toList())
    is LongArray -> cpShow(x.toList())
    is DoubleArray -> cpShow(x.toList())
    is BooleanArray -> cpShow(x.toList())
    is CharArray -> cpShow(x.toList())
    else -> x.toString()
}

@CASES@

fun main(args: Array<String>) {
    @DISPATCH@
    println("\n@MARK@" + cpOut.joinToString(","))
}
