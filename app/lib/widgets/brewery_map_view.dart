import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../i18n/i18n.dart';
import '../local.dart';
import '../theme.dart';

/// 양조장 지도. 웹의 components/BreweryMap.tsx 와 같은 일을 합니다.
/// 핀은 모두 그리고, 고른 술이 바뀌면(focused 가 바뀌면) 그 술을 빚는 곳으로 지도를 옮깁니다.
class BreweryMapView extends StatefulWidget {
  const BreweryMapView({super.key, required this.pins});

  final List<BreweryPin> pins;

  @override
  State<BreweryMapView> createState() => _BreweryMapViewState();
}

class _BreweryMapViewState extends State<BreweryMapView> {
  final _map = MapController();

  /// 어느 핀이 focused 인지를 글자로. 화면이 다시 그려질 때마다 지도가 날아가지 않도록 이것으로 비교합니다.
  static String _focusKey(List<BreweryPin> pins) =>
      pins.map((p) => p.focused ? p.id : '').join('|');

  @override
  void didUpdateWidget(BreweryMapView old) {
    super.didUpdateWidget(old);
    if (_focusKey(old.pins) != _focusKey(widget.pins)) _moveToFocused();
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _moveToFocused() {
    final focused = widget.pins.where((p) => p.focused).toList();
    if (focused.length == 1) {
      _map.move(LatLng(focused.single.lat, focused.single.lng), 12);
    } else if (focused.length > 1) {
      _map.fitCamera(_fit(focused));
    }
  }

  CameraFit _fit(List<BreweryPin> pins) => CameraFit.bounds(
    bounds: LatLngBounds.fromPoints([
      for (final p in pins) LatLng(p.lat, p.lng),
    ]),
    padding: const EdgeInsets.all(36),
    maxZoom: 12,
  );

  @override
  Widget build(BuildContext context) {
    final pins = widget.pins;
    if (pins.isEmpty) {
      return Center(
        child: Text(
          context.t('local.mapEmpty'),
          style: const TextStyle(color: AppColors.muted),
        ),
      );
    }
    final focused = pins.where((p) => p.focused).toList();
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: FlutterMap(
        mapController: _map,
        options: MapOptions(
          initialCenter: const LatLng(33.38, 126.55),
          initialZoom: 8.5,
          initialCameraFit: focused.length > 1 ? _fit(focused) : null,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.goldmagnet.jeju_hanbakwi',
          ),
          MarkerLayer(
            markers: [
              for (final pin in pins)
                Marker(
                  point: LatLng(pin.lat, pin.lng),
                  width: 44,
                  height: 48,
                  child: Tooltip(
                    message: context.t('local.pinTooltip', params: {'name': pin.name}),
                    child: Icon(
                      Icons.location_pin,
                      // 고른 술과 상관없는 양조장은 흐리게
                      color: pin.focused
                          ? AppColors.primary
                          : AppColors.primary.withValues(alpha: 0.35),
                      size: 40,
                      semanticLabel: context.t('local.pinLabel', params: {'name': pin.name}),
                    ),
                  ),
                ),
            ],
          ),
          // 좁은 화면에서도 넘치지 않도록 접히는 출처 표시(SpotMapView 와 같음)
          RichAttributionWidget(
            popupBackgroundColor: AppColors.surface.withValues(alpha: 0.9),
            attributions: const [TextSourceAttribution('OpenStreetMap contributors')],
          ),
        ],
      ),
    );
  }
}
