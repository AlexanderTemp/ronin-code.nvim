package main

import (
	"encoding/json"
	"fmt"
	"os"
	"reflect"
	"strings"
)

type ListNode struct {
	Val  int
	Next *ListNode
}

type TreeNode struct {
	Val   int
	Left  *TreeNode
	Right *TreeNode
}

var cpOut []string

func cpEmit(v any) { cpOut = append(cpOut, cpShow(reflect.ValueOf(v))) }

func cpShow(v reflect.Value) string {
	parts := []string{}
	switch x := v.Interface().(type) {
	case byte:
		text, _ := json.Marshal(string(rune(x)))
		return string(text)
	case *ListNode:
		for ; x != nil && len(parts) < 10000; x = x.Next {
			parts = append(parts, fmt.Sprint(x.Val))
		}
		return "[" + strings.Join(parts, ",") + "]"
	case *TreeNode:
		if x == nil {
			return "[]"
		}
		for queue := []*TreeNode{x}; len(queue) > 0 && len(parts) < 10000; queue = queue[1:] {
			if queue[0] == nil {
				parts = append(parts, "null")
				continue
			}
			parts = append(parts, fmt.Sprint(queue[0].Val))
			queue = append(queue, queue[0].Left, queue[0].Right)
		}
		return "[" + strings.Join(parts, ",") + "]"
	}
	if v.Kind() == reflect.Slice {
		for i := range v.Len() {
			parts = append(parts, cpShow(v.Index(i)))
		}
		return "[" + strings.Join(parts, ",") + "]"
	}
	text, _ := json.Marshal(v.Interface())
	return string(text)
}

@CASES@

func main() {
	switch os.Args[1] {
    @DISPATCH@
	}
	fmt.Println("\n@MARK@" + strings.Join(cpOut, ","))
}
