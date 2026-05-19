import 'dart:async';
import 'package:flutter/material.dart';

/// Widget de minuterie pour les examens
/// Affiche un compte à rebours et appelle onExpired quand le temps est écoulé
class ExamTimerWidget extends StatefulWidget {
  /// Durée totale en secondes
  final int totalSeconds;
  
  /// Callback appelé quand le temps est écoulé
  final VoidCallback onExpired;
  
  /// Couleur principale (optionnel)
  final Color? primaryColor;
  
  /// Seuil en secondes pour afficher l'alerte (par défaut 60s)
  final int warningThreshold;

  const ExamTimerWidget({
    super.key,
    required this.totalSeconds,
    required this.onExpired,
    this.primaryColor,
    this.warningThreshold = 60,
  });

  @override
  State<ExamTimerWidget> createState() => _ExamTimerWidgetState();
}

class _ExamTimerWidgetState extends State<ExamTimerWidget>
    with SingleTickerProviderStateMixin {
  late Timer _timer;
  late int _remainingSeconds;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.totalSeconds;
    
    // Animation de pulsation pour le mode alerte
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds <= 0) {
        timer.cancel();
        _pulseController.stop();
        widget.onExpired();
      } else {
        setState(() => _remainingSeconds--);
        
        // Activer l'animation de pulsation quand on approche de la fin
        if (_remainingSeconds <= widget.warningThreshold && 
            !_pulseController.isAnimating) {
          _pulseController.repeat(reverse: true);
        }
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;
    final isWarning = _remainingSeconds <= widget.warningThreshold;
    final isCritical = _remainingSeconds <= 10;
    
    final primaryColor = widget.primaryColor ?? Colors.blue;
    final displayColor = isCritical 
        ? Colors.red.shade700 
        : isWarning 
            ? Colors.orange 
            : primaryColor;
    final bgColor = isCritical
        ? Colors.red.shade50
        : isWarning
            ? Colors.orange.shade50
            : primaryColor.withOpacity(0.1);

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: isWarning ? _pulseAnimation.value : 1.0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: displayColor.withOpacity(0.3),
                width: 2,
              ),
              boxShadow: isWarning
                  ? [
                      BoxShadow(
                        color: displayColor.withOpacity(0.3),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isWarning ? Icons.timer_off : Icons.timer,
                  color: displayColor,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: displayColor,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
