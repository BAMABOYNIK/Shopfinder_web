// Add this inside your class (or as a separate stateful widget if preferred)
import 'package:flutter/material.dart';

class AttributeSection extends StatefulWidget {
  final String title;
  final Map<String, dynamic> attributes;

  const AttributeSection({required this.title, required this.attributes});

  @override
  State<AttributeSection> createState() => _AttributeSectionState();
}

class _AttributeSectionState extends State<AttributeSection> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final entries = widget.attributes.entries.toList();
    if (entries.isEmpty) return const SizedBox.shrink();

    // Show only first 5 items when collapsed (you can adjust number)
    final visibleEntries = _isExpanded ? entries : entries.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                "${entries.length} items",
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),

        // Attributes (with animation)
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          child: Column(
            children:
                visibleEntries.map((entry) {
                  final isLastVisible = entry == visibleEntries.last;

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 4,
                              child: Text(
                                _formatLabel(entry.key),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade800,
                                  height: 1.35,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 5,
                              child: Text(
                                _formatValue(entry.value),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.black87,
                                  height: 1.35,
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!isLastVisible)
                        Divider(
                          height: 1,
                          thickness: 0.5,
                          color: Colors.grey.shade200,
                          indent: 16,
                          endIndent: 16,
                        ),
                    ],
                  );
                }).toList(),
          ),
        ),

        // More / Less Button
        if (entries.length > 3) // only show button if there are hidden items
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            child: Center(
              child: TextButton.icon(
                onPressed: () {
                  setState(() {
                    _isExpanded = !_isExpanded;
                  });
                },
                icon: Icon(
                  _isExpanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  size: 18,
                  color: Colors.blue.shade700,
                ),
                label: Text(
                  _isExpanded ? "Show Less" : "More Details",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.blue.shade700,
                  ),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.blue.shade700,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                ),
              ),
            ),
          ),

        // Bottom spacing before next section
        const SizedBox(height: 8),
      ],
    );
  }

  String _formatLabel(String key) {
    return key
        .split('_')
        .map(
          (word) =>
              word.isEmpty ? '' : word[0].toUpperCase() + word.substring(1),
        )
        .join(' ');
  }

  String _formatValue(dynamic value) {
    if (value == null || value.toString().isEmpty) return "N/A";
    if (value is bool) return value ? "Yes" : "No";
    if (value is List) return value.join(", ");
    return value.toString();
  }
}
