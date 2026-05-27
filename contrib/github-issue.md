Title: "Illegal instruction (core dumped)" on launch on older x86-64-v1 CPUs (SSE4.1 baseline in wheels)

## Summary

On older 64-bit CPUs that predate **x86-64-v2** (no SSE4.1/SSE4.2), `field_player.py`
crashes immediately with **`Illegal instruction (core dumped)`** and no Python
traceback. This affects people running FieldStation42 as a dedicated cable box on
cheap/low-power hardware (e.g. AMD Bobcat/Jaguar thin clients, Intel Core 2 / early
Atom mini-PCs).

## Root cause

The prebuilt wheels for **numpy** and **PySide6** (which bundles **Qt6** and
**shiboken6**) are now compiled for the **x86-64-v2** microarchitecture level, which
requires SSE4.1/SSE4.2. On a v1 CPU the first such instruction (`pinsrq`, SSE4.1)
triggers SIGILL at import time — before any Python error handling can run.

Confirmation:

```
$ gdb -batch -ex run -ex 'x/i $pc' --args env/bin/python3 -c 'import numpy'
... SIGILL, Illegal instruction.  => ... pinsrq ...      # SSE4.1
```

Qt is explicit about it:

```
Incompatible processor. This Qt build requires the following features:
    sse4.1 sse4.2
```

(Reproduced on an AMD G-T48E "Bobcat": flags include `ssse3 sse4a` but not
`sse4_1`/`sse4_2`/`avx`.)

## Fix that works

Rebuilding numpy + PySide6/Qt6/shiboken6 with a v1 CPU baseline (`-march=x86-64`, or
`-march=btver1` for AMD Bobcat/Jaguar) resolves it. Qt's higher SIMD stays
runtime-dispatched, so capable CPUs are unaffected. QtWebEngine (only used by the
optional `web` channel type) can be omitted, since FieldStation42 already degrades it
gracefully.

## Proposed contribution

I've built reproducible v1 wheels (Qt 6.11.1 / PySide6 / shiboken6 + from-source
numpy, cp312/glibc 2.34+) and a Docker-based build recipe, and I'd like to help
others hit by this. I'm happy to contribute:

1. A short docs page — e.g. `docs/RUNNING_ON_OLD_CPUS.md` — with the diagnosis, the
   fix, and install steps.
2. A standalone repo with the build recipe + prebuilt wheels as a Release:
   **https://github.com/ScriptBlock/fs42-bobcat-deps**

I've also opened a separate small PR (#605) for an unrelated bug I found while
debugging this: the `web_render` import handler in `fs42/station_player.py` calls
`logging.getLogger().exception("ERROR LOADING PYSIDE", e)`, which raises a
`TypeError: not all arguments converted during string formatting` (and logs a noisy
traceback) whenever QtWebEngine isn't installed.

Would a docs page + linked wheels repo be the preferred shape for this, or would you
rather it live somewhere else (wiki, Discussions)?
