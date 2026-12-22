# OPTIMISING ASCII DEMOS

**TL;DR:** ported a spinning-cube demo to echelon & this inspired me to write a bouncing-logo & scroller **retro-demo**, then worked on a few optimisations. results --> **51.6x faster to /dev/null & 16.6x faster to stdout**. the most significant gain was replacing the interpreted nested copy loop with my `copy_bytes` operator (22.9x with this single change).

---

## PLANNING

a while back I saw [Servet Gulnaroglu's spinning 3D cube](https://github.com/tarantino07/cube.c/blob/master/cube.c) & decided to port the C code to echelon & test it. I'm still working out how the trig functions work & haven't fully understood all of the code just yet. some things I did understand & follow were the steps involved in calculating the frame, clearing the display buffer with ' ' (space chars), writing frame data to the buffer & then displaying whole buffer (1 char at a time) to the screen.

that gave me an idea, a **retro-style** demo with a bouncing ascii-logo & scrolling text at the top & bottom. I made a **29x75** banner using an online ascii generator & a **40x140** screen buffer (row[0], col[0] = top left). copying the cube's steps, each frame is:

1. fill the screen buffer with spaces, put `\n` at col 140 on each row
2. copy the **29x75** logo into the buffer at indexes `[x, y]`
3. move the cursor home & write the whole buffer to stdout (use `write` syscall)
4. update `[x, y]` & **flip** the direction when **any** logo edge **hits a border**.
5. repeat step 1..4

for step 4, the logo starts top left & both `x` & `y` are incremented +1 each frame. when the logo hits the **bottom**, the row direction flips --> to -1 & keeps going until it hits the **top**, then flips back --> to +1. same for columns, hit the **right** --> flip to -1, hit the **left** --> flip back to +1. keep repeating this until the progam ends.

this worked, but the screen updated way too fast. adding a **sleep** (this controls the movement speed) fixed that & it looked pretty smooth.

after the logo was copied I needed a bottom scroller moving right to left. every 2-3 frames one more char gets written & the string appears to slide left. at the top I wanted a second message typing out left to right, one char at a time, that then stays fixed. I wanted a cursor flashing every 4-5 frames for this top message.

both messages are copied into the buffer **after** the logo, so they always sit on top & never get hidden.

---

## OPTIMISING THE CODE

**details of all these tests:** the same machine (Intel i3-4130T 2.90GHz, 8GB), only one terminal open, average of 3 runs & sleep command is removed. each test is 10,000 frames to stdout & again to `/dev/null` because the terminal is the bottleneck (see the time -v data later on).

I started with everything as variables (local/global), **all times are in seconds**:

| output | 10,000 frames (secs) |
|---|---|
| stdout | 44.56 |
| /dev/null | 39.21 |

the logo is mostly spaces & the screen buffer is **already** full of spaces (reset at the start of each frame). copying spaces over spaces is pointless - so I added a check to only copy non-space chars:

| output | 10,000 frames (secs) | Vs previous |
|---|---|---|
| stdout | 39.31 | 11.8% less |
| /dev/null | 34.68 | 11.6% less |

then I switched the **main copy loop** from local variables to **stack pointers**. here I saw a nice improvement:

| output | 10,000 frames (secs) | Vs previous |
|---|---|---|
| stdout | 21.59 | 45.1% less |
| /dev/null | 19.01 | 45.2% less |


I did the same for the **two scroller loops**. a slight improvement:

| output | 10,000 frames (secs) | Vs previous |
|---|---|---|
| stdout | 19.70 | 8.8% less |
| /dev/null | 17.37 | 8.6% less |

then I remembered `copy_bytes` an operator that copies `n` bytes from source --> dest. so instead of looping over the logo row by row in script, I'd just call `copy_bytes` once per row.
this one change blew everything else out the water!! compare **CPU%** on stdout & /dev/null 

time -v to stdout:

```
Command being timed: "./echelon -f bouncing_banner_opt.ech"
User time (seconds): 1.02
System time (seconds): 0.55
Percent of CPU this job got: 58%
Elapsed (wall clock) time (h:mm:ss or m:ss): 0:02.69
Maximum resident set size (kbytes): 1776
Minor (reclaiming a frame) page faults: 108
Voluntary context switches: 193
Involuntary context switches: 275
Exit status: 0
```

time -v to /dev/null:

```
Command being timed: "./echelon -f bouncing_banner_opt.ech"
User time (seconds): 0.76
System time (seconds): 0.00
Percent of CPU this job got: 99%
Elapsed (wall clock) time (h:mm:ss or m:ss): 0:00.76
Maximum resident set size (kbytes): 1864
Minor (reclaiming a frame) page faults: 109
Voluntary context switches: 1
Involuntary context switches: 7
Exit status: 0
```

| output | 10,000 frames (secs) | Vs previous |
|---|---|---|
| stdout | 2.69 | **7.3x faster** |
| /dev/null | 0.76 | **22.9x faster** |

---

## SUMMARY

| test type | /dev/null (secs) | Vs prev | stdout (secs) | Vs prev |
|---|---|---|---|---|
| all variables | 39.21 | | 44.56 | |
| skip space chars | 34.68 | 11.6% less | 39.31 | 11.8% less |
| stack pointers (copy loop) | 19.01 | 45.2% less | 21.59 | 45.1% less |
| stack pointers (scrollers) | 17.37 | 8.6% less | 19.70 | 8.8% less |
| `copy_bytes` per row | 0.76 | **22.9x faster** | 2.69 | **7.3x faster** |
| **overall** | | **51.6x faster** | | **16.6x faster** |


this was a nice experiment that turned into an interesting optimisation exercise. although **copy_bytes** will copy all chars (including spaces ' '), the operator handling this operation is extremely fast (compared to the loop). most of the work was being carried out in the script's loop code & optimising this section was still significantly slower than an operator written in asm. `copy_bytes` moved the byte-copying work out of the interpreter's loop & into the assembly operator. the interpreter didn't get faster, designing & working out the best solution made all the difference. there are more changes I have thought about & these will increase the performance even more - I'll get them implemented some time soon!

---

### ASCII-DEMO RUNNING



https://github.com/user-attachments/assets/94a36d90-315a-4742-b842-937f54edb256

