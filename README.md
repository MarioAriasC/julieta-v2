# Julieta V2

Fast [Lua](https://www.lua.org/) implementation of the [Monkey Language](https://monkeylang.org/)

Julieta V2 is the next generation of the original [Julieta](https://github.com/MarioAriasC/julieta)

Julieta V2 is a complete rewrite, keeping the logic but making it faster:

Julieta V2 is 32.9% faster than the original Julieta (Running on a MacBook Pro M5, Lua 5.5.0)

```text
hyperfine -w 3 --metrics time_wall_clock:ms,instructions,memory_peak_resident  'lua benchmarks.lua' 'lua benchmarkV2.lua'
Benchmark 1: lua benchmarks.lua (10 runs)
                   mean     ±       σ          min     …     max
  Wall Time     78173.9 ms  ±  1261.3 ms   76436.2 ms  … 80463.3 ms
  Instructions   1957.7 B   ±    12.5 B     1938.2 B   …  1978.6 B
  Memory            2.5 MiB ±     0.0 MiB      2.5 MiB …     2.5 MiB

Benchmark 2: lua benchmarkV2.lua (10 runs)
                   mean     ±       σ          min     …     max
  Wall Time     52479.0 ms  ±   315.6 ms   52118.4 ms  … 53130.5 ms           -32.9%  (1.5x faster)
  Instructions   1315.8 B   ±     1.2 B     1314.9 B   …  1318.8 B            -32.8%  (1.5x less)
  Memory            2.6 MiB ±     0.0 MiB      2.6 MiB …     2.6 MiB           +5.5%
```

Running on LuaJIT (2.1.177489619), Julieta V2 is 28.8% faster

```text 
hyperfine -w 3 --metrics time_wall_clock:ms,instructions,memory_peak_resident  'luajit benchmarks.lua' 'luajit benchmarkV2.lua'
Benchmark 1: luajit benchmarks.lua (10 runs)
                   mean     ±       σ          min     …     max
  Wall Time     63031.1 ms  ±  1491.2 ms   60663.5 ms  … 65178.1 ms
  Instructions   1113.5 B   ±    17.3 B     1080.9 B   …  1143.1 B
  Memory            2.4 MiB ±     0.0 MiB      2.4 MiB …     2.4 MiB

Benchmark 2: luajit benchmarkV2.lua (10 runs)
                   mean     ±       σ          min     …     max
  Wall Time     44901.3 ms  ±   544.7 ms   44054.4 ms  … 45593.7 ms           -28.8%
  Instructions    675.2 B   ±     3.2 B      670.9 B   …   681.1 B            -39.4%  (1.6x less)
  Memory            2.3 MiB ±     0.0 MiB      2.3 MiB …     2.3 MiB           -3.5%
```

## Status

The book ([Writing An Interpreter In Go](https://interpreterbook.com/)) is fully implemented. Julieta V2 will not have a
compiler implementation

## Commands

Before running the tests you must install [busted](olivinelabs.com/busted/) from LuaRocks

```shell
luarocks install busted
```

| Script                               | Description                                        |
|--------------------------------------|----------------------------------------------------|
| [`./tests.sh`](tests.sh)             | Run tests                                          |
| [`lua benchmarks.lua`](benchmarks.lua) | Run the classic monkey benchmark (`fibonacci(35)`) |
| [`lua repl.lua`](repl.lua)             | Run the Julieta REPL                               |

You can run the benchmarks and repl files with either Lua or LuaJit. I didn't try any other Lua interpreters