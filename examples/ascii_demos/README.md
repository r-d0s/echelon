# ASCII DEMOS

here are some retro-style terminal demos for **echelon**! each one is a `.ech` script file, so you can just run it with the interpreter

---

## requirements

- terminal with at least **140 columns x 40 rows** (the demos need this screen size)
- run `echelon` from repo root: `./echelon -f examples/ascii_demos/<script_name>.ech`
- files `banner.dat` & `banner_small.dat` need to be in the script directory

---

## demos & info

### `bouncing_banner_1_large_cube.ech` - bouncing banner, moving cube & scroller

this is probably my favourite. bouncing ascii-banner, with large rotating cube on the left moving up & down (in front & behind it!). a typing message at the top & scrolling message at the bottom.

![bouncing banner & cube](bouncing_banner_1_large_cube.gif)

```bash
./echelon -f examples/ascii_demos/bouncing_banner_1_large_cube.ech
```

---

### `bouncing_logo_1_cube_moving.ech` - bouncing logo, moving cube & scroller

bouncing ascii-logo, with large rotating cube, moving across the centre of the screen - going in front & behind it! a typing message at the top & scrolling message at the bottom.

![bouncing logo & cube](bouncing_logo_1_cube_moving.gif)

```bash
./echelon -f examples/ascii_demos/bouncing_logo_1_cube_moving.ech
```

---

### `bouncing_banner_opt.ech` - bouncing banner & scroller

this is the optimised version. bouncing ascii-logo, a typing message at the top & scrolling message at the bottom. my first attempt at writing a demo, this is the one the [optimisation write-up](optimising_demo_code.md) is about.

![bouncing banner](bouncing_banner_opt.gif)

```bash
./echelon -f examples/ascii_demos/bouncing_banner_opt.ech
```

---

### `matrix_rain.ech` - matrix rain

green-ish classic matrix style rain!

![matrix rain](matrix_rain.gif)

```bash
./echelon -f examples/ascii_demos/matrix_rain.ech
```

---

### `rotate_3_cubes.ech` - 3 x spinning 3D cubes

port of Servet Gulnaroglu's rotating cube. 3 of them next to each other

![rotating cube](rotate_3_cubes.gif)

```bash
./echelon -f examples/ascii_demos/rotate_3_cubes.ech
```

---

## all demos

| file script name | what it does |
|---|---|
| `bouncing_banner_opt.ech` | bouncing banner & top/bottom scroller (optimised) |
| `bouncing_banner_1_large_cube.ech` | bouncing banner & one large rotating cube |
| `bouncing_banner_2_small_cubes.ech` | bouncing banner & two small rotating cubes |
| `bouncing_logo_1_cube_fixed.ech` | bouncing logo & fixed rotating cube |
| `bouncing_logo_1_cube_moving.ech` | bouncing logo & moving rotating cube |
| `bouncing_banner_orig_v1.ech` | original un-optimised version, 1st attempt |
| `bouncing_banner_orig_v2.ech` | original un-optimised version, 2nd attempt |
| `matrix_rain.ech` | matrix-style raining chars |
| `plasma_gen.ech` | plasma effect generator |
| `rotate_1_cube.ech` | single rotating cube |
| `rotate_3_cubes.ech` | three rotating cubes |

---

## the optimisation

- [optimising the demo code](optimising_demo_code.md) the write-up, bouncing banner went from 44.5 secs --> 2.7 secs per 10,000 frames
