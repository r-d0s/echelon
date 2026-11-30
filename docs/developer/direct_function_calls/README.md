# Implementing Direct Function Call 

this interpreter's `call_func` resolves a function name by scanning the function table with `strcmp` on every call. I needed to remove & replace this implementation for performance gains.

---

## my function table is a LIFO stack

earlier I looked at [the limitations](../design_decisions.md) of calculating the function call indexes before runtime. functions are pushed onto a stack in order, the **first defined function ends up at the bottom**. the scan compares from top down with `strcmp`, so a function defined first is the **worst-case** look-up! 

in the parallel-fib script, `fib` is defined first. every call scans the entire stack before it gets a match. that's the worst case for a recursive algorithm, the function table layout makes `fib` the final entry during the init stage. clearly on call-heavy programs (recursive fib, parallel fib using forks) these linear scans affect the performance. 

rather than do this, I wanted to replace function names with an index, so that the `call target` is known `statically`. using a single operator to make the function calls was difficult because some stack operators would interfere with this. e.g: `foo` could be the **name of a function**, or it could be a **string to display**. 

so I decided to use a different approach & split the call function into two separate operators. 

`call_func` will resolve the function name **before runtime** & `call_func_dyn` will resolve it **during runtime**.

---

## details of how it works

here is how it works with the following code:

```
func: foo
    "inside foo.." puts
    return
    
func: bar
    foo call_func
    "inside bar.." puts
    return    

_start:
    foo call_func
    bar call_func
    
    :foo puts   ; <-- same name as function prefixed with ':', so strip out the ':'
    :bar puts   ; <-- same name as function prefixed with ':', so strip out the ':'   
    
```

---

the **code array** contains these strings tokens & is set up like this:

```
    [0] --> "func:"
    [1] --> "foo"
    [2] --> "inside foo.."
    [3] --> "puts"
    [4] --> "return"
    [5] --> "func:"
    [6] --> "bar"
    [7] --> "foo"
    [8] --> "call_func"
    [9] --> "inside bar.."
   [10] --> "puts"
   [11] --> "return"
   [12] --> "_start:"
   [13] --> "foo"
   [14] --> "call_func"
   [15] --> "bar"
   [16] --> "call_func"
   [17] --> ":foo"
   [18] --> "puts"
   [19] --> ":bar"
   [20] --> "puts"
   [21] --> NULL
```
    
before the program begins (during init stage), we **replace** the function name with its `index` in the **code array**. we do this by finding all tokens after token: `func:`, then updating any matching string with the index. we also need to find the same token name prefixed with a ':'. these tokens are not function calls, they're just strings & need to be treated as strings. so these tokens need to have the prefixed ':' stripped out.
    
```
    [0] --> "func:"
    [1] --> "foo"
    [2] --> "inside foo.."
    [3] --> "puts"
    [4] --> "return"
    [5] --> "func:"
    [6] --> "bar"
    [7] --> 0x01       ; <-- UPDATED - send function call to index 0x01 "foo"
    [8] --> "call_func"
    [9] --> "inside bar.."
   [10] --> "puts"
   [11] --> "return"
   [12] --> "_start:"
   [13] --> 0x01       ; <-- UPDATED - send function call to index 0x01 "foo"
   [14] --> "call_func"
   [15] --> 0x06       ; <-- UPDATED - send function call to index 0x06 "bar"
   [16] --> "call_func"
   [17] --> "foo"      ; <-- UPDATED - prefix ':' removed
   [18] --> "puts"
   [19] --> "bar"      ; <-- UPDATED - prefix ':' removed
   [20] --> "puts"
   [21] --> NULL
``` 
    
--- 

## test details & info

I tested 3 versions of the code using my Intel i5-7500 3.40GHz 8GB: 

 - `previous version`: the original linear `strcmp` name look-up on every call 
 - `merged function version`: refactored the dispatch, using 2 functions sharing 95% of the look-up code 
 - `separate function version`: wrote 2 separate functions using their own look-up code (no code was shared) 

 
because the code for `call_func` & `call_func_dyn` is almost identical, I decided to make 2 versions to test. the `merged function version` has refactored the code like this & is 95% identical to the `separate function version`:

