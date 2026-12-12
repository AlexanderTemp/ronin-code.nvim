# Java

## Input / output

```java
BufferedReader in = new BufferedReader(new InputStreamReader(System.in));
StringTokenizer st = new StringTokenizer(in.readLine());
int n = Integer.parseInt(st.nextToken());

StringBuilder out = new StringBuilder();
out.append(x).append('\n');
System.out.print(out);
System.out.printf("%.6f%n", x);
```

## Variables and loops

```java
long big = 1L << 40;
final int INF = Integer.MAX_VALUE;

for (int i = 0; i < n; i++) {}
for (int x : nums) {}
while (n > 0) {}
```

## Arrays / lists

```java
int[] a = new int[n];
int[][] grid = new int[n][m];
Arrays.fill(a, -1);
int[] part = Arrays.copyOfRange(a, l, r);
Arrays.stream(a).sum();

List<Integer> list = new ArrayList<>();
list.add(x); list.get(i); list.set(i, x);
list.remove(list.size() - 1);
Collections.reverse(list);
```

## Strings

```java
s.charAt(i) - '0'
s.substring(l, r)            // [l, r)
s.equals(t)                  // never ==
s.toCharArray(); new String(chars);
s.split(" "); String.join(",", parts);
Integer.parseInt(s); String.valueOf(n);

StringBuilder sb = new StringBuilder();
sb.append('a').reverse().toString();
```

## Map / set

```java
Map<Integer, Integer> m = new HashMap<>();
m.merge(k, 1, Integer::sum);
m.getOrDefault(k, 0);
m.containsKey(k);
m.computeIfAbsent(k, key -> new ArrayList<>()).add(x);
for (var e : m.entrySet()) { e.getKey(); e.getValue(); }

Set<Integer> seen = new HashSet<>();
if (!seen.add(x)) {}         // already present

TreeMap<Integer, Integer> t = new TreeMap<>();
t.ceilingKey(x); t.floorKey(x);
```

## Stack / queue / heap (priority queue)

```java
Deque<Integer> st = new ArrayDeque<>();
st.push(x); st.peek(); st.pop();

Queue<Integer> q = new ArrayDeque<>();
q.add(x); q.peek(); q.poll();

PriorityQueue<int[]> h = new PriorityQueue<>((a, b) -> Integer.compare(a[0], b[0]));
```

## Sort / binary search

```java
Arrays.sort(a);
Arrays.sort(pairs, (x, y) -> Integer.compare(x[1], y[1]));
list.sort(Comparator.reverseOrder());
int i = Arrays.binarySearch(a, x); // negative = not found
```

## Graph (BFS)

```java
List<List<Integer>> adj = new ArrayList<>();
for (int i = 0; i < n; i++) adj.add(new ArrayList<>());
adj.get(u).add(v);

int[] dist = new int[n];
Arrays.fill(dist, -1);
dist[src] = 0;
q.add(src);
while (!q.isEmpty()) {
    int u = q.poll();
    for (int v : adj.get(u)) if (dist[v] == -1) { dist[v] = dist[u] + 1; q.add(v); }
}
```

## Memoization (DP, recursion)

```java
int solve(int i) {
    if (i <= 1) return i;
    if (memo[i] != 0) return memo[i];
    return memo[i] = solve(i - 1) + solve(i - 2);
}
```
