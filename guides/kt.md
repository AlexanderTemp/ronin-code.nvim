# Kotlin

## Input / output

```kotlin
val n = readln().trim().toInt()
val (a, b) = readln().split(" ").map { it.toInt() }
val nums = readln().split(" ").map { it.toInt() }.toIntArray()

val sb = StringBuilder()
sb.appendLine(x)
print(sb)
println("%.6f".format(x))
```

## Variables and loops

```kotlin
val fixed = 1
var x = 10L
a = b.also { b = a }          // swap
val best = if (a > b) a else b

for (i in 0 until n) {}
for (i in n - 1 downTo 0) {}
for ((i, v) in nums.withIndex()) {}
repeat(n) {}
while (x > 0) {}
```

## Arrays / lists

```kotlin
val a = IntArray(n) { -1 }
val grid = Array(n) { IntArray(m) }
a.copyOfRange(l, r)
a.sum(); a.max(); a.fill(0)

val list = mutableListOf<Int>()
list.add(x); list.last(); list.removeAt(list.lastIndex)
list.filter { it > 0 }.map { it * 2 }
```

## Strings

```kotlin
s[i] - '0'; s[i].digitToInt()
s.substring(l, r)             // [l, r)
s.toCharArray(); String(chars)
s.split(","); parts.joinToString(",")
s.reversed(); s.toInt(); s.toIntOrNull()
```

## Map / set

```kotlin
val m = mutableMapOf<Int, Int>()
m[k] = (m[k] ?: 0) + 1
m.getOrPut(k) { mutableListOf() }.add(x)
for ((k, v) in m) {}
nums.toList().groupingBy { it }.eachCount()

val seen = mutableSetOf<Pair<Int, Int>>()
if (!seen.add(i to j)) {}     // already present
```

## Stack / queue / heap (priority queue)

```kotlin
val d = ArrayDeque<Int>()     // kotlin.collections
d.addLast(x); d.last(); d.removeLast()
d.first(); d.removeFirst()

val h = java.util.PriorityQueue<IntArray>(compareBy { it[0] })
h.add(intArrayOf(cost, node)); h.poll()
```

## Sort / binary search

```kotlin
a.sort(); a.sortDescending()
list.sortBy { it.second }
list.sortWith(compareBy({ it.first }, { -it.second }))
list.binarySearch(x)          // negative = not found
```

## Graph (BFS)

```kotlin
val adj = Array(n) { mutableListOf<Int>() }
adj[u].add(v)

val dist = IntArray(n) { -1 }
dist[src] = 0
d.addLast(src)
while (d.isNotEmpty()) {
    val u = d.removeFirst()
    for (v in adj[u]) if (dist[v] == -1) { dist[v] = dist[u] + 1; d.addLast(v) }
}
```

## Memoization (DP, recursion)

```kotlin
val memo = IntArray(n + 1) { -1 }
fun solve(i: Int): Int {
    if (i <= 1) return i
    if (memo[i] == -1) memo[i] = solve(i - 1) + solve(i - 2)
    return memo[i]
}
```
