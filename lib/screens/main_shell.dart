import 'package:flutter/material.dart';

import '../data.dart';
import '../logo.dart';
import '../theme.dart';
import '../widgets.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'requests_screen.dart';
import 'search_screen.dart';
import 'shelf_screen.dart';

/// Lets any screen switch the bottom tab (e.g. Home → Requests).
class ShellController {
  ShellController._();
  static final tab = ValueNotifier<int>(0);
  static final requestsTab = ValueNotifier<int>(0);
  static final shelfTab = ValueNotifier<int>(0);

  static void reset() {
    tab.value = 0;
    requestsTab.value = 0;
    shelfTab.value = 0;
  }

  static void go(int index, {int? requests, int? shelf}) {
    if (requests != null) requestsTab.value = requests;
    if (shelf != null) shelfTab.value = shelf;
    tab.value = index;
  }
}

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  static const _pages = [
    HomeScreen(),
    SearchScreen(),
    RequestsScreen(),
    ShelfScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return ValueListenableBuilder<int>(
      valueListenable: ShellController.tab,
      builder: (context, index, _) {
        final pages = ResponsiveCenter(
          maxWidth: 820,
          child: IndexedStack(index: index, children: _pages),
        );
        if (wide) {
          // Tablets and desktops: navigation moves to a side rail.
          return Scaffold(
            body: Row(
              children: [
                _SideRail(index: index, onTap: (i) => ShellController.tab.value = i),
                Expanded(child: pages),
              ],
            ),
          );
        }
        return Scaffold(
          extendBody: true,
          body: pages,
          bottomNavigationBar: Align(
            alignment: Alignment.bottomCenter,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: _TabBar(index: index, onTap: (i) => ShellController.tab.value = i),
            ),
          ),
        );
      },
    );
  }
}

class _SideRail extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _SideRail({required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    final extended = MediaQuery.sizeOf(context).width >= 1180;
    return Container(
      width: extended ? 240 : 104,
      color: AppColors.walnut,
      child: SafeArea(
        right: false,
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) => Column(
            crossAxisAlignment: extended ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 28),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: extended ? 24 : 0),
                child: extended
                    ? const BrandMark(color: Color(0xFFF3E7D3), size: 22)
                    : const LogoMark(size: 44, light: true),
              ),
              const SizedBox(height: 36),
              for (var i = 0; i < _TabBar._items.length; i++)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: extended ? 16 : 12, vertical: 4),
                  child: Material(
                    color: i == index ? AppColors.ochre : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => onTap(i),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: extended ? 16 : 0, vertical: 12),
                        child: Flex(
                          direction: extended ? Axis.horizontal : Axis.vertical,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Badge(
                              isLabelVisible: i == 2 && state.pendingReceived > 0,
                              label: Text('${state.pendingReceived}'),
                              backgroundColor: AppColors.brick,
                              child: Icon(
                                _TabBar._items[i].$1,
                                size: 26,
                                color: i == index ? AppColors.walnut : const Color(0xFFBFAE98),
                              ),
                            ),
                            SizedBox(width: extended ? 14 : 0, height: extended ? 0 : 4),
                            if (extended)
                              Expanded(child: _label(i))
                            else
                              _label(i),
                          ],
                        ),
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

  Widget _label(int i) => Text(
        _TabBar._items[i].$2,
        style: AppText.sans(
          size: 14,
          weight: FontWeight.w600,
          color: i == index ? AppColors.walnut : const Color(0xFFD7C7B1),
        ),
      );
}

class _TabBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _TabBar({required this.index, required this.onTap});

  static const _items = [
    (Icons.home_outlined, 'Home'),
    (Icons.search_rounded, 'Search'),
    (Icons.swap_horiz_rounded, 'Requests'),
    (Icons.view_week_outlined, 'Shelf'),
    (Icons.person_outline_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.only(bottom: 12),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 18),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.walnut,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 20, offset: const Offset(0, 8)),
          ],
        ),
        child: ListenableBuilder(
          listenable: AppState.instance,
          builder: (context, _) {
            final pending = AppState.instance.pendingReceived;
            return Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(i),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 52,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: i == index ? AppColors.ochre : Colors.transparent,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  _items[i].$1,
                                  size: 26,
                                  color: i == index ? AppColors.walnut : const Color(0xFFBFAE98),
                                ),
                              ),
                              if (i == 2 && pending > 0)
                                Positioned(right: 0, top: -6, child: CountBadge(pending, size: 19)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _items[i].$2,
                            style: AppText.sans(
                              size: 13.5,
                              weight: FontWeight.w600,
                              color: i == index ? const Color(0xFFE9B868) : const Color(0xFFD7C7B1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Bottom padding so content clears the floating tab bar (phones only).
const double kTabBarClearance = 120;

double bottomClearance(BuildContext context) => isWide(context) ? 40 : kTabBarClearance;
