import 'package:item_dropper/src/common/after_frame.dart';
import 'package:material_ui/material_ui.dart';

/// Widget that measures its child's size and reports it via [onChange].
class MeasureSize extends StatefulWidget {
  final Widget child;
  final ValueChanged<Size> onChange;

  const MeasureSize({super.key, required this.child, required this.onChange});

  @override
  MeasureSizeState createState() => MeasureSizeState();
}

class MeasureSizeState extends State<MeasureSize> {
  @override
  Widget build(BuildContext context) {
    afterFrame(() => mounted, () {
      final RenderObject? renderObject = context.findRenderObject();
      if (renderObject is RenderBox) {
        widget.onChange(renderObject.size);
      }
    });
    return widget.child;
  }
}
