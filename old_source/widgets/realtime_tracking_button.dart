import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/realtime_tracking_provider.dart';

class RealtimeTrackingButton extends StatelessWidget {
  final VoidCallback? onToggle;

  const RealtimeTrackingButton({super.key, this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Consumer<RealtimeTrackingProvider>(
      builder: (context, provider, child) {
        return GestureDetector(
          onTap: provider.isButtonCooldown
              ? null
              : () {
                  provider.toggleRealtimeTracking();
                  if (onToggle != null) {
                    onToggle!();
                  }
                },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: provider.isRealtimeEnabled
                  ? Colors.green.withValues(alpha: 0.3)
                  : Colors.grey.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  provider.isRealtimeEnabled
                      ? Icons.track_changes
                      : Icons.pause_circle,
                  color: provider.isButtonCooldown
                      ? Colors.white.withValues(alpha: 0.5)
                      : Colors.white,
                  size: 16,
                ),
                const SizedBox(width: 4),
                Text(
                  provider.isRealtimeEnabled ? '실시간 ON' : '실시간 OFF',
                  style: TextStyle(
                    color: provider.isButtonCooldown
                        ? Colors.white.withValues(alpha: 0.5)
                        : Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (provider.isButtonCooldown) ...[
                  const SizedBox(width: 4),
                  SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
