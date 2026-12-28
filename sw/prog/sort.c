// Sắp xếp số có dấu, tính tổng, đệ quy Fibonacci. Trả về mã lỗi khác 0 nếu sai.
#include "soc.h"
static int a[] = {5, -3, 100, 0, -2147483647 - 1, 2147483647, 7, -3, 42, 1};
#define N ((int)(sizeof a / sizeof a[0]))

static int fib(int n) { return n < 2 ? n : fib(n - 1) + fib(n - 2); }

int main(void)
{
    int before = 0, after = 0;
    for (int i = 0; i < N; i++) before ^= a[i];
    for (int i = 1; i < N; i++) {
        int v = a[i], j = i - 1;
        while (j >= 0 && a[j] > v) { a[j + 1] = a[j]; j--; }
        a[j + 1] = v;
    }
    for (int i = 0; i < N; i++) { print_hex((unsigned)a[i]); putch('\n'); after ^= a[i]; }
    for (int i = 1; i < N; i++) if (a[i - 1] > a[i]) return 1;
    if (before != after) return 2;
    if (fib(12) != 144)  return 3;
    return 0;
}
