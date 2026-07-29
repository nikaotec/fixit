import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/material.dart';
import 'qr_scanner_screen.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../services/geocoding_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../providers/user_provider.dart';
import '../services/firestore_equipment_service.dart';
import '../services/firestore_checklist_service.dart';
import '../services/firestore_order_service.dart';
import '../services/firestore_technician_service.dart';
import '../services/speech_service.dart';
import '../services/voice_preferences.dart';
import '../models/order.dart';
import '../models/technician.dart';
import '../l10n/app_localizations.dart';
import '../widgets/voice_suffix_icon.dart';
import '../presentation/widgets/glass_card.dart';
import '../presentation/widgets/action_button.dart';
import '../screens/technicians_screen.dart';
import 'add_edit_equipment_screen.dart';
import 'create_checklist_template_screen.dart';

class CreateServiceOrderScreen extends StatefulWidget {
  final Order? orderToEdit;
  const CreateServiceOrderScreen({super.key, this.orderToEdit});

  @override
  State<CreateServiceOrderScreen> createState() =>
      _CreateServiceOrderScreenState();
}

class _CreateServiceOrderScreenState extends State<CreateServiceOrderScreen> {
  bool _isLoading = false;
  bool _isSaving = false;
  List<Equipamento> _equipments = [];
  List<Checklist> _checklists = [];
  List<Technician> _technicians = [];
  Equipamento? _selectedEquipment;
  Checklist? _selectedChecklist;
  String _priority = 'MEDIA';
  String _orderType = 'MANUTENCAO';
  DateTime? _scheduledFor;
  String? _selectedTechnicianId;
  final TextEditingController _problemDescriptionController =
      TextEditingController();
  final TextEditingController _brandController = TextEditingController();
  final TextEditingController _modelController = TextEditingController();
  final TextEditingController _latController = TextEditingController();
  final TextEditingController _longController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  bool _isCapturingLocation = false;
  bool _isSearchingAddress = false;
  final SpeechService _speechService = SpeechService();
  bool _listeningProblem = false;
  bool _showAdvancedOptions = false;
  bool _speechAvailable = true;
  String _problemBaseText = '';
  String _problemLocale = 'pt_BR';
  String _problemPartial = '';

  Timer? _debounceTimer;
  UserProvider? _userProvider;

