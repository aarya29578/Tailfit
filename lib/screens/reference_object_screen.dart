import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class ReferenceObjectScreen extends StatefulWidget {
  const ReferenceObjectScreen({super.key});

  @override
  State<ReferenceObjectScreen> createState() => _ReferenceObjectScreenState();
}

class _ReferenceObjectScreenState extends State<ReferenceObjectScreen> {
  String? _selectedObject;

  final List<Map<String, String>> referenceOptions = [
    {
      'id': 'credit_card',
      'label': 'Credit / Debit Card',
      'subtitle': 'Standard 85.60 × 53.98 mm',
    },
    {
      'id': 'marker_card',
      'label': 'Marker Card',
      'subtitle': 'Custom reference card',
    },
    {
      'id': 'a4_paper',
      'label': 'A4 Paper',
      'subtitle': '210 × 297 mm',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Select Reference Object"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Expanded(
              child: ListView.separated(
                itemCount: referenceOptions.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final option = referenceOptions[index];
                  final isSelected = option['id'] == _selectedObject;

                  return ListTile(
                    tileColor: isSelected
                        ? AppTheme.secondaryCoolMint.withOpacity(0.2)
                        : AppTheme.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: isSelected
                            ? AppTheme.primaryBlue
                            : AppTheme.accentLightGray,
                        width: 1.5,
                      ),
                    ),
                    title: Text(
                      option['label']!,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? AppTheme.primaryBlue
                            : AppTheme.textDark,
                      ),
                    ),
                    subtitle: Text(option['subtitle']!),
                    onTap: () {
                      setState(() => _selectedObject = option['id']);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _selectedObject == null
                    ? null
                    : () async {
                        // Navigate → capture reference → wait result
                        final ok = await Navigator.pushNamed(
                          context,
                          '/reference-capture',
                          arguments: {'referenceId': _selectedObject},
                        );

                        // If reference confirmed → go to height input first
                        if (ok == true) {
                          Navigator.pushNamed(context, '/height-input');
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                  foregroundColor: AppTheme.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  "Continue",
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
