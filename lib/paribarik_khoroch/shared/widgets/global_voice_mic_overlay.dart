import 'package:flutter/material.dart';
import '../../app/routes/app_routes.dart';

class GlobalVoiceRouteObserver extends NavigatorObserver {
  final ValueNotifier<String?> currentRoute = ValueNotifier<String?>(null);
  final ValueNotifier<bool> isPopupOpen = ValueNotifier<bool>(false);

  void _update(Route<dynamic>? route) {
    isPopupOpen.value = route is PopupRoute;
    if (route is! PopupRoute) {
      currentRoute.value = route?.settings.name;
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _update(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _update(previousRoute);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => _update(newRoute);
}

class GlobalVoiceMicOverlay extends StatefulWidget {
  final Widget child;
  final GlobalKey<NavigatorState> navigatorKey;
  final GlobalVoiceRouteObserver routeObserver;

  const GlobalVoiceMicOverlay({
    super.key,
    required this.child,
    required this.navigatorKey,
    required this.routeObserver,
  });

  @override
  State<GlobalVoiceMicOverlay> createState() => _GlobalVoiceMicOverlayState();
}

class _GlobalVoiceMicOverlayState extends State<GlobalVoiceMicOverlay> {
  bool _sheetOpen = false;

  Future<void> _openVoiceSheet() async {
    final nav = widget.navigatorKey.currentState;
    if (nav == null || _sheetOpen) return;
    setState(() => _sheetOpen = true);
    try {
      await nav.pushNamed(AppRoutes.voiceEntry);
    } finally {
      if (mounted) setState(() => _sheetOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        ValueListenableBuilder<bool>(
          valueListenable: widget.routeObserver.isPopupOpen,
          builder: (context, popupOpen, _) => ValueListenableBuilder<String?>(
            valueListenable: widget.routeObserver.currentRoute,
            builder: (context, routeName, _) {
              final isHidden = _sheetOpen ||
                  popupOpen ||
                  routeName == AppRoutes.splash ||
                  routeName == AppRoutes.home ||
                  routeName == AppRoutes.voiceEntry;
              if (isHidden) return const SizedBox.shrink();

              final pad = MediaQuery.of(context).padding;
              return Positioned(
                top: pad.top + 9,
                right: 10,
                child: GestureDetector(
                  onTap: _openVoiceSheet,
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF7043), Color(0xFFE91E63)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(color: Colors.white, width: 1.8),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.22), blurRadius: 6, offset: const Offset(0, 2)),
                        ],
                      ),
                      child: const Icon(Icons.mic, color: Colors.white, size: 20),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
