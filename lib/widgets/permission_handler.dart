import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Widget that handles initial permission requests on first launch
class PermissionHandler {
  static const String _hasRequestedPermissionsKey = 'has_requested_permissions';

  /// Check if permissions have been requested before
  static Future<bool> hasRequestedPermissions() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_hasRequestedPermissionsKey) ?? false;
  }

  /// Mark permissions as requested
  static Future<void> markPermissionsRequested() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hasRequestedPermissionsKey, true);
  }

  /// Request all required permissions with explanation dialog
  static Future<void> requestPermissionsIfNeeded(BuildContext context) async {
    final hasRequested = await hasRequestedPermissions();
    if (hasRequested) return;

    // Show explanation dialog first
    if (context.mounted) {
      final shouldRequest = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.security, color: Colors.blue),
              SizedBox(width: 12),
              Text('App Permissions'),
            ],
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CashNote would like to access the following:',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              SizedBox(height: 16),
              _PermissionItem(
                icon: Icons.contacts,
                title: 'Contacts',
                description: 'To suggest names when adding a person',
              ),
              SizedBox(height: 12),
              _PermissionItem(
                icon: Icons.phone,
                title: 'Phone',
                description: 'To call contacts directly from the app',
              ),
              SizedBox(height: 16),
              Text(
                'You can deny these permissions and the app will still work. '
                'These features are optional.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Skip'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Allow'),
            ),
          ],
        ),
      );

      if (shouldRequest == true) {
        // Request contacts permission
        await Permission.contacts.request();
        
        // Request phone permission
        await Permission.phone.request();
      }
    }

    // Mark as requested regardless of outcome
    await markPermissionsRequested();
  }

  /// Check and request phone permission for calling
  static Future<bool> requestPhonePermission(BuildContext context) async {
    var status = await Permission.phone.status;
    
    if (status.isGranted) {
      return true;
    }

    if (status.isDenied) {
      // Show explanation and request
      if (context.mounted) {
        final shouldRequest = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Phone Permission Required'),
            content: const Text(
              'To make phone calls directly from the app, '
              'please allow phone permission.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Allow'),
              ),
            ],
          ),
        );

        if (shouldRequest == true) {
          status = await Permission.phone.request();
          return status.isGranted;
        }
      }
    }

    if (status.isPermanentlyDenied && context.mounted) {
      // Guide user to settings
      await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Permission Denied'),
          content: const Text(
            'Phone permission was denied. '
            'Please enable it in Settings to use the call feature.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                openAppSettings();
              },
              child: const Text('Open Settings'),
            ),
          ],
        ),
      );
    }

    return false;
  }
}

class _PermissionItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _PermissionItem({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.blue, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
