# Go

## Input / output

```go
in := bufio.NewReader(os.Stdin)
out := bufio.NewWriter(os.Stdout)
defer out.Flush()

fmt.Fscan(in, &n, &m)
fmt.Fprintln(out, ans)
fmt.Fprintf(out, "%d %.6f %s\n", n, x, s)
```

## Variables and loops

```go
x := 10
var big int64 = 1 << 40
a, b = b, a
const INF = int(1e18)

for i := 0; i < n; i++ {}
for i := range n {}
for i, x := range nums {}
for n > 0 {}              // while
if v, ok := m[k]; ok {}
```

## Slices

```go
a := make([]int, n)
grid := make([][]int, n)
for i := range grid { grid[i] = make([]int, m) }

a = append(a, x)
a[l:r]                    // [l, r), shares memory
b := slices.Clone(a)
slices.Reverse(a)
slices.Max(a)
```

## Strings

```go
s[i]                      // byte
int(s[i] - '0')
[]rune(s)                 // unicode
strings.Split(s, ",")
strings.Fields(s)
strconv.Atoi("12")
strconv.Itoa(12)

var sb strings.Builder
sb.WriteByte('a')
sb.String()
```

## Map / set

```go
m := make(map[int]int)
m[k]++                    // missing key = 0
v, ok := m[k]
delete(m, k)

seen := make(map[[2]int]bool)
seen[[2]int{i, j}] = true
```

## Stack / queue

```go
st = append(st, x)
top := st[len(st)-1]
st = st[:len(st)-1]

q = append(q, x)
x := q[0]
q = q[1:]
```

## Heap (priority queue)

```go
type Heap []int

func (h Heap) Len() int           { return len(h) }
func (h Heap) Less(i, j int) bool { return h[i] < h[j] }
func (h Heap) Swap(i, j int)      { h[i], h[j] = h[j], h[i] }
func (h *Heap) Push(x any)        { *h = append(*h, x.(int)) }
func (h *Heap) Pop() any {
	old := *h
	x := old[len(old)-1]
	*h = old[:len(old)-1]
	return x
}

h := &Heap{}
heap.Push(h, 3)
x := heap.Pop(h).(int)
```

## Sort / binary search

```go
slices.Sort(a)
sort.Slice(a, func(i, j int) bool { return a[i] > a[j] })
i := sort.SearchInts(a, x) // first a[i] >= x
```

## Graph (BFS)

```go
adj := make([][]int, n)
adj[u] = append(adj[u], v)

dist := make([]int, n)
for i := range dist { dist[i] = -1 }
dist[src] = 0
for q := []int{src}; len(q) > 0; q = q[1:] {
	for _, v := range adj[q[0]] {
		if dist[v] == -1 {
			dist[v] = dist[q[0]] + 1
			q = append(q, v)
		}
	}
}
```

## Memoization (DP, recursion)

```go
var solve func(i int) int
solve = func(i int) int {
	if i <= 1 { return i }
	if v, ok := memo[i]; ok { return v }
	memo[i] = solve(i-1) + solve(i-2)
	return memo[i]
}
```
