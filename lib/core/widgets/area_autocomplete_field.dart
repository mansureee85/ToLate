import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/app_colors.dart';
import '../../data/repositories/location_repository.dart';

/// Real-time type-ahead autocomplete field for Bangladesh neighborhoods, mohollas,
/// and auto-saved user localities. Works seamlessly inside screens and modal sheets.
class AreaAutocompleteField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final String? helperText;
  final String? districtId;
  final String? upazilaId;
  final String? unionWardId;
  final VoidCallback? onVoicePressed;
  final ValueChanged<String>? onAreaSelected;

  const AreaAutocompleteField({
    super.key,
    required this.controller,
    this.label = 'এলাকা / মহল্লা / রাস্তার নাম',
    this.hint = 'অক্ষর লিখুন বা তালিকা থেকে বেছে নিন (যেমন: কোর্ট স্টেশন, সাহেব বাজার)',
    this.helperText,
    this.districtId,
    this.upazilaId,
    this.unionWardId,
    this.onVoicePressed,
    this.onAreaSelected,
  });

  @override
  State<AreaAutocompleteField> createState() => _AreaAutocompleteFieldState();
}

class _AreaAutocompleteFieldState extends State<AreaAutocompleteField> {
  final FocusNode _focusNode = FocusNode();
  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted) {
      setState(() => _showSuggestions = _focusNode.hasFocus);
      if (_focusNode.hasFocus) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            Scrollable.ensureVisible(
              context,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              alignment: 0.05,
            );
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locRepo = context.watch<LocationRepository>();
    final suggestions = _showSuggestions
        ? locRepo.getAreaSuggestions(
            query: widget.controller.text,
            districtId: widget.districtId,
            upazilaId: widget.upazilaId,
            unionWardId: widget.unionWardId,
            limit: 30,
          )
        : const <AreaSuggestionItem>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextFormField(
          controller: widget.controller,
          focusNode: _focusNode,
          onTap: () {
            if (!_showSuggestions) {
              setState(() => _showSuggestions = true);
            }
          },
          onChanged: (_) {
            if (!_showSuggestions) {
              setState(() => _showSuggestions = true);
            } else {
              setState(() {});
            }
          },
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            helperText: widget.helperText,
            filled: true,
            fillColor: Colors.white,
            prefixIcon: const Icon(Icons.pin_drop_outlined, size: 19),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
            ),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.controller.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 18),
                    tooltip: 'মুছে ফেলুন',
                    onPressed: () {
                      widget.controller.clear();
                      setState(() => _showSuggestions = true);
                    },
                  ),
                if (widget.onVoicePressed != null)
                  IconButton(
                    icon: const Icon(Icons.mic_none_rounded, color: AppColors.primary, size: 20),
                    tooltip: 'কণ্ঠস্বর দিয়ে বলুন',
                    onPressed: widget.onVoicePressed,
                  ),
                IconButton(
                  icon: Icon(
                    _showSuggestions
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textSecondary,
                  ),
                  tooltip: 'সাজেশন তালিকা দেখুন',
                  onPressed: () => setState(() => _showSuggestions = !_showSuggestions),
                ),
              ],
            ),
          ),
        ),

        // Real-time Serial Suggestion List
        if (_showSuggestions && suggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 6),
            constraints: const BoxConstraints(maxHeight: 185),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.primary.withOpacity(0.28)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: suggestions.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: AppColors.border),
                itemBuilder: (context, index) {
                  final item = suggestions[index];
                  return InkWell(
                    onTap: () {
                      widget.controller.text = item.nameBn;
                      widget.controller.selection = TextSelection.fromPosition(
                        TextPosition(offset: item.nameBn.length),
                      );
                      setState(() => _showSuggestions = false);
                      _focusNode.unfocus();
                      widget.onAreaSelected?.call(item.nameBn);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            item.isUserSaved
                                ? Icons.history_rounded
                                : Icons.place_outlined,
                            size: 18,
                            color: item.isUserSaved
                                ? AppColors.accent
                                : AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  item.nameBn,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                if (item.nameEn != null &&
                                    item.nameEn!.isNotEmpty)
                                  Text(
                                    item.nameEn!,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (item.isUserSaved)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accentLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                'সংরক্ষিত',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.accent,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}
