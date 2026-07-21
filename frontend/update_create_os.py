import re

with open('lib/screens/create_service_order_screen.dart', 'r') as f:
    content = f.read()

# Add _showAdvancedOptions
if 'bool _showAdvancedOptions = false;' not in content:
    content = content.replace('bool _listeningProblem = false;', 'bool _listeningProblem = false;\n  bool _showAdvancedOptions = false;')

# We need to restructure the build method.
# Let's find the build method
start_build = content.find('Widget build(BuildContext context) {')
end_build = content.find('Widget _buildVoiceInputRow(', start_build)

build_method = content[start_build:end_build]

# Since modifying the giant tree is complex, let's extract the children of the Column
# The column starts at: children: [
col_start_marker = 'crossAxisAlignment: CrossAxisAlignment.stretch,\n                    children: ['
col_start = build_method.find(col_start_marker) + len(col_start_marker)

# Let's just manually construct the children for the UX design:
# Fast Track:
# 1. Equipment (always visible, extracted from needsChecklist logic)
# 2. Problem Description (always visible)
# 3. Voice Input row
# 4. Advanced Options Toggle
# 5. if (_showAdvancedOptions) [ Order Type, Checklist, Brand, Model, Priority, Tech, Date ]

# We will just write a new version of the children array!
new_children = """
                      // --- FAST TRACK ---
                      _buildSectionHeader(l10n.equipmentLabel, isDark),
                      _buildEquipmentSelector(l10n, isDark),
                      if (_selectedEquipment != null) ...[
                        const SizedBox(height: 12),
                        _buildEquipmentLocationSection(l10n, isDark),
                      ],

                      _buildSectionHeader(l10n.orderDetailsHeading, isDark),
                      NeumorphicInput(
                        controller: _problemDescriptionController,
                        maxLines: 3,
                        labelText: l10n.problemDescriptionLabel,
                        hintText: l10n.problemDescriptionHint,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _listeningProblem ? Icons.mic : Icons.mic_none,
                            color: _listeningProblem ? Colors.redAccent : Colors.grey,
                          ),
                          onPressed: _speechAvailable ? _toggleProblemDictation : null,
                          tooltip: 'Ditar',
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildVoiceInputRow(l10n, isDark),
                      
                      const SizedBox(height: 24),
                      Center(
                        child: TextButton.icon(
                          onPressed: () => setState(() => _showAdvancedOptions = !_showAdvancedOptions),
                          icon: Icon(_showAdvancedOptions ? Icons.expand_less : Icons.expand_more, color: AppColors.primary),
                          label: Text(
                            _showAdvancedOptions ? 'Ocultar Opções Avançadas' : 'Mostrar Opções Avançadas',
                            style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),

                      if (_showAdvancedOptions) ...[
                        const SizedBox(height: 16),
                        _buildSectionHeader(l10n.orderTypeLabel, isDark),
                        Row(
                          children: [
                            _buildSelectionCard(
                              value: 'MANUTENCAO',
                              selectedValue: _orderType,
                              label: l10n.orderTypeMaintenance,
                              icon: Icons.build_circle_outlined,
                              isDark: isDark,
                              onSelected: (val) => setState(() {
                                _orderType = val;
                                _selectedChecklist = null;
                              }),
                            ),
                            const SizedBox(width: 12),
                            _buildSelectionCard(
                              value: 'CONSERTO',
                              selectedValue: _orderType,
                              label: l10n.orderTypeRepair,
                              icon: Icons.handyman_outlined,
                              isDark: isDark,
                              onSelected: (val) => setState(() {
                                _orderType = val;
                                _selectedChecklist = null;
                              }),
                            ),
                            const SizedBox(width: 12),
                            _buildSelectionCard(
                              value: 'OUTROS',
                              selectedValue: _orderType,
                              label: l10n.orderTypeOther,
                              icon: Icons.more_horiz_outlined,
                              isDark: isDark,
                              onSelected: (val) => setState(() {
                                _orderType = val;
                                _selectedChecklist = null;
                              }),
                            ),
                          ],
                        ),

                        if (needsChecklist) ...[
                          const SizedBox(height: 12),
                          _buildSectionHeader(l10n.checklistTitle, isDark),
                          _buildChecklistSelector(l10n, isDark),
                        ] else ...[
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: NeumorphicInput(
                                  controller: _brandController,
                                  labelText: l10n.brandLabel,
                                  hintText: '',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: NeumorphicInput(
                                  controller: _modelController,
                                  labelText: l10n.modelLabel,
                                  hintText: '',
                                ),
                              ),
                            ],
                          ),
                        ],

                        _buildSectionHeader(l10n.priorityLabel, isDark),
                        Row(
                          children: [
                            _buildSelectionCard(
                              value: 'BAIXA',
                              selectedValue: _priority,
                              label: l10n.priorityLow,
                              icon: Icons.keyboard_arrow_down,
                              isDark: isDark,
                              onSelected: (val) => setState(() => _priority = val),
                            ),
                            const SizedBox(width: 12),
                            _buildSelectionCard(
                              value: 'MEDIA',
                              selectedValue: _priority,
                              label: l10n.priorityMedium,
                              icon: Icons.remove,
                              isDark: isDark,
                              onSelected: (val) => setState(() => _priority = val),
                            ),
                            const SizedBox(width: 12),
                            _buildSelectionCard(
                              value: 'ALTA',
                              selectedValue: _priority,
                              label: l10n.priorityHigh,
                              icon: Icons.keyboard_arrow_up,
                              isDark: isDark,
                              onSelected: (val) => setState(() => _priority = val),
                            ),
                          ],
                        ),

                        _buildSectionHeader(l10n.responsibleTechnician, isDark),
                        _buildTechnicianSelection(l10n, isDark),

                        _buildSectionHeader(l10n.scheduledDate, isDark),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: _pickDate,
                                borderRadius: BorderRadius.circular(12),
                                child: NeumorphicContainer(
                                  padding: const EdgeInsets.all(16),
                                  color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
                                  borderRadius: 12,
                                  child: Row(
                                    children: [
                                      Icon(Icons.calendar_month, color: AppColors.primary),
                                      const SizedBox(width: 8),
                                      Text(
                                        _scheduledFor == null
                                            ? l10n.selectDate
                                            : '${_scheduledFor!.day.toString().padLeft(2, '0')}/${_scheduledFor!.month.toString().padLeft(2, '0')}/${_scheduledFor!.year}',
                                        style: AppTypography.bodyTextSmall.copyWith(
                                          color: isDark ? Colors.white : AppColors.textPrimary,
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
                                onTap: _pickTime,
                                borderRadius: BorderRadius.circular(12),
                                child: NeumorphicContainer(
                                  padding: const EdgeInsets.all(16),
                                  color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
                                  borderRadius: 12,
                                  child: Row(
                                    children: [
                                      Icon(Icons.access_time, color: AppColors.primary),
                                      const SizedBox(width: 8),
                                      Text(
                                        _scheduledFor == null
                                            ? 'Horário'
                                            : '${_scheduledFor!.hour.toString().padLeft(2, '0')}:${_scheduledFor!.minute.toString().padLeft(2, '0')}',
                                        style: AppTypography.bodyTextSmall.copyWith(
                                          color: isDark ? Colors.white : AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
"""

