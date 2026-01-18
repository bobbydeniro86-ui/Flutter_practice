import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'controllers/date_math.dart';
import 'controllers/event_store.dart';
import 'models/event.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AgeApp());
}

class AgeApp extends StatelessWidget {
  const AgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const CupertinoApp(
      title: 'age',
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(
        brightness: Brightness.dark,
        primaryColor: AppColors.mint,
        scaffoldBackgroundColor: AppColors.background,
        textTheme: CupertinoTextThemeData(
          textStyle: TextStyle(
            color: AppColors.primaryText,
            fontSize: 15,
            fontWeight: FontWeight.w300,
            letterSpacing: 0.15,
          ),
        ),
      ),
      home: AgeHomePage(),
    );
  }
}

class AgeHomePage extends StatefulWidget {
  const AgeHomePage({super.key});

  @override
  State<AgeHomePage> createState() => _AgeHomePageState();
}

class _AgeHomePageState extends State<AgeHomePage> {
  final EventStore _store = EventStore();
  DateTime _referenceDate = DateMath.stripTime(DateTime.now());
  List<EventRecord> _events = <EventRecord>[];
  bool _loading = true;
  bool _isSaving = false;

  late FixedExtentScrollController _dayController;
  late FixedExtentScrollController _monthController;
  late FixedExtentScrollController _yearController;

  List<int> get _years => List<int>.generate(
      DateMath.maxYear - DateMath.minYear + 1, (int i) => DateMath.minYear + i);

  void _safeSetState(VoidCallback fn) {
    if (!mounted) return;
    setState(fn);
  }

  @override
  void initState() {
    super.initState();
    _dayController =
        FixedExtentScrollController(initialItem: _referenceDate.day - 1);
    _monthController =
        FixedExtentScrollController(initialItem: _referenceDate.month - 1);
    _yearController = FixedExtentScrollController(
        initialItem: _referenceDate.year - DateMath.minYear);
    _bootstrap();
  }

