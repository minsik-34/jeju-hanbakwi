import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../auth/chat_auth.dart';
import '../controllers/reviews_controller.dart';
import '../i18n/i18n.dart';
import '../models/review.dart';
import '../review_rules.dart';
import '../theme.dart';

/// 관광지 상세 맨 아래 "여행자 후기": 평균 별점 · 목록 · 더 보기 · 쓰기 폼.
/// 불러오는 중 · 없음 · 오류 상태를 모두 보여 줍니다(웹의 components/Reviews.tsx).
class ReviewsSection extends StatefulWidget {
  const ReviewsSection({super.key, required this.spotId});
  final int spotId;

  @override
  State<ReviewsSection> createState() => _ReviewsSectionState();
}

class _ReviewsSectionState extends State<ReviewsSection> {
  late final ReviewsController _reviews;
  late final ChatAuth _auth;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final scope = AppScope.of(context);
    _reviews = ReviewsController(api: scope.api, spotId: widget.spotId)..load();
    // 로그인 · 로그아웃은 주제 상담 화면에서 하므로, 바뀔 때마다 내 후기를 그 사람 것으로 맞춥니다.
    _auth = scope.auth..addListener(_syncMine);
    _syncMine();
  }

  void _syncMine() => _reviews.loadFor(_auth.accessToken);

  @override
  void dispose() {
    _auth.removeListener(_syncMine);
    _reviews.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _reviews,
      builder: (context, _) {
        final r = _reviews;
        final avg = averageText(r.average);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(height: 32),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Text(context.t('reviews.title'), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                if (!r.loading && r.error == null)
                  Text(context.t('reviews.count', params: {'n': r.total}), style: const TextStyle(color: AppColors.muted)),
                if (avg != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star_border, size: 16, color: AppColors.primary),
                      const SizedBox(width: 2),
                      Text(
                        context.t('reviews.average', params: {'avg': avg}),
                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_auth.configured && !r.signedIn) _loginNotice(context),
            if (r.signedIn && !r.mineLoading)
              // 저장하면 내 후기가 바뀌므로 key 로 폼을 새로 그려 입력칸을 서버 값에 맞춥니다.
              _ReviewForm(
                key: ValueKey(r.mine == null ? 'new' : '${r.mine!.id}:${r.mine!.rating}:${r.mine!.body}'),
                reviews: r,
              ),
            const SizedBox(height: 12),
            _list(context, r),
          ],
        );
      },
    );
  }

  Widget _loginNotice(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(AppRadius.card)),
      child: Row(
        children: [
          Expanded(child: Text(context.t('reviews.loginNeeded'))),
          TextButton(
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
              AppScope.of(context).shell.goTab(ShellController.chatTab);
            },
            child: Text(context.t('reviews.goLogin')),
          ),
        ],
      ),
    );
  }

  Widget _list(BuildContext context, ReviewsController r) {
    if (r.loading) {
      return const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: CircularProgressIndicator()));
    }
    if (r.error != null) {
      return Column(
        children: [
          Text(context.tx(r.error!), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          FilledButton(onPressed: r.load, child: Text(context.t('common.retry'))),
        ],
      );
    }
    if (r.items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            Text(context.t('reviews.empty'), style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(context.t('reviews.emptyHint'), style: const TextStyle(color: AppColors.muted)),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in r.items) _ReviewTile(item),
        if (r.moreError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(context.tx(r.moreError!), style: const TextStyle(color: AppColors.primary)),
          ),
        if (r.hasMore)
          Center(
            child: OutlinedButton(
              onPressed: r.loadingMore ? null : r.loadMore,
              child: Text(r.loadingMore ? context.t('explore.loadingMore') : context.t('reviews.more')),
            ),
          ),
      ],
    );
  }
}

String _stars(int rating) => '★' * rating + '☆' * (5 - rating);

class _ReviewTile extends StatelessWidget {
  const _ReviewTile(this.review);
  final Review review;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: [
              Semantics(
                label: context.t('reviews.star', params: {'n': review.rating}),
                child: ExcludeSemantics(child: Text(_stars(review.rating), style: const TextStyle(color: AppColors.primary))),
              ),
              Text(review.author, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(review.date, style: const TextStyle(color: AppColors.muted)),
            ],
          ),
          const SizedBox(height: 6),
          Text(review.body),
        ],
      ),
    );
  }
}

class _ReviewForm extends StatefulWidget {
  const _ReviewForm({super.key, required this.reviews});
  final ReviewsController reviews;

  @override
  State<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<_ReviewForm> {
  late int _rating = widget.reviews.mine?.rating ?? 0;
  late final TextEditingController _body = TextEditingController(text: widget.reviews.mine?.body ?? '');
  ReviewProblem? _problem;

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final found = reviewProblem(_rating, _body.text);
    setState(() => _problem = found);
    if (found != null) return;
    await widget.reviews.save(_rating, _body.text);
  }

  String _problemText(BuildContext context, ReviewProblem p) => context.t(switch (p) {
    ReviewProblem.noRating => 'reviews.noRating',
    ReviewProblem.noBody => 'reviews.noBody',
    ReviewProblem.tooLong => 'reviews.tooLong',
  });

  @override
  Widget build(BuildContext context) {
    final r = widget.reviews;
    final mine = r.mine;
    return ListenableBuilder(
      listenable: r,
      builder: (context, _) {
        final error = _problem != null ? _problemText(context, _problem!) : r.saveError;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.t(mine == null ? 'reviews.formNew' : 'reviews.formEdit'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              if (mine?.hidden == true)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(context.t('reviews.hiddenNote'), style: const TextStyle(color: AppColors.muted)),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var n = 1; n <= 5; n++)
                    IconButton(
                      tooltip: context.t('reviews.star', params: {'n': n}),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() => _rating = n),
                      icon: Icon(n <= _rating ? Icons.star : Icons.star_border, color: AppColors.primary),
                    ),
                ],
              ),
              TextField(
                controller: _body,
                maxLines: 3,
                maxLength: kReviewMax + 50,
                decoration: InputDecoration(hintText: context.t('reviews.bodyHint'), counterText: ''),
                onChanged: (_) => setState(() {}),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: Text('${_body.text.trim().length}/$kReviewMax', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ),
              if (error != null) Text(context.tx(error), style: const TextStyle(color: AppColors.primary)),
              const SizedBox(height: 8),
              Row(
                children: [
                  FilledButton(
                    onPressed: r.saving ? null : _submit,
                    child: Text(context.t(r.saving ? 'reviews.saving' : (mine == null ? 'reviews.save' : 'reviews.update'))),
                  ),
                  if (mine != null) ...[
                    const SizedBox(width: 8),
                    OutlinedButton(onPressed: r.saving ? null : r.remove, child: Text(context.t('reviews.remove'))),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
