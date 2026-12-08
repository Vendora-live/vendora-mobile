import 'dart:io';

/// Linux is the golden source: font rasterising differs by OS, so goldens are
/// compared (and updated) only on Linux, i.e. in GitHub CI. Windows / macOS
/// runs skip them. When CI fails on a golden it uploads freshly rendered Linux
/// goldens as the `linux-goldens` artifact; copy those PNGs over the old ones.
final bool skipGoldens = !Platform.isLinux;
