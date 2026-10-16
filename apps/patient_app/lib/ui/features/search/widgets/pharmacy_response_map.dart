import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/search/widgets/pharmacy_map_controls.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_map_tiles.dart';
import 'package:yakri_patient/ui/core/map/kakao_map_availability.dart';
import 'package:yakri_patient/ui/features/search/widgets/kakao_pharmacy_map.dart';
import 'package:yakri_patient/ui/features/search/widgets/pharmacy_map_pin.dart';
import 'package:yakri_patient/ui/features/search/widgets/pharmacy_pin_group.dart';
import 'package:yakri_patient/ui/core/theme/yakri_map_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

/// Equal location pins for directly responding pharmacies; no paid ranking.
class PharmacyResponseMap extends StatefulWidget {
  const PharmacyResponseMap({
    required this.responses,
    required this.onOpenPharmacy,
    this.tileProvider,
    super.key,
  }) : pharmacies = const [],
       selectedPharmacyId = null,
       onSelectionChanged = null,
       onInteractionChanged = null;

  const PharmacyResponseMap.directory({
    required this.pharmacies,
    this.tileProvider,
    this.selectedPharmacyId,
    this.onSelectionChanged,
    this.onInteractionChanged,
    super.key,
  }) : responses = const [],
       onOpenPharmacy = null;

  final ValueChanged<bool>? onInteractionChanged;
  final List<PharmacyInquiryResponse> responses;
  final List<InquiryPharmacy> pharmacies;
  final ValueChanged<PharmacyInquiryResponse>? onOpenPharmacy;
  final TileProvider? tileProvider;
  final String? selectedPharmacyId;
  final ValueChanged<InquiryPharmacy?>? onSelectionChanged;

  @override
  State<PharmacyResponseMap> createState() => _PharmacyResponseMapState();
}

class _PharmacyResponseMapState extends State<PharmacyResponseMap> {
  final _mapController = MapController();
  final Set<int> _mapPointers = {};
  void _mapTouch(int pointer, bool down) {
    final wasActive = _mapPointers.isNotEmpty;
    if (down) {
      _mapPointers.add(pointer);
    } else {
      _mapPointers.remove(pointer);
    }
    final active = _mapPointers.isNotEmpty;
    if (wasActive != active) {
      widget.onInteractionChanged?.call(active);
      YakriMapInteractionNotification(active).dispatch(context);
    }
  }

  String? _selectedId;
  @override
  void initState() {
    super.initState();
    _selectedId = widget.selectedPharmacyId;
  }