```
call_function_dynamic:
    mov     r10, 0x01
    jmp     call_function_main

call_function:
    xor     r10, r10

call_function_main:
    ---
    ---
    test    r10, r10            ; which version is calling? handle this..
    jz      .direct_index_function    
    .dynamic_call_function:     ; call the function by doing linear strcmp on function table
    ---
    ---
    jmp .looping    
    .direct_index_function:     ; call the function by using the index value
    ---
    ---
    .looping:                   ; main function loop for processing
```

looking at the merged function version code, the `call_func` has these extra instructions when compared to the separate function version:

```
xor     r10, r10
test    r10, r10
jz      .direct_index_function    
```

so any **differences in timing results** between them are mainly because of these instructions.
    
---

## the stress test: 100 dummy no-op functions

I added 100 dummy/empty functions to this script: [parallel_fibonacci.ech](../../../benchmarks/parallel_fibonacci/parallel_fibonacci.ech) found in this [directory](../../../benchmarks/parallel_fibonacci/), so that it would slow down the previous version:

```
func: fib

    dup
    2 int < break_if          ; base case: fib(0/1) returns 1

    dup -- fib call_func
    swap -- -- fib call_func  +
    return

func: fib_dummy_0 return      ; empty/dummy functions..
func: fib_dummy_1 return
func: fib_dummy_2 return
....
func: fib_dummy_98 return
func: fib_dummy_99 return
    
```
 
this test runs a **parallel fib** by forking. with **8 forks = 128 child procs**, each **child proc doing fib(1..36)**, times in seconds:

| version | no dummy funcs | +100 dummy funcs | effect of 100 dummy funcs |
|---|---|---|---|
| previous (linear `strcmp`) | 213.00 | 2212.51 | took **10.4x** as long |
| separate (direct index)    | 153.40 | 153.60  | same (+0.1%) |

- **no dummy funcs:** separate takes **28% less time** than previous (213.00 -> 153.40, **1.39x** faster)
- **100 dummy funcs:** separate is **14.4x faster** than previous (2212.51 -> 153.60, **93% less time**)
- even **with** 100 dummy funcs, separate (153.60) still beats previous **without** them (213.00)

the CPU% was between **398-399%** in every test
 
---

## more parallel fib results

times are shown in seconds

| num forks | fib range | child procs | previous | mergd | separate | merge vs prev | sep vs prev |
|---|---|---|---|---|---|---|---|
| 7 | (1..38) | 64 | 276.75 | 212.02 | 208.93 | -23.4% | **-24.5%** |
| 12 | (1..32) | 2048 | 493.42 | 375.58 | 371.61 | -23.9% | **-24.7%** |
| 12 | (1..34) | 2048 | 1290.57 | 984.31 | 969.87 | -23.7% | **-24.9%** |
| 13 | (1..20) | 4096 | 3.70 | 2.99 | 2.93 | -19.2% | **-20.8%** |
| 13 | (1..24) | 4096 | 21.64 | 16.70 | 16.37 | -22.8% | **-24.4%** |
| 13 | (1..28) | 4096 | 143.98 | 110.27 | 108.91 | -23.4% | **-24.4%** |
| 13 | (1..32) | 4096 | 987.15 | 751.10 | 743.19 | -23.9% | **-24.7%** |


the **separate version** takes about **24% less time** than the **previous version**.
    
---

## single thread recursive fib (99% CPU)

using this file: [recursive_fibonacci_38.ech](../../../benchmarks/recursive_fibonacci/recursive_fibonacci_38.ech) in this [directory](../../../benchmarks/recursive_fibonacci/)


| fib(n) | previous | merged | separate | merged vs prev | sep vs prev |
|---|---|---|---|---|---|
| 38 | 5.23 | 4.79 | 4.68 | -8.4% | **-10.5%** |
| 39 | 8.47 | 7.76 | 7.56 | -8.4% | **-10.7%** |
| 40 | 13.67 | 12.65 | 12.23 | -7.5% | **-10.5%** |
| 41 | 22.16 | 20.30 | 19.83 | -8.4% | **-10.5%** |
| 42 | 35.78 | 32.78 | 32.17 | -8.4% | **-10.1%** |

the **separate version** takes about **10.5% less time** than the **previous version**.

---

## 10-dummy functions added to fib(42)

adding 10 dummy/empty functions to recursive fib(42), times shown are in seconds.

