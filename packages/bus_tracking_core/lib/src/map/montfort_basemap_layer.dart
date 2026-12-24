import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';

import 'montfort_basemap_style.dart';

/// NomadMingle-style street basemap layer with vector tiles and automatic
/// OpenStreetMap raster fallback while loading or offline.
class MontfortBasemapLayer extends StatefulWidget {
  const MontfortBasemapLayer({
    super.key,
    this.userAgentPackageName = 'com.montfortnagpur.bus_tracker',
    this.onTileError,
  });

  final String userAgentPackageName;
  final VoidCallback? onTileError;

  @override
  State<MontfortBasemapLayer> createState() => _MontfortBasemapLayerState();
}

class _MontfortBasemapLayerState extends State<MontfortBasemapLayer> {
  Future<MontfortBasemapStyle?>? _style;
  bool? _dark;
  Timer? _retry;
  int _attempts = 0;

  @override
  void dispose() {
    _retry?.cancel();
    super.dispose();
  }

  void _load(bool dark) {
    _retry?.cancel();
    final f = MontfortBasemapStyle.load(dark: dark);
    _style = f;
    f.then((style) {
      if (!mounted || style != null || _style != f) return;
      if (_attempts++ >= 4) return;
      _retry = Timer(Duration(seconds: 4 * _attempts), () {
        if (mounted) setState(() => _load(dark));
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (_dark != dark) {
      _dark = dark;
      _attempts = 0;
      _load(dark);
    }
    return FutureBuilder<MontfortBasemapStyle?>(
      key: ValueKey(dark),
      future: _style,
      builder: (context, snap) {
        final style = snap.data;
        if (style == null) {
          return TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: widget.userAgentPackageName,
            maxNativeZoom: 19,
            errorTileCallback: widget.onTileError == null
                ? null
                : (_, _, _) => widget.onTileError!(),
          );
        }
        return VectorTileLayer(
          theme: style.theme,
          tileProviders: style.providers,
          sprites: style.sprites,
          layerMode: VectorTileLayerMode.vector,
          maximumZoom: 20,
          showTileDebugInfo: false,
        );
      },
    );
  }
}