  @override
  void didUpdateWidget(covariant PharmacyResponseMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onSelectionChanged != null) _selectedId = widget.selectedPharmacyId;
  }

  void _select(String? id) {
    setState(() => _selectedId = id);
    widget.onSelectionChanged?.call(widget.pharmacies.where((p) => p.id == id).firstOrNull);
  }

  bool _tileFailed = false;
  bool _kakaoFailed = false;
  int _retry = 0;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _openGroup(PharmacyPinGroup group, MapCamera camera) async {
    final center = camera.screenOffsetToLatLng(group.center);
    if (camera.zoom < 18) {
      _mapController.move(center, (camera.zoom + 2).clamp(3, 18).toDouble());
      return;
    }
    await _chooseGroup([for (final entry in group.entries) entry.pharmacy]);
  }

  Future<void> _chooseGroup(List<InquiryPharmacy> pharmacies, {String? title}) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                title ?? '같은 위치의 약국 ${pharmacies.length}곳',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final pharmacy in pharmacies)
              ListTile(
                title: Text(pharmacy.displayName),
                subtitle: Text(pharmacy.address),
                onTap: YakriButtonHaptics.tap(() => Navigator.of(context).pop(pharmacy.id)),
              ),
          ],
        ),
      ),
    );
    if (mounted && selected != null) _select(selected);
  }

  void _tileError() {
    if (_tileFailed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_tileFailed) setState(() => _tileFailed = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final pharmacies = [
      ...widget.pharmacies,
      for (final response in widget.responses) response.pharmacy,
    ];
    final located = pharmacies.where((p) => p.hasMapLocation).toList();
    final missing = pharmacies.where((p) => !p.hasMapLocation).toList();
    final selected = pharmacies.where((p) => p.id == _selectedId).firstOrNull;
    final selectedResponse = widget.responses
        .where((r) => r.pharmacy.id == _selectedId)
        .firstOrNull;
    final points = [for (final p in located) LatLng(p.latitude!, p.longitude!)];
    final useKakaoMap = KakaoMapAvailability.useNative(
      failed: _kakaoFailed,
      hasTileOverride: widget.tileProvider != null,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (points.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(YakriRadius.lg),
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) => _mapTouch(e.pointer, true),
              onPointerUp: (e) => _mapTouch(e.pointer, false),
              onPointerCancel: (e) => _mapTouch(e.pointer, false),
              child: SizedBox(
                key: const Key('pharmacy-map-gesture-surface'),
                height: YakriMapStyle.viewportHeight,
                child: useKakaoMap
                    ? KakaoPharmacyMap(
                        pharmacies: located,
                        selectedId: _selectedId,
                        onSelectPharmacy: YakriButtonHaptics.selection(_select)!,
                        onSelectGroup: (group) => _chooseGroup(group),
                        onUnavailable: () {
                          if (mounted) setState(() => _kakaoFailed = true);
                        },
                      )
                    : FlutterMap(
                        mapController: _mapController,
                        key: ValueKey(
                          '${located.map((r) => '${r.id}:${r.latitude}:${r.longitude}').join('|')}:$_retry',
                        ),
                        options: MapOptions(
                          initialCenter: points.first,
                          initialZoom: 15,
                          minZoom: 3,
                          maxZoom: 18,
                          initialCameraFit: points.length > 1
                              ? CameraFit.bounds(
                                  bounds: LatLngBounds.fromPoints(points),
                                  padding: const EdgeInsets.all(YakriMapStyle.fitPadding),
                                  maxZoom: 16,
                                )
                              : null,
                          interactionOptions: const InteractionOptions(
                            flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                          ),
                          onTap: (_, _) => _select(null),
                        ),
                        children: [
                          YakriMapTiles(
                            child: TileLayer(
                              urlTemplate: const String.fromEnvironment(
                                'MAP_TILE_URL',
                                defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              ),
                              userAgentPackageName: 'kr.ac.daelim.yakri.yakriPatient',
                              tileProvider: widget.tileProvider,
                              errorTileCallback: (_, _, _) => _tileError(),
                            ),
                          ),
                          Builder(
                            builder: (context) {
                              final camera = MapCamera.of(context);
                              final groups = groupPharmacyPins([
                                for (var i = 0; i < located.length; i++)
                                  (
                                    pharmacy: located[i],
                                    position: camera.latLngToScreenOffset(points[i]),
                                  ),
                              ]);
                              return MarkerLayer(
                                markers: [
                                  for (final group in groups)
                                    Marker(
                                      point: camera.screenOffsetToLatLng(group.center),
                                      width: YakriMapStyle.pinHitSize,
                                      height: YakriMapStyle.pinHitSize,
                                      alignment: Alignment.center,
                                      child: PharmacyMapPin(
                                        key: ValueKey(
                                          group.entries.length == 1
                                              ? 'pharmacy-pin-${group.entries.first.pharmacy.id}'
                                              : 'pharmacy-cluster-${group.entries.map((entry) => entry.pharmacy.id).join('-')}',
                                        ),
                                        label: group.entries.length == 1
                                            ? '${group.entries.first.pharmacy.displayName}, 약국 위치'
                                            : '약국 ${group.entries.length}곳, 확대해서 확인',
                                        count: group.entries.length,
                                        selected: group.entries.any(
                                          (entry) => entry.pharmacy.id == _selectedId,
                                        ),
                                        onTap: () {
                                          if (group.entries.length > 1) {
                                            _openGroup(group, camera);
                                          } else {
                                            _select(group.entries.first.pharmacy.id);
                                          }
                                        },
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                          Align(
                            alignment: Alignment.topRight,
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: PharmacyMapControls(
                                onZoomIn: () => _mapController.move(
                                  _mapController.camera.center,
                                  (_mapController.camera.zoom + 1).clamp(3, 18).toDouble(),
                                ),
                                onZoomOut: () => _mapController.move(
                                  _mapController.camera.center,
                                  (_mapController.camera.zoom - 1).clamp(3, 18).toDouble(),
                                ),
                                onReset: () => points.length > 1
                                    ? _mapController.fitCamera(
                                        CameraFit.bounds(
                                          bounds: LatLngBounds.fromPoints(points),
                                          padding: const EdgeInsets.all(YakriMapStyle.fitPadding),
                                          maxZoom: 16,
                                        ),
                                      )
                                    : _mapController.move(points.first, 15),
                              ),
                            ),
                          ),
                          Align(
                            alignment: Alignment.bottomRight,
                            child: ColoredBox(
                              color: context.palette.surface,
                              child: TextButton(
                                onPressed: YakriButtonHaptics.tap(
                                  () => launchUrl(
                                    Uri.parse('https://www.openstreetmap.org/copyright'),
                                  ),
                                ),
                                child: const Text(
                                  '© OpenStreetMap contributors',
                                  style: TextStyle(fontSize: 10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          )
        else
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text('표시할 약국 위치 정보가 없어요. 반경을 넓히거나 위치를 다시 설정해 주세요.'),
          ),
        if (_tileFailed) ...[
          const SizedBox(height: 8),
          Text(
            '지도 배경을 불러오지 못했어요. 연결을 확인한 뒤 다시 시도해 주세요.',
            style: TextStyle(color: context.palette.textSecondary),
          ),
          TextButton(
            onPressed: YakriButtonHaptics.tap(
              () => setState(() {
                _tileFailed = false;
                _retry++;
              }),
            ),
            child: const Text('지도 다시 불러오기'),
          ),
        ],
        if (_kakaoFailed) ...[
          const SizedBox(height: 8),
          Text(
            '카카오 지도를 불러오지 못해 기본 지도를 표시하고 있어요.',
            style: TextStyle(color: context.palette.textSecondary),
          ),
          TextButton(
            onPressed: YakriButtonHaptics.tap(() => setState(() => _kakaoFailed = false)),
            child: const Text('카카오 지도 다시 불러오기'),
          ),
        ],
        if (points.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            '숫자는 모여 있는 약국 수예요. 눌러 확대하고 작은 약국 표시로 정보를 확인하세요. 위치는 오차가 있을 수 있어요.',
            style: TextStyle(color: context.palette.textSecondary),
          ),
          if (useKakaoMap)
            TextButton.icon(
              onPressed: YakriButtonHaptics.tap(
                () => _chooseGroup(located, title: '지도에 표시된 약국 ${located.length}곳'),
              ),
              icon: const Icon(Icons.list_alt_outlined),
              label: const Text('약국 목록으로 선택'),
            ),
        ],
        if (missing.isNotEmpty) ...[
          const SizedBox(height: 12),
          PopupMenuButton<String>(
            tooltip: '위치 정보 없는 약국 확인',
            onOpened: YakriButtonHaptics.activate,
            enableFeedback: false,
            onSelected: YakriButtonHaptics.selection(_select),
            itemBuilder: (_) => [
              for (final response in missing)
                PopupMenuItem(
                  value: response.id,
                  child: Text(response.displayName),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text('위치 정보 없는 약국 ${missing.length}곳 확인'),
            ),
          ),
        ],
        if (selected != null) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('✓ 선택한 약국'),
                  const SizedBox(height: 8),
                  Text(
                    selected.displayName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(selected.address),
                  const SizedBox(height: 6),
                  if (selectedResponse != null) ...[
                    Text(
                      selectedResponse.isExpiredAt(DateTime.now())
                          ? '응답 만료 · 재확인 필요'
                          : _statusLabel(selectedResponse.status),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '약국 직접 응답 · ${_time(selectedResponse.respondedAt)} 응답 · ${_time(selectedResponse.expiresAt)}까지 유효',
                      style: TextStyle(color: context.palette.textSecondary),
                    ),
                    TextButton(
                      onPressed: YakriButtonHaptics.tap(
                        () => widget.onOpenPharmacy?.call(selectedResponse),
                      ),
                      child: const Text('약국 상세 보기'),
                    ),
                  ] else ...[
                    Text(
                      '공공데이터 약국 위치 · 영업 여부와 약품 보유 여부는 전화로 확인해 주세요.',
                      style: TextStyle(color: context.palette.textSecondary),
                    ),
                    if (selected.phoneNumber?.isNotEmpty == true)
                      TextButton.icon(
                        onPressed: YakriButtonHaptics.tap(
                          () => launchUrl(Uri(scheme: 'tel', path: selected.phoneNumber)),
                        ),
                        icon: const Icon(Icons.phone_outlined),
                        label: const Text('전화로 확인하기'),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

String _time(DateTime value) {
  final local = value.toLocal();
  return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String _statusLabel(PharmacyInquiryResponseStatus status) => switch (status) {
  PharmacyInquiryResponseStatus.allAvailable => '문의 약품 모두 확인됨',
  PharmacyInquiryResponseStatus.partial => '문의 약품 일부 확인됨',
  PharmacyInquiryResponseStatus.consultationPossible => '약사 상담 가능',
  PharmacyInquiryResponseStatus.unavailable => '현재 확인되지 않음',
  PharmacyInquiryResponseStatus.checking => '추가 확인 필요',
};
