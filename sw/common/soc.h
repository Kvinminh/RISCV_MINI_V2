#ifndef SOC_H
#define SOC_H
#define UART_TX (*(volatile unsigned char *)0x40000000u)

static inline void putch(char c) { UART_TX = (unsigned char)c; }
static inline void print(const char *s) { while (*s) putch(*s++); }
static inline void print_hex(unsigned v)
{
    for (int i = 28; i >= 0; i -= 4) putch("0123456789abcdef"[(v >> i) & 15]);
}
#endif
