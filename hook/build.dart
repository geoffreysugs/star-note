import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

/// Compiles Astronomy Engine (native/astronomy) into a shared library for
/// whichever target is being built: Windows, Android ABIs, or the host when
/// running `flutter test`. Dart binds to it in
/// lib/core/astro/sn_astro_bindings.dart.
void main(List<String> args) async {
  await build(args, (BuildInput input, BuildOutputBuilder output) async {
    if (!input.config.buildCodeAssets) {
      return;
    }
    final bool msvc = input.config.code.targetOS == OS.windows;
    // CBuilder (not CLibrary) so release builds get a shared library without
    // needing a link hook; the whole engine is used, so tree-shaking via a
    // linker would gain little.
    await CBuilder.library(
      name: 'sn_astro',
      assetName: 'core/astro/sn_astro_bindings.dart',
      sources: <String>[
        'native/astronomy/astronomy.c',
        'native/astronomy/sn_astro.c',
      ],
      includes: <String>['native/astronomy'],
      // astronomy.c is a large, well-tested third-party file; keep its
      // warnings out of our build logs.
      flags: msvc ? <String>['/W1'] : <String>['-w'],
      libraries: msvc ? const <String>[] : <String>['m'],
      linkModePreference: LinkModePreference.dynamic,
    ).run(input: input, output: output);
  });
}
