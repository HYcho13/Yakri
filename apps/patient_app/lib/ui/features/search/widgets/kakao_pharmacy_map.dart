import 'package:yakri_patient/ui/features/search/widgets/pharmacy_map_controls.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart' as kakao;
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/ui/core/theme/yakri_map_style.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/features/search/widgets/pharmacy_pin_group.dart';

/// Native Kakao basemap. Pharmacy eligibility and response data stay outside the map.
class KakaoPharmacyMap extends StatefulWidget {
  const KakaoPharmacyMap({
    required this.pharmacies,
    required this.selectedId,
    required this.onSelectPharmacy,
    required this.onSelectGroup,
    required this.onUnavailable,
    super.key,
  });

  final List<InquiryPharmacy> pharmacies;
  final String? selectedId;
  final ValueChanged<String> onSelectPharmacy;
  final ValueChanged<List<InquiryPharmacy>> onSelectGroup;
  final VoidCallback onUnavailable;

  @override
  State<KakaoPharmacyMap> createState() => _KakaoPharmacyMapState();
}

class _KakaoPharmacyMapState extends State<KakaoPharmacyMap> {
  kakao.KakaoMapController? _controller;
  final _shownPins = <kakao.Poi>[];
  final _icons = <String, kakao.KImage>{};
  final _styles = <String, kakao.PoiStyle>{};
  bool _syncing = false;
  bool _syncAgain = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_syncPins());
    });
  }

  @override
  void didUpdateWidget(covariant KakaoPharmacyMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedId != widget.selectedId ||
        !_sameLocations(oldWidget.pharmacies, widget.pharmacies)) {
      unawaited(_syncPins());
    }
  }

  @override
  void dispose() {
    _controller = null;
    super.dispose();
  }

  Future<void> _prepare(kakao.KakaoMapController controller) async {
    if (_controller != controller) {
      _shownPins.clear();
      _styles.clear();
    }
    _controller = controller;
    try {
      await controller.setGesture(kakao.GestureType.zoom, true);
      await controller.setGesture(kakao.GestureType.twoFingerSingleTap, true);
      await controller.setGesture(kakao.GestureType.pan, true);
      final points = [
        for (final pharmacy in widget.pharmacies)
          kakao.LatLng(pharmacy.latitude!, pharmacy.longitude!),
      ];
      if (points.length > 1) {
        await controller.moveCamera(
          kakao.CameraUpdate.fitMapPoints(
            points,
            padding: YakriMapStyle.fitPadding.toInt(),
            zoomLevel: 16,
          ),
        );
      } else {
        await controller.moveCamera(
          kakao.CameraUpdate.newCenterPosition(points.first, zoomLevel: 15),
        );
      }
      await _syncPins();
    } catch (_) {
      if (mounted) widget.onUnavailable();
    }
  }

  Future<void> _syncPins() async {
    if (_controller == null || !mounted) return;
    if (_syncing) {
      _syncAgain = true;
      return;
    }
    _syncing = true;
    try {
      do {
        _syncAgain = false;
        await _drawPins();
      } while (_syncAgain && mounted);
    } catch (_) {
      if (mounted) widget.onUnavailable();
    } finally {
      _syncing = false;
    }
  }

  Future<void> _drawPins() async {
    final controller = _controller;
    if (controller == null || !mounted) return;
    final layer = controller.labelLayer;
    for (final pin in _shownPins) {
      await layer.removePoi(pin);
    }
    _shownPins.clear();

    final projected = <ProjectedPharmacy>[];
    for (final pharmacy in widget.pharmacies) {
      final position = await controller.toScreenPoint(
        kakao.LatLng(pharmacy.latitude!, pharmacy.longitude!),
      );
      if (position != null) {
        projected.add((
          pharmacy: pharmacy,
          position: Offset(position.x.toDouble(), position.y.toDouble()),
        ));
      }
    }
    final groups = groupPharmacyPins(projected);
    for (var index = 0; index < groups.length; index++) {
      if (!mounted || _controller != controller) return;
      final group = groups[index];
      final selected = group.entries.any((entry) => entry.pharmacy.id == widget.selectedId);
      final count = group.entries.length;
      final styleKey = '$count:$selected:${Theme.of(context).brightness}';
      final style = _styles[styleKey] ??= kakao.PoiStyle(icon: await _pinIcon(count, selected));
      final latitude =
          group.entries.map((entry) => entry.pharmacy.latitude!).reduce((a, b) => a + b) / count;
      final longitude =
          group.entries.map((entry) => entry.pharmacy.longitude!).reduce((a, b) => a + b) / count;
      final pin = await layer.addPoi(
        kakao.LatLng(latitude, longitude),
        id: 'yakri-pharmacy-$index',
        style: style,
        onClick: () => unawaited(_openGroup(group, controller)),
      );
      _shownPins.add(pin);
    }
  }

  Future<kakao.KImage> _pinIcon(int count, bool selected) async {
    final key = '$count:$selected:${Theme.of(context).brightness}';
    final cached = _icons[key];
    if (cached != null) return cached;
    final palette = context.palette;
    final icon = await kakao.KImage.fromWidget(
      Center(
        child: Container(
          width: count > 1 ? YakriMapStyle.clusterDiameter : YakriMapStyle.pinDiameter,
          height: count > 1 ? YakriMapStyle.clusterDiameter : YakriMapStyle.pinDiameter,
          decoration: BoxDecoration(
            color: palette.accent,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
          ),
          child: Center(
            child: count > 1
                ? Text(
                    '$count',
                    style: TextStyle(
                      color: palette.canvas,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                : Icon(
                    selected ? Icons.check_rounded : Icons.add_rounded,
                    color: palette.canvas,
                    size: YakriMapStyle.pinIconSize,
                  ),
          ),
        ),
      ),
      const Size(YakriMapStyle.pinHitSize, YakriMapStyle.pinHitSize),
      context: context,
    );
    _icons[key] = icon;
    return icon;
  }

  Future<void> _openGroup(PharmacyPinGroup group, kakao.KakaoMapController controller) async {
    if (group.entries.length == 1) {
      widget.onSelectPharmacy(group.entries.first.pharmacy.id);
      return;
    }
    final camera = await controller.getCameraPosition();
    if (camera.zoomLevel < 18) {
      final latitude =
          group.entries.map((entry) => entry.pharmacy.latitude!).reduce((a, b) => a + b) /
          group.entries.length;
      final longitude =
          group.entries.map((entry) => entry.pharmacy.longitude!).reduce((a, b) => a + b) /
          group.entries.length;
      await controller.moveCamera(
        kakao.CameraUpdate.newCenterPosition(
          kakao.LatLng(latitude, longitude),
          zoomLevel: (camera.zoomLevel + 2).clamp(3, 18),
        ),
        animation: const kakao.CameraAnimation(260),
      );
      return;
    }
    widget.onSelectGroup([for (final entry in group.entries) entry.pharmacy]);
  }

  Future<void> _zoom(int delta) async {
    final controller = _controller;
    if (controller == null) return;
    try {
      final camera = await controller.getCameraPosition();
      if (!mounted || _controller != controller) return;
      await controller.moveCamera(
        kakao.CameraUpdate.newCenterPosition(
          camera.position,
          zoomLevel: (camera.zoomLevel + delta).clamp(3, 18),
        ),
        animation: const kakao.CameraAnimation(240),
      );
    } catch (_) {
      if (mounted) widget.onUnavailable();
    }
  }

  @override
  Widget build(BuildContext context) {
    final first = widget.pharmacies.first;
    return Stack(
      fit: StackFit.expand,
      children: [
        kakao.KakaoMap(
          forceGesture: true,
          option: kakao.KakaoMapOption(
            position: kakao.LatLng(first.latitude!, first.longitude!),
            zoomLevel: 15,
            mapType: kakao.MapType.normal,
          ),
          onMapReady: (controller) => unawaited(_prepare(controller)),
          onCameraMoveEnd: (_, _) => unawaited(_syncPins()),
          onMapError: (_) => widget.onUnavailable(),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: PharmacyMapControls(
            onZoomIn: () => unawaited(_zoom(1)),
            onZoomOut: () => unawaited(_zoom(-1)),
            onReset: () {
              final controller = _controller;
              if (controller != null) unawaited(_prepare(controller));
            },
          ),
        ),
      ],
    );
  }
}

bool _sameLocations(List<InquiryPharmacy> left, List<InquiryPharmacy> right) {
  if (left.length != right.length) return false;
  for (var i = 0; i < left.length; i++) {
    if (left[i].id != right[i].id ||
        left[i].latitude != right[i].latitude ||
        left[i].longitude != right[i].longitude) {
      return false;
    }
  }
  return true;
}
