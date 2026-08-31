import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Menggeser child ke atas [dy] piksel saat menggambar, sekaligus
/// memperkecil tinggi layout sebesar [dy] -- semantik yang sama dengan
/// `margin: EdgeInsets.only(top: -dy)` (yang dilarang Flutter), sehingga
/// efek kartu "menimpa" bagian di atasnya tetap sama tanpa assertion.
class ShiftUp extends SingleChildRenderObjectWidget {
  final double dy;

  const ShiftUp({super.key, required this.dy, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderShiftUp(dy);

  @override
  void updateRenderObject(BuildContext context, covariant RenderShiftUp renderObject) {
    renderObject.dy = dy;
  }
}

class RenderShiftUp extends RenderProxyBox {
  double dy;

  RenderShiftUp(this.dy);

  @override
  void performLayout() {
    child!.layout(constraints, parentUsesSize: true);
    final h = child!.size.height - dy;
    size = Size(child!.size.width, h < 0 ? 0 : h);
  }

  @override
  bool get isRepaintBoundary => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    context.paintChild(child!, offset - Offset(0, dy));
  }
}
