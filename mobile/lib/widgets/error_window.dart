import 'package:flutter/material.dart';

enum ErrorType {
  noPathology,
  connection,
  auth,
  maintenance,
  generic
}

class ErrorWindow {
  static void show(BuildContext context, {
    required String message,
    required ErrorType type,
    VoidCallback? onRetry,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(32),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Decorative Icon
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _getIconBgColor(type),
                shape: BoxShape.circle,
              ),
              child: Icon(_getIcon(type), size: 48, color: _getIconColor(type)),
            ),
            const SizedBox(height: 24),
            Text(
              _getTitle(type),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], fontSize: 16, height: 1.5),
            ),
            const SizedBox(height: 32),
            
            // Primary Action
            if (onRetry != null)
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onRetry();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text("TRY AGAIN", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            
            const SizedBox(height: 12),
            
            // Secondary Action
            SizedBox(
              width: double.infinity,
              height: 56,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  onRetry != null ? "Dismiss" : "Go Back",
                  style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  static IconData _getIcon(ErrorType type) {
    switch (type) {
      case ErrorType.noPathology: return Icons.search_off_rounded;
      case ErrorType.connection: return Icons.wifi_off_rounded;
      case ErrorType.auth: return Icons.lock_person_rounded;
      case ErrorType.maintenance: return Icons.construction_rounded;
      case ErrorType.generic: return Icons.error_outline_rounded;
    }
  }

  static Color _getIconBgColor(ErrorType type) {
    switch (type) {
      case ErrorType.noPathology: return Colors.orange[50]!;
      case ErrorType.connection: return Colors.blue[50]!;
      case ErrorType.maintenance: return Colors.amber[50]!;
      default: return Colors.red[50]!;
    }
  }

  static Color _getIconColor(ErrorType type) {
    switch (type) {
      case ErrorType.noPathology: return Colors.orange[700]!;
      case ErrorType.connection: return Colors.blue[700]!;
      case ErrorType.maintenance: return Colors.amber[800]!;
      default: return Colors.red[700]!;
    }
  }

  static String _getTitle(ErrorType type) {
    switch (type) {
      case ErrorType.noPathology: return "Unrecognized Symptoms";
      case ErrorType.connection: return "Connection Failed";
      case ErrorType.auth: return "Authentication Error";
      case ErrorType.maintenance: return "Under Maintenance";
      case ErrorType.generic: return "Oops!";
    }
  }
}
