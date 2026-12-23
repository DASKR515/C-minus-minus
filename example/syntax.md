# Cmm Syntax Reference (from `GHC/Cmm/Parser.y`)

Everything listed here is defined by the grammar and tables in `Parser.y`. Names such as `W_`, `I64`, `ffi` or `moutf` are **macros from headers**, not part of the parser.

> This follows one version of `Parser.y`. An older or newer GHC may differ in a few entries.

## Keywords

`if` `else` `goto` `switch` `case` `default` `jump` `call` `return` `returns` `never` `foreign` `prim` `import` `export` `extern` `DATA` `CLOSURE` `section` `push` `reserve` `unwind` `likely` `True` `False` `relaxed` `acquire` `release` `seq_cst` `INFO_TABLE` `INFO_TABLE_RET` `INFO_TABLE_FUN` `INFO_TABLE_CONSTR` `INFO_TABLE_SELECTOR`

## Types

`bits8` `bits16` `bits32` `bits64` `float32` `float64` `vec128` `vec256` `vec512` `gcptr`

## Literals

```c
42                      // integer, native word size
0xffffffffffffffff      // hex
4.0                     // float: needs the decimal point
1::bits32               // literal with a type
2.5::float32
"text"                  // string
```

## Top level

A file holds procedures, data sections, declarations and `CLOSURE` entries.

```c
name { ... }                        // low-level procedure (no argument list)
name (W_ a, float64 b) { ... }      // high-level procedure
name return (W_ a) { ... }          // NativeReturn convention
name (W_ a);                        // no body

CLOSURE(label, info_label, lit1, lit2);
```

## Data sections

```c
section "data" { label: bits64 5; }
```

Section names: `"text"` `"data"` `"rodata"` `"relrodata"` `"bss"`.

**One label per section.** After the label you may write:

| Form | Meaning |
| --- | --- |
| `bits64 5;` | Initialized value |
| `bits64;` | Uninitialized value |
| `bits8[] "Hi\0";` | String |
| `bits8[64];` | 64 bytes |
| `bits32[10];` | Array of a type other than `bits8` |
| `CLOSURE(name, lits)` | Static closure |

## Declarations

```c
W_ a, b, c;          // local variables
export main;         // accepted, but the parser ignores it
import puts, CLOSURE table;
```

| `import` form | Meaning |
| --- | --- |
| `name` | Function in the same library |
| `DATA name` / `CLOSURE name` | Data in the same library |
| `extern name` | Function from another library |
| `extern DATA name` | Data from another library |
| `"pkg" name` / `"pkg" DATA name` | From the package with that unit id |

So in `import "C" name;` the string is read as a **package id**, not a calling convention.

## Statements

```c
;                                    // empty
label:                               // label
goto label;
x = expr;                            // assign
bits64[p] = expr;                    // store
x = bits64[p];                       // load
call f(a, b);                        // Haskell-convention call
(W_ x, W_ y) = call f(a);            // results are declared here
return (a, b);
jump f [R1, R2];                     // raw tail call, live registers
jump f [];
jump f (a, b);                       // tail call with arguments
jump f (info, field) (a, b);         // with a stack frame
push (info, field) { ... }
reserve 4 = p { ... }                // 4 words of stack, address in p
unwind Sp = expr, Hp = return;       // "return" means unknown
```

`jump` can also take a register set instead of `[...]`: `GP_ARG_REGS`, `SCALAR_ARG_REGS`, `V16_ARG_REGS`, `V32_ARG_REGS`, `V64_ARG_REGS`.

## Conditions

```c
if (a == b) { ... } else { ... }
if (a > 0 && !(b > 0)) goto done;
if (a == 0) (likely: False) { ... }
```

* `&&`, `||` and `!` work only inside conditions.
* There is no `else if`. Write `else { if (...) { ... } }`.

## switch

```c
switch [0..7] (x) {          // the range is optional
    case 0, 1: { ... }
    case 2: goto other;
    default: { ... }
}
```

