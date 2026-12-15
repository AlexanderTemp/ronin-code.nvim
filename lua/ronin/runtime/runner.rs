#![allow(dead_code, unused_imports, unused_mut)]

// A glob import lets the solution define its own Solution, as in LeetCode design problems
mod cp_types {
    #[derive(PartialEq, Eq, Clone, Debug)]
    pub struct ListNode {
        pub val: i32,
        pub next: Option<std::boxed::Box<ListNode>>,
    }

    impl ListNode {
        #[inline]
        pub fn new(val: i32) -> Self {
            ListNode { next: None, val }
        }
    }

    #[derive(Debug, PartialEq, Eq)]
    pub struct TreeNode {
        pub val: i32,
        pub left: Option<std::rc::Rc<std::cell::RefCell<TreeNode>>>,
        pub right: Option<std::rc::Rc<std::cell::RefCell<TreeNode>>>,
    }

    impl TreeNode {
        #[inline]
        pub fn new(val: i32) -> Self {
            TreeNode { val, left: None, right: None }
        }
    }

    pub struct Solution;
}
use cp_types::*;

include!("solution.rs");

// LeetCode passes some arguments by value and others as &mut, the signature of the solution decides
trait CpArg<'a, V> {
    fn cp_take(value: &'a mut V) -> Self;
}

impl<'a, V: Clone> CpArg<'a, V> for V {
    fn cp_take(value: &'a mut V) -> Self {
        value.clone()
    }
}

impl<'a, V> CpArg<'a, V> for &'a mut V {
    fn cp_take(value: &'a mut V) -> Self {
        value
    }
}

fn cp_arg<'a, V, T: CpArg<'a, V>>(value: &'a mut V) -> T {
    T::cp_take(value)
}

trait CpShow {
    fn cp_show(&self) -> String;
}

macro_rules! cp_show_plain {
    ($($type:ty),*) => { $(impl CpShow for $type { fn cp_show(&self) -> String { self.to_string() } })* };
}
cp_show_plain!(i32, i64, f64, bool);

impl CpShow for String {
    fn cp_show(&self) -> String {
        format!("\"{}\"", self.replace('\\', "\\\\").replace('"', "\\\"").replace('\n', "\\n"))
    }
}

impl CpShow for char {
    fn cp_show(&self) -> String {
        self.to_string().cp_show()
    }
}

impl<T: CpShow> CpShow for Vec<T> {
    fn cp_show(&self) -> String {
        let parts: Vec<String> = self.iter().map(|item| item.cp_show()).collect();
        format!("[{}]", parts.join(","))
    }
}

impl CpShow for Option<std::boxed::Box<ListNode>> {
    fn cp_show(&self) -> String {
        let nodes = std::iter::successors(self.as_ref(), |node| node.next.as_ref());
        nodes.map(|node| node.val).collect::<Vec<i32>>().cp_show()
    }
}

impl CpShow for Option<std::rc::Rc<std::cell::RefCell<TreeNode>>> {
    fn cp_show(&self) -> String {
        let mut parts = Vec::new();
        let mut pending = std::collections::VecDeque::new();
        if self.is_some() {
            pending.push_back(self.clone());
        }
        while let Some(next) = pending.pop_front() {
            if parts.len() >= 10000 {
                break;
            }
            let Some(node) = next else {
                parts.push("null".to_string());
                continue;
            };
            let node = node.borrow();
            parts.push(node.val.to_string());
            pending.push_back(node.left.clone());
            pending.push_back(node.right.clone());
        }
        format!("[{}]", parts.join(","))
    }
}

@CASES@

fn main() {
    let mut cp_out: Vec<String> = Vec::new();
    match std::env::args().nth(1).as_deref() {
    @DISPATCH@
        _ => {}
    }
    println!("\n@MARK@{}", cp_out.join(","));
}