  @override
  void dispose() {
    _dayController.dispose();
    _monthController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final List<EventRecord> storedEvents = await _store.loadEvents();
      final DateTime? storedRef = await _store.loadReferenceDate();
      final DateTime today = DateMath.stripTime(DateTime.now());
      // If stored date is outdated (not today), reset to today
      final DateTime ref = (storedRef != null && storedRef != today)
          ? today
          : (storedRef ?? today);

      // Initialize order for events that don't have one (migration from old data)
      int maxOrder = 0;
      for (final event in storedEvents) {
        if (event.order > maxOrder) {
          maxOrder = event.order;
        }
      }

      // If maxOrder is 0, we need to check if this is truly old data or just single event
      bool needsMigration = false;
      final List<EventRecord> migratedEvents = <EventRecord>[];
      for (int i = 0; i < storedEvents.length; i++) {
        final EventRecord event = storedEvents[i];
        if (event.order == 0 && maxOrder == 0 && storedEvents.length > 1) {
          // Multiple events with no order field = old data, needs migration
          needsMigration = true;
          migratedEvents.add(event.copyWith(order: i));
        } else if (event.order == 0 &&
            maxOrder == 0 &&
            storedEvents.length == 1) {
          // Single event, order 0 is valid
          migratedEvents.add(event);
        } else {
          migratedEvents.add(event);
        }
      }

      // If we had to migrate, save the updated events
      if (needsMigration) {
        try {
          await _store.saveEvents(migratedEvents);
        } catch (_) {
          // Fallback silently if migration save fails
        }
      }

      // If the date was outdated and reset to today, save it
      if (storedRef != null && storedRef != today) {
        try {
          await _store.saveReferenceDate(today);
        } catch (_) {
          // Fallback silently if date save fails
        }
      }

      _safeSetState(() {
        _events = migratedEvents;
        _referenceDate = DateMath.stripTime(ref);
        _loading = false;
      });
      _syncControllers(_referenceDate, animate: false);
    } catch (_) {
      if (mounted) {
        _safeSetState(() {
          _loading = false;
        });
        await _showMessage('Failed to load data');
      }
    }
  }

  void _syncControllers(DateTime date, {bool animate = true}) {
    final DateTime normalized = DateMath.stripTime(date);
    final int dayIndex = normalized.day - 1;
    final int monthIndex = normalized.month - 1;
    int yearIndex = normalized.year - DateMath.minYear;
    bool yearClamped = false;
    if (yearIndex < 0) {
      yearIndex = 0;
      yearClamped = true;
    }
    if (yearIndex >= _years.length) {
      yearIndex = _years.length - 1;
      yearClamped = true;
    }
    if (yearClamped) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          final int clampedYear = DateMath.minYear + yearIndex;
          _showMessage(
              'Year adjusted to $clampedYear (valid range: ${DateMath.minYear}-${DateMath.maxYear})');
        }
      });
    }
    if (!_dayController.hasClients ||
        !_monthController.hasClients ||
        !_yearController.hasClients) {
      return;
    }

    if (animate && mounted) {
      _dayController.animateToItem(dayIndex,
          duration: const Duration(milliseconds: 150), curve: Curves.easeOut);
      _monthController.animateToItem(monthIndex,
          duration: const Duration(milliseconds: 150), curve: Curves.easeOut);
      _yearController.animateToItem(yearIndex,
          duration: const Duration(milliseconds: 150), curve: Curves.easeOut);
    } else {
      _dayController.jumpToItem(dayIndex);
      _monthController.jumpToItem(monthIndex);
      _yearController.jumpToItem(yearIndex);
    }
  }

  Future<void> _addEvent() async {
    final _EventDraft? draft =
        await _openEventEditor(initialDate: DateTime.now());
    if (draft == null) return;

    // Check for duplicate events (same name and date)
    final bool isDuplicate =
        _events.any((e) => e.name == draft.name && e.date == draft.date);
    if (isDuplicate) {
      await _showMessage('This event already exists');
      return;
    }

    _safeSetState(() {
      _isSaving = true;
    });

    // Determine order based on placement preference
    int newOrder;
    if (_events.isEmpty) {
      newOrder = 0;
    } else if (draft.addOnTop) {
      final int minOrder = _events.fold<int>(_events.first.order,
          (min, event) => event.order < min ? event.order : min);
      newOrder = minOrder - 1;
    } else {
      newOrder = _events.fold<int>(_events.first.order,
              (max, event) => event.order > max ? event.order : max) +
          1;
    }

    final EventRecord newEvent =
        _store.createEvent(draft.name, draft.date).copyWith(order: newOrder);
    final List<EventRecord> previousEvents = _events;
    _safeSetState(() {
      _events = draft.addOnTop
          ? <EventRecord>[newEvent, ..._events]
          : <EventRecord>[..._events, newEvent];
    });
    try {
      await _store.saveEvents(_events);
    } catch (_) {
      if (mounted) {
        _safeSetState(() {
          _events = previousEvents;
        });
        await _showMessage('Failed to save event');
      }
    } finally {
      if (mounted) {
        _safeSetState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _editEvent(EventRecord event, String eventId) async {
    final _EventDraft? draft = await _openEventEditor(
        initialDate: event.date, initialName: event.name);
    if (draft == null) return;
    final int index = _events.indexWhere((e) => e.id == eventId);
    if (index == -1) {
      // Event was deleted between opening editor and saving
      await _showMessage('Event no longer exists');
      return;
    }
    final EventRecord originalEvent = _events[index];
    _safeSetState(() {
      _isSaving = true;
      _events[index] =
          _events[index].copyWith(name: draft.name, date: draft.date);
    });
    try {
      await _store.saveEvents(_events);
    } catch (_) {
      if (mounted) {
        _safeSetState(() {
          _events[index] = originalEvent;
        });
        await _showMessage('Failed to save event');
      }
    } finally {
      if (mounted) {
        _safeSetState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<_EventDraft?> _openEventEditor(
      {required DateTime initialDate, String? initialName}) {
    return Navigator.of(context).push<_EventDraft>(
      CupertinoPageRoute(
        builder: (BuildContext context) => _EventEditorDialog(
            initialDate: initialDate, initialName: initialName),
        fullscreenDialog: false,
      ),
    );
  }

  Future<void> _deleteEvent(String eventId) async {
    final bool? confirmed = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: CupertinoPopupSurface(
              isSurfacePainted: true,
              child: Container(
                color: AppColors.card,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Align(
                        alignment: Alignment.center,
                        child: Text(
                          'Delete Event',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 15,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(height: 1, color: AppColors.cardOutline),
                    const SizedBox(height: 8),
                    _ActionRow(
                      label: 'Cancel',
                      color: AppColors.secondaryText,
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                    const SizedBox(height: 4),
                    _ActionRow(
                      label: 'Delete',
                      color: AppColors.red,
                      onTap: () => Navigator.of(context).pop(true),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (confirmed != true) return;

    final int index = _events.indexWhere((e) => e.id == eventId);
    if (index == -1) return;

    final EventRecord deletedEvent = _events[index];
    setState(() {
      _isSaving = true;
      _events.removeAt(index);
    });
    try {
      await _store.saveEvents(_events);
    } catch (_) {
      if (mounted) {
        setState(() {
          _events.insert(index, deletedEvent);
        });
        await _showMessage('Failed to save changes');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _showMessage(String text) {
    return showCupertinoModalPopup<void>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: CupertinoPopupSurface(
              isSurfacePainted: true,
              child: Container(
                color: AppColors.card,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        text,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 14,
                          fontWeight: FontWeight.w300,
                          height: 1.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(height: 1, color: AppColors.cardOutline),
                    const SizedBox(height: 8),
                    _ActionRow(
                      label: 'OK',
                      color: AppColors.primaryText,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _onDayChanged(int index) {
    final int newDay = index + 1;
    final DateTime normalized = DateMath.normalizeDate(
      _referenceDate.year,
      _referenceDate.month,
      newDay,
    );
    setState(() {
      _referenceDate = normalized;
    });
  }

  void _onMonthChanged(int index) {
    final int newMonth = index + 1;
    final int oldDay = _referenceDate.day;
    final DateTime normalized = DateMath.normalizeDate(
      _referenceDate.year,
      newMonth,
      _referenceDate.day,
    );
    setState(() {
      _referenceDate = normalized;
    });
    if (normalized.day != oldDay) {
      _dayController.jumpToItem(normalized.day - 1);
    }
  }

  void _onYearChanged(int index) {
    final int newYear = _years[index];
    final int oldDay = _referenceDate.day;
    final DateTime normalized = DateMath.normalizeDate(
      newYear,
      _referenceDate.month,
      _referenceDate.day,
    );
    setState(() {
      _referenceDate = normalized;
    });
    if (normalized.day != oldDay) {
      _dayController.jumpToItem(normalized.day - 1);
    }
  }

  Future<void> _resetToToday() async {
    final DateTime today = DateMath.stripTime(DateTime.now());
    setState(() {
      _referenceDate = today;
      _isSaving = true;
    });
    _syncControllers(today, animate: false);
    try {
      await _store.saveReferenceDate(today);
    } catch (_) {
      if (mounted) {
        await _showMessage('Failed to save date');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final int daysInMonth =
        DateMath.daysInMonth(_referenceDate.year, _referenceDate.month);
    final List<int> days = List<int>.generate(daysInMonth, (int i) => i + 1);

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      child: SafeArea(
        child: Column(
          children: <Widget>[
            _buildTopBar(),
            _buildPickerRow(days),
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 4),
              child: Container(height: 1, color: AppColors.cardOutline),
            ),
            Expanded(child: _loading ? _buildLoading() : _buildEventList()),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          const SizedBox(width: 18),
          Row(
            children: <Widget>[
              CupertinoButton(
                padding: const EdgeInsets.all(4),
                onPressed: _isSaving ? null : _resetToToday,
                minimumSize: const Size(0, 0),
                child: Icon(CupertinoIcons.refresh,
                    color: _isSaving
                        ? AppColors.secondaryText
                        : AppColors.primaryText,
                    size: 18),
              ),
              const SizedBox(width: 6),
              CupertinoButton(
                padding: const EdgeInsets.all(4),
                onPressed: _isSaving ? null : _openOverflowMenu,
                minimumSize: const Size(0, 0),
                child: Icon(CupertinoIcons.ellipsis_vertical,
                    color: _isSaving
                        ? AppColors.secondaryText
                        : AppColors.primaryText,
                    size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openOverflowMenu() async {
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: CupertinoPopupSurface(
              isSurfacePainted: true,
              child: Container(
                color: AppColors.card,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Align(
                        alignment: Alignment.center,
                        child: Text(
                          'Actions',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 15,
                              fontWeight: FontWeight.w300),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(height: 1, color: AppColors.cardOutline),
                    const SizedBox(height: 8),
                    _ActionRow(
                      label: 'Add Event',
                      color: AppColors.primaryText,
                      onTap: () {
                        Navigator.of(context).pop();
                        _addEvent();
                      },
                    ),
                    const SizedBox(height: 4),
                    _ActionRow(
                      label: 'Import',
                      color: AppColors.primaryText,
                      onTap: () {
                        Navigator.of(context).pop();
                        _importEvents();
                      },
                    ),
                    const SizedBox(height: 4),
                    _ActionRow(
                      label: 'Export',
                      color: AppColors.primaryText,
                      onTap: () {
                        Navigator.of(context).pop();
                        _exportEvents();
                      },
                    ),
                    const SizedBox(height: 4),
                    _ActionRow(
                      label: 'Clear All Events',
                      color: AppColors.red,
                      onTap: () {
                        Navigator.of(context).pop();
                        _confirmClearAllEvents();
                      },
                    ),
                    const SizedBox(height: 4),
                    _ActionRow(
                      label: 'Cancel',
                      color: AppColors.secondaryText,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPickerRow(List<int> days) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: SizedBox(
        height: 140,
        child: Row(
          children: <Widget>[
            Expanded(
                child: _buildPicker(days, _referenceDate.day - 1,
                    _dayController, _onDayChanged)),
            Expanded(
                child: _buildPicker(List<int>.generate(12, (int i) => i + 1),
                    _referenceDate.month - 1, _monthController, _onMonthChanged,
                    labelBuilder: (int value) => _monthLabel(value))),
            Expanded(
                child: _buildPicker(
                    _years,
                    _referenceDate.year - DateMath.minYear,
                    _yearController,
                    _onYearChanged)),
          ],
        ),
      ),
    );
  }

  Future<void> _exportEvents() async {
    if (_events.isEmpty) {
      await _showMessage('Nothing to export');
      return;
    }

    final Map<String, dynamic> payload = <String, dynamic>{
      'version': 1,
      'referenceDate': _referenceDate.toIso8601String().split('T').first,
      'events': EventRecord.listToJson(_events),
    };

    final String jsonStr = jsonEncode(payload);
    try {
      await Clipboard.setData(ClipboardData(text: jsonStr));
      await _showMessage('Exported to clipboard');
    } catch (_) {
      await _showMessage('Failed to access clipboard');
    }
  }

  Future<void> _importEvents() async {
    final TextEditingController controller = TextEditingController();

    final String? raw = await showCupertinoModalPopup<String>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: CupertinoPopupSurface(
              isSurfacePainted: true,
              child: Container(
                color: AppColors.card,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Align(
                        alignment: Alignment.center,
                        child: Text(
                          'Import Events',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 15,
                              fontWeight: FontWeight.w300),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(height: 1, color: AppColors.cardOutline),
                    const SizedBox(height: 8),
                    CupertinoTextField(
                      controller: controller,
                      placeholder: 'Paste exported JSON',
                      maxLines: 8,
                      minLines: 4,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      style: const TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 14,
                          fontWeight: FontWeight.w300),
                      placeholderStyle: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 14,
                          fontWeight: FontWeight.w300),
                      cursorColor: AppColors.primaryText,
                      decoration: BoxDecoration(
                        color: CupertinoColors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.cardOutline),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(height: 1, color: AppColors.cardOutline),
                    const SizedBox(height: 8),
                    _ActionRow(
                      label: 'Import',
                      color: AppColors.primaryText,
                      onTap: () =>
                          Navigator.of(context).pop(controller.text.trim()),
                    ),
                    const SizedBox(height: 4),
                    _ActionRow(
                      label: 'Cancel',
                      color: AppColors.secondaryText,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (!mounted || raw == null || raw.isEmpty) return;

    final List<EventRecord> previousEvents = _events;
    final DateTime previousRef = _referenceDate;

    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid format');
      }

      final List<dynamic> items =
          decoded['events'] as List<dynamic>? ?? <dynamic>[];
      final List<EventRecord> imported = EventRecord.listFromJson(items);
      if (imported.isEmpty) {
        throw const FormatException('No events found in import');
      }

      DateTime? importedRef;
      final dynamic refRaw = decoded['referenceDate'];
      if (refRaw is String && refRaw.isNotEmpty) {
        try {
          importedRef = DateMath.stripTime(DateTime.parse(refRaw));
        } catch (_) {
          importedRef = null;
        }
      }

      _safeSetState(() {
        _isSaving = true;
        _events = imported;
        if (importedRef != null) {
          _referenceDate = importedRef;
        }
      });

      await _store.saveEvents(imported);
      if (importedRef != null) {
        await _store.saveReferenceDate(importedRef);
      }

      _syncControllers(_referenceDate, animate: false);
      await _showMessage('Import successful');
    } catch (_) {
      if (mounted) {
        _safeSetState(() {
          _events = previousEvents;
          _referenceDate = previousRef;
        });
        await _showMessage('Failed to import data');
      }
    } finally {
      if (mounted) {
        _safeSetState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _confirmClearAllEvents() async {
    if (_events.isEmpty) {
      await _showMessage('No events to clear');
      return;
    }

    final bool? confirmed = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: CupertinoPopupSurface(
              isSurfacePainted: true,
              child: Container(
                color: AppColors.card,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Align(
                        alignment: Alignment.center,
                        child: Text(
                          'Clear All',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 15,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(height: 1, color: AppColors.cardOutline),
                    const SizedBox(height: 8),
                    _ActionRow(
                      label: 'Cancel',
                      color: AppColors.secondaryText,
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                    const SizedBox(height: 4),
                    _ActionRow(
                      label: 'Delete All',
                      color: AppColors.red,
                      onTap: () => Navigator.of(context).pop(true),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (confirmed != true) return;

    final List<EventRecord> previousEvents = _events;
    setState(() {
      _isSaving = true;
      _events = <EventRecord>[];
    });

    try {
      await _store.saveEvents(_events);
      await _showMessage('All events cleared');
    } catch (_) {
      if (mounted) {
        setState(() {
          _events = previousEvents;
        });
        await _showMessage('Failed to clear events');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _buildPicker(List<int> items, int selectedIndex,
      FixedExtentScrollController controller, void Function(int) onChanged,
      {String Function(int value)? labelBuilder}) {
    return CupertinoPicker(
      scrollController: controller,
      backgroundColor: AppColors.background,
      itemExtent: 28,
      magnification: 1.06,
      squeeze: 1.02,
      diameterRatio: 1.35,
      useMagnifier: true,
      selectionOverlay: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.cardOutline, width: 1),
            bottom: BorderSide(color: AppColors.cardOutline, width: 1),
          ),
        ),
      ),
      onSelectedItemChanged: onChanged,
      children: items
          .map((int value) => Center(
                child: Text(
                  labelBuilder != null
                      ? labelBuilder(value)
                      : value.toString().padLeft(2, '0'),
                  style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 15,
                      fontWeight: FontWeight.w300),
                ),
              ))
          .toList(),
    );
  }

  String _monthLabel(int monthNumber) {
    const List<String> labels = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return labels[monthNumber - 1];
  }

  Widget _buildLoading() {
    return const Center(child: CupertinoActivityIndicator());
  }

  Widget _buildEventList() {
    if (_events.isEmpty) {
      return const Center(
        child: Text(
          'No events to display',
          style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 14,
              fontWeight: FontWeight.w300),
        ),
      );
    }

    final List<EventRecord> sortedEvents = List<EventRecord>.from(_events)
      ..sort((a, b) => a.order.compareTo(b.order));

    return ListView.builder(
      dragStartBehavior: DragStartBehavior.down,
      padding: const EdgeInsets.symmetric(vertical: 4),
      physics:
          const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      itemCount: sortedEvents.length,
      itemBuilder: (BuildContext context, int index) {
        final EventRecord event = sortedEvents[index];
        final RelativeTimeResult relative =
            DateMath.calculateRelative(_referenceDate, event.date);
        final String relativeLabel = DateMath.formatRelative(relative);
        final String sign;
        switch (relative.direction) {
          case TimeDirection.future:
            sign = '-';
            break;
          case TimeDirection.past:
            sign = '+';
            break;
          case TimeDirection.same:
            sign = '';
            break;
        }
        final String signedLabel = relative.direction == TimeDirection.same
            ? '0D'
            : '$sign $relativeLabel';

        return Column(
          children: <Widget>[
            DragTarget<int>(
              onAcceptWithDetails: (DragTargetDetails<int> details) {
                final int draggedIndex = details.data;
                if (draggedIndex != index) {
                  _onReorderEvents(draggedIndex, index);
                }
              },
              builder: (BuildContext context, List<int?> candidateData,
                  List<dynamic> rejectedData) {
                final bool isTarget = candidateData.isNotEmpty;
                return LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    return LongPressDraggable<int>(
                      data: index,
                      delay: const Duration(milliseconds: 500),
                      feedback: Material(
                        color: Colors.transparent,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: AppColors.secondaryText
                                    .withValues(alpha: 0.4),
                                blurRadius: 12,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          width: constraints.maxWidth,
                          child: _EventCard(
                            event: event,
                            relativeLabel: signedLabel,
                            relative: relative,
                            onTap: () {},
                          ),
                        ),
                      ),
                      childWhenDragging: Opacity(
                        opacity: 0.3,
                        child: _EventCard(
                          event: event,
                          relativeLabel: signedLabel,
                          relative: relative,
                          onTap: () => _showEventMenu(event, event.id),
                        ),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isTarget
                              ? AppColors.cardOutline
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: _EventCard(
                          event: event,
                          relativeLabel: signedLabel,
                          relative: relative,
                          onTap: () => _showEventMenu(event, event.id),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            if (index < sortedEvents.length - 1)
              Container(
                height: 1,
                color: AppColors.cardOutline,
              ),
          ],
        );
      },
    );
  }

  Future<void> _onReorderEvents(int oldIndex, int newIndex) async {
    if (oldIndex == newIndex) return;

    final List<EventRecord> sortedEvents = List<EventRecord>.from(_events)
      ..sort((a, b) => a.order.compareTo(b.order));

    final EventRecord movedEvent = sortedEvents[oldIndex];

    // Recalculate order values for affected events
    final List<EventRecord> reorderedList = <EventRecord>[...sortedEvents];
    reorderedList.removeAt(oldIndex);
    reorderedList.insert(newIndex, movedEvent);

    // Update order field for all events based on new position
    final List<EventRecord> updatedEvents = <EventRecord>[];
    for (int i = 0; i < reorderedList.length; i++) {
      updatedEvents.add(reorderedList[i].copyWith(order: i));
    }

    // Update _events list to match new order
    _safeSetState(() {
      _isSaving = true;
      _events = updatedEvents;
    });

    try {
      await _store.saveEvents(_events);
    } catch (_) {
      if (mounted) {
        // Restore previous state on failure
        _safeSetState(() {
          _events = sortedEvents;
        });
        await _showMessage('Failed to save new order');
      }
    } finally {
      if (mounted) {
        _safeSetState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _showEventMenu(EventRecord event, String eventId) async {
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: CupertinoPopupSurface(
              isSurfacePainted: true,
              child: Container(
                color: AppColors.card,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Align(
                        alignment: Alignment.center,
                        child: Text(
                          event.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 15,
                              fontWeight: FontWeight.w300),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(height: 1, color: AppColors.cardOutline),
                    const SizedBox(height: 8),
                    _ActionRow(
                      label: 'Edit',
                      color: AppColors.primaryText,
                      onTap: () {
                        Navigator.of(context).pop();
                        _editEvent(event, eventId);
                      },
                    ),
                    const SizedBox(height: 4),
                    _ActionRow(
                      label: 'Delete',
                      color: AppColors.red,
                      onTap: () {
                        Navigator.of(context).pop();
                        _deleteEvent(eventId);
                      },
                    ),
                    const SizedBox(height: 4),
                    _ActionRow(
                      label: 'Cancel',
                      color: AppColors.secondaryText,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.relativeLabel,
    required this.relative,
    required this.onTap,
  });

  final EventRecord event;
  final String relativeLabel;
  final RelativeTimeResult relative;
  final VoidCallback onTap;

  bool get _isAnniversary =>
      relative.years > 0 && relative.months == 0 && relative.days == 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    event.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 14,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateMath.friendlyDate(event.date),
                    style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                        fontWeight: FontWeight.w300),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              relativeLabel,
              style: TextStyle(
                  color:
                      _isAnniversary ? AppColors.mint : AppColors.primaryText,
                  fontSize: 12,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 1.4,
                  fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventEditorDialog extends StatefulWidget {
  const _EventEditorDialog({required this.initialDate, this.initialName});

  final DateTime initialDate;
  final String? initialName;

  @override
  State<_EventEditorDialog> createState() => _EventEditorDialogState();
}

class _EventEditorDialogState extends State<_EventEditorDialog> {
  late DateTime _date;
  late TextEditingController _nameController;
  late FixedExtentScrollController _dayController;
  late FixedExtentScrollController _monthController;
  late FixedExtentScrollController _yearController;
  bool _nameValidationFailed = false;
  bool _addOnTop = false;

  void _safeSetState(VoidCallback fn) {
    if (!mounted) return;
    setState(fn);
  }

  List<int> get _years => List<int>.generate(
      DateMath.maxYear - DateMath.minYear + 1, (int i) => DateMath.minYear + i);

  @override
  void initState() {
    super.initState();
    _date = widget.initialDate;
    _nameController = TextEditingController(text: widget.initialName ?? '');
    _dayController = FixedExtentScrollController(initialItem: _date.day - 1);
    _monthController =
        FixedExtentScrollController(initialItem: _date.month - 1);
    _yearController =
        FixedExtentScrollController(initialItem: _date.year - DateMath.minYear);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dayController.dispose();
    _monthController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double keyboard = MediaQuery.of(context).viewInsets.bottom;
    final int daysInMonth = DateMath.daysInMonth(_date.year, _date.month);
    final List<int> days = List<int>.generate(daysInMonth, (int i) => i + 1);

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: AppColors.background,
        border: null,
        leading: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Text('Cancel',
                style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 14,
                    fontWeight: FontWeight.w300)),
          ),
        ),
        middle: Text(
          widget.initialName != null ? 'Edit Event' : 'New Event',
          style: const TextStyle(
              color: AppColors.primaryText,
              fontSize: 15,
              fontWeight: FontWeight.w400),
        ),
        trailing: GestureDetector(
          onTap: _submit,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Text('Save',
                style: TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 14,
                    fontWeight: FontWeight.w300)),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
              left: 16, right: 16, top: 16, bottom: keyboard + 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              CupertinoTextField(
                controller: _nameController,
                placeholder: 'Event name',
                textCapitalization: TextCapitalization.sentences,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                style: const TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 14,
                    fontWeight: FontWeight.w300),
                placeholderStyle: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 14,
                    fontWeight: FontWeight.w300),
                cursorColor: AppColors.primaryText,
                onChanged: (String value) {
                  if (value.trim().isNotEmpty) {
                    _safeSetState(() {
                      _nameValidationFailed = false;
                    });
                  }
                },
                decoration: BoxDecoration(
                  color: AppColors.cardOutline.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _nameValidationFailed
                        ? AppColors.dimRed
                        : AppColors.secondaryText.withValues(alpha: 0.5),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (widget.initialName == null)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    _safeSetState(() {
                      _addOnTop = !_addOnTop;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 0, 15),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 19,
                          height: 19,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            border: Border.all(
                              color: AppColors.primaryText,
                              width: 0.8,
                            ),
                          ),
                          child: _addOnTop
                              ? const Center(
                                  child: Icon(
                                    Icons.check,
                                    size: 14,
                                    color: AppColors.primaryText,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Add on top',
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (widget.initialName == null)
                const SizedBox(height: 8)
              else
                const SizedBox(height: 18),
              SizedBox(
                height: 140,
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: _buildPicker(
                        context,
                        days,
                        _date.day - 1,
                        _dayController,
                        (int index) => _onDayChanged(index, days),
                        labelBuilder: (int value) =>
                            value.toString().padLeft(2, '0'),
                      ),
                    ),
                    Expanded(
                      child: _buildPicker(
                        context,
                        List<int>.generate(12, (int i) => i + 1),
                        _date.month - 1,
                        _monthController,
                        _onMonthChanged,
                        labelBuilder: (int value) => _monthLabel(value),
                      ),
                    ),
                    Expanded(
                      child: _buildPicker(
                        context,
                        _years,
                        _date.year - DateMath.minYear,
                        _yearController,
                        _onYearChanged,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPicker(
    BuildContext context,
    List<int> items,
    int selectedIndex,
    FixedExtentScrollController controller,
    void Function(int) onChanged, {
    String Function(int value)? labelBuilder,
  }) {
    return CupertinoPicker(
      scrollController: controller,
      backgroundColor: AppColors.background,
      itemExtent: 28,
      magnification: 1.06,
      squeeze: 1.02,
      diameterRatio: 1.35,
      useMagnifier: true,
      selectionOverlay: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.cardOutline, width: 1),
            bottom: BorderSide(color: AppColors.cardOutline, width: 1),
          ),
        ),
      ),
      onSelectedItemChanged: onChanged,
      children: items
          .map((int value) => Center(
                child: Text(
                  labelBuilder != null
                      ? labelBuilder(value)
                      : value.toString().padLeft(2, '0'),
                  style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 15,
                      fontWeight: FontWeight.w300),
                ),
              ))
          .toList(),
    );
  }

  void _onDayChanged(int index, List<int> days) {
    final int newDay = days[index];
    final DateTime normalized =
        DateMath.normalizeDate(_date.year, _date.month, newDay);
    setState(() {
      _date = normalized;
    });
  }

  void _onMonthChanged(int index) {
    final int newMonth = index + 1;
    final int oldDay = _date.day;
    final DateTime normalized =
        DateMath.normalizeDate(_date.year, newMonth, _date.day);
    setState(() {
      _date = normalized;
    });
    if (normalized.day != oldDay) {
      _dayController.jumpToItem(normalized.day - 1);
    }
  }

  void _onYearChanged(int index) {
    final int newYear = _years[index];
    final int oldDay = _date.day;
    final DateTime normalized =
        DateMath.normalizeDate(newYear, _date.month, _date.day);
    setState(() {
      _date = normalized;
    });
    if (normalized.day != oldDay) {
      _dayController.jumpToItem(normalized.day - 1);
    }
  }

  String _monthLabel(int monthNumber) {
    const List<String> labels = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return labels[monthNumber - 1];
  }

  void _submit() {
    final String name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _nameValidationFailed = true;
      });
      return;
    }
    final String capitalizedName = name[0].toUpperCase() + name.substring(1);
    Navigator.of(context).pop(
        _EventDraft(name: capitalizedName, date: _date, addOnTop: _addOnTop));
  }
}

class _EventDraft {
  const _EventDraft(
      {required this.name, required this.date, required this.addOnTop});
  final String name;
  final DateTime date;
  final bool addOnTop;
}

class AppColors {
  static const Color background = Color(0xFF000000);
  static const Color card = Color(0xFF0C0C0C);
  static const Color cardOutline = Color(0xFF1C1C1C);
  static const Color primaryText = Color(0xFFFFFFFF);
  static const Color secondaryText = Color(0xFF8C8C8C);
  static const Color mint = Color(0xFF5AD0A0);
  static const Color red = Color(0xFFE17878);
  static const Color dimRed = Color(0xFF6B3333);
}

class _ActionRow extends StatelessWidget {
  const _ActionRow(
      {required this.label, required this.color, required this.onTap});

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Align(
          alignment: Alignment.center,
          child: Text(label,
              style: TextStyle(
                  color: color, fontSize: 13, fontWeight: FontWeight.w300)),
        ),
      ),
    );
  }
}
