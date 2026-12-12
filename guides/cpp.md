# C++

## Input / output

```cpp
ios::sync_with_stdio(false);
cin.tie(nullptr);

cin >> n >> m;
getline(cin >> ws, line);
while (cin >> x) {}
cout << fixed << setprecision(6) << x << '\n';
```

## Variables and loops

```cpp
using ll = long long;
const ll INF = 4e18;
auto [a, b] = p;
swap(x, y);

for (int i = 0; i < n; i++) {}
for (int x : v) {}
for (auto& [key, value] : m) {}
```

## Vector

```cpp
vector<int> v(n, 0);
vector<vector<int>> grid(n, vector<int>(m, -1));

v.push_back(x);
v.pop_back();
v.back();
reverse(v.begin(), v.end());
accumulate(v.begin(), v.end(), 0LL);
*max_element(v.begin(), v.end());
```

## Strings

```cpp
s[i] - '0'
s.substr(start, length)
s.find("ab") != string::npos
stoi(s); stoll(s); to_string(n);
isdigit(c); isalpha(c); tolower(c);
```

## Map / set

```cpp
unordered_map<int, int> m;   // map<> keeps keys sorted
m[k]++;
m.contains(k);
m.erase(k);

set<int> s;
s.insert(x);
auto it = s.lower_bound(x);  // first >= x
multiset<int> ms;
ms.erase(ms.find(x));        // removes one copy
```

## Stack / queue / heap (priority queue)

```cpp
stack<int> st;  st.push(x); st.top(); st.pop();
queue<int> q;   q.push(x);  q.front(); q.pop();
deque<int> d;   d.push_front(x); d.pop_back();

priority_queue<int> maxHeap;
priority_queue<int, vector<int>, greater<>> minHeap;
```

## Sort / binary search

```cpp
sort(v.begin(), v.end());
sort(v.begin(), v.end(), greater<>());
sort(v.begin(), v.end(), [](auto& a, auto& b) { return a.second < b.second; });

int i = lower_bound(v.begin(), v.end(), x) - v.begin(); // first >= x
int j = upper_bound(v.begin(), v.end(), x) - v.begin(); // first > x
```

## Graph (BFS)

```cpp
vector<vector<int>> adj(n);
adj[u].push_back(v);

vector<int> dist(n, -1);
queue<int> q({src});
dist[src] = 0;
while (!q.empty()) {
    int u = q.front(); q.pop();
    for (int v : adj[u]) if (dist[v] == -1) dist[v] = dist[u] + 1, q.push(v);
}
```

## Memoization (DP, recursion)

```cpp
vector<int> memo(n + 1, -1);
auto solve = [&](auto&& self, int i) -> int {
    if (i <= 1) return i;
    if (memo[i] != -1) return memo[i];
    return memo[i] = self(self, i - 1) + self(self, i - 2);
};
solve(solve, n);
```
