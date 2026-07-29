import re

with open('lib/screens/execution_flow_screen.dart', 'r') as f:
    content = f.read()

# Change Map<String, bool> to Map<String, bool?>
content = content.replace("final Map<String, bool> _itemStatus = {};", "final Map<String, bool?> _itemStatus = {};")
content = content.replace("_itemStatus.putIfAbsent(item.id, () => false);", "_itemStatus.putIfAbsent(item.id, () => null);")

# Update gesture actions
content = content.replace("setState(() => _itemStatus[currentItem.id] = true);", "setState(() => _itemStatus[currentItem.id] = true);")
content = content.replace("setState(() => _itemStatus[currentItem.id] = false);", "setState(() => _itemStatus[currentItem.id] = false);")

# We will replace the CheckboxListTile block inside _buildChecklistItem with a Row of two buttons.
old_checkbox = """            Material(
              color: Colors.transparent,
              child: CheckboxListTile(
                value: _itemStatus[item.id] ?? false,
                onChanged: (value) {
                  if (value == true) {
                    HapticFeedback.heavyImpact();
                  }
                  setState(() => _itemStatus[item.id] = value ?? false);
                },
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  'Marcar como feito',
                  style: AppTypography.bodyText.copyWith(
                    color: isDark ? AppColors.slate300 : AppColors.slate700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                activeColor: AppColors.success,
                checkColor: Colors.white,
              ),
            ),"""

new_buttons = """            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      setState(() => _itemStatus[item.id] = true);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _itemStatus[item.id] == true
                            ? AppColors.success
                            : (isDark ? AppColors.slate700 : AppColors.slate200),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _itemStatus[item.id] == true
                              ? AppColors.success
                              : Colors.transparent,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: _itemStatus[item.id] == true
                                ? Colors.white
                                : (isDark ? AppColors.slate400 : AppColors.slate600),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Conforme',
                            style: AppTypography.bodyText.copyWith(
                              color: _itemStatus[item.id] == true
                                  ? Colors.white
                                  : (isDark ? AppColors.slate300 : AppColors.slate700),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      setState(() => _itemStatus[item.id] = false);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _itemStatus[item.id] == false
                            ? AppColors.danger
                            : (isDark ? AppColors.slate700 : AppColors.slate200),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _itemStatus[item.id] == false
                              ? AppColors.danger
                              : Colors.transparent,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.cancel,
                            color: _itemStatus[item.id] == false
                                ? Colors.white
                                : (isDark ? AppColors.slate400 : AppColors.slate600),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Falha',
                            style: AppTypography.bodyText.copyWith(
                              color: _itemStatus[item.id] == false
                                  ? Colors.white
                                  : (isDark ? AppColors.slate300 : AppColors.slate700),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),"""

content = content.replace(old_checkbox, new_buttons)

# Update _canReview
old_can_review = """  bool _canReview() {
    if (_execution == null) return false;
    if (_hasPendingUploads()) return false;
    if (_execution!.orderType != 'MANUTENCAO') return true;
    final items = _execution!.checklistItems;
    for (final item in items) {
      if (_itemStatus[item.id] != true) return false;
      if (item.obrigatorioFoto) {
        final count = _pendingEvidence[item.id]?.length ?? 0;
        if (count == 0) return false;
      }
    }
    return true;
  }"""

new_can_review = """  bool _canReview() {
    if (_execution == null) return false;
    if (_hasPendingUploads()) return false;
    if (_execution!.orderType != 'MANUTENCAO') return true;
    final items = _execution!.checklistItems;
    for (final item in items) {
      if (_itemStatus[item.id] == null) return false;
      
      final count = _pendingEvidence[item.id]?.length ?? 0;
      final obs = _observations[item.id]?.text.trim() ?? '';
      
      if (item.obrigatorioFoto && count == 0) return false;
      
      // If failed, require an observation or a photo
      if (_itemStatus[item.id] == false && count == 0 && obs.isEmpty) {
        return false;
      }
    }
    return true;
  }"""

content = content.replace(old_can_review, new_can_review)

with open('lib/screens/execution_flow_screen.dart', 'w') as f:
    f.write(content)
