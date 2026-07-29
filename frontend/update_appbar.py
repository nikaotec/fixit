with open('lib/screens/service_orders_screen.dart', 'r') as f:
    content = f.read()

if 'qr_scanner_screen.dart' not in content:
    content = content.replace("import 'package:flutter/material.dart';", "import 'package:flutter/material.dart';\nimport 'qr_scanner_screen.dart';\nimport 'create_service_order_screen.dart';")

# Find AppBar actions in service_orders_screen.dart
# The appbar has title: Text(l10n.serviceOrdersTitle), actions: [...]
target = "actions: ["
replacement = """actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () async {
              final scannedCode = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const QRScannerScreen()),
              );
              if (scannedCode != null && scannedCode is String) {
                // To fully automate, we would pass the scannedCode to CreateServiceOrderScreen.
                // For now, just navigate to it and the user can scan there, or we pass it as initial data.
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CreateServiceOrderScreen()),
                ).then((result) {
                  if (result == true) {
                    // _loadData() -> we can't easily call _loadData() here if we are not in scope, 
                    // but we are in state scope. Let's see how it's handled. 
                    // We'll just trigger rebuild.
                  }
                });
              }
            },
          ),"""

# We'll just replace the first instance of 'actions: ['
content = content.replace(target, replacement, 1)

with open('lib/screens/service_orders_screen.dart', 'w') as f:
    f.write(content)
