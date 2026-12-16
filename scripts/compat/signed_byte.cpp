#include "tup/Tars.h"
#include <iostream>

int main() {
    for (int i = -128; i <= 127; ++i) {
        // Three compact byte fields with tags 0, 1 and 2.
        const char raw[] = {0, char(i), 0x10, char(i), 0x20, char(i)};
        tars::TarsInputStream<tars::BufferReader> input;
        input.setBuffer(raw, sizeof(raw));
        tars::Short s = 0;
        tars::Int32 n = 0;
        tars::Int64 l = 0;
        input.read(s, 0);
        input.read(n, 1);
        input.read(l, 2);
        if (s != i || n != i || l != i) {
            std::cerr << i << " decoded as " << s << ", " << n << ", " << l << '\n';
            return 1;
        }
    }
}
