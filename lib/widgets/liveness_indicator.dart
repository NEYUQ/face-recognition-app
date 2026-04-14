import 'package:flutter/material.dart';
import '../services/liveness_service.dart';

/// Widget showing the liveness detection progress steps.
class LivenessIndicator extends StatelessWidget {
  final LivenessState state;
  final double progress;
  final String instruction;

  const LivenessIndicator({
    super.key,
    required this.state,
    required this.progress,
    required this.instruction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(179),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _getBorderColor().withAlpha(77),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white.withAlpha(26),
              valueColor: AlwaysStoppedAnimation<Color>(_getProgressColor()),
            ),
          ),
          const SizedBox(height: 12),

          // Step indicators
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _StepDot(
                label: 'Phát hiện\nmặt',
                icon: Icons.face,
                isActive: state.index >= LivenessState.detectingFace.index,
                isCompleted: state.index > LivenessState.detectingFace.index,
              ),
              _StepConnector(
                isActive: state.index > LivenessState.detectingFace.index,
              ),
              _StepDot(
                label: 'Chớp\nmắt',
                icon: Icons.visibility,
                isActive: state.index >= LivenessState.waitingForBlink.index,
                isCompleted: state.index > LivenessState.blinkDetected.index,
              ),
              _StepConnector(
                isActive: state.index > LivenessState.blinkDetected.index,
              ),
              _StepDot(
                label: 'Quay\nđầu',
                icon: Icons.rotate_left,
                isActive: state.index >= LivenessState.waitingForHeadTurn.index,
                isCompleted: state.index >= LivenessState.passed.index,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Instruction text
          Text(
            instruction,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _getTextColor(),
              fontSize: 15,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Color _getBorderColor() {
    if (state == LivenessState.passed) return const Color(0xFF00E676);
    if (state == LivenessState.failed) return Colors.redAccent;
    return const Color(0xFF448AFF);
  }

  Color _getProgressColor() {
    if (state == LivenessState.passed) return const Color(0xFF00E676);
    if (state == LivenessState.failed) return Colors.redAccent;
    return const Color(0xFF448AFF);
  }

  Color _getTextColor() {
    if (state == LivenessState.passed) return const Color(0xFF00E676);
    if (state == LivenessState.failed) return Colors.redAccent;
    return Colors.white;
  }
}

class _StepDot extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final bool isCompleted;

  const _StepDot({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.isCompleted,
  });

  @override
  Widget build(BuildContext context) {
    final color = isCompleted
        ? const Color(0xFF00E676)
        : isActive
            ? const Color(0xFF448AFF)
            : Colors.white.withAlpha(77);

    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCompleted
                ? const Color(0xFF00E676).withAlpha(51)
                : isActive
                    ? const Color(0xFF448AFF).withAlpha(51)
                    : Colors.white.withAlpha(13),
            border: Border.all(color: color, width: 2),
          ),
          child: Icon(
            isCompleted ? Icons.check : icon,
            color: color,
            size: 20,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _StepConnector extends StatelessWidget {
  final bool isActive;

  const _StepConnector({required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: isActive
              ? const Color(0xFF00E676).withAlpha(128)
              : Colors.white.withAlpha(38),
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );
  }
}
