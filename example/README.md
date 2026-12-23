# Cmm Complete Guide — From Basics to Every Construction in the Language

A complete educational reference for the **Cmm** language (GHC's C--), designed for any programmer who wants to learn the language from scratch — whether they have never dealt with it before or want a quick reference for every syntax construction present in it. Every example is an independent executable file built directly on the official GHC compiler grammar rules (`GHC/Cmm/Parser.y`) and tested practically.

All examples use the **`stdc--.h`** library to eliminate repetition (printing, strings, files...) instead of repeating `foreign "C"` for every small call

## Operating Requirements

Each example requires:
- `ghc` installed on the system.
- The `gmm` tool (or the manual alternative command below).

```bash
gmm -o app hello_print.cmm
./app
```

Or manually without `gmm`:

```bash
ghc -c -no-hs-main hello_print.cmm -o app.o
cc app.o -o app -lm -lc
./app
```

---

## Contents

- [Five Rules to Know First](#five-rules-to-know-first)
- [⭐ Clink: Write C Inside Cmm](#-clink-write-c-inside-cmm)
- [Part 1: The Language (sections 1–21)](#1-simple-text-printing)
- [Part 2: Libraries](#part-2-libraries)
- [Full syntax reference (`syntax.md`)](syntax.md)

## Five Rules to Know First

| # | Rule | Right | Wrong |
| --- | --- | --- | --- |
| 1 | A float literal needs a decimal point | `%fadd(4.0, 7.0)` | `%fadd(4, 7.0)` |
| 2 | Float math uses `%f...` primitives | `t = %fadd(a, b);` | `t = a + b;` |
| 3 | Results of calls go in parentheses | `(t) = ffi hi();` | `t = ffi hi();` |
| 4 | One data label per `section` | two `section` blocks | two labels in one block |
| 5 | Hex literals work directly | `k = 0xffffffffffffffff;` | |

---

## ⭐ Clink: Write C Inside Cmm

> **One file. Two languages. One command.** Put C code inside `Clink( ... )` and `gmm` compiles and links it for you: no separate `.c` file, no `cfiles`, no extra flags.

```text
main.cmm ──┬── Cmm code ─────────────── GHC ──► main.o ──────────┐
           │                                                     ├──► app
           └── Clink( C code ) ──► main_clink.c ── CC ──► .o ────┘
```

### Your first Clink

```c
#include "Cmm.h"
#include "stdc--.h"

Clink(
void hi(void) { puts("hi from C"); }
)

import "C" hi;
export main;

main() {
    foreign "C" hi();
    mexit(0);
}
```

```bash
gmm -o app main.cmm && ./app
# hi from C
```

### Getting a value back

```c
#include "Cmm.h"
#include "stdc--.h"

Clink(
int add(int a, int b) { return a + b; }
)

import "C" add;
export main;

main() {
    CInt r;
    (r) = foreign "C" add(2, 3);
    moutf("2 + 3 = %d\n", r);
    mexit(0);
}
```

### Sharing C code through a header

`Clink` also works inside `.h` and `.hmm` files that you include:

```c
// tools.h
Clink(
int twice(int x) { return x * 2; }
)
```

```c
// main.cmm
#include "tools.h"
```

### Clink rules

| Topic | Behaviour |
| --- | --- |
| Searched files | The input file and the `.h` / `.hmm` files it includes. `Cmm.h` is never searched. |
| Ready headers | `stdio.h`, `stdlib.h`, `stdint.h`, `string.h`. Add any other `#include` inside the block. |
| Generated C file | `<name>_clink.c`, deleted after the build. Keep it with `gmm -keep-c`. |
| `#define` lines | `Clink` on a preprocessor line is ignored. |
| `#ifdef` | Not evaluated: a block inside a disabled condition is still compiled. |

> `Clink` is a feature of `gmm` 4.5. It does not work with the manual `ghc` + `cc` commands.

---

## 1. Simple Text Printing

The simplest possible program. `moutf` is a shortcut from `stdc--.h` for `printf` from the C standard library — supporting the same format specifiers (`%d`, `%f`, `%s`...). Every Cmm program starts from a `main()` function and must end with `mexit(0)` rather than `return (0)` — using `return` at the end of `main()` may crash the program after successful execution due to GHC's internal RTS return mechanisms not present in standalone Cmm programs.

```c
#include "Cmm.h"
#include "stdc--.h"

section "data" { msg: bits8[] "Hello!\0"; }

export main;

main() {
    mout(msg "ptr");
    mexit(0);
}
```

## 2. Data Types and Variables

Unlike languages like C, Cmm has no generic `int` type. Every type is explicitly declared by its bit-width or architecture macro:

| Type / Macro | Size | Description |
| --- | --- | --- |
| `bits8` | 8 bits | Small integer, byte, or ASCII character |
| `bits16` | 16 bits | Medium 16-bit integer |
| `bits32` | 32 bits | Standard 32-bit integer |
| `bits64` | 64 bits | Large 64-bit integer |
| `float32` | 32 bits | Single-precision floating-point |
| `float64` | 64 bits | Double-precision floating-point (like `double` in C) |
| `gcptr` | Machine native | Managed garbage-collection pointer |
| `W_` | 32 or 64 bits | Native CPU word size (automatically adjusts per architecture) |
| `L_` | 32 or 64 bits | Native long integer alias (matches target word size) |
| `F_` | 32 bits | Native single-precision float alias (`float32`) |
| `D_` | 64 bits | Native double-precision float alias (`float64`) |
| `P_` | 32 or 64 bits | Native raw memory pointer alias |
| `I8` | 8 bits | Short alias for `bits8` |
| `I16` | 16 bits | Short alias for `bits16` |
| `I32` | 32 bits | Short alias for `bits32` |
| `I64` | 64 bits | Short alias for `bits64` |
| `CInt` | 32 bits | C FFI compatibility type for standard C `int` |
| `CLong` | 32 or 64 bits | C FFI compatibility type for C `long` |

Variable types must be declared first, followed by value assignment on a separate line — combined declaration and initialization is not supported.

### Hexadecimal literals

Hex values are written directly, no decimal conversion needed:

```c
bits64 k;
k = 0xffffffffffffffff;   // all 64 bits set
```

## 3. Integer Arithmetic Operations

Addition, subtraction, multiplication, division, and modulo work directly and safely on integer types (`bits8`...`bits64`) using standard operator symbols (`+ - * / %`).

## 4. Floating-Point Arithmetic Operations

⚠️ **The symbols `+ - * /` are integer operations in Cmm.** Using them on `float64` values gives wrong results or a compiler crash. Use the `%name(...)` primitives:

| Math | Cmm |
| --- | --- |
| `a + b` | `%fadd(a, b)` |
| `a - b` | `%fsub(a, b)` |
| `a * b` | `%fmul(a, b)` |
| `a / b` | `%fquot(a, b)` |

⚠️ **Every float literal needs a decimal point.** To add 4 and 7.0, write the 4 as `4.0`:

```c
float64 t;
t = %fadd(4.0, 7.0);   // correct: 11.0
t = %fadd(4, 7.0);     // wrong: 4 is an integer
```

A primitive is an expression, so assign it directly, with no parentheses around the result.

## 5. Comparison Operations

Standard comparison operators: `<`, `>`, `<=`, `>=`, `==`, `!=`. These are used directly inside conditional blocks (`if`).

## 6. Bitwise Operations

| Symbol | Operation |
| --- | --- |
| `&` | AND |
| `\|` | OR |
| `^` | XOR |
| `~` | NOT |
| `<<` | Shift Left |
| `>>` | Shift Right |

## 7. Type Conversions

Cmm does not perform implicit type conversions — every conversion must be explicit using built-in primitives in `%name(...)` format:

| Primitive | Description |
| --- | --- |
| `%zx16/32/64(x)` | Zero-extend |
| `%sx16/32/64(x)` | Sign-extend |
| `%lobits8/16/32/64(x)` | Truncate to lower bit width |
| `%i2f32/64(x)` | Convert integer to float |
| `%f2i8/16/32/64(x)` | Convert float to integer |
| `%f2f32/64(x)` | Convert between float32 and float64 precision |

## 8. Conditionals

The `if`/`else` structure operates identically to C logic and supports nesting.

## 9. Loops via goto

Cmm provides no high-level loop constructs such as `for` or `while` — loops are implemented manually using labels (`label:`) and `goto`. Jump operations are local to the current function scope and cannot jump to labels defined in external functions.

## 10. switch/case

A multi-way branch structure similar to C's `switch`, including `default` case handling.

## 11. Control Transfer Between Functions (jump)

Unlike a standard C function call, `jump` in Cmm is a **tail call with no return** — there is no automatic "call and resume" mechanism without a full GHC runtime environment (RTS). Any code following a `jump` instruction within the same function scope will never execute. To build multi-step execution flows, each step must be an exported function (`export`), passing shared data through static global memory (`section "bss"`) instead of return values.

## 12. Indirect Function Jump

Cmm can store function entry addresses as regular scalar values in memory or registers and dynamically jump to them later (analogous to C function pointers).

## 13. External C Function Calls

`foreign "C"` is the primitive mechanism to invoke any external function — whether standard C libraries (`libc`) or foreign modules exporting C-compatible ABIs (such as C++ or Rust).

### Call syntax

The result of a **call** goes inside parentheses. `ffi` is the short form of `foreign "C"` from `stdc--.h`.

| Kind | With a result | Without a result |
| --- | --- | --- |
| C function | `(t) = ffi hi();` | `ffi hi();` |
| Compiler primitive call | `(r) = prim %sqrt64f(x);` | `prim %memcpy(dst, src, n, 1);` |
| Expression primitive | `t = %fadd(a, b);` | |

`%memcpy` returns nothing, and its last argument is the alignment (a constant).

## 14. Forward Declaration of External Functions

`import "C" function_name;` is an optional forward declaration (similar to `extern` in C) placed prior to invoking foreign calls.

## 15. Static Data and Reserved Memory Definitions

* `section "data" { ... }`: Initialized static data structures (e.g., string literals).
* `section "bss" { ... }`: Uninitialized static memory buffers used for global mutable state, accessible across functions via their memory addresses.

⚠️ **Each label gets its own `section`.** A section is not a block that groups several variables.

```c
// correct
section "data" { hello: bits8[] "Hello\0"; }
section "data" { bye:   bits8[] "Bye\0"; }
section "bss"  { buffer: bits8[64]; }

// wrong
section "data" {
    hello: bits8[] "Hello\0";
    bye:   bits8[] "Bye\0";
}
```

## 16. Advanced Built-in Math Primitives

Using the `prim %name(...)` syntax, high-performance compiler-native math primitives are exposed directly without external library linkage: `sqrt64f`, `sin64f`, `cos64f`, `tan64f`, `sinh64f`, `cosh64f`, `tanh64f`, `asin64f`, `acos64f`, `atan64f`, `log64f`, `log1p64f`, `exp64f`, `expM164f`, `fabs64f`, `pow64f` (and their 32-bit counterparts using `32f`). These primitives are safe and bypass the native floating-point compiler bug described in Section 4.

## 17. String Manipulation

`stdc--.h` wraps standard `<string.h>` operations: `mstrlen`, `mstrcpy`, `mstrcat`, `mstrcmp`, and related utilities.

## 18. File Input/Output

Wrappers for `<stdio.h>` stream I/O: `mopen`, `mclose`, `fmout` (string output), `mread`, `mwrite`, and stream management routines.

## 19. Dynamic Memory Allocation

Wrappers for standard `<stdlib.h>` dynamic allocation: `mnew` (`malloc`), `mnewz` (`calloc`), `mresize` (`realloc`), and `mfree`.

## 20. FFI Call Shortcuts

`ffi` serves as a streamlined macro alias for `foreign "C"`, reducing syntax verbosity across sequential FFI invocations.

## 21. Safe Floating-Point Math via String Conversion Pattern

An alternative, highly stable design pattern for floating-point calculations: converting numerical values to strings, passing them to external helper functions that handle calculations completely outside Cmm runtime context, and writing results back to target memory pointers.

⚠️ **Notice**: Certain multi-argument variadic helper routines require an explicit terminating `0` argument. Omitting the null terminator will not cause a syntax error, but will cause the routine to read garbage memory addresses, producing subtle invalid calculations without compiler warnings.

---

## Quick Reference: Tool Selection Guide

| Requirement | Recommended Solution |
| --- | --- |
| I/O Operations | `moutf` / `min` via `stdc--.h` |
| Integer Calculations | Native operators `+ - * / %` |
| Basic Float Calculations | Primitives `%fadd`, `%fsub`, `%fmul`, `%fquot` |
| Advanced Math (Trig, Root, Log) | Native primitives `prim %name64f(...)` |
| Maximum Safety Float Operations | `cmmath.h` string conversion pattern |
| Looping / Control Flow | `goto` + `label:` (intra-function scope) |
| Inter-function Execution | Direct / Indirect `jump` (non-returning) |
| External Library Binding | `foreign "C"` or `ffi` shorthand |

---

# Part 2: Libraries

The full function lists live in the **[project wiki](https://github.com/DASKR515/C-minus-minus/wiki)**. This is only an overview.

| Library | What it is |
| --- | --- |
| `stdc--.h` | The standard library layer: short macros over C's `stdio`, `stdlib`, `string`, `time`, `ctype` and `threads` (`moutf`, `mnew`, `mstrlen`...). |
| `cmmath.h` | Floating-point math through C: results are written to a pointer (`madd`, `msqrt`, `msin`...). [Examples](https://github.com/DASKR515/C-minus-minus/tree/main/example-cmmath/example) |
| `type.hmm` | Type aliases and numbers that remember their errors. |
| `maybe.hmm` | Values that may be empty, built on `type.hmm`. |

## `type.hmm`: safe numbers (v0.1.0a, experimental)

A **cell** is a value (`x_val`) plus an error flag (`x_flg`). Arithmetic records overflow in the flag instead of silently wrapping.

```c
#include "stdc--.h"
#include "type.hmm"

num_arena()        // required once: scratch space
cell64(r)          // creates r_val and r_flg

export main;

main() {
    safe_add(r, 10, 20);
    if (ok(r)) {
        moutf("sum = %llu\n", val(r));
    }
    mexit(0);
}
```

| Group | Names |
| --- | --- |
| Aliases | `u16` `u32` `u64` `i8` `i16` `i32` `i64` `f32` `f64` `word` |
| Declare data | `cell64` `icell64` `cell64_init` `icell64_init` `slot64` `islot64` `slot64_init` `islot64_init` `buf_bytes` `text` |
| Read and write | `val` `put` `ival` `iput` `flg` `put_flg` |
| State | `ok` `bad` `heal` |
| Unsigned math | `safe_add` `safe_sub` `safe_mul` `safe_div` `sat_add` `sat_sub` |
| Signed math | `isafe_add` `isafe_sub` `iclamp` |
| Error codes | `OK` `ERR_ZERO` `ERR_OVF` `ERR_UNF` `ERR_RANGE` |
| Limits | `U64_MAX` `I64_MAX` `I64_MIN` |

`safe_*` leaves the old value when it fails. `sat_*` clamps it to the limit.

## `maybe.hmm`: tagged values (v0.1)

A **maybe cell** is a value, a flag and a **tag** saying what it holds: `M_NONE`, `M_U64`, `M_I64`, `M_F64` or `M_PTR`.

```c
#include "stdc--.h"
#include "maybe.hmm"

num_arena()
maybe_slot(a)
maybe_slot(b)
maybe_slot(s)

export main;

main() {
    load_u64(a, 2);
    load_u64(b, 3);
    safe_add_m(s, a, b);
    if (has_val(s)) {
        moutf("sum = %llu\n", raw_val(s));
    }
    mexit(0);
}
```

| Group | Names |
| --- | --- |
| Declare | `maybe_slot` `maybe_seed` |
| Store | `load_u64` `load_i64` `load_f64` `load_f64_bits` `load_ptr` `nuke_val` `maybe_poison` |
| Inspect | `has_val` `tag_is` `probe_tag` `raw_val` `raw_ival` `raw_fval` |
| Math | `safe_add_m` `safe_sub_m` `isafe_add_m` `isafe_sub_m` |
| Compare | `same_breed` (writes 1 or 0) |

* Mixing tags gives `ERR_TYPE` and an empty result.
* The cells and the scratch space are globals, so they are **not thread-safe**.
* Not supported yet: multiply and divide wrappers, saturating wrappers, and math on `M_F64` or `M_PTR`.
