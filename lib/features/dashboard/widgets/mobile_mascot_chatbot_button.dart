import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:inapp_browser/inapp_browser.dart';
import '../../support/widgets/roakbot_dialog.dart';
import '../../../core/services/roakbot/roakbot_service.dart';

class MobileMascotChatbotButton extends StatefulWidget {
  final double bottomClearance;

  const MobileMascotChatbotButton({
    super.key,
    this.bottomClearance = 0,
  });

  @override
  State<MobileMascotChatbotButton> createState() =>
      _MobileMascotChatbotButtonState();
}

class _MobileMascotChatbotButtonState
    extends State<MobileMascotChatbotButton>
    with TickerProviderStateMixin {
  static const String _mascotImageUrl =
      'https://res.cloudinary.com/haacwr5z/image/upload/v1792669555/roakbot/mxxjezvxruhfpemry05k.png';

  // Persist position and hidden/docked state across rebuilds and tab switches
  static double? _lastX;
  static double? _lastBottom;
  static bool _lastIsDockedOnLeft = false;
  static bool _lastIsHidden = false;

  late final AnimationController _bobbingController;
  late final Animation<double> _bobbingAnimation;

  late final AnimationController _snapController;
  Animation<double>? _snapAnimation;

  late final AnimationController _animController;
  late final Animation<double> _animAnimation;

  Timer? _inactivityTimer;
  DateTime _lastPointerTime = DateTime.now();

  double? _x;
  double? _bottom;
  bool _isDragging = false;
  bool _isHidden = false;
  bool _showSpeechBubble = true;

  static const double _edgeSpacing = 12.0;

  @override
  void initState() {
    super.initState();

    _bobbingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _bobbingAnimation = Tween<double>(begin: 0.0, end: -6.0).animate(
      CurvedAnimation(
        parent: _bobbingController,
        curve: Curves.easeInOutSine,
      ),
    );

    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );

    _snapController.addListener(() {
      if (_snapAnimation != null) {
        setState(() {
          _x = _snapAnimation!.value;
          _lastX = _x;
        });
      }
    });

    _isHidden = _lastIsHidden;

    // Smooth spinning roll into a proper circular shape (450ms medium speed)
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
      value: _isHidden ? 1.0 : 0.0,
    );

    _animAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOutCubic,
    );

    if (_lastX != null) _x = _lastX;
    if (_lastBottom != null) _bottom = _lastBottom;

    GestureBinding.instance.pointerRouter.addGlobalRoute(_onGlobalPointerEvent);
    if (!_isHidden) {
      _resetInactivityTimer();
    }
  }

  @override
  void dispose() {
    _inactivityTimer?.cancel();
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onGlobalPointerEvent);
    _bobbingController.dispose();
    _snapController.dispose();
    _animController.dispose();
    super.dispose();
  }

  void _onGlobalPointerEvent(PointerEvent event) {
    if (!mounted) return;
    if (kIsWeb) return;

    if (event is PointerDownEvent) {
      if (!_isHidden) {
        _resetInactivityTimer();
      }
    } else if (event is PointerMoveEvent) {
      final now = DateTime.now();
      if (now.difference(_lastPointerTime).inMilliseconds > 1500) {
        _lastPointerTime = now;
        if (!_isHidden) {
          _resetInactivityTimer();
        }
      }
    }
  }

  void _resetInactivityTimer() {
    _inactivityTimer?.cancel();
    if (!mounted || _isHidden) return;
    _inactivityTimer = Timer(const Duration(seconds: 5), () {
      if (mounted && !_isHidden && !_isDragging) {
        _hideMascot();
      }
    });
  }

  void _hideMascot() {
    if (_isHidden) return;
    setState(() {
      _isHidden = true;
      _lastIsHidden = true;
    });
    _animController.forward();
  }

  void _showMascot() {
    if (!_isHidden) return;
    setState(() {
      _isHidden = false;
      _lastIsHidden = false;
    });
    _animController.reverse().then((_) {
      if (mounted && !_isHidden) {
        _resetInactivityTimer();
      }
    });
  }

  void _handleTap() {
    if (_isHidden) {
      // Tap on hidden circular mascot at border -> roll back out into full view
      _showMascot();
    } else {
      // Tap while fully visible -> open chatbot popup
      _openChatbotPopup();
    }
  }

  Future<void> _openChatbotPopup() async {
    try {
      await InappBrowser.showPopUpBrowser(
        context,
        Uri.parse(RoakbotService.widgetUrl),
      );
    } catch (e) {
      debugPrint('Error opening in-app chatbot popup: $e');
      if (!mounted) return;
      try {
        await RoakbotDialog.show(context);
      } catch (_) {
        await RoakbotService.open();
      }
    }
  }

  void _animateSnapTo(double targetX) {
    _snapAnimation = Tween<double>(
      begin: _x ?? targetX,
      end: targetX,
    ).animate(CurvedAnimation(
      parent: _snapController,
      curve: Curves.easeOutCubic,
    ));
    _snapController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    // On Web, the script in web/index.html manages the mascot launcher natively
    if (kIsWeb) {
      return const SizedBox.shrink();
    }

    final size = MediaQuery.sizeOf(context);
    final topPadding = MediaQuery.paddingOf(context).top;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Responsive mascot sizing on mobile devices
    final double mascotWidth = (size.width * 0.19).clamp(64.0, 78.0);
    final double mascotHeight = mascotWidth * (108.0 / 92.0); // Exact aspect ratio (1.17)
    final double circularSize = (mascotWidth * 0.85).clamp(44.0, 50.0);

    // Keep mascot safely above bottom navigation at all times
    final double minBottom = widget.bottomClearance + 12.0;
    final double maxBottom = (size.height - topPadding - mascotHeight - 24.0).clamp(minBottom + 10.0, size.height);

    if (_bottom == null) {
      _bottom = minBottom + 4.0;
      _lastBottom = _bottom;
    } else {
      _bottom = _bottom!.clamp(minBottom, maxBottom);
    }

    final double leftDockX = _edgeSpacing;
    final double rightDockX = size.width - mascotWidth - _edgeSpacing;
    final double centerThreshold = size.width / 2.0;

    if (_x == null) {
      _x = _lastIsDockedOnLeft ? leftDockX : rightDockX;
      _lastX = _x;
    }

    return AnimatedBuilder(
      animation: Listenable.merge([_bobbingAnimation, _animAnimation]),
      builder: (context, child) {
        final val = _animAnimation.value;

        // Current shape dimensions
        final currentWidth = ui.lerpDouble(mascotWidth, circularSize, val)!;
        final currentHeight = ui.lerpDouble(mascotHeight, circularSize, val)!;
        final currentRadius = ui.lerpDouble(12.0, circularSize / 2.0, val)!;

        // Half of the mascot sticks out from screen border when hidden (50% peek)
        final hiddenOffset = circularSize * 0.50;

        final isDockedOnLeft = (_x ?? rightDockX) < centerThreshold;

        // When dragging: follow touch/mouse coordinates
        // When idle/animating: slide from _edgeSpacing to -hiddenOffset at the border
        double? currentLeft;
        double? currentRight;

        if (_isDragging) {
          final isNearRight = (_x ?? rightDockX) >= centerThreshold;
          if (isNearRight) {
            currentRight = (size.width - (_x ?? rightDockX) - currentWidth).clamp(0.0, size.width);
          } else {
            currentLeft = _x;
          }
        } else {
          if (isDockedOnLeft) {
            currentLeft = ui.lerpDouble(_edgeSpacing, -hiddenOffset, val);
          } else {
            currentRight = ui.lerpDouble(_edgeSpacing, -hiddenOffset, val);
          }
        }

        final isNearRight = isDockedOnLeft ? false : true;
        final bobbingY = _bobbingAnimation.value * (1.0 - val * 0.7);

        // Rotation angle: 1 full turn (360 degrees) as it rolls into/out of the border
        final rotationAngle = (isDockedOnLeft ? -1.0 : 1.0) * val * 2 * math.pi;

        return Positioned(
          left: currentLeft,
          right: currentRight,
          bottom: _bottom,
          child: MouseRegion(
            cursor: _isDragging ? SystemMouseCursors.grabbing : SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (_) {
                _isDragging = false;
                _snapController.stop();
                _inactivityTimer?.cancel();
              },
              onPanUpdate: (details) {
                if (!_isDragging &&
                    (details.delta.dx.abs() > 1 || details.delta.dy.abs() > 1)) {
                  _isDragging = true;
                  if (_isHidden) {
                    _isHidden = false;
                    _animController.value = 0.0;
                  }
                }
                setState(() {
                  _x = ((_x ?? rightDockX) + details.delta.dx).clamp(leftDockX, rightDockX);
                  _bottom = ((_bottom ?? minBottom) - details.delta.dy).clamp(minBottom, maxBottom);
                  _lastX = _x;
                  _lastBottom = _bottom;
                });
              },
              onPanEnd: (details) {
                final currentX = _x ?? rightDockX;
                final targetX = currentX < centerThreshold ? leftDockX : rightDockX;
                _lastIsDockedOnLeft = (targetX == leftDockX);

                _animateSnapTo(targetX);

                Future.delayed(const Duration(milliseconds: 150), () {
                  if (mounted) setState(() => _isDragging = false);
                });

                if (!_isHidden) {
                  _resetInactivityTimer();
                }
              },
              onTap: _handleTap,
              child: Transform.translate(
                offset: Offset(0, bobbingY),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: isNearRight
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    // Speech bubble invitation (fades out smoothly as mascot hides)
                    if (_showSpeechBubble && val < 0.95)
                      Opacity(
                        opacity: (1.0 - val * 2.5).clamp(0.0, 1.0),
                        child: Transform.scale(
                          scale: (1.0 - val * 0.3).clamp(0.7, 1.0),
                          alignment: isNearRight ? Alignment.bottomRight : Alignment.bottomLeft,
                          child: GestureDetector(
                            onTap: _handleTap,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 4),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isDark
                                      ? const Color(0xFF334155)
                                      : const Color(0xFFE2E8F0),
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.12),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '👋 Need assistance? Tap to chat!',
                                    style: TextStyle(
                                      fontSize: (mascotWidth * 0.185).clamp(10.5, 12.0),
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      setState(() => _showSpeechBubble = false);
                                    },
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 14,
                                      color: isDark
                                          ? const Color(0xFF94A3B8)
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                    // Mascot: standing waving penguin when visible, transitions to a proper circular shape when hidden
                    Transform.rotate(
                      angle: rotationAngle,
                      child: Container(
                        width: currentWidth,
                        height: currentHeight,
                        decoration: BoxDecoration(
                          color: Color.lerp(
                            Colors.transparent,
                            isDark ? const Color(0xFF1E293B) : Colors.white,
                            val,
                          ),
                          borderRadius: BorderRadius.circular(currentRadius),
                          border: val > 0.05
                              ? Border.all(
                                  color: Color.lerp(
                                    Colors.transparent,
                                    isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                                    val,
                                  )!,
                                  width: ui.lerpDouble(0.0, 1.5, val)!,
                                )
                              : null,
                          boxShadow: val > 0.1
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.22 * val),
                                    blurRadius: 8 * val,
                                    offset: Offset(0, 3 * val),
                                  ),
                                ]
                              : null,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(currentRadius),
                          child: Center(
                            child: Padding(
                              padding: EdgeInsets.all(ui.lerpDouble(0.0, 5.0, val)!),
                              child: Image.network(
                                _mascotImageUrl,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  width: currentWidth * 0.7,
                                  height: currentHeight * 0.7,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF0F172A),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.smart_toy_rounded,
                                    color: Colors.white,
                                    size: ui.lerpDouble(mascotWidth * 0.45, 20.0, val)!,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
