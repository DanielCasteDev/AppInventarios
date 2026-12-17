import 'package:flutter/material.dart';

/// Desliza a la derecha para revelar la papelera; el gesto no borra.
class SwipeDeleteDocument extends StatefulWidget {
  const SwipeDeleteDocument({super.key, required this.child,
    required this.onDelete, this.busy = false, this.enabled = true});

  final Widget child;
  final VoidCallback onDelete;
  final bool busy;
  final bool enabled;

  @override
  State<SwipeDeleteDocument> createState() => _SwipeDeleteDocumentState();
}

class _SwipeDeleteDocumentState extends State<SwipeDeleteDocument> {
  bool _revealed = false;
  double _drag = 0;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: GestureDetector(
        onHorizontalDragStart: widget.busy ? null : (_) => _drag = 0,
        onHorizontalDragUpdate: widget.busy ? null : (details) {
          _drag += details.delta.dx;
          if (_drag.abs() > 24) setState(() => _revealed = _drag > 0);
        },
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            if (_revealed)
              Positioned.fill(child: Container(
                color: Theme.of(context).colorScheme.error,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 12),
                child: widget.busy
                    ? const SizedBox(width: 48, height: 24, child: Center(
                        child: SizedBox(width: 24, height: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))))
                    : IconButton(
                        tooltip: 'Eliminar',
                        color: Colors.white,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: widget.onDelete,
                      ),
              )),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              transform: Matrix4.translationValues(_revealed ? 76 : 0, 0, 0),
              child: AbsorbPointer(absorbing: widget.busy, child: widget.child),
            ),
          ],
        ),
      ),
    );
  }
}
