# native/astronomy

- `astronomy.c`, `astronomy.h`, `LICENSE`: Astronomy Engine **v2.1.19** by Don Cross,
  MIT licence, unmodified copies of
  `https://github.com/cosinekitty/astronomy/tree/v2.1.19/source/c`.
- `sn_astro.c`: Star Note's flat C interface (plain doubles/ints only).

Compiled by `hook/build.dart` for every target; bound in
`lib/core/astro/sn_astro_bindings.dart`. When changing `sn_astro.c`, bump
`sn_version()` and `AstroEngine.expectedNativeVersion` together.
