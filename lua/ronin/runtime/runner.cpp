#include <bits/stdc++.h>
using namespace std;

struct ListNode {
    int val;
    ListNode* next;
    ListNode(int x = 0, ListNode* next = nullptr) : val(x), next(next) {}
};

struct TreeNode {
    int val;
    TreeNode *left, *right;
    TreeNode(int x = 0, TreeNode* left = nullptr, TreeNode* right = nullptr) : val(x), left(left), right(right) {}
};

#include "solution.cpp"

static std::vector<std::string> cpOut;

static string cpJoin(const vector<string>& parts) {
    string text;
    for (size_t i = 0; i < parts.size(); i++) text += (i ? "," : "") + parts[i];
    return text;
}

string cpShow(bool x) { return x ? "true" : "false"; }
string cpShow(int x) { return to_string(x); }
string cpShow(long long x) { return to_string(x); }
string cpShow(double x) {
    ostringstream text;
    text << setprecision(12) << x;
    return text.str();
}
string cpShow(const string& s) {
    string text = "\"";
    for (char c : s) {
        if (c == '\n') { text += "\\n"; continue; }
        if (c == '"' || c == '\\') text += '\\';
        text += c;
    }
    return text + "\"";
}
string cpShow(char c) { return cpShow(string(1, c)); }
string cpShow(ListNode* node) {
    vector<string> parts;
    for (; node && parts.size() < 10000; node = node->next) parts.push_back(to_string(node->val));
    return "[" + cpJoin(parts) + "]";
}
string cpShow(TreeNode* root) {
    vector<string> parts;
    queue<TreeNode*> pending;
    if (root) pending.push(root);
    while (!pending.empty() && parts.size() < 10000) {
        TreeNode* node = pending.front();
        pending.pop();
        parts.push_back(node ? to_string(node->val) : "null");
        if (node) pending.push(node->left), pending.push(node->right);
    }
    return "[" + cpJoin(parts) + "]";
}
template <class T>
string cpShow(const vector<T>& items) {
    vector<string> parts;
    for (T item : items) parts.push_back(cpShow(item));
    return "[" + cpJoin(parts) + "]";
}

@CASES@

int main(int, char** argv) {
    @DISPATCH@
    cout << "\n@MARK@" << cpJoin(cpOut) << endl;
}
