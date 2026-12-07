import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../auth/chat_auth.dart';
import '../controllers/trips_controller.dart';
import '../i18n/i18n.dart';
import '../models/plan.dart';
import '../theme.dart';
import '../trips.dart';
import '../widgets/itinerary_view.dart';
import '../widgets/state_views.dart';
import 'spot_detail_screen.dart';

/// 저장한 일정 모아 보기(웹의 /trips). 로그인해야 볼 수 있고, 제목을 누르면 펼쳐집니다.
class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TripsScreen()));

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  late final TripsController _trips;
  late final ChatAuth _auth;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final scope = AppScope.of(context);
    _trips = TripsController(api: scope.api);
    _auth = scope.auth..addListener(_sync);
    _sync();
  }

  void _sync() => _trips.loadFor(_auth.accessToken);

  @override
  void dispose() {
    _auth.removeListener(_sync);
    _trips.dispose();
    super.dispose();
  }

  Future<void> _confirmRemove(SavedTrip trip) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(context.t('trips.confirmRemove', params: {'title': trip.title})),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(context.t('trips.cancel'))),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(context.t('trips.remove'))),
        ],
      ),
    );
    if (ok == true) await _trips.remove(trip.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('trips.title'))),
      body: ListenableBuilder(
        listenable: Listenable.merge([_auth, _trips]),
        builder: (context, _) {
          if (_auth.accessToken == null) return _loginNeeded(context);
          if (_trips.loading && _trips.trips.isEmpty) return const LoadingView();
          if (_trips.listError != null) {
            return ErrorView(message: context.tx(_trips.listError!), onRetry: _trips.reload);
          }
          if (_trips.trips.isEmpty) {
            return EmptyView(message: context.t('trips.empty'), hint: context.t('trips.emptyHint'));
          }
          return CenteredBody(
            maxWidth: 760,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_trips.notice != null) _message(context.tx(_trips.notice!), AppColors.secondary),
                if (_trips.error != null) _message(context.tx(_trips.error!), AppColors.primaryDark),
                for (final trip in _trips.trips) _tripCard(trip),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _message(String text, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(text, style: TextStyle(color: color)),
  );

  Widget _tripCard(SavedTrip trip) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    clipBehavior: Clip.antiAlias,
    child: ExpansionTile(
      shape: const Border(),
      title: Text(
        trip.title,
        style: const TextStyle(fontWeight: FontWeight.w700),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        context.t('trips.summary', params: {'days': trip.itinerary.length, 'places': tripPlaceCount(trip.itinerary)}),
        style: const TextStyle(color: AppColors.muted),
      ),
      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      children: [
        for (final day in trip.itinerary) ...[
          ItineraryDayCard(
            day: day,
            onOpenSpot: (spotId, spot) => SpotDetailScreen.open(context, spotId: spotId, initial: spot),
          ),
          const SizedBox(height: 8),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _trips.busy ? null : () => _confirmRemove(trip),
            icon: const Icon(Icons.delete_outline),
            label: Text(context.t('trips.remove')),
          ),
        ),
      ],
    ),
  );

  Widget _loginNeeded(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(context.t('trips.loginNeeded'), style: const TextStyle(color: AppColors.muted)),
        TextButton(
          onPressed: () {
            Navigator.of(context).popUntil((route) => route.isFirst);
            AppScope.of(context).shell.goTab(ShellController.chatTab);
          },
          child: Text(context.t('trips.goLogin')),
        ),
      ],
    ),
  );
}
