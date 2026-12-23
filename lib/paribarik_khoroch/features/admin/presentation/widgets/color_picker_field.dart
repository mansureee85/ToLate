import 'package:flutter/material.dart';
import '../utils/color_hex_converter.dart';

class ColorPickerField extends StatelessWidget {
  final String label;
  final String hexValue;
  final ValueChanged<String> onChanged;

  const ColorPickerField({
    super.key,
    required this.label,
    required this.hexValue,
    required this.onChanged,
  });

  static final Map<String, List<Map<String, String>>> _suggestedColorsByRole = {
    'splash': [
      {'name': 'Indigo (Default)', 'hex': '#3F51B5'},
      {'name': 'Midnight Navy', 'hex': '#1A237E'},
      {'name': 'Deep Ocean', 'hex': '#0F172A'},
      {'name': 'Forest Green', 'hex': '#2E7D32'},
      {'name': 'Dark Teal', 'hex': '#004D40'},
      {'name': 'Royal Purple', 'hex': '#4A148C'},
      {'name': 'Plum', 'hex': '#6B21A8'},
      {'name': 'Burgundy', 'hex': '#881337'},
      {'name': 'Slate Dark', 'hex': '#1E293B'},
      {'name': 'Obsidian', 'hex': '#111827'},
    ],
    'primary': [
      {'name': 'Indigo', 'hex': '#3F51B5'},
      {'name': 'Forest Green', 'hex': '#2E7D32'},
      {'name': 'Emerald', 'hex': '#059669'},
      {'name': 'Ocean Blue', 'hex': '#1976D2'},
      {'name': 'Sky Blue', 'hex': '#0284C7'},
      {'name': 'Teal', 'hex': '#00796B'},
      {'name': 'Royal Purple', 'hex': '#6A1B9A'},
      {'name': 'Deep Orange', 'hex': '#E65100'},
      {'name': 'Crimson', 'hex': '#DC2626'},
      {'name': 'Classic Brown', 'hex': '#5D4037'},
    ],
    'accent': [
      {'name': 'Bengali Gold', 'hex': '#FFB300'},
      {'name': 'Amber', 'hex': '#F59E0B'},
      {'name': 'Goldenrod', 'hex': '#FBBF24'},
      {'name': 'Orange', 'hex': '#FB923C'},
      {'name': 'Mint', 'hex': '#10B981'},
      {'name': 'Cyan', 'hex': '#06B6D4'},
      {'name': 'Rose Pink', 'hex': '#F43F5E'},
      {'name': 'Violet', 'hex': '#8B5CF6'},
    ],
    'success': [
      {'name': 'Vibrant Green', 'hex': '#16A34A'},
      {'name': 'Forest Green', 'hex': '#2E7D32'},
      {'name': 'Emerald', 'hex': '#059669'},
      {'name': 'Teal Green', 'hex': '#0D9488'},
      {'name': 'Light Green', 'hex': '#22C55E'},
      {'name': 'Mint', 'hex': '#10B981'},
    ],
    'danger': [
      {'name': 'Vibrant Red', 'hex': '#DC2626'},
      {'name': 'Crimson', 'hex': '#C62828'},
      {'name': 'Ruby', 'hex': '#B91C1C'},
      {'name': 'Rose Red', 'hex': '#E11D48'},
      {'name': 'Coral', 'hex': '#F43F5E'},
      {'name': 'Dark Berry', 'hex': '#991B1B'},
    ],
    'warning': [
      {'name': 'Warm Amber', 'hex': '#F59E0B'},
      {'name': 'Dark Orange', 'hex': '#D97706'},
      {'name': 'Golden Ochre', 'hex': '#B45309'},
      {'name': 'Bright Orange', 'hex': '#F97316'},
      {'name': 'Sunflower', 'hex': '#EAB308'},
    ],
    'info': [
      {'name': 'Ocean Sky', 'hex': '#0284C7'},
      {'name': 'Vibrant Blue', 'hex': '#0288D1'},
      {'name': 'Deep Navy', 'hex': '#0369A1'},
      {'name': 'Cyan', 'hex': '#06B6D4'},
      {'name': 'Teal Info', 'hex': '#0891B2'},
    ],
  };

  static const List<String> _fullPalette = [
    '#3F51B5', '#1A237E', '#2196F3', '#1976D2', '#0284C7', '#00BCD4',
    '#009688', '#00796B', '#4CAF50', '#2E7D32', '#059669', '#8BC34A',
    '#CDDC39', '#FFEB3B', '#FFC107', '#FFB300', '#FF9800', '#E65100',
    '#FF5722', '#F44336', '#DC2626', '#E91E63', '#9C27B0', '#6A1B9A',
    '#673AB7', '#795548', '#607D8B', '#1E293B', '#111827', '#000000',
  ];

