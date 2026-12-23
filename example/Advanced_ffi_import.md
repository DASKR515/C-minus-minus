# Advanced Examples: `CLOSURE`, `import CLOSURE`, `foreign`

Built from the rules in `Parser.y`. Run with `gmm -o app file.cmm && ./app`.

## 1. `CLOSURE`: all cases

A closure is static data laid out as: **info pointer**, then the **payload**. Payload items must be literals. In a standalone program we define the info symbol ourselves.

| Case | Where | Info name you write | Symbol used |
| --- | --- | --- | --- |
| `CLOSURE(label, info, ...);` | Top level | `point` | `point_info` (`_info` is added) |
| `CLOSURE(info, ...)` | Inside `section` | `point_info` | `point_info` (used as written) |
| `import CLOSURE name;` | Import | |  |

### Top level: with payload, empty, negative

```c
#include "Cmm.h"
#include "stdc--.h"

section "data" { point_info: bits64 0; }
section "data" { ok_msg: bits8[] "info ok\0"; }

CLOSURE(p1, point, 3, 4);      // two fields
CLOSURE(unit, point);          // empty payload
CLOSURE(p2, point, -5, 0xff);  // negative and hex

export main;

main() {
    moutf("%ld %ld\n", W_[p1 + 8], W_[p1 + 16]);   // 3 4
    moutf("%ld %ld\n", W_[p2 + 8], W_[p2 + 16]);   // -5 255
    if (W_[unit] == point_info) {
        mout(ok_msg "ptr");                        // first word = info pointer
    }
    mexit(0);
}
```

### Inside a section

No `;` after `CLOSURE(...)` here, and the info name is complete.

```c
section "data" { point_info: bits64 0; }

section "data" { origin: CLOSURE(point_info, 0, 0) }
section "data" { nothing: CLOSURE(point_info) }
```

### An array of closures

One label may hold several entries. Each one below is 2 words (16 bytes on 64-bit).

```c
#include "Cmm.h"
#include "stdc--.h"

section "data" { digit_info: bits64 0; }

section "data" {
    digits:
    CLOSURE(digit_info, 10)
    CLOSURE(digit_info, 20)
    CLOSURE(digit_info, 30)
}

export main;

main() {
    W_ i;
    i = 0;
loop:
    if (i < 3) {
        moutf("%ld\n", W_[digits + (i * 16) + 8]);
        i = i + 1;
        goto loop;
    }
    mexit(0);
}
```

> Closures that point to real runtime info tables (such as `stg_END_TSO_QUEUE`) need the GHC runtime (`-rts`).

## 2. `import CLOSURE`

A label is an **address**. Read its value with `type[label]`.

### C variables, arrays, strings and pointers

```c
#include "Cmm.h"
#include "stdc--.h"

Clink(
int32_t counter = 41;
int32_t table[3] = {10, 20, 30};
char greeting[] = "hello";
const char *name = "DASKR";
)

import CLOSURE counter, table, greeting, name;


export main;

main() {
    bits32[counter] = bits32[counter] + 1::bits32;
    moutf("counter = %d\n", bits32[counter]);      // 42
    moutf("table[2] = %d\n", bits32[table + 8]);   // 30
    mout(greeting "ptr");     // array: the label IS the text
    mout(W_[name] "ptr");     // pointer: load it first
    mexit(0);
}
```


### All import forms

```c
import helper;                    // function, same library
import CLOSURE obj;               // data, same library
import "rts" stg_helper;          // function from a package
import "rts" CLOSURE stg_table;      // data from a package
```

## 3. Advanced `foreign`

General form:

```text
(result) = foreign "C" name(arg "hint", ...) "safety" never returns;
```

### Hints

```c
#include "Cmm.h"
#include "stdc--.h"

section "data" { num: bits8[] "-123\0"; }

export main;

main() {
    CInt n, m;
    W_ p;
    ("signed" n) = foreign "C" atoi(num "ptr");
    (m) = foreign "C" abs(n "signed");
    ("ptr" p) = foreign "C" malloc(64);
    foreign "C" snprintf(p "ptr", 64, num "ptr");
    moutf("%d %d\n", n, m);      // -123 123
    foreign "C" free(p "ptr");
    mexit(0);
}
```

### A call that never returns

```c
foreign "C" exit(1) never returns;
```

### Safety

| Value | Use |
| --- | --- |
| `"unsafe"` (default) | The right choice for standalone programs. |
| `"safe"`, `"interruptible"` | Call into the GHC runtime around the C call, so they need `-rts` and a running RTS. Not for plain `gmm` programs. |

```c
(r) = foreign "C" abs(x "signed") "unsafe";
```

`"stdcall"` can replace `"C"` for 32-bit Windows APIs.

### Passing a C function as a callback

```c
#include "Cmm.h"
#include "stdc--.h"

Clink(
int32_t arr[4] = {3, 1, 4, 2};
int by_value(const void *a, const void *b) {
    return *(const int32_t *)a - *(const int32_t *)b;
}
)

import CLOSURE arr;
import by_value;        // a function: no DATA

export main;

main() {
    foreign "C" qsort(arr "ptr", 4, 4, by_value "ptr");
    moutf("%d %d\n", bits32[arr], bits32[arr + 12]);   // 1 4
    mexit(0);
}
```

### Calling through a function pointer

The name after `foreign "C"` is always read as a **symbol**, never as a variable. Go through a small C helper:

```c
#include "Cmm.h"
#include "stdc--.h"

Clink(
int twice(int x) { return x * 2; }
int apply(int (*f)(int), int x) { return f(x); }
)

import twice;

export main;

main() {
    W_ f;
    CInt r;
    f = twice;
    (r) = foreign "C" apply(f "ptr", 21);
    moutf("%d\n", r);   // 42
    mexit(0);
}
```