# Now we need to define _buildEquipmentSelector and _buildChecklistSelector as helper methods since we pulled them out of the build method body.
# Let's insert them before _buildVoiceInputRow
new_helpers = """
  Widget _buildEquipmentSelector(AppLocalizations l10n, bool isDark) {
    return NeumorphicContainer(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: isDark ? AppColors.slate900 : Colors.white,
      borderRadius: 8,
      isDebossed: true,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Equipamento>(
          value: _selectedEquipment,
          hint: Row(
            children: [
              const Icon(Icons.qr_code_scanner, color: AppColors.slate500, size: 20),
              const SizedBox(width: 12),
              Text(l10n.equipmentLabel, style: TextStyle(color: AppColors.slate400)),
            ],
          ),
          isExpanded: true,
          dropdownColor: isDark ? AppColors.surfaceDarkTheme : Colors.white,
          style: AppTypography.bodyText.copyWith(
            color: isDark ? Colors.white : AppColors.textPrimary,
          ),
          icon: const Icon(Icons.unfold_more, color: AppColors.slate500),
          items: _equipments.map((e) => DropdownMenuItem(value: e, child: Text(e.nome))).toList(),
          onChanged: (value) {
            setState(() {
              _selectedEquipment = value;
              if (value != null) {
                _latController.text = value.latitude?.toString() ?? '';
                _longController.text = value.longitude?.toString() ?? '';
                _addressController.text = value.localizacao ?? '';
              }
            });
          },
        ),
      ),
    );
  }

  Widget _buildChecklistSelector(AppLocalizations l10n, bool isDark) {
    return NeumorphicContainer(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: isDark ? AppColors.slate900 : Colors.white,
      borderRadius: 8,
      isDebossed: true,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Checklist>(
          value: _selectedChecklist,
          hint: Row(
            children: [
              const Icon(Icons.checklist, color: AppColors.slate500, size: 20),
              const SizedBox(width: 12),
              Text(l10n.checklistTitle, style: TextStyle(color: AppColors.slate400)),
            ],
          ),
          isExpanded: true,
          dropdownColor: isDark ? AppColors.surfaceDarkTheme : Colors.white,
          style: AppTypography.bodyText.copyWith(
            color: isDark ? Colors.white : AppColors.textPrimary,
          ),
          icon: const Icon(Icons.unfold_more, color: AppColors.slate500),
          items: _checklists.map((c) => DropdownMenuItem(value: c, child: Text(c.nome))).toList(),
          onChanged: (value) {
            setState(() => _selectedChecklist = value);
          },
        ),
      ),
    );
  }
"""

col_end_marker = """                    ],
                  ),
                ),
                Positioned(
                  bottom: 0,"""
col_end = build_method.find(col_end_marker)

if col_end != -1:
    content = content[:start_build + col_start] + new_children + content[start_build + col_end:]

# Insert new helpers right before _buildVoiceInputRow
voice_input_idx = content.find('Widget _buildVoiceInputRow')
content = content[:voice_input_idx] + new_helpers + content[voice_input_idx:]

with open('lib/screens/create_service_order_screen.dart', 'w') as f:
    f.write(content)

