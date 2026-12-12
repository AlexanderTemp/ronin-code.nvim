# Python

## Input / output

```python
import sys
input = sys.stdin.readline

n = int(input())
a, b = map(int, input().split())
nums = list(map(int, input().split()))
s = input().strip()

print(*nums)
print(f"{x:.6f}")
print("\n".join(map(str, ans)))
```

## Variables and loops

```python
a, b = b, a
INF = float("inf")
7 // 2; 7 % 2; divmod(7, 2); pow(a, b, MOD)

for i in range(n): ...
for i in range(n - 1, -1, -1): ...
for i, x in enumerate(nums): ...
for a, b in zip(xs, ys): ...
while n: ...
```

## Lists

```python
a = [0] * n
grid = [[0] * m for _ in range(n)]   # never [[0] * m] * n

a.append(x); a.pop(); a[-1]
a[l:r]; a[::-1]
[x * 2 for x in a if x > 0]
sum(a); max(a); min(a, default=0)
```

## Strings

```python
ord(c) - ord("a"); chr(97)
s.split(","); ",".join(parts)
s.isdigit(); s.lower(); s.find("ab")
chars = list(s); "".join(chars)
```

## Dict / set

```python
from collections import Counter, defaultdict

d = {}
d.get(k, 0)
for k, v in d.items(): ...

groups = defaultdict(list)
Counter(s).most_common(1)

seen = set()
seen.add((i, j))
a & b; a | b; a - b
```

## Stack / queue / heap (priority queue)

```python
st.append(x); st.pop(); st[-1]

from collections import deque
q = deque([src])
q.append(x); q.popleft()

import heapq                          # min-heap; negate for max-heap
heapq.heappush(h, (cost, node))
cost, node = heapq.heappop(h)
heapq.nlargest(k, nums)
```

## Sort / binary search

```python
a.sort(reverse=True)
sorted(a, key=lambda x: (x[1], -x[0]))

from bisect import bisect_left, bisect_right
i = bisect_left(a, x)                 # first >= x
```

## Graph (BFS)

```python
adj = [[] for _ in range(n)]
adj[u].append(v)

dist = [-1] * n
dist[src] = 0
q = deque([src])
while q:
    u = q.popleft()
    for v in adj[u]:
        if dist[v] == -1:
            dist[v] = dist[u] + 1
            q.append(v)
```

## Memoization (DP, recursion)

```python
from functools import cache
sys.setrecursionlimit(10**6)

@cache
def solve(i):
    return i if i <= 1 else solve(i - 1) + solve(i - 2)
```
