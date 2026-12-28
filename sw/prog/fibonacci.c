// In dãy Fibonacci từ F(0) đến F(47) (số lớn nhất còn vừa 32 bit không dấu),
// rồi so vài giá trị với cách tính đệ quy.
#include "soc.h"

static void print_dec(unsigned v)
{
    char buf[10];
    int  n = 0;
    do { buf[n++] = (char)('0' + v % 10); v /= 10; } while (v);
    while (n) putch(buf[--n]);
}

static unsigned fib_loop(int n)
{
    unsigned a = 0, b = 1;
    while (n--) { unsigned t = a + b; a = b; b = t; }
    return a;
}

static unsigned fib_rec(int n) { return n < 2 ? (unsigned)n : fib_rec(n - 1) + fib_rec(n - 2); }

int main(void)
{
    for (int i = 0; i <= 47; i++) {
        print("F("); print_dec((unsigned)i); print(") = ");
        print_dec(fib_loop(i)); putch('\n');
    }
    for (int i = 0; i <= 15; i++)
        if (fib_loop(i) != fib_rec(i)) return 1;
    return 0;
}
