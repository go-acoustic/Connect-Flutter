import 'package:flutter/widgets.dart';

import 'contract.dart';
import 'widgets.dart';

/// Showcase's way to Gestures.
class GesturesOpenerCard extends StatelessWidget {
  const GesturesOpenerCard({super.key});

  @override
  Widget build(BuildContext context) {
    return SampleCard(
      title: ScreenName.gestures,
      children: [
        const BodyText('Long press, double tap, swipe and pinch targets.'),
        ContractButton(
          id: SampleId.btnOpenGestures,
          title: 'Open gestures',
          primary: false,
          onTap: () => Navigator.of(context).pushNamed(ScreenName.gestures),
        ),
      ],
    );
  }
}

/// One target per gesture and a status line naming the last gesture seen,
/// with the names React Native's Gestures screen uses.
///
/// The screen does not scroll, so no scrollable competes with the swipe and
/// the pinch for a drag.
class GesturesScreen extends StatefulWidget {
  const GesturesScreen({super.key});

  @override
  State<GesturesScreen> createState() => _GesturesScreenState();
}

class _GesturesScreenState extends State<GesturesScreen> {
  static const double _swipeThreshold = 48;
  static const double _minZoom = 0.5;
  static const double _maxZoom = 4;
  static const double _pinchSlop = 8;

  String _last = 'none';
  Offset _swipeTravel = Offset.zero;
  double _zoom = 1;
  double _zoomAtStart = 1;
  final Map<int, Offset> _touches = {};
  double _startDistance = 0;

  void _saw(String gesture) => setState(() => _last = gesture);

  void _swipeEnded() {
    final dx = _swipeTravel.dx;
    final dy = _swipeTravel.dy;
    if (dx.abs() < _swipeThreshold && dy.abs() < _swipeThreshold) {
      return;
    }
    if (dx.abs() >= dy.abs()) {
      _saw(dx > 0 ? 'swipeRight' : 'swipeLeft');
    } else {
      _saw(dy > 0 ? 'swipeDown' : 'swipeUp');
    }
  }

  /// Measures the two fingers' distance itself, as React Native's target
  /// does: two fingers that start at one point, as a driver's pinch can, give
  /// Flutter's scale recognizer no span to scale from.
  void _pinched(PointerEvent event) {
    _touches[event.pointer] = event.position;
    if (_touches.length < 2) {
      _startDistance = 0;
      return;
    }
    final [first, second, ...] = _touches.values.toList();
    final distance = (first - second).distance;
    if (_startDistance == 0) {
      _startDistance = distance;
      _zoomAtStart = _zoom;
      return;
    }
    setState(
      () => _zoom = (_zoomAtStart * distance / _startDistance).clamp(
        _minZoom,
        _maxZoom,
      ),
    );
    if ((distance - _startDistance).abs() >= _pinchSlop) {
      _saw(distance > _startDistance ? 'zoomIn' : 'zoomOut');
    }
  }

  void _lifted(PointerEvent event) {
    _touches.remove(event.pointer);
    _startDistance = 0;
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: SampleColors.lightGrey,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                ScreenName.gestures,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              ContractText(
                id: SampleId.txtGesturesLast,
                text: 'Last gesture: $_last',
              ),
              const SizedBox(height: 12),
              _Target(
                id: SampleId.gestureLongPress,
                label: 'Long press me',
                detector: (child) => GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _saw('tap'),
                  onLongPress: () => _saw('longPress'),
                  child: child,
                ),
              ),
              _Target(
                id: SampleId.gestureDoubleTap,
                label: 'Double tap me',
                detector: (child) => GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onDoubleTap: () => _saw('doubleTap'),
                  child: child,
                ),
              ),
              _Target(
                id: SampleId.gestureSwipe,
                label: 'Swipe me — any direction',
                detector: (child) => GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (_) => _swipeTravel = Offset.zero,
                  onPanUpdate: (details) => _swipeTravel += details.delta,
                  onPanEnd: (_) => _swipeEnded(),
                  child: child,
                ),
              ),
              _Target(
                id: SampleId.gesturePinchZoom,
                label: 'Pinch me',
                height: 120,
                detector: (child) => Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _pinched,
                  onPointerMove: _pinched,
                  onPointerUp: _lifted,
                  onPointerCancel: _lifted,
                  child: ClipRect(
                    child: Transform.scale(scale: _zoom, child: child),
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

class _Target extends StatelessWidget {
  const _Target({
    required this.id,
    required this.label,
    required this.detector,
    this.height = 72,
  });

  final String id;
  final String label;
  final Widget Function(Widget child) detector;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        identifier: id,
        container: true,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: SampleColors.white,
            border: Border.all(color: SampleColors.periwinkle),
            borderRadius: BorderRadius.circular(8),
          ),
          child: detector(
            Center(
              child: Text(
                label,
                style: const TextStyle(
                  color: SampleColors.periwinkle,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
