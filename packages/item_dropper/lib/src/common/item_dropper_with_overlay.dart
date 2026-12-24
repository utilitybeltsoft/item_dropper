import 'package:item_dropper/src/common/after_frame.dart';
import 'package:material_ui/material_ui.dart';

/// Shared widget that wraps dropdown input fields with overlay functionality
class ItemDropperWithOverlay extends StatefulWidget {
  final LayerLink layerLink;
  final OverlayPortalController overlayController;
  final GlobalKey fieldKey;
  final Widget inputField;
  final Widget overlay;
  final VoidCallback onDismiss;

  /// True when the supplied overlay already positions itself with a follower.
  /// Avoids nesting followers whose hit bounds could exclude a shifted popup.
  final bool overlayIsPositioned;

  const ItemDropperWithOverlay({
    super.key,
    required this.layerLink,
    required this.overlayController,
    required this.fieldKey,
    required this.inputField,
    required this.overlay,
    required this.onDismiss,
    this.overlayIsPositioned = false,
  });

  @override
  State<ItemDropperWithOverlay> createState() => _ItemDropperWithOverlayState();
}

class _ItemDropperWithOverlayState extends State<ItemDropperWithOverlay> {
  ModalRoute<dynamic>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    if (_route?.isActive == false && widget.overlayController.isShowing) {
      // A popped route remains mounted during its reverse animation. Rendering
      // below already hides it; cancel focus/search after this build. A route
      // merely covered by another dialog keeps its session for when it returns.
      afterFrame(() => mounted, () {
        if (_route?.isActive == false) widget.onDismiss();
      });
    }
  }

  /// Check if a pointer event occurred outside the field bounds
  bool _isClickOutsideField(PointerDownEvent event) {
    final RenderBox? renderBox =
        widget.fieldKey.currentContext?.findRenderObject() as RenderBox?;

    if (renderBox == null) return false;

    final Offset fieldOffset = renderBox.localToGlobal(Offset.zero);
    final Size fieldSize = renderBox.size;
    final Rect fieldRect = fieldOffset & fieldSize;

    return !fieldRect.contains(event.position);
  }

  /// Handle pointer down events for dismissal logic
  void _handlePointerDown(PointerDownEvent event) {
    // Current behavior dismisses for any overlay-portal click outside the field.
    if (_isClickOutsideField(event)) {
      widget.onDismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    final target = CompositedTransformTarget(
      link: widget.layerLink,
      child: OverlayPortal(
        controller: widget.overlayController,
        overlayChildBuilder: (context) => _route?.isCurrent == false
            ? const SizedBox.shrink()
            : Stack(
                children: [
                  // Listener uses translucent behavior to allow child widgets to handle taps first
                  Positioned.fill(
                    child: Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: _handlePointerDown,
                    ),
                  ),
                  if (widget.overlayIsPositioned)
                    widget.overlay
                  else
                    CompositedTransformFollower(
                      link: widget.layerLink,
                      showWhenUnlinked: false,
                      offset: const Offset(
                        0.0,
                        0.0,
                      ), // Position relative to target
                      child: widget.overlay,
                    ),
                ],
              ),
        // A mouse press on a chip or button must not blur the editor before
        // that control handles the click.
        child: TextFieldTapRegion(child: widget.inputField),
      ),
    );
    // Focus can move between the editor, chips and buttons without leaving
    // the dropdown. A covering dialog also keeps the current session alive.
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: (hasFocus) {
        if (!hasFocus &&
            widget.overlayController.isShowing &&
            _route?.isCurrent != false) {
          widget.onDismiss();
        }
      },
      child: target,
    );
  }
}
