import 'package:flutter/material.dart';

import '../data/fare_api.dart';

class BalanceColors {
  static const owedToYou = Color(0xFF176B5B);
  static const owedToYouBackground = Color(0xFFE2F3EC);
  static const youOwe = Color(0xFFB42318);
  static const youOweBackground = Color(0xFFFDEAE7);
  static const settled = Color(0xFF52605C);
  static const settledBackground = Color(0xFFE9EEEA);

  static Color foreground(int balance) => balance > 0
      ? owedToYou
      : balance < 0
          ? youOwe
          : settled;

  static Color background(int balance) => balance > 0
      ? owedToYouBackground
      : balance < 0
          ? youOweBackground
          : settledBackground;
}

String friendlyError(Object error) {
  if (error is ApiFailure) {
    if (error.status == 401) return 'Your session ended. Sign in again.';
    if (error.status == 409) return '${error.message} Refresh and try again.';
    return error.message;
  }
  return 'Something went wrong. Try again.';
}

void showError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(friendlyError(error))),
  );
}

class EmptyMessage extends StatelessWidget {
  const EmptyMessage(
      {super.key,
      required this.icon,
      required this.title,
      required this.detail});
  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 54, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(title,
                style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(detail, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class ErrorMessage extends StatelessWidget {
  const ErrorMessage({super.key, required this.message, required this.retry});
  final String message;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 48),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.tonal(onPressed: retry, child: const Text('Retry')),
            ],
          ),
        ),
      );
}
