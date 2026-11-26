# julieta-v2

A fast implementation of monkey language written in Lua

## Original

```text
hyperfine -w 3 --metrics time_wall_clock:ms,instructions,memory_peak_resident  'lua benchmarks.lua'
Benchmark 1: lua benchmarks.lua (10 runs)
                   mean     ±       σ          min     …     max
  Wall Time     78722.4 ms  ±  1490.3 ms   76432.2 ms  … 81100.0 ms
  Instructions   1955.9 B   ±     9.3 B     1941.5 B   …  1971.1 B
  Memory            2.4 MiB ±     0.0 MiB      2.3 MiB …     2.4 MiB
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
