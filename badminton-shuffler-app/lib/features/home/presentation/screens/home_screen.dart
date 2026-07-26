import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app.dart';
import '../../../court/presentation/pages/courts_page.dart';
import '../../../player/presentation/pages/players_page.dart';
import '../../../tournament/presentation/pages/tournaments_page.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/utils/error_utils.dart';
import '../../../../shared/widgets/animations.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_retry_widget.dart';
import '../../data/models/session_model.dart';
import '../pages/match_page.dart';
import '../pages/sessions_page.dart';
import '../providers/session_provider.dart';
import '../widgets/active_session_card.dart';
import '../widgets/session_card.dart';

/// Home — the launchpad. Redesigned "Light Premium": a bold header, a glowing
/// hero card for the live session (one-tap resume), quick actions with real
/// depth, and clean recent-session rows.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(sessionProvider);
    // Rebuild the whole screen when the brand palette changes so the header,
    // hero cards and tiles recolour instantly (they read AppColors directly).
    ref.watch(paletteProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: sessions.maybeWhen(
        data: (data) => _NewSessionFab(onDone: () => ref.invalidate(sessionProvider)),
        orElse: () => null,
      ),
      body: sessions.when(
        loading: () => const _HomeSkeleton(),
        error: (e, _) => ErrorRetryWidget(
          message: friendlyErrorMessage(e),
          onRetry: () => ref.invalidate(sessionProvider),
        ),
        data: (data) {
          final live = data.where((s) => s.status.toUpperCase() == 'ACTIVE').toList();
          final recent = data.where((s) => s.status.toUpperCase() != 'ACTIVE').toList();

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(sessionProvider),
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _Header(greeting: _greeting(), total: data.length, live: live.length),
                // Subtle flowing accent line under the header.
                FlowingAccentLine(color: AppColors.primary),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Hero: every live session gets its own resume card ─
                      if (live.isNotEmpty) ...[
                        const _SectionTitle('Live now'),
                        const SizedBox(height: 12),
                        ...staggeredColumn([
                          for (final s in live)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _LiveHeroCard(session: s),
                            ),
                        ]),
                        const SizedBox(height: 16),
                      ],

                      // ── Quick actions ──────────────────────────────────
                      const _SectionTitle('Quick actions'),
                      const SizedBox(height: 12),
                      ...staggeredColumn([
                        Row(
                          children: [
                            _ActionTile(
                              icon: Icons.groups_rounded,
                              label: 'Players',
                              tint: const Color(0xFF7C3AED),
                              onTap: () => Navigator.push(context,
                                  AppPageRoute(builder: (_) => const PlayersPage())),
                            ),
                            const SizedBox(width: 12),
                            _ActionTile(
                              icon: Icons.stadium_rounded,
                              label: 'Courts',
                              tint: const Color(0xFF059669),
                              onTap: () => Navigator.push(context,
                                  AppPageRoute(builder: (_) => const CourtsPage())),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _ActionTile(
                              icon: Icons.event_rounded,
                              label: 'Sessions',
                              tint: AppColors.primary,
                              onTap: () => Navigator.push(context,
                                  AppPageRoute(builder: (_) => const SessionsPage())),
                            ),
                            const SizedBox(width: 12),
                            _ActionTile(
                              icon: Icons.emoji_events_rounded,
                              label: 'Tournaments',
                              tint: const Color(0xFFD97706),
                              onTap: () => Navigator.push(context,
                                  AppPageRoute(builder: (_) => const TournamentsPage())),
                            ),
                          ],
                        ),
                      ]),

                      const SizedBox(height: 28),

                      // ── Recent sessions ────────────────────────────────
                      _SectionTitle(
                        'Recent sessions',
                        trailing: recent.isEmpty
                            ? null
                            : GestureDetector(
                                onTap: () => Navigator.push(context,
                                    AppPageRoute(builder: (_) => const SessionsPage())),
                                child: Text(
                                  'See all',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(height: 12),
                      if (data.isEmpty)
                        const EmptyState(
                          icon: Icons.sports_tennis,
                          title: 'No sessions yet',
                          subtitle: 'Tap “New session” to get your first game rolling',
                        )
                      else if (recent.isEmpty)
                        const _AllLiveHint()
                      else
                        ...staggeredColumn(
                          [for (final s in recent.take(6)) SessionCard(session: s)],
                          initialDelay: AppMotion.stagger,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Bold gradient header with greeting + at-a-glance counts.
class _Header extends StatelessWidget {
  final String greeting;
  final int total;
  final int live;

  const _Header({required this.greeting, required this.total, required this.live});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 64, 24, 30),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryDark, AppColors.primary, AppColors.primaryLight],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.sports_tennis, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Text(
                greeting,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              const Spacer(),
              const _PaletteButton(),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'MatchOrbit',
            style: TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _stat('$total', total == 1 ? 'session' : 'sessions'),
              const SizedBox(width: 20),
              _stat('$live', 'live now', dot: live > 0),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(String value, String label, {bool dot = false}) {
    return Row(
      children: [
        if (dot) ...[
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: AppColors.liveGreen,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
        ],
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Colors.white.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }
}

/// A one-tap colour-theme switcher living in the Home header. Each tap jumps to
/// a random *different* palette and recolours the whole app instantly.
class _PaletteButton extends ConsumerWidget {
  const _PaletteButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(paletteProvider);

    void shuffle() {
      if (kPalettes.length < 2) return;
      final rng = Random();
      int next;
      do {
        next = rng.nextInt(kPalettes.length);
      } while (next == current);
      ref.read(paletteProvider.notifier).state = next;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(milliseconds: 900),
            behavior: SnackBarBehavior.floating,
            width: 180,
            content: Text('${kPalettes[next].name} theme'),
          ),
        );
    }

    // Two-swatch preview of the current palette inside a frosted circle.
    return Material(
      color: Colors.white.withValues(alpha: 0.18),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: shuffle,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: kPalettes[current].primary,
                          borderRadius: const BorderRadius.horizontal(
                            left: Radius.circular(11),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: kPalettes[current].light,
                          borderRadius: const BorderRadius.horizontal(
                            right: Radius.circular(11),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Subtle ring so it reads as a button.
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The glowing hero card for the active session — the fastest way back to play.
class _LiveHeroCard extends StatelessWidget {
  final SessionModel session;

  const _LiveHeroCard({required this.session});

  @override
  Widget build(BuildContext context) {
    return AnimatedTapScale(
      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
      onTap: () => _resume(context),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
          ),
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          boxShadow: [AppTheme.shadowLg],
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const _LivePulse(),
                  const SizedBox(width: 8),
                  const Text(
                    'LIVE NOW',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: AppColors.liveGreen,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    session.isFcfs ? 'FCFS' : 'Round robin',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                session.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Round ${session.currentRound} · ${session.totalCourts} courts · '
                '${session.isSingles ? 'Singles' : 'Doubles'}',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryLight],
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    boxShadow: [AppTheme.glow(AppColors.primary)],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.play_arrow_rounded, color: Colors.white),
                        SizedBox(width: 6),
                        Text(
                          'Resume match',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _resume(BuildContext context) {
    Navigator.push(
      context,
      AppPageRoute(builder: (_) => MatchPage(session: session)),
    );
  }
}

class _LivePulse extends StatefulWidget {
  const _LivePulse();

  @override
  State<_LivePulse> createState() => _LivePulseState();
}

class _LivePulseState extends State<_LivePulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        return Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: AppColors.liveGreen,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.liveGreen.withValues(alpha: 0.5 + 0.5 * _c.value),
                blurRadius: 4 + 8 * _c.value,
                spreadRadius: 1 * _c.value,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A premium quick-action tile with a soft coloured icon chip and depth.
class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color tint;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.tint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AnimatedTapScale(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(color: AppColors.gray200),
            boxShadow: [AppTheme.shadowSm],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: tint, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.gray800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;

  const _SectionTitle(this.text, {this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          text,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.gray800,
            letterSpacing: -0.2,
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _AllLiveHint extends StatelessWidget {
  const _AllLiveHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary50,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppColors.primary100),
      ),
      child: Text(
        'All your sessions are live right now 🎉',
        style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Extended FAB for creating a new session.
class _NewSessionFab extends StatelessWidget {
  final VoidCallback onDone;

  const _NewSessionFab({required this.onDone});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      icon: const Icon(Icons.add_rounded),
      label: const Text(
        'New session',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      onPressed: () async {
        await Navigator.push(
          context,
          AppPageRoute(builder: (_) => const AddSessionPage()),
        );
        onDone();
      },
    );
  }
}

/// Shimmer skeleton shown while the home data loads — a hero block, a couple of
/// action tiles and session rows, so the layout doesn't "pop" on arrival.
class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 80, 20, 20),
      children: [
        SkeletonBox(
          height: 150,
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: SkeletonBox(
                height: 76,
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SkeletonBox(
                height: 76,
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const SkeletonBox(width: 160, height: 20),
        const SizedBox(height: 14),
        for (int i = 0; i < 3; i++) ...[
          SkeletonBox(
            height: 70,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
