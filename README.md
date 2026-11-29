# julieta-v2

A fast implementation of monkey language written in Lua

## Original

```text
 hyperfine -w 3 --metrics time_wall_clock:ms,instructions,memory_peak_resident  'lua benchmarks.lua' 'luajit benchmarks.lua'
Benchmark 1: lua benchmarks.lua (10 runs)
                   mean     ±       σ          min     …     max
  Wall Time     79479.9 ms  ±  1120.1 ms   78047.5 ms  … 81903.5 ms
  Instructions   1952.5 B   ±    12.6 B     1935.4 B   …  1972.9 B
  Memory            2.3 MiB ±     0.0 MiB      2.3 MiB …     2.4 MiB

Benchmark 2: luajit benchmarks.lua (10 runs)
                   mean     ±       σ          min     …     max
  Wall Time     62706.7 ms  ±  1856.2 ms   61039.9 ms  … 65808.7 ms           -21.1%
  Instructions   1114.3 B   ±    23.3 B     1079.8 B   …  1148.7 B            -42.9%  (1.8x less)
  Memory            2.4 MiB ±     0.0 MiB      2.4 MiB …     2.4 MiB           +1.1%

```

## Sans OOP, inline all functions

```text
hyperfine -w 3 --metrics time_wall_clock:ms,instructions,memory_peak_resident  'lua benchmarks.lua'
Benchmark 1: lua benchmarks.lua (10 runs)
                   mean     ±       σ          min     …     max
  Wall Time     55719.4 ms  ±   689.3 ms   54616.3 ms  … 56978.7 ms
  Instructions   1460.6 B   ±     7.8 B     1450.3 B   …  1474.1 B
  Memory            2.5 MiB ±     0.0 MiB      2.4 MiB …     2.5 MiB
```

## Inline constants

```text
hyperfine -w 3 --metrics time_wall_clock:ms,instructions,memory_peak_resident  'lua benchmarks.lua'
Benchmark 1: lua benchmarks.lua (10 runs)
                   mean     ±       σ          min     …     max
  Wall Time     52648.6 ms  ±   631.0 ms   51984.4 ms  … 54353.3 ms
  Instructions   1320.9 B   ±     1.1 B     1320.2 B   …  1323.1 B
  Memory            2.5 MiB ±     0.0 MiB      2.5 MiB …     2.5 MiB
```

## Global all the things

```text
hyperfine -w 3 --metrics time_wall_clock:ms,instructions,memory_peak_resident  'lua benchmarks.lua' 'luajit benchmarks.lua'
Benchmark 1: lua benchmarks.lua (10 runs)
                   mean     ±       σ          min     …     max
  Wall Time     55216.5 ms  ±   510.8 ms   54295.2 ms  … 55873.7 ms
  Instructions   1411.4 B   ±     3.6 B     1405.0 B   …  1417.5 B
  Memory            2.5 MiB ±     0.0 MiB      2.5 MiB …     2.6 MiB

Benchmark 2: luajit benchmarks.lua (10 runs)
                   mean     ±       σ          min     …     max
  Wall Time     47671.3 ms  ±   591.9 ms   46599.4 ms  … 48884.6 ms           -13.7%
  Instructions    707.9 B   ±     3.8 B      705.0 B   …   718.2 B            -49.8%  (2.0x less)
  Memory            2.2 MiB ±     0.0 MiB      2.2 MiB …     2.2 MiB          -11.9%
```

## Inline constants in the hotpath only

```text
hyperfine -w 3 --metrics time_wall_clock:ms,instructions,memory_peak_resident  'lua benchmarks.lua' 'luajit benchmarks.lua'
Benchmark 1: lua benchmarks.lua (10 runs)
                   mean     ±       σ          min     …     max
  Wall Time     52783.4 ms  ±   269.2 ms   52466.1 ms  … 53236.0 ms
  Instructions   1320.7 B   ±     0.4 B     1320.1 B   …  1321.2 B
  Memory            2.5 MiB ±     0.0 MiB      2.5 MiB …     2.5 MiB

Benchmark 2: luajit benchmarks.lua (10 runs)
                   mean     ±       σ          min     …     max
  Wall Time     45673.3 ms  ±   354.0 ms   44929.4 ms  … 46157.3 ms           -13.5%
  Instructions    677.0 B   ±     3.1 B      672.7 B   …   683.9 B            -48.7%  (2.0x less)
  Memory            2.2 MiB ±     0.0 MiB      2.2 MiB …     2.2 MiB          -10.7%
```

## Inline functions in the hotpath

```text
hyperfine -w 3 --metrics time_wall_clock:ms,instructions,memory_peak_resident  'lua benchmarks.lua' 'luajit benchmarks.lua'
Benchmark 1: lua benchmarks.lua (10 runs)
                   mean     ±       σ          min     …     max
  Wall Time     52698.9 ms  ±   191.8 ms   52361.0 ms  … 53111.4 ms
  Instructions   1320.0 B   ±     0.6 B     1319.3 B   …  1321.3 B
  Memory            2.6 MiB ±     0.0 MiB      2.5 MiB …     2.6 MiB

Benchmark 2: luajit benchmarks.lua (10 runs)
                   mean     ±       σ          min     …     max
  Wall Time     45042.9 ms  ±   395.6 ms   44619.3 ms  … 46048.7 ms           -14.5%
  Instructions    677.0 B   ±     3.4 B      673.0 B   …   683.3 B            -48.7%  (1.9x less)
  Memory            2.3 MiB ±     0.0 MiB      2.3 MiB …     2.3 MiB          -11.3%
```
