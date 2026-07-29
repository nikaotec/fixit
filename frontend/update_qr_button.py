with open('lib/screens/create_service_order_screen.dart', 'r') as f:
    content = f.read()

# Add import if not present
if 'qr_scanner_screen.dart' not in content:
    content = content.replace("import 'package:flutter/material.dart';", "import 'package:flutter/material.dart';\nimport 'qr_scanner_screen.dart';")

# Find the dropdown hint inside _buildEquipmentSelector
target = "const Icon(Icons.qr_code_scanner, color: AppColors.slate500, size: 20),"
replacement = """IconButton(
                icon: const Icon(Icons.qr_code_scanner, color: AppColors.primary, size: 24),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () async {
                  final scannedCode = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const QRScannerScreen()),
                  );
                  if (scannedCode != null && scannedCode is String) {
                    try {
                      final equip = _equipments.firstWhere((e) => e.id == scannedCode || e.nome.contains(scannedCode));
                      setState(() {
                        _selectedEquipment = equip;
                        _latController.text = equip.latitude?.toString() ?? '';
                        _longController.text = equip.longitude?.toString() ?? '';
                        _addressController.text = equip.localizacao ?? '';
                      });
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Equipamento encontrado: ${equip.nome}')));
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Equipamento não encontrado')));
                    }
                  }
                },
              ),"""

content = content.replace(target, replacement)

with open('lib/screens/create_service_order_screen.dart', 'w') as f:
    f.write(content)