| code version | fib(42) | fib(42) +10 dummy funcs | difference |
|---|---|---|---|
| previous | 35.78 | 65.87 | **+84%** |
| merged | 32.78 | 32.85 | **+0.2%** |
| separate | 32.17 | 32.35 | **+0.6%** |

10 dummy functions had no effect on the merged & separate version, but nearly doubled the previous versions time.

---

## unbalanced 100 node fib tree 

using this file: [fibonacci_unbalanced_bin_tree.ech](../../../benchmarks/fibonacci_unbalanced_bin_tree/fibonacci_unbalanced_bin_tree.ech) in this [directory](../../../benchmarks/fibonacci_unbalanced_bin_tree/)

100-node unbalanced tree: each node runs `recursive fib(35)` when being displayed. this is a more realistic test, because we have some other small functions that are called: `get_new_node`, `insert_node`, `disp_tree` & `dump_node` all going through `call_func`, not just a single recursive `fib`

| code version | time in seconds |
|---|---|
| previous | 175.30 |
| merged | 114.40 (**-34.7%**) |
| separate | 113.35 (**-35.3%**) |

**35% less time** than the previous version is a huge improvement!!

---

## unbalanced fib tree + 10 dummy functions

same test as before, but here we've added 10 dummy functions to the code. time in seconds

| code version | no dummy funcs | +10 dummy funcs | difference |
|---|---|---|---|
| previous | 175.30 | 336.12 | **+92%** |
| merged | 114.40 | 114.07 | **-0.3%** |
| separate | 113.35 | 112.03 | **-1.2%** |


as I expected the `previous version` takes almost **2x as long**. the `merged version` & `separate versions` are not affected.

---

## conclusion

replacing runtime strcmp with pre-resolved index made call-heavy programs take approx **24% less time** in parallel fib & approx **35% less time** in the unbalanced-fib-tree test. 

**merged version vs separate version**: the `separate version` is slightly faster, between **1-3%**. so it's worth using, even though the code for both functions is almost identical.

I decided to push the `separate version` to the repo, where we have 2 separate functions written to handle the `call_func` & `call_func_dyn` operators.

I thought about using a hash table for `call_func_dyn`, but a hash look-up still needs a key strcmp before the call. dynamic calls are rare & will be either user input or generated at runtime, so a linear scan is probably the right choice here.

---

## testing call_func_dyn with user input

 - the user is asked to enter 2 function names & then they're called 
 - there are 2 strings which match the function names (`f1` & `f2`) but these are prefixed with a ':' so they're treated as strings & displayed 
 - the last function call uses an invalid function name & halts the program

```
func: f1
    "calling function f1" puts_p
    return

func: f2
    "calling function f2" puts_p
    return

_start:

    f1 call_func    ; function name resolved BEFORE runtime
    f2 call_func

    "enter a function to call:\t" printf fflush
    read_str dup call_func_dyn      ; resolved DURING runtime
    pop_free         

    "enter a function to call:\t" printf fflush
    read_str dup call_func_dyn      ; resolved DURING runtime
    pop_free
    
    :f1 puts_p                      ; removed prefixed ':' & displayed string "f1"
    :f2 puts_p                      ; removed prefixed ':' & displayed string "f2"

    f5 call_func_dyn                ; invalid function (f5), should show error & HALT!
    
    "end of program..."             ; never reached this point
```

valgrind report:

```
Thu Nov 26 [15:29:35]$ valgrind -s --track-origins=yes --leak-check=full ./echelon -f /tmp/test_call_func_code.ech 
==8045== Memcheck, a memory error detector
==8045== Copyright (C) 2002-2024, and GNU GPL'd, by Julian Seward et al.
==8045== Using Valgrind-3.24.0 and LibVEX; rerun with -h for copyright info
==8045== Command: ./echelon -f /tmp/test_call_func_code.ech
==8045== 
calling function f1
calling function f2
enter a function to call:	f1
calling function f1
enter a function to call:	f2
calling function f2
f1
f2
ERROR : function doesn't exist ---> [f5]
==8045== 
==8045== HEAP SUMMARY:
==8045==     in use at exit: 0 bytes in 0 blocks
==8045==   total heap usage: 325 allocs, 325 frees, 12,986 bytes allocated
==8045== 
==8045== All heap blocks were freed -- no leaks are possible
==8045== 
==8045== ERROR SUMMARY: 0 errors from 0 contexts (suppressed: 0 from 0)

```
