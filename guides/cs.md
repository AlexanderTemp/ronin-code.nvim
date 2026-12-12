# C#

## Input / output

```csharp
int n = int.Parse(Console.ReadLine());
int[] nums = Console.ReadLine().Split().Select(int.Parse).ToArray();

var sb = new StringBuilder();
sb.AppendLine(x.ToString());
Console.Write(sb);
Console.WriteLine($"{x:F6}");
```

## Variables and loops

```csharp
long big = 1L << 40;
const int INF = int.MaxValue;
(a, b) = (b, a);

for (int i = 0; i < n; i++) {}
foreach (int x in nums) {}
while (n > 0) {}
```

## Arrays / lists

```csharp
int[] a = new int[n];
int[,] grid = new int[n, m];
int[][] rows = new int[n][];
Array.Fill(a, -1);
a[l..r]; a[^1];
a.Sum(); a.Max();

var list = new List<int>();
list.Add(x); list[i]; list.Count;
list.RemoveAt(list.Count - 1);
list.Reverse();
```

## Strings

```csharp
s[i] - '0'
s.Substring(start, length); s[l..r]
s.ToCharArray(); new string(chars);
s.Split(','); string.Join(",", parts);
int.Parse(s); n.ToString(); char.IsDigit(c);
```

## Map / set

```csharp
var m = new Dictionary<int, int>();
m[k] = m.GetValueOrDefault(k) + 1;
if (m.TryGetValue(k, out int v)) {}
foreach (var (key, value) in m) {}

var seen = new HashSet<(int, int)>();
if (!seen.Add((i, j))) {}      // already present

var sorted = new SortedSet<int>();
sorted.GetViewBetween(x, int.MaxValue).Min;
```

## Stack / queue / heap (priority queue)

```csharp
var st = new Stack<int>(); st.Push(x); st.Peek(); st.Pop();
var q = new Queue<int>();  q.Enqueue(x); q.Peek(); q.Dequeue();

var h = new PriorityQueue<int, int>(); // element, priority (min first)
h.Enqueue(node, cost);
h.TryDequeue(out int node, out int cost);
```

## Sort / binary search

```csharp
Array.Sort(a);
Array.Sort(pairs, (x, y) => x[1].CompareTo(y[1]));
var ordered = list.OrderBy(x => x.Age).ThenByDescending(x => x.Name).ToList();
int i = Array.BinarySearch(a, x); // negative = not found
```

## Graph (BFS)

```csharp
var adj = new List<int>[n];
for (int i = 0; i < n; i++) adj[i] = new List<int>();
adj[u].Add(v);

int[] dist = new int[n];
Array.Fill(dist, -1);
dist[src] = 0;
q.Enqueue(src);
while (q.Count > 0) {
    int u = q.Dequeue();
    foreach (int v in adj[u]) if (dist[v] == -1) { dist[v] = dist[u] + 1; q.Enqueue(v); }
}
```

## Memoization (DP, recursion)

```csharp
var memo = new Dictionary<int, int>();
int Solve(int i) {
    if (i <= 1) return i;
    if (memo.TryGetValue(i, out int v)) return v;
    return memo[i] = Solve(i - 1) + Solve(i - 2);
}
```