There is no fall-through, and `default` comes last.

## C calls (`foreign`)

```c
foreign "C" puts(msg "ptr");
(r) = foreign "C" abs(x "signed");
("ptr" p) = foreign "C" malloc(64);
foreign "C" exit(0) never returns;
(r) = foreign "C" read(fd, p "ptr", n) "safe";
```

| Part | Allowed values |
| --- | --- |
| Convention | `"C"`, `"stdcall"` |
| Hints | `"ptr"`, `"signed"` |
| Safety | `"safe"`, `"unsafe"` (default), `"interruptible"` |

## Operators

From lowest to highest precedence:

| Operators | Note |
| --- | --- |
| `\|\|` | Conditions only |
| `&&` | Conditions only |
| `!` | Conditions only |
| `>=` `>` `<=` `<` `!=` `==` | **Unsigned** comparisons |
| `\|` | OR |
| `^` | XOR |
| `&` | AND |
| `>>` `<<` | `>>` is a **logical** (unsigned) shift |
| `-` `+` | Integer |
| `/` `*` `%` | `/` and `%` are **unsigned** |
| `~` | NOT |

Unary `-` is signed negation. For signed or float operations use the `%` primitives. A primitive can also be written infix between simple operands: ``a `lt` b``.

## Expression primitives: `%name(...)`

```c
t = %fadd(a, b);
```

| Group | Names |
| --- | --- |
| Integer | `add` `sub` `mul` `neg` `mulmayoflo` |
| Signed division | `quot` `rem` |
| Unsigned division | `divu` `modu` |
| Equality | `eq` `ne` |
| Signed compare | `ge` `le` `gt` `lt` |
| Unsigned compare | `geu` `leu` `gtu` `ltu` |
| Bits | `and` `or` `xor` `com` `shl` `shrl` (logical) `shra` (arithmetic) |
| Float math | `fadd` `fsub` `fneg` `fmul` `fquot` `fmin` `fmax` |
| Fused multiply-add | `fmadd` `fmsub` `fnmadd` `fnmsub` |
| Float compare | `feq` `fne` `fge` `fle` `fgt` `flt` |
| Truncate | `lobits8` `lobits16` `lobits32` `lobits64` |
| Zero-extend | `zx16` `zx32` `zx64` |
| Sign-extend | `sx16` `sx32` `sx64` |
| Float ↔ float | `f2f32` `f2f64` |
| Float → integer | `f2i8` `f2i16` `f2i32` `f2i64` |
| Integer → float | `i2f32` `i2f64` |
| Bit casts | `w2f_bitcast` `f2w_bitcast` |

Info-table helpers (RTS internals): `%ENTRY_CODE` `%INFO_PTR` `%STD_INFO` `%FUN_INFO` `%GET_ENTRY` `%GET_STD_INFO` `%GET_FUN_INFO` `%INFO_TYPE` `%INFO_PTRS` `%INFO_NPTRS`

## Call primitives: `prim %name(...)`

```c
(r) = prim %sqrt64f(x);
prim %memcpy(dst, src, n, 1);       // last argument: constant alignment
prim %fence_seq_cst();
```

Some of these may not be supported on every backend or CPU.

| Group | Names |
| --- | --- |
| Math, 64-bit | `pow64f` `sqrt64f` `fabs64f` `sin64f` `cos64f` `tan64f` `asin64f` `acos64f` `atan64f` `sinh64f` `cosh64f` `tanh64f` `asinh64f` `acosh64f` `log64f` `log1p64f` `exp64f` `expM164f` |
| Math, 32-bit | `pow32f` `sqrt32f` `fabs32f` `sin32f` `cos32f` `tan32f` `asin32f` `acos32f` `atan32f` `sinh32f` `cosh32f` `tanh32f` `asinh32f` `acosh32f` `log32f` `log1p32f` `exp32f` `expM132f` |
| Memory | `memcpy` `memset` `memmove` `memcmp` |
| Fences | `fence_acquire` `fence_release` `fence_seq_cst` |
| Threads (RTS) | `suspendThread` `resumeThread` |
| Prefetch | `prefetch0` `prefetch1` `prefetch2` `prefetch3` |
| Byte swap | `bswap16` `bswap32` `bswap64` |

