import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../i18n/i18n.dart';
import '../models/spot.dart';
import '../theme.dart';

class SpotMapView extends StatelessWidget {
  const SpotMapView({super.key, required this.spots, required this.onSpotTap});

  final List<Spot> spots;
  final ValueChanged<Spot> onSpotTap;

  @override
  Widget build(BuildContext context) {
    final located = spots
        .where((spot) => spot.lat != null && spot.lng != null)
        .toList();
    if (located.isEmpty) {
      return Center(
        child: Text(
          context.t('explore.mapEmpty'),
          style: const TextStyle(color: AppColors.muted),
        ),
      );
    }

    final points = located.map((spot) => LatLng(spot.lat!, spot.lng!)).toList();
    final initialCenter = points.length == 1
        ? points.single
        : const LatLng(33.38, 126.55);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: FlutterMap(
        options: MapOptions(
          initialCenter: initialCenter,
          initialZoom: points.length == 1 ? 12 : 8.5,
          initialCameraFit: points.length > 1
              ? CameraFit.bounds(
                  bounds: LatLngBounds.fromPoints(points),
                  padding: const EdgeInsets.all(36),
                  maxZoom: 12,
                )
              : null,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.goldmagnet.jeju_hanbakwi',
          ),
          MarkerLayer(
            markers: located.map((spot) {
              return Marker(
                point: LatLng(spot.lat!, spot.lng!),
                width: 44,
                height: 48,
                child: Tooltip(
                  message: spot.title,
                  child: GestureDetector(
                    onTap: () => onSpotTap(spot),
                    child: const Icon(
                      Icons.location_pin,
                      color: AppColors.primary,
                      size: 40,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          RichAttributionWidget(
            popupBackgroundColor: AppColors.surface.withValues(alpha: 0.9),
            attributions: [
              TextSourceAttribution(
                'OpenStreetMap contributors',
                onTap: () async {
                  final opened = await launchUrl(
                    Uri.parse('https://www.openstreetmap.org/copyright'),
                    mode: LaunchMode.externalApplication,
                  );
                  if (!opened && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(context.t('explore.mapSourceFail'))),
                    );
                  }
                },
                textStyle: const TextStyle(
                  color: AppColors.ink,
                  decoration: TextDecoration.underline,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
