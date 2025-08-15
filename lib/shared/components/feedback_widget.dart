import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// Widget para exibir feedback visual (erros, sucessos, avisos)
class FeedbackWidget extends StatelessWidget {
  final String? message;
  final FeedbackType type;
  final bool showIcon;
  final VoidCallback? onDismiss;
  final Duration? autoDismissDuration;

  const FeedbackWidget({
    super.key,
    this.message,
    required this.type,
    this.showIcon = true,
    this.onDismiss,
    this.autoDismissDuration,
  });

  @override
  Widget build(BuildContext context) {
    if (message == null || message!.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: _getBackgroundColor(),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _getBorderColor(),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showIcon) ..[
            Icon(
              _getIcon(),
              color: _getIconColor(),
              size: 20,
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              message!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: _getTextColor(),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (onDismiss != null)
            GestureDetector(
              onTap: onDismiss,
              child: Icon(
                Icons.close,
                color: _getIconColor(),
                size: 18,
              ),
            ),
        ],
      ),
    );
  }

  Color _getBackgroundColor() {
    switch (type) {
      case FeedbackType.error:
        return Colors.red.shade50;
      case FeedbackType.success:
        return Colors.green.shade50;
      case FeedbackType.warning:
        return Colors.orange.shade50;
      case FeedbackType.info:
        return Colors.blue.shade50;
    }
  }

  Color _getBorderColor() {
    switch (type) {
      case FeedbackType.error:
        return Colors.red.shade200;
      case FeedbackType.success:
        return Colors.green.shade200;
      case FeedbackType.warning:
        return Colors.orange.shade200;
      case FeedbackType.info:
        return Colors.blue.shade200;
    }
  }

  Color _getIconColor() {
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

  Color _getTextColor() {
    switch (type) {
      case FeedbackType.error:
        return Colors.red.shade800;
      case FeedbackType.success:
        return Colors.green.shade800;
      case FeedbackType.warning:
        return Colors.orange.shade800;
      case FeedbackType.info:
        return Colors.blue.shade800;
    }
  }

  IconData _getIcon() {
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
}

/// Widget animado para feedback com transições suaves
class AnimatedFeedbackWidget extends StatefulWidget {
  final String? message;
  final FeedbackType type;
  final bool showIcon;
  final VoidCallback? onDismiss;
  final Duration? autoDismissDuration;

  const AnimatedFeedbackWidget({
    super.key,
    this.message,
    required this.type,
    this.showIcon = true,
    this.onDismiss,
    this.autoDismissDuration,
  });

  @override
  State<AnimatedFeedbackWidget> createState() => _AnimatedFeedbackWidgetState();
}

class _AnimatedFeedbackWidgetState extends State<AnimatedFeedbackWidget>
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
      begin: const Offset(0, -0.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    ));

    if (widget.message != null && widget.message!.isNotEmpty) {
      _controller.forward();
      
      // Auto dismiss
      if (widget.autoDismissDuration != null) {
        Future.delayed(widget.autoDismissDuration!, () {
          if (mounted) {
            _dismiss();
          }
        });
      }
    }
  }

  @override
  void didUpdateWidget(AnimatedFeedbackWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    if (widget.message != oldWidget.message) {
      if (widget.message != null && widget.message!.isNotEmpty) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _dismiss() {
    _controller.reverse().then((_) {
      if (widget.onDismiss != null) {
        widget.onDismiss!();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.message == null || widget.message!.isEmpty) {
      return const SizedBox.shrink();
    }

    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: FeedbackWidget(
          message: widget.message,
          type: widget.type,
          showIcon: widget.showIcon,
          onDismiss: _dismiss,
        ),
      ),
    );
  }
}

/// Tipos de feedback disponíveis
enum FeedbackType {
  error,
  success,
  warning,
  info,
}

/// Extension para facilitar o uso
extension FeedbackTypeExtension on FeedbackType {
  String get name {
    switch (this) {
      case FeedbackType.error:
        return 'Erro';
      case FeedbackType.success:
        return 'Sucesso';
      case FeedbackType.warning:
        return 'Aviso';
      case FeedbackType.info:
        return 'Informação';
    }
  }
}