  @override
  void initState() {
    super.initState();
    _selectedTechnicianId = 'none';

    _speechService.onStatusCallback = (status) {
      if (status == 'notListening' || status == 'done') {
        if (mounted) setState(() => _listeningProblem = false);
      }
    };

    _speechService.onErrorCallback = (error) {
      if (mounted) {
        setState(() => _listeningProblem = false);
        _showSnack('Erro no reconhecimento de voz: $error');
      }
    };

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _userProvider = Provider.of<UserProvider>(context, listen: false);
      _userProvider?.addListener(_onFavoritesChanged);
    });

    _loadVoiceLocale();
    _checkSpeechAvailability();
    _loadData();
    _problemDescriptionController.addListener(_onTextChanged);
  }

  void _onFavoritesChanged() {
    if (mounted) {
      _updateTechnicianFavorites();
    }
  }

  Future<void> _updateTechnicianFavorites() async {
    if (_userProvider == null) return;
    final favoriteIds = _userProvider!.favoriteTechnicianUids.toSet();
    setState(() {
      for (var tech in _technicians) {
        tech.isFavorite = favoriteIds.contains(tech.id);
      }
      _technicians.sort((a, b) {
        if (a.isFavorite && !b.isFavorite) return -1;
        if (!a.isFavorite && b.isFavorite) return 1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    });
  }

  void _onTextChanged() {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 1000), () {
      if (mounted) {
        _analyzeText(_problemDescriptionController.text);
      }
    });
  }

  Future<void> _loadVoiceLocale() async {
    final saved = await VoicePreferences.getLocale();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final fallback = (l10n?.localeName ?? 'pt_BR').startsWith('en')
        ? 'en_US'
        : 'pt_BR';
    setState(() => _problemLocale = saved ?? fallback);
  }

  Future<void> _checkSpeechAvailability() async {
    final available = await _speechService.ensureInitialized();
    if (!mounted) return;
    setState(() => _speechAvailable = available);
  }

  @override
  void dispose() {
    _userProvider?.removeListener(_onFavoritesChanged);
    _debounceTimer?.cancel();
    _problemDescriptionController.removeListener(_onTextChanged);
    _problemDescriptionController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _latController.dispose();
    _longController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _toggleProblemDictation() async {
    final l10n = AppLocalizations.of(context)!;
    final available = await _speechService.ensureInitialized();
    if (!available) {
      _showSnack(l10n.voiceNotAvailable);
      return;
    }
    if (_speechService.isListening) {
      await _speechService.stop();
      if (mounted) setState(() => _listeningProblem = false);
      return;
    }
    _problemBaseText = _problemDescriptionController.text.trim();
    if (mounted) setState(() => _listeningProblem = true);
    await _speechService.start(
      localeId: _problemLocale,
      onResult: (words, isFinal) {
        print('UI received words: "$words"');
        final prefix = _problemBaseText.isEmpty ? '' : '$_problemBaseText ';
        _problemDescriptionController.text = '$prefix$words';
        _problemDescriptionController.selection = TextSelection.fromPosition(
          TextPosition(offset: _problemDescriptionController.text.length),
        );
        if (mounted) {
          setState(() => _problemPartial = words);
        }
        if (isFinal && mounted) {
          _analyzeText(words);
          setState(() {
            _listeningProblem = false;
            _problemPartial = '';
          });
        }
      },
    );
  }

  void _analyzeText(String text) {
    if (text.isEmpty) return;
    final lowerText = text.toLowerCase();
    bool updated = false;

    // Helper to capitalize first letter
    String capitalize(String s) {
      if (s.isEmpty) return s;
      return s[0].toUpperCase() + s.substring(1);
    }

    // 1. Analyze Brand (Marca)
    final commonBrands = [
      'samsung',
      'apple',
      'motorola',
      'xiaomi',
      'lg',
      'sony',
      'dell',
      'hp',
      'lenovo',
      'asus',
      'acer',
      'philips',
      'consul',
      'brastemp',
      'electrolux',
      'arno',
      'mondial',
      'britânia',
      'epson',
      'canon',
      'hp',
      'multilaser',
      'positivo',
    ];

    String? detectedBrand;
    // Explicit 'marca' check first (stronger signal)
    final marcaMatch = RegExp(r'marca\s+([\w\d]+)').firstMatch(lowerText);
    if (marcaMatch != null) {
      detectedBrand = marcaMatch.group(1);
    } else {
      // Implicit check from list
      for (final brand in commonBrands) {
        if (lowerText.contains(brand)) {
          detectedBrand = brand;
          break; // Stop at first match
        }
      }
    }

    if (detectedBrand != null && _brandController.text.isEmpty) {
      _brandController.text = capitalize(detectedBrand);
      updated = true;
    }

    // 2. Analyze Model (Modelo)
    // Capture until next keyword or end of string.
    // We add more stop words to prevent capturing "modelo x com defeito y" as "x com defeito y"
    final stopWords = [
      'marca',
      'defeito',
      'problema',
      'dia',
      'para',
      'agendar',
      'prioridade',
      'urgente',
      'gravíssimo',
      'alta',
      'baixa',
      'média',
      'normal',
      'simples',
    ];
    final stopWordsPattern = stopWords.join('|');

    final modeloMatch = RegExp(
      r'modelo\s+(.+?)(?=\s+(?:' + stopWordsPattern + r')|$)',
      caseSensitive: false,
      dotAll: false,
    ).firstMatch(lowerText);

    if (modeloMatch != null) {
      final model = modeloMatch.group(1)!.trim();
      // Filter out small noise
      if (model.isNotEmpty &&
          model.length > 1 &&
          _modelController.text.isEmpty) {
        _modelController.text = capitalize(model);
        updated = true;
      }
    }

    // 3. Analyze Priority (Prioridade)
    String? detectedPriority;
    if (lowerText.contains('urgente') ||
        lowerText.contains('gravíssimo') ||
        lowerText.contains('prioridade alta') ||
        lowerText.contains('alta prioridade')) {
      detectedPriority = 'ALTA';
    } else if (lowerText.contains('prioridade baixa') ||
        lowerText.contains('simples') ||
        lowerText.contains('tranquilo') ||
        lowerText.contains('baixa prioridade')) {
      detectedPriority = 'BAIXA';
    } else if (lowerText.contains('prioridade média') ||
        lowerText.contains('normal') ||
        lowerText.contains('média prioridade')) {
      detectedPriority = 'MEDIA';
    }

    if (detectedPriority != null && _priority != detectedPriority) {
      setState(() => _priority = detectedPriority!);
      updated = true;
    }

    // 4. Analyze Date (Data)
    DateTime? detectedDate;

    // Relative keywords
    if (lowerText.contains('amanhã')) {
      detectedDate = DateTime.now().add(const Duration(days: 1));
    } else if (lowerText.contains('hoje')) {
      detectedDate = DateTime.now();
    } else {
      // Weekdays
      final weekdays = {
        'segunda': DateTime.monday,
        'terça': DateTime.tuesday,
        'terca': DateTime.tuesday,
        'quarta': DateTime.wednesday,
        'quinta': DateTime.thursday,
        'sexta': DateTime.friday,
        'sábado': DateTime.saturday,
        'sabado': DateTime.saturday,
        'domingo': DateTime.sunday,
      };

      for (final entry in weekdays.entries) {
        if (lowerText.contains(entry.key)) {
          final now = DateTime.now();
          final todayWeekday = now.weekday;
          final targetWeekday = entry.value;

          // Calculate days until target
          int daysUntil = targetWeekday - todayWeekday;
          if (daysUntil <= 0) {
            daysUntil += 7; // Next week occurrence
          }

          // Handle "próxima" (start searching AFTER the first occurrence)
          // E.g. If today is Monday, "próxima segunda" usually means next week's Monday (7 days),
          // but "segunda" might mean today? Context matters.
          // Let's assume: "segunda" = coming one. "próxima segunda" = coming one + 7 days?
          // NO, usually "próxima segunda" is just the coming one if we are far away,
          // or the *next* next if we are close.
          // Let's keep it simple: "próxima" adds 7 days if found before the day name?
          // Actually, "próxima segunda" usually just emphasizes the coming one in Portuguese context
          // UNLESS we are already on Sunday, then "segunda" is tomorrow, "próxima" is +8 days.
          // Let's stick to: Find next occurrence. If "próxima" is detected and the next occurrence is very close (e.g. tomorrow), add 7?
          // Or simpler: Just find next occurrence.

          if (lowerText.contains('próxima ${entry.key}') ||
              lowerText.contains('proxima ${entry.key}')) {
            // If user explicitly says "next", ensure at least a buffer?
            // Logic: If today is Sunday(7), "Próxima Segunda"(1) is day+1.
            // If today is Monday(1), "Próxima Segunda" is day+7.
            // Let's just blindly rely on the calculated next occurrence for now,
            // unless we want to support "na outra segunda".
          }

          detectedDate = now.add(Duration(days: daysUntil));
          break;
        }
      }
    }

    // Explicit date 'dia 15'
    if (detectedDate == null) {
      final dateMatch = RegExp(
        r'dia\s+(\d{1,2})(?:\/(\d{1,2}))?',
      ).firstMatch(lowerText);
      if (dateMatch != null) {
        final now = DateTime.now();
        final day = int.parse(dateMatch.group(1)!);
        final month = dateMatch.group(2) != null
            ? int.parse(dateMatch.group(2)!)
            : now.month;
        var year = now.year;
        detectedDate = DateTime(year, month, day, now.hour, now.minute);
      }
    }

    // 5. Analyze Time (Horário)
    TimeOfDay? detectedTime;

    // Regex for time: "às 14h", "as 14:30", "14h30", "14:00"
    // We look for patterns like: (às|as)\s*(\d{1,2})[:hH]?(\d{2})?
    final timeMatch = RegExp(
      r'(?:às|as|hora|horas)\s*(\d{1,2})(?:[:hH](\d{2}))?',
      caseSensitive: false,
    ).firstMatch(lowerText);

    if (timeMatch != null) {
      final hour = int.parse(timeMatch.group(1)!);
      final minute = timeMatch.group(2) != null
          ? int.parse(timeMatch.group(2)!)
          : 0;
      if (hour >= 0 && hour <= 23 && minute >= 0 && minute <= 59) {
        detectedTime = TimeOfDay(hour: hour, minute: minute);
      }
    }

    if (detectedTime != null) {
      final baseDate = detectedDate ?? _scheduledFor ?? DateTime.now();
      final newDateTime = DateTime(
        baseDate.year,
        baseDate.month,
        baseDate.day,
        detectedTime.hour,
        detectedTime.minute,
      );

      if (_scheduledFor == null || _scheduledFor != newDateTime) {
        setState(() => _scheduledFor = newDateTime);
        updated = true;
      }
    } else if (detectedDate != null) {
      // Only date changed, preserve existing time or default to 08:00
      final existingTime = _scheduledFor != null
          ? TimeOfDay(hour: _scheduledFor!.hour, minute: _scheduledFor!.minute)
          : const TimeOfDay(hour: 8, minute: 0);

      final newDateTime = DateTime(
        detectedDate.year,
        detectedDate.month,
        detectedDate.day,
        existingTime.hour,
        existingTime.minute,
      );

      if (_scheduledFor == null || _scheduledFor != newDateTime) {
        setState(() => _scheduledFor = newDateTime);
        updated = true;
      }
    }

    if (updated) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Dados extraídos do texto automaticamente ✨'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: AppTypography.overline.copyWith(
          color: isDark ? AppColors.slate400 : AppColors.slate500,
        ),
      ),
    );
  }

  Widget _buildSelectionCard<T>({
    required T value,
    required T selectedValue,
    required String label,
    required IconData icon,
    required Function(T) onSelected,
    required bool isDark,
  }) {
    final isSelected = value == selectedValue;
    final color = isSelected
        ? AppColors.primary
        : (isDark ? AppColors.surfaceDarkTheme : Colors.white);
    final textColor = isSelected
        ? Colors.white
        : (isDark ? AppColors.slate300 : AppColors.slate700);

    return Expanded(
      child: GestureDetector(
        onTap: () => onSelected(value),
        child: GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          borderRadius: 12,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: isSelected ? Colors.white : AppColors.primary),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: AppTypography.captionSmall.copyWith(
                  color: textColor,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLocaleSelector(AppLocalizations l10n) {
    final label = _problemLocale == 'en_US'
        ? l10n.englishUS
        : l10n.portugueseBrazil;
    return PopupMenuButton<String>(
      onSelected: (value) {
        if (mounted) {
          setState(() => _problemLocale = value);
        }
        VoicePreferences.setLocale(value);
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: 'pt_BR', child: Text(l10n.portugueseBrazil)),
        PopupMenuItem(value: 'en_US', child: Text(l10n.englishUS)),
      ],
      child: OutlinedButton.icon(
        onPressed: null,
        icon: const Icon(Icons.language),
        label: Text(label),
      ),
    );
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // No token check needed for Firestore updates usually, unless we want to reload on auth change
    // For now, _loadData is called in initState. we can keep it simple.
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final equipments = await FirestoreEquipmentService.getAll();
      final checklists = await FirestoreChecklistService.getAll();
      final technicians = await FirestoreTechnicianService.getAll();
      final serviceFavoriteIds = await FirestoreTechnicianService.getFavorites();
      if (!mounted) return;

      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final favoriteIds = {
        ...userProvider.favoriteTechnicianUids,
        ...serviceFavoriteIds,
      };

      setState(() {
        _equipments = equipments;
        _checklists = checklists;
        _technicians = technicians;
        for (var tech in _technicians) {
          tech.isFavorite = favoriteIds.contains(tech.id);
        }
        _technicians.sort((a, b) {
          if (a.isFavorite && !b.isFavorite) return -1;
          if (!a.isFavorite && b.isFavorite) return 1;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });

        if (widget.orderToEdit != null) {
          final o = widget.orderToEdit!;
          _priority = o.priority;
          _orderType = o.orderType;
          _scheduledFor = o.dataPrevista;
          _selectedTechnicianId = o.responsavel?.id ?? 'none';
          _problemDescriptionController.text = o.problemDescription ?? '';
          _brandController.text = o.equipmentBrand ?? '';
          _modelController.text = o.equipmentModel ?? '';
          if (o.equipamento.id.isNotEmpty) {
            _selectedEquipment = _equipments.where((e) => e.id == o.equipamento.id).firstOrNull;
            if (_selectedEquipment != null) {
              if (_selectedEquipment!.latitude != null) _latController.text = _selectedEquipment!.latitude!.toString();
              if (_selectedEquipment!.longitude != null) _longController.text = _selectedEquipment!.longitude!.toString();
              if (_selectedEquipment!.localizacao != null) _addressController.text = _selectedEquipment!.localizacao!;
            }
          }
          if (o.checklist.id.isNotEmpty) {
            _selectedChecklist = _checklists.where((c) => c.id == o.checklist.id).firstOrNull;
          }
        }
      });
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.errorLoadingData(e.toString())),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveOrder() async {
    final l10n = AppLocalizations.of(context)!;
    final needsChecklist = _orderType == 'MANUTENCAO';
    if ((needsChecklist && _selectedEquipment == null) ||
        (needsChecklist && _selectedChecklist == null)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.selectEquipmentChecklist)));
      return;
    }
    if (!needsChecklist && _problemDescriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.problemDescriptionRequired)));
      return;
    }
    if (!needsChecklist && _brandController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.brandRequired)));
      return;
    }
    if (!needsChecklist && _modelController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.modelRequired)));
      return;
    }
    setState(() => _isSaving = true);
    try {
      final equipmentId = _selectedEquipment?.id;
      final clienteId = _selectedEquipment?.cliente?.id;
      final responsavelId = (_selectedTechnicianId == null || _selectedTechnicianId == 'none')
          ? null
          : _selectedTechnicianId;

      Map<String, dynamic>? responsavelData;
      if (responsavelId != null) {
        final userId = Provider.of<UserProvider>(context, listen: false).id;
        final userName = Provider.of<UserProvider>(context, listen: false).name;
        if (responsavelId == userId) {
          responsavelData = {'id': userId, 'name': userName ?? 'Eu'};
        } else {
          final tech = _technicians.where((t) => t.id == responsavelId).firstOrNull;
          if (tech != null) {
            responsavelData = {'id': tech.id, 'name': tech.name};
          } else {
            responsavelData = {'id': responsavelId, 'name': 'Técnico'};
          }
        }
      }

      // Update equipment location if changed
      if (_selectedEquipment != null) {
        final double? newLat = double.tryParse(_latController.text);
        final double? newLong = double.tryParse(_longController.text);
        final String newAddr = _addressController.text.trim();

        if (newLat != _selectedEquipment!.latitude ||
            newLong != _selectedEquipment!.longitude ||
            newAddr != (_selectedEquipment!.localizacao ?? '')) {
          await FirestoreEquipmentService.updateEquipamento(
            id: _selectedEquipment!.id,
            nome: _selectedEquipment!.nome,
            latitude: newLat,
            longitude: newLong,
            localizacao: newAddr,
          );
        }
      }

      if (widget.orderToEdit != null) {
        await FirestoreOrderService.updateOrderFields(
          orderId: widget.orderToEdit!.id,
          fields: {
            if (equipmentId != null) 'equipamentoId': equipmentId,
            if (needsChecklist && _selectedChecklist != null) 'checklistId': _selectedChecklist!.id,
            if (clienteId != null) 'clienteId': clienteId,
            'responsavelId': responsavelId,
            'prioridade': _priority,
            if (_scheduledFor != null) 'dataPrevista': Timestamp.fromDate(_scheduledFor!),
            'tipo': _orderType,
            if (!needsChecklist) 'problemDescription': _problemDescriptionController.text,
            if (!needsChecklist) 'equipmentBrand': _brandController.text,
            if (!needsChecklist) 'equipmentModel': _modelController.text,
            if (_selectedEquipment != null) 'equipamento': _selectedEquipment!.toMap(),
            if (needsChecklist && _selectedChecklist != null) 'checklist': _selectedChecklist!.toMap(),
            if (_selectedEquipment?.cliente != null) 'cliente': _selectedEquipment!.cliente!.toMap(),
            if (responsavelData != null) 'responsavel': responsavelData,
          },
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ordem de serviço atualizada com sucesso!'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context, true);
        return;
      }

      await FirestoreOrderService.create(
        equipamentoId: equipmentId,
        checklistId: needsChecklist ? _selectedChecklist!.id : null,
        clienteId: clienteId,
        responsavelId: responsavelId,
        prioridade: _priority,
        dataPrevista: _scheduledFor,
        orderType: _orderType,
        problemDescription: needsChecklist
            ? null
            : _problemDescriptionController.text,
        equipmentBrand: needsChecklist ? null : _brandController.text,
        equipmentModel: needsChecklist ? null : _modelController.text,
        equipamentoData: _selectedEquipment?.toMap(),
        checklistData: needsChecklist ? _selectedChecklist!.toMap() : null,
        clienteData: _selectedEquipment?.cliente?.toMap(),
        responsavelData: responsavelData,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.orderCreatedSuccess),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      final raw = e.toString();
      final isTechError =
          _selectedTechnicianId != null &&
          _selectedTechnicianId != 'none' &&
          (raw.contains('400') ||
              raw.contains('422') ||
              raw.contains('responsavel') ||
              raw.contains('tecnico'));
      final message = isTechError
          ? l10n.serverRejectedTechnician
          : l10n.errorCreatingOrder(raw);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _scheduledFor ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        final existingTime = _scheduledFor != null
            ? TimeOfDay(
                hour: _scheduledFor!.hour,
                minute: _scheduledFor!.minute,
              )
            : const TimeOfDay(hour: 8, minute: 0);

        _scheduledFor = DateTime(
          picked.year,
          picked.month,
          picked.day,
          existingTime.hour,
          existingTime.minute,
        );
      });
    }
  }

  Future<void> _pickTime() async {
    final now = TimeOfDay.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: _scheduledFor != null
          ? TimeOfDay(hour: _scheduledFor!.hour, minute: _scheduledFor!.minute)
          : now,
    );

    if (picked != null) {
      final baseDate = _scheduledFor ?? DateTime.now();
      setState(() {
        _scheduledFor = DateTime(
          baseDate.year,
          baseDate.month,
          baseDate.day,
          picked.hour,
          picked.minute,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final needsChecklist = _orderType == 'MANUTENCAO';

    return Scaffold(
      backgroundColor: AppColors.backgroundDarkTheme,
      appBar: AppBar(title: Text(l10n.createServiceOrderTitle), elevation: 0),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 120),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 850),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                      // --- FAST TRACK ---
                      _buildSectionHeader(l10n.equipmentLabel, isDark),
                      _buildEquipmentSelector(l10n, isDark),
                      if (_selectedEquipment != null) ...[
                        const SizedBox(height: 12),
                        _buildEquipmentLocationSection(l10n, isDark),
                      ],

                      _buildSectionHeader(l10n.orderDetailsHeading, isDark),
                      TextFormField(
                        controller: _problemDescriptionController,
                        maxLines: 3,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: l10n.problemDescriptionLabel,
                          hintText: l10n.problemDescriptionHint,
                          labelStyle: const TextStyle(color: AppColors.textSecondary),
                          hintStyle: const TextStyle(color: AppColors.textDisabled),
                          filled: true,
                          fillColor: AppColors.inputBackground,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _listeningProblem ? Icons.mic : Icons.mic_none,
                              color: _listeningProblem ? Colors.redAccent : Colors.grey,
                            ),
                            onPressed: _speechAvailable ? _toggleProblemDictation : null,
                            tooltip: 'Ditar',
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.inputBorder),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.inputBorder),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.inputBorderFocused),
                          ),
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
                                child: TextFormField(
                                  controller: _brandController,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: InputDecoration(
                                    labelText: l10n.brandLabel,
                                    labelStyle: const TextStyle(color: AppColors.textSecondary),
                                    filled: true,
                                    fillColor: AppColors.inputBackground,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(color: AppColors.inputBorder),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(color: AppColors.inputBorder),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(color: AppColors.inputBorderFocused),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _modelController,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: InputDecoration(
                                    labelText: l10n.modelLabel,
                                    labelStyle: const TextStyle(color: AppColors.textSecondary),
                                    filled: true,
                                    fillColor: AppColors.inputBackground,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(color: AppColors.inputBorder),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(color: AppColors.inputBorder),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(color: AppColors.inputBorderFocused),
                                    ),
                                  ),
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
                                child: GlassCard(
                                  padding: const EdgeInsets.all(16),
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
                                child: GlassCard(
                                  padding: const EdgeInsets.all(16),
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
                      ],
                    ),
                  ),
                ),
              ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: _buildBottomAction(l10n, isDark),
                ),
              ],
            ),
    );
  }

  
  Widget _buildEquipmentSelector(AppLocalizations l10n, bool isDark) {
    return Row(
      children: [
        Expanded(
          child: GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            borderRadius: 8,
            child: DropdownButtonHideUnderline(
              child: DropdownButton<Equipamento>(
                value: _selectedEquipment,
                hint: Row(
                  children: [
                    IconButton(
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
                    ),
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
          ),
        ),
        const SizedBox(width: 8),
        Container(
          height: 48,
          width: 48,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () async {
                final newEquip = await Navigator.push<dynamic>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AddEditEquipmentScreen(),
                  ),
                );
                if (newEquip != null && newEquip is Equipamento) {
                  setState(() => _isLoading = true);
                  try {
                    final equipments = await FirestoreEquipmentService.getAll();
                    setState(() {
                      _equipments = equipments;
                      try {
                        _selectedEquipment = _equipments.firstWhere((e) => e.id == newEquip.id);
                      } catch (_) {
                        _equipments.add(newEquip);
                        _selectedEquipment = newEquip;
                      }
                      if (_selectedEquipment != null) {
                        _latController.text = _selectedEquipment!.latitude?.toString() ?? '';
                        _longController.text = _selectedEquipment!.longitude?.toString() ?? '';
                        _addressController.text = _selectedEquipment!.localizacao ?? '';
                      }
                    });
                  } catch (_) {
                    setState(() {
                      _equipments.add(newEquip);
                      _selectedEquipment = newEquip;
                      _latController.text = newEquip.latitude?.toString() ?? '';
                      _longController.text = newEquip.longitude?.toString() ?? '';
                      _addressController.text = newEquip.localizacao ?? '';
                    });
                  } finally {
                    setState(() => _isLoading = false);
                  }
                }
              },
              child: const Icon(
                Icons.add,
                color: AppColors.primary,
                size: 24,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChecklistSelector(AppLocalizations l10n, bool isDark) {
    return Row(
      children: [
        Expanded(
          child: GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            borderRadius: 8,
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
          ),
        ),
        const SizedBox(width: 8),
        Container(
          height: 48,
          width: 48,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () async {
                final newChecklist = await Navigator.push<dynamic>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CreateChecklistTemplateScreen(),
                  ),
                );
                if (newChecklist != null && newChecklist is Checklist) {
                  setState(() => _isLoading = true);
                  try {
                    final checklists = await FirestoreChecklistService.getAll();
                    setState(() {
                      _checklists = checklists;
                      try {
                        _selectedChecklist = _checklists.firstWhere((c) => c.id == newChecklist.id);
                      } catch (_) {
                        _checklists.add(newChecklist);
                        _selectedChecklist = newChecklist;
                      }
                    });
                  } catch (_) {
                    setState(() {
                      _checklists.add(newChecklist);
                      _selectedChecklist = newChecklist;
                    });
                  } finally {
                    setState(() => _isLoading = false);
                  }
                }
              },
              child: const Icon(
                Icons.add,
                color: AppColors.primary,
                size: 24,
              ),
            ),
          ),
        ),
      ],
    );
  }
Widget _buildVoiceInputRow(AppLocalizations l10n, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilterChip(
              label: Text(_listeningProblem ? l10n.listening : l10n.voiceInput),
              selected: _listeningProblem,
              onSelected: _speechAvailable
                  ? (_) => _toggleProblemDictation()
                  : null,
              avatar: Icon(
                _listeningProblem ? Icons.mic : Icons.mic_none,
                size: 18,
                color: _listeningProblem ? Colors.white : AppColors.primary,
              ),
              selectedColor: AppColors.primary,
              labelStyle: TextStyle(
                color: _listeningProblem ? Colors.white : AppColors.primary,
              ),
            ),
            _buildLocaleSelector(l10n),
          ],
        ),
        if (!_speechAvailable) ...[
          const SizedBox(height: 4),
          Text(
            l10n.voiceNotAvailable,
            style: AppTypography.captionSmall.copyWith(
              color: AppColors.danger,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
        if (_problemPartial.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            '${l10n.transcribing}: $_problemPartial',
            style: AppTypography.captionSmall.copyWith(
              color: isDark ? AppColors.slate400 : AppColors.slate500,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _openTechnicianSearch() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TechniciansScreen(
          isSelectionMode: true,
          selectedTechnicianId: _selectedTechnicianId,
        ),
      ),
    );

    if (result != null && result is String && mounted) {
      setState(() => _selectedTechnicianId = result);
      await _ensureTechnicianInList(result);
    }
  }

  Future<void> _ensureTechnicianInList(String techId) async {
    if (techId == 'none') return;
    if (_technicians.any((t) => t.id == techId)) return;
    try {
      final updatedTechs = await FirestoreTechnicianService.getAll();
      if (mounted) {
        final userProvider = Provider.of<UserProvider>(context, listen: false);
        final favoriteIds = userProvider.favoriteTechnicianUids.toSet();
        setState(() {
          _technicians = updatedTechs;
          for (var tech in _technicians) {
            tech.isFavorite = favoriteIds.contains(tech.id);
          }
          _technicians.sort((a, b) {
            if (a.isFavorite && !b.isFavorite) return -1;
            if (!a.isFavorite && b.isFavorite) return 1;
            return a.name.toLowerCase().compareTo(b.name.toLowerCase());
          });
        });
      }
    } catch (_) {}
  }

  String? _selectedTechnicianName(AppLocalizations l10n, String? userId, String? userName) {
    if (_selectedTechnicianId == null || _selectedTechnicianId == 'none') return null;
    if (_selectedTechnicianId == userId) {
      return userName != null ? l10n.meWithName(userName) : l10n.meLabel;
    }
    final tech = _technicians.where((t) => t.id == _selectedTechnicianId).firstOrNull;
    if (tech != null) return tech.name;
    return 'Técnico selecionado';
  }

  Widget _buildTechnicianSelection(AppLocalizations l10n, bool isDark) {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final userId = userProvider.id;
    final userName = userProvider.name;
    final selectedName = _selectedTechnicianName(l10n, userId, userName);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_technicians.any((t) => t.isFavorite)) ...[
          SizedBox(
            height: 70,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                // Quick Assign to Me
                _buildQuickTechAvatar(
                  id: userId ?? 'me',
                  name: l10n.meLabel,
                  isSelected: _selectedTechnicianId == userId,
                  isDark: isDark,
                  onTap: () => setState(() => _selectedTechnicianId = userId),
                ),
                ..._technicians
                    .where((t) => t.isFavorite && t.id != userId)
                    .map(
                      (tech) => _buildQuickTechAvatar(
                        id: tech.id,
                        name: tech.name,
                        imageUrl: tech.avatarUrl,
                        isSelected: _selectedTechnicianId == tech.id,
                        isDark: isDark,
                        onTap: () =>
                            setState(() => _selectedTechnicianId = tech.id),
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          borderRadius: 8,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _openTechnicianSearch,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Icon(
                      selectedName != null ? Icons.check_circle : Icons.search,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        selectedName != null ? 'Técnico: $selectedName' : l10n.searchTechnicians,
                        style: AppTypography.bodyText.copyWith(
                          color: isDark ? Colors.white : AppColors.textPrimary,
                          fontWeight: selectedName != null ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ),
                    if (selectedName != null)
                      IconButton(
                        icon: const Icon(Icons.close, size: 18, color: AppColors.slate400),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => setState(() => _selectedTechnicianId = 'none'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          borderRadius: 8,
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedTechnicianId,
              hint: Row(
                children: [
                  const Icon(
                    Icons.person_outline,
                    color: AppColors.slate500,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    l10n.responsibleTechnician,
                    style: TextStyle(color: AppColors.slate400),
                  ),
                ],
              ),
              isExpanded: true,
              dropdownColor: isDark ? AppColors.surfaceDarkTheme : Colors.white,
              style: AppTypography.bodyText.copyWith(
                color: isDark ? Colors.white : AppColors.textPrimary,
              ),
              icon: const Icon(Icons.unfold_more, color: AppColors.slate500),
              items: _buildTechnicianItems(),
              onChanged: (value) {
                setState(() => _selectedTechnicianId = value);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickTechAvatar({
    required String id,
    required String name,
    String? imageUrl,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(right: 16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  width: 2,
                ),
              ),
              child: CircleAvatar(
                radius: 20,
                backgroundColor: isDark
                    ? AppColors.slate800
                    : AppColors.slate200,
                backgroundImage: imageUrl != null
                    ? NetworkImage(imageUrl)
                    : null,
                child: imageUrl == null
                    ? Text(
                        name[0].toUpperCase(),
                        style: TextStyle(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.slate500,
                        ),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              name.split(' ')[0],
              style: AppTypography.captionSmall.copyWith(
                color: isSelected ? AppColors.primary : AppColors.slate500,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomAction(AppLocalizations l10n, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.backgroundDarkTheme,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            offset: const Offset(0, -4),
            blurRadius: 10,
          ),
        ],
      ),
      child: ActionButton(
        onPressed: _isSaving ? () {} : _saveOrder,
        label: l10n.createOrder,
        isExpanded: true,
      ),
    );
  }

  List<DropdownMenuItem<String>> _buildTechnicianItems() {
    final l10n = AppLocalizations.of(context)!;
    final items = <DropdownMenuItem<String>>[
      DropdownMenuItem(value: 'none', child: Text(l10n.doNotAssignNow)),
    ];
    final userId = Provider.of<UserProvider>(context, listen: false).id;
    final userName = Provider.of<UserProvider>(context, listen: false).name;
    if (userId != null) {
      items.add(
        DropdownMenuItem(
          value: userId,
          child: Text(
            userName != null ? l10n.meWithName(userName) : l10n.meLabel,
          ),
        ),
      );
    } else {
      items.add(
        DropdownMenuItem(
          value: 'self_unavailable',
          enabled: false,
          child: Text(l10n.meUnavailable),
        ),
      );
    }
    for (final tech in _technicians) {
      if (tech.id == userId) continue;
      final label = tech.role.isNotEmpty
          ? '${tech.name} • ${tech.role}'
          : tech.name;
      items.add(DropdownMenuItem(value: tech.id, child: Text(label)));
    }
    if (_selectedTechnicianId != null &&
        _selectedTechnicianId != 'none' &&
        !items.any((item) => item.value == _selectedTechnicianId)) {
      final tech = _technicians.where((t) => t.id == _selectedTechnicianId).firstOrNull;
      items.add(
        DropdownMenuItem(
          value: _selectedTechnicianId!,
          child: Text(tech != null ? tech.name : 'Técnico Selecionado'),
        ),
      );
    }
    return items;
  }

  Widget _buildEquipmentLocationSection(AppLocalizations l10n, bool isDark) {
    bool hasCoords =
        _latController.text.isNotEmpty && _longController.text.isNotEmpty;

    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.location_on, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Localização do Equipamento',
                style: AppTypography.subtitle2.copyWith(
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (hasCoords)
            Text(
              'Lat: ${_latController.text}, Long: ${_longController.text}',
              style: AppTypography.bodyTextSmall.copyWith(
                color: isDark ? AppColors.slate300 : AppColors.slate600,
              ),
            )
          else
            Text(
              'Localização não definida',
              style: AppTypography.bodyTextSmall.copyWith(
                color: AppColors.danger,
              ),
            ),
          const SizedBox(height: 8),
          Text(
            _addressController.text.isNotEmpty
                ? _addressController.text
                : 'Sem endereço vinculado',
            style: AppTypography.caption.copyWith(
              color: isDark ? AppColors.slate400 : AppColors.slate500,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ActionButton(
                  onPressed: _isCapturingLocation ? () {} : _getCurrentLocation,
                  label: _isCapturingLocation ? 'Capturando...' : 'Usar GPS',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ActionButton(
                  onPressed: _isSearchingAddress ? () {} : _searchLocationByAddress,
                  label: 'Endereço',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isCapturingLocation = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw Exception('GPS desativado');

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Permissão negada');
        }
      }

      final position = await Geolocator.getCurrentPosition();
      setState(() {
        _latController.text = position.latitude.toString();
        _longController.text = position.longitude.toString();
      });

      // Try reverse geocode
      final result = await GeocodingService.reverseGeocode(
        position.latitude,
        position.longitude,
      );
      if (result != null && mounted) {
        setState(() => _addressController.text = result.displayName);
      }
    } catch (e) {
      _showSnack('Erro ao capturar GPS: $e');
    } finally {
      if (mounted) setState(() => _isCapturingLocation = false);
    }
  }

  Future<void> _searchLocationByAddress() async {
    final controller = TextEditingController(text: _addressController.text);

    final result = await showDialog<GeocodingResult>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Buscar Endereço'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'Digite o endereço...',
            suffixIcon: VoiceSuffixIcon(controller: controller),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final results = await GeocodingService.searchAddress(
                controller.text,
              );
              if (results.isNotEmpty && context.mounted) {
                Navigator.pop(context, results.first);
              } else if (context.mounted) {
                _showSnack('Endereço não encontrado');
              }
            },
            child: const Text('Buscar'),
          ),
        ],
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _latController.text = result.lat.toString();
        _longController.text = result.lon.toString();
        _addressController.text = result.displayName;
      });
    }
  }
}