The families below exist for widths **8, 16, 32, 64** (for example `popcnt64`):

`popcnt` `pdep` `pext` `cmpxchg` `xchg` `load_relaxed` `load_acquire` `load_seqcst` `store_relaxed` `store_release` `store_seqcst` `fetch_add` `fetch_sub` `fetch_and` `fetch_nand` `fetch_or` `fetch_xor` `mul2_` `mul2u_`

## Memory access

| Syntax | Meaning |
| --- | --- |
| `x = bits64[p];` | Aligned load |
| `x = bits64^[p];` | Unaligned load |
| `x = bits64![p];` | Relaxed atomic load, usable inside expressions |
| `x = %relaxed bits64[p];` | Relaxed load |
| `x = %acquire bits64[p];` | Acquire load |
| `bits64[p] = v;` | Store |
| `%relaxed bits64[p] = v;` | Relaxed store |
| `%release bits64[p] = v;` | Release store |

The grammar also accepts `seq_cst` as an ordering.

## Statement macros

These look like calls but are built into the parser. They are meant for GHC's runtime, so they are **not useful in standalone `gmm` programs**.

| Group | Macros |
| --- | --- |
| Heap and stack checks | `HP_CHK_GEN(bytes)` `STK_CHK_GEN()` `STK_CHK_GEN_N(bytes)` `STK_CHK_NP(node)` |
| Thread state | `LOAD_THREAD_STATE()` `SAVE_THREAD_STATE()` `OPEN_NURSERY()` `CLOSE_NURSERY()` |
| Save registers | `SAVE_GP_ARG_REGS()` `SAVE_SCALAR_ARG_REGS()` `SAVE_V16_ARG_REGS()` `SAVE_V32_ARG_REGS()` `SAVE_V64_ARG_REGS()` |
| Restore registers | `RESTORE_GP_ARG_REGS()` `RESTORE_SCALAR_ARG_REGS()` `RESTORE_V16_ARG_REGS()` `RESTORE_V32_ARG_REGS()` `RESTORE_V64_ARG_REGS()` |
| Push and pop | `PUSH_SCALAR_ARG_REGS(live)` `POP_SCALAR_ARG_REGS(live)` |
| Update frames | `PUSH_UPD_FRAME(sp, e)` `PUSH_BH_UPD_FRAME(sp, e)` `UPD_BH_UPDATABLE(reg)` |
| Objects | `SET_HDR(ptr, info, ccs)` |
| Profiling and ticks | `CCS_ALLOC(words, ccs)` `ENTER_CCS_THUNK(e)` `LDV_ENTER(e)` `PROF_HEADER_CREATE(e)` `TICK_ALLOC_PRIM(hdr, goods, slop)` `TICK_ALLOC_PAP(goods, slop)` `TICK_ALLOC_UP_THK(goods, slop)` |

## Info tables (RTS internals)

```c
INFO_TABLE(name, ptrs, nptrs, type, "desc", "ty")
INFO_TABLE_FUN(name, ptrs, nptrs, type, "desc", "ty", arity, fun_type)
INFO_TABLE_CONSTR(name, ptrs, nptrs, tag, type, "desc", "ty")
INFO_TABLE_SELECTOR(name, selector, type, "desc", "ty")
INFO_TABLE_RET(name, type)
INFO_TABLE_RET(name, type, W_ info_ptr, W_ field1)
```

## Built-in names

* Constants: `SIZEOF_StgHeader`, `SIZEOF_StgInfoTable`
* Global registers include `R1`, `F1`, `D1`, `Sp`, `SpLim`, `Hp`, `HpLim`, `CCCS`, `CurrentTSO`, `CurrentNursery`
