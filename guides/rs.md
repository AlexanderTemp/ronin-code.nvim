# Rust

## Input / output

```rust
let input = io::read_to_string(io::stdin()).unwrap();
let mut input = input.split_ascii_whitespace();
let mut out = io::BufWriter::new(io::stdout().lock());

let n: usize = input.next().unwrap().parse().unwrap();
let a: Vec<i64> = input.by_ref().take(n).map(|x| x.parse().unwrap()).collect();
writeln!(out, "{ans}").unwrap();
writeln!(out, "{n} {x:.6} {s}").unwrap();
```

## Variables and loops

```rust
let x = 10;               // immutable
let mut big: i64 = 1 << 40;
std::mem::swap(&mut a, &mut b);
const INF: i64 = 1_000_000_000_000_000_000;

for i in 0..n {}
for i in (0..n).rev() {}
for x in &nums {}
for (i, x) in nums.iter().enumerate() {}
while n > 0 {}
if let Some(v) = m.get(&k) {}
let i = x as usize;       // casts are explicit
```

## Vectors

```rust
let mut a = vec![0; n];
let mut grid = vec![vec![0; m]; n];

a.push(x);
&a[l..r]                  // [l, r), borrows
let b = a.clone();
a.reverse();
a.iter().max().unwrap()
a.iter().sum::<i32>()
a.swap(i, j);
```

## Strings

```rust
let s: Vec<char> = s.chars().collect();
let b = s.as_bytes();     // b[i] is u8
(b[i] - b'0') as i32
s.split(',')
s.split_whitespace()
"12".parse::<i32>().unwrap()
12.to_string()

let mut t = String::new();
t.push('a');
t.push_str("bc");
```

## Map / set

```rust
let mut m: HashMap<i32, i32> = HashMap::new();
*m.entry(k).or_insert(0) += 1;
m.get(&k)                 // Option<&V>
m.contains_key(&k)
m.remove(&k);

let mut seen = HashSet::new();
seen.insert((i, j));      // false if present

let mut t = BTreeMap::new(); // sorted
t.range(x..).next()       // first key >= x
```

## Stack / queue

```rust
st.push(x);
let top = st.last();      // Option<&T>
st.pop();                 // Option<T>

let mut q = VecDeque::new();
q.push_back(x);
let x = q.pop_front();    // Option<T>
```

## Heap (priority queue)

```rust
let mut h = BinaryHeap::new(); // max-heap
h.push(3);
let x = h.pop();          // Option<T>
h.peek()

use std::cmp::Reverse;
h.push(Reverse((d, u)));  // min-heap
while let Some(Reverse((d, u))) = h.pop() {}
```

## Sort / binary search

```rust
a.sort_unstable();
a.sort_by(|x, y| y.cmp(x));
a.sort_by_key(|p| p.1);
a.sort_by(|x, y| x.total_cmp(y)); // f64
let i = a.partition_point(|&v| v < x); // first a[i] >= x
```

## Graph (BFS)

```rust
let mut adj = vec![vec![]; n];
adj[u].push(v);

let mut dist = vec![-1; n];
dist[src] = 0;
let mut q = VecDeque::from([src]);
while let Some(u) = q.pop_front() {
    for &v in &adj[u] {
        if dist[v] == -1 {
            dist[v] = dist[u] + 1;
            q.push_back(v);
        }
    }
}
```

## Memoization (DP, recursion)

```rust
fn solve(i: usize, memo: &mut Vec<i64>) -> i64 {
    if i <= 1 {
        return i as i64;
    }
    if memo[i] == -1 {
        memo[i] = solve(i - 1, memo) + solve(i - 2, memo);
    }
    memo[i]
}
```
