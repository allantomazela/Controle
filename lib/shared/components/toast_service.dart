import 'package:flutter/material.dart';
import 'feedback_widget.dart';

/// Serviço para exibir notificações toast
class ToastService {
  static final ToastService _instance = ToastService._internal();
  factory ToastService() => _instance;
  ToastService._internal();

  static ToastService get instance => _instance;

  /// Exibe um toast de erro
  static void showError(BuildContext context, String message, {Duration? duration}) {
    _showToast(
      context,
      message,
      FeedbackType.error,
      duration ?? const Duration(seconds: 4),
    );
  }

  /// Exibe um toast de sucesso
  static void showSuccess(BuildContext context, String message, {Duration? duration}) {
    _showToast(
      context,
      message,
      FeedbackType.success,
      duration ?? const Duration(seconds: 3),
    );
  }

  /// Exibe um toast de aviso
  static void showWarning(BuildContext context, String message, {Duration? duration}) {
    _showToast(
      context,
      message,
      FeedbackType.warning,
      duration ?? const Duration(seconds: 4),
    );
  }

  /// Exibe um toast de informação
  static void showInfo(BuildContext context, String message, {Duration? duration}) {
    _showToast(
      context,
      message,
      FeedbackType.info,
      duration ?? const Duration(seconds: 3),
    );
  }

  /// Método interno para exibir toast
  static void _showToast(
    BuildContext context,
    String message,
    FeedbackType type,
    Duration duration,
  ) {
    final overlay = Overlay.of(context);
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) => ToastWidget(
        message: message,
        type: type,
        onDismiss: () {
          overlayEntry.remove();
        },
      ),
    );

    overlay.insert(overlayEntry);

    // Auto remove after duration
    Future.delayed(duration, () {
      if (overlayEntry.mounted) {
        overlayEntry.remove();
      }
    });
  }

  /// Exibe um SnackBar customizado
  static void showSnackBar(
    BuildContext context,
    String message, {
    FeedbackType type = FeedbackType.info,
    Duration duration = const Duration(seconds: 3),
    SnackBarAction? action,
  }) {
    final snackBar = SnackBar(
      content: Row(
        children: [
          Icon(
            _getIconForType(type),
            color: Colors.white,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      backgroundColor: _getColorForType(type),
      duration: duration,
      action: action,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      margin: const EdgeInsets.all(16),
    );

    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  static IconData _getIconForType(FeedbackType type) {
    switch (type) {
      case FeedbackType.error:
        return Icons.error_outline;
      case FeedbackType.success:
        return Icons.check_circle_outline;
      case FeedbackType.warning:
        return Icons.warning_amber_outlined;
      case FeedbackType.info:
        return Icons.info_outline;
    }
  }

  static Color _getColorForType(FeedbackType type) {
    switch (type) {
      case FeedbackType.error:
        return Colors.red.shade600;
      case FeedbackType.success:
        return Colors.green.shade600;
      case FeedbackType.warning:
        return Colors.orange.shade600;
      case FeedbackType.info:
        return Colors.blue.shade600;
    }
  }
}

/// Widget de toast customizado
class ToastWidget extends StatefulWidget {
  final String message;
  final FeedbackType type;
  final VoidCallback onDismiss;

  const ToastWidget({
    super.key,
    required this.message,
    required this.type,
    required this.onDismiss,
  });

  @override
  State<ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<ToastWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    ));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _dismiss() {
    _controller.reverse().then((_) {
      widget.onDismiss();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 16,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Material(
            elevation: 6,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ToastService._getColorForType(widget.type),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    ToastService._getIconForType(widget.type),
                    color: Colors.white,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.message,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _dismiss,
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}