  List<Map<String, String>> _getSuggestions() {
    final lower = label.toLowerCase();
    if (lower.contains('splash')) return _suggestedColorsByRole['splash']!;
    if (lower.contains('primary')) return _suggestedColorsByRole['primary']!;
    if (lower.contains('accent') || lower.contains('gold')) return _suggestedColorsByRole['accent']!;
    if (lower.contains('success') || lower.contains('income')) return _suggestedColorsByRole['success']!;
    if (lower.contains('danger') || lower.contains('expense')) return _suggestedColorsByRole['danger']!;
    if (lower.contains('warning')) return _suggestedColorsByRole['warning']!;
    if (lower.contains('info')) return _suggestedColorsByRole['info']!;
    return _suggestedColorsByRole['primary']!;
  }

  @override
  Widget build(BuildContext context) {
    final color = ColorHexConverter.fromHex(hexValue);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.black12),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold),
                ),
                Text(
                  hexValue.toUpperCase(),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                ),
              ],
            ),
          ),
          FilledButton.tonal(
            onPressed: () => _showColorPickerDialog(context),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(60, 32),
            ),
            child: const Text('Change', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  void _showColorPickerDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _ColorPickerBottomSheet(
        label: label,
        initialHex: hexValue,
        suggestions: _getSuggestions(),
        fullPalette: _fullPalette,
        onApply: (selectedHex) {
          onChanged(selectedHex);
          Navigator.pop(ctx);
        },
      ),
    );
  }
}

class _ColorPickerBottomSheet extends StatefulWidget {
  final String label;
  final String initialHex;
  final List<Map<String, String>> suggestions;
  final List<String> fullPalette;
  final ValueChanged<String> onApply;

  const _ColorPickerBottomSheet({
    required this.label,
    required this.initialHex,
    required this.suggestions,
    required this.fullPalette,
    required this.onApply,
  });

  @override
  State<_ColorPickerBottomSheet> createState() => _ColorPickerBottomSheetState();
}

class _ColorPickerBottomSheetState extends State<_ColorPickerBottomSheet> {
  late String _currentHex;
  late TextEditingController _hexController;

  @override
  void initState() {
    super.initState();
    _currentHex = widget.initialHex.startsWith('#') ? widget.initialHex : '#${widget.initialHex}';
    _hexController = TextEditingController(text: _currentHex.toUpperCase());
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  void _setColor(String hex) {
    final formatted = hex.startsWith('#') ? hex : '#$hex';
    setState(() {
      _currentHex = formatted;
      _hexController.text = formatted.toUpperCase();
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentColor = ColorHexConverter.fromHex(_currentHex);

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      maxChildSize: 0.92,
      minChildSize: 0.5,
      expand: false,
      builder: (_, scrollController) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          children: [
            // Drag handle
            Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Select ${widget.label}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.all(16),
                children: [
                  // Active Color Preview & Hex Input Box
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: currentColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.black12, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: currentColor.withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: TextField(
                            controller: _hexController,
                            decoration: const InputDecoration(
                              labelText: 'Hex Code',
                              hintText: '#RRGGBB',
                              prefixIcon: Icon(Icons.colorize, size: 20),
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (val) {
                              if (val.trim().isNotEmpty) {
                                final clean = val.trim().startsWith('#') ? val.trim() : '#${val.trim()}';
                                if (clean.length == 7 || clean.length == 9) {
                                  setState(() {
                                    _currentHex = clean;
                                  });
                                }
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Section 1: Recommended Suggestions for this field
                  Text(
                    'Suggested for ${widget.label}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: widget.suggestions.map((item) {
                      final hex = item['hex']!;
                      final name = item['name']!;
                      final isSelected = hex.toUpperCase() == _currentHex.toUpperCase();
                      final col = ColorHexConverter.fromHex(hex);

                      return InkWell(
                        onTap: () => _setColor(hex),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected ? col.withOpacity(0.12) : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected ? col : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircleAvatar(
                                backgroundColor: col,
                                radius: 8,
                                child: isSelected
                                    ? const Icon(Icons.check, size: 10, color: Colors.white)
                                    : null,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                name,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  color: isSelected ? col : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 22),

                  // Section 2: Full Color Palette (24+ Swatches)
                  const Text(
                    'All Color Swatches',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: widget.fullPalette.map((hex) {
                      final isSelected = hex.toUpperCase() == _currentHex.toUpperCase();
                      final col = ColorHexConverter.fromHex(hex);

                      return InkWell(
                        onTap: () => _setColor(hex),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: col,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected ? Colors.white : Colors.black12,
                              width: isSelected ? 2.5 : 1,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: col.withOpacity(0.5),
                                      blurRadius: 6,
                                      spreadRadius: 1,
                                    )
                                  ]
                                : null,
                          ),
                          child: isSelected
                              ? Icon(
                                  Icons.check,
                                  size: 18,
                                  color: col.computeLuminance() > 0.5 ? Colors.black : Colors.white,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),

            // Action Buttons
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 6,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: () => widget.onApply(_currentHex),
                      style: FilledButton.styleFrom(
                        backgroundColor: currentColor,
                        foregroundColor: currentColor.computeLuminance() > 0.5 ? Colors.black : Colors.white,
                      ),
                      child: const Text('Apply Color', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
