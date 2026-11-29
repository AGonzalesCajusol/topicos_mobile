import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons, CupertinoTabBar;
import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import '../services/programming_service.dart';
import 'programming_detail_screen.dart';
import '../theme/app_theme.dart';

Color get _background => AppTheme.background;
Color get _surface => AppTheme.surface;
Color get _border => AppTheme.border;
Color get _cream => AppTheme.text;
Color get _muted => AppTheme.muted;
Color get _green => AppTheme.green;
Color get _pending => AppTheme.muted;

bool _apiFlag(dynamic value) =>
    value == true || value == 1 || value?.toString().toLowerCase() == 'true';


DateTime? _programmingDate(dynamic raw) {
  if (raw == null) return null;
  final value = raw.toString().trim();
  if (value.isEmpty) return null;
  final iso = DateTime.tryParse(value);
  if (iso != null) return DateTime(iso.year, iso.month, iso.day);

  final match = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})').firstMatch(value);
  if (match != null) {
    final first = int.parse(match.group(1)!);
    final second = int.parse(match.group(2)!);
    final year = int.parse(match.group(3)!);
    return DateTime(year, second, first);
  }

  final monthNames = <String, int>{
    'ene': 1, 'enero': 1,
    'feb': 2, 'febrero': 2,
    'mar': 3, 'marzo': 3,
    'abr': 4, 'abril': 4,
    'may': 5, 'mayo': 5,
    'jun': 6, 'junio': 6,
    'jul': 7, 'julio': 7,
    'ago': 8, 'agosto': 8,
    'sep': 9, 'septiembre': 9, 'setiembre': 9,
    'oct': 10, 'octubre': 10,
    'nov': 11, 'noviembre': 11,
    'dic': 12, 'diciembre': 12,
  };
  final textual = RegExp(
    r'^(\d{1,2})\s+(?:de\s+)?([a-záéíóú]+)\s+(?:de\s+)?(\d{4})
}

List<DateTime> _programmingDates(Map<dynamic, dynamic> item) {
  final dates = <DateTime>{};
  final mainDate = _programmingDate(item['date']);
  if (mainDate != null) dates.add(mainDate);

  final rawDays = item['days'];
  if (rawDays is List) {
    for (final rawDay in rawDays) {
      final parsed = _programmingDate(rawDay);
      if (parsed != null) dates.add(parsed);
    }
  } else {
    final parsed = _programmingDate(rawDays);
    if (parsed != null) dates.add(parsed);
  }

  return dates.toList()..sort();
}

DateTime? _effectiveProgrammingDate(
  Map<dynamic, dynamic> item, {
  DateTime? referenceDate,
}) {
  final dates = _programmingDates(item);
  if (dates.isEmpty) return null;
  final now = DateTime.now();
  final reference = referenceDate ?? DateTime(now.year, now.month, now.day);
  final upcoming = dates.where((date) => !date.isBefore(reference)).toList();
  return upcoming.isNotEmpty ? upcoming.first : dates.last;
}

int _programmingMinutes(dynamic raw) {
  if (raw == null) return 0;
  final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(raw.toString());
  if (match == null) return 0;
  return int.parse(match.group(1)!) * 60 + int.parse(match.group(2)!);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.employee,
    required this.onLogout,
  });

  final Map<String, dynamic> employee;
  final Future<void> Function() onLogout;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _todayOnly = true;
  String _routeFilter = 'Todos';
  DateTimeRange? _dateRange;
  late Future<Map<String, dynamic>> _programmingFuture;
  bool _loggingOut = false;
  static const int _pageSize = 10;
  int _visibleCount = _pageSize;

  @override
  void initState() {
    super.initState();
    _loadProgramaciones();
  }

  void _loadProgramaciones() {
    _programmingFuture = _todayOnly
        ? ProgrammingService.today()
        : ProgrammingService.all();
  }

  void _changeFilter(bool today) {
    if (_todayOnly == today) return;
    setState(() {
      _todayOnly = today;
      _routeFilter = 'Todos';
      _dateRange = null;
      _visibleCount = _pageSize;
      _loadProgramaciones();
    });
  }

  Future<void> _showFiltersSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        DateTime? from = _dateRange?.start;
        DateTime? to = _dateRange?.end;
        String status = _routeFilter;

        return StatefulBuilder(
          builder: (context, setSheetState) {
            final now = DateTime.now();
            final today = DateTime(now.year, now.month, now.day);

            Future<void> pickDate({required bool isStart}) async {
              final selected = await showDatePicker(
                context: context,
                locale: const Locale('es', 'PE'),
                initialDate: (isStart ? from : to) ?? today,
                firstDate: DateTime(now.year - 5),
                lastDate: DateTime(now.year + 5),
                helpText: isStart ? 'Selecciona la fecha inicial' : 'Selecciona la fecha final',
                cancelText: 'Cancelar',
                confirmText: 'Aceptar',
                builder: (pickerContext, child) => Theme(
                  data: Theme.of(pickerContext).copyWith(
                    colorScheme: Theme.of(pickerContext).colorScheme.copyWith(
                      primary: _green,
                      onPrimary: Colors.white,
                    ),
                  ),
                  child: child!,
                ),
              );
              if (selected == null) return;
              final date = DateTime(selected.year, selected.month, selected.day);
              setSheetState(() {
                if (isStart) {
                  from = date;
                  if (to == null || to!.isBefore(date)) to = date;
                } else {
                  to = date;
                  if (from == null || from!.isAfter(date)) from = date;
                }
              });
            }

            void choosePreset(String preset) {
              setSheetState(() {
                if (preset == 'Sin filtro') {
                  from = null;
                  to = null;
                  return;
                }
                if (preset == 'Hoy') {
                  from = today;
                  to = today;
                  return;
                }
                if (preset == '7 días') {
                  from = today;
                  to = today.add(const Duration(days: 6));
                  return;
                }
                if (preset == 'Este mes') {
                  from = DateTime(now.year, now.month, 1);
                  to = DateTime(now.year, now.month + 1, 0);
                }
              });
            }

            bool presetSelected(String preset) {
              if (preset == 'Sin filtro') return from == null && to == null;
              if (from == null || to == null) return false;
              if (preset == 'Hoy') return from == today && to == today;
              if (preset == '7 días') {
                return from == today && to == today.add(const Duration(days: 6));
              }
              if (preset == 'Este mes') {
                return from == DateTime(now.year, now.month, 1) &&
                    to == DateTime(now.year, now.month + 1, 0);
              }
              return false;
            }

            Widget dateField({required bool isStart}) {
              final value = isStart ? from : to;
              return Expanded(
                child: Material(
                  color: AppTheme.surfaceSoft,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => pickDate(isStart: isStart),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                      child: Row(
                        children: [
                          Icon(
                            isStart ? Icons.event_available_rounded : Icons.event_rounded,
                            color: _green,
                            size: 20,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isStart ? 'DESDE' : 'HASTA',
                                  style: TextStyle(
                                    color: _muted,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: .8,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  value == null ? 'Elegir fecha' : _formatDate(value),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _cream,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }

            Widget presetChip(String label) {
              final selected = presetSelected(label);
              return ChoiceChip(
                label: Text(label),
                selected: selected,
                showCheckmark: false,
                onSelected: (_) => choosePreset(label),
                backgroundColor: AppTheme.surfaceSoft,
                selectedColor: AppTheme.greenSoft,
                side: BorderSide(color: selected ? _green : _border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                labelStyle: TextStyle(
                  color: selected ? _green : _cream,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              );
            }

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * .86,
              ),
              decoration: const BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _border,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Filtrar recorridos',
                                style: TextStyle(
                                  color: _cream,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -.4,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Elige un periodo y el estado que deseas consultar.',
                                style: TextStyle(color: _muted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Cerrar',
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          icon: Icon(Icons.close_rounded, color: _muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'FECHA DEL RECORRIDO',
                      style: TextStyle(
                        color: _cream,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 7,
                      runSpacing: 2,
                      children: [
                        presetChip('Sin filtro'),
                        presetChip('Hoy'),
                        presetChip('7 días'),
                        presetChip('Este mes'),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        dateField(isStart: true),
                        const SizedBox(width: 10),
                        dateField(isStart: false),
                      ],
                    ),
                    const SizedBox(height: 23),
                    Text(
                      'ESTADO DEL RECORRIDO',
                      style: TextStyle(
                        color: _cream,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 7,
                      runSpacing: 2,
                      children: [
                        for (final option in const ['Todos', 'Pendientes', 'En curso', 'Finalizados'])
                          ChoiceChip(
                            label: Text(option),
                            selected: status == option,
                            showCheckmark: false,
                            onSelected: (_) => setSheetState(() => status = option),
                            backgroundColor: AppTheme.surfaceSoft,
                            selectedColor: AppTheme.greenSoft,
                            side: BorderSide(color: status == option ? _green : _border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            labelStyle: TextStyle(
                              color: status == option ? _green : _cream,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.of(sheetContext).pop();
                              if (!mounted) return;
                              setState(() {
                                _dateRange = null;
                                _routeFilter = 'Todos';
                                _visibleCount = _pageSize;
                              });
                            },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(50),
                              foregroundColor: _cream,
                              side: BorderSide(color: _border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text('Limpiar'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            onPressed: () {
                              DateTimeRange? appliedRange;
                              if (from != null || to != null) {
                                final first = from ?? to!;
                                final last = to ?? from!;
                                appliedRange = DateTimeRange(
                                  start: first.isBefore(last) ? first : last,
                                  end: first.isBefore(last) ? last : first,
                                );
                              }
                              Navigator.of(sheetContext).pop();
                              if (!mounted) return;
                              setState(() {
                                _dateRange = appliedRange;
                                _routeFilter = status;
                                _visibleCount = _pageSize;
                              });
                            },
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(50),
                              backgroundColor: _green,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: Icon(Icons.filter_alt_rounded, size: 18),
                            label: Text(
                              'Aplicar filtros',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _todayLabel(DateTime date) {
    const weekdays = [
      'lunes', 'martes', 'miércoles', 'jueves',
      'viernes', 'sábado', 'domingo',
    ];
    const months = [
      'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
      'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
    ];
    return '${weekdays[date.weekday - 1]} ${date.day} de ${months[date.month - 1]}';
  }

  String _dateGroupLabel(DateTime? date, DateTime today) {
    if (date == null) return 'FECHA POR CONFIRMAR';
    if (date == today) return 'HOY · ${_formatDate(date)}';
    if (date == today.add(const Duration(days: 1))) {
      return 'MAÑANA · ${_formatDate(date)}';
    }
    return _formatDate(date).toUpperCase();
  }

  String _formatDate(DateTime date) {
    const months = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  void _changeRouteFilter(String filter) {
    if (_routeFilter == filter) return;
    setState(() => _routeFilter = filter);
  }

  Future<void> _refresh() async {
    setState(() {
      _visibleCount = _pageSize;
      _loadProgramaciones();
    });
    try {
      await _programmingFuture;
    } catch (_) {
      // El mensaje de error se muestra en la lista.
    }
  }

  Future<void> _logout() async {
    if (_loggingOut) return;
    setState(() => _loggingOut = true);
    await widget.onLogout();
  }

  void _showProfileSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        final first = _text(widget.employee['first_name'], 'Conductor');
        final last = _text(widget.employee['last_name'], '');
        final fullName = '$first $last'.trim();
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tu cuenta',
                  style: TextStyle(
                    color: _cream,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppTheme.greenSoft,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        CupertinoIcons.person_fill,
                        color: _green,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fullName,
                            style: TextStyle(
                              color: _cream,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Conductor · Sesión activa',
                            style: TextStyle(color: _muted, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                ValueListenableBuilder<ThemeMode>(
                  valueListenable: AppTheme.mode,
                  builder: (context, mode, _) {
                    final darkEnabled = mode == ThemeMode.dark;
                    return Container(
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceSoft,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _border),
                      ),
                      child: SwitchListTile(
                        value: darkEnabled,
                        onChanged: AppTheme.setDarkMode,
                        activeColor: _green,
                        secondary: Icon(
                          darkEnabled ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                          color: _green,
                        ),
                        title: Text(
                          'Modo oscuro',
                          style: TextStyle(
                            color: _cream,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        subtitle: Text(
                          darkEnabled
                              ? 'Apariencia oscura activada'
                              : 'Apariencia clara activada',
                          style: TextStyle(color: _muted, fontSize: 11),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: _loggingOut
                        ? null
                        : () {
                            Navigator.of(sheetContext).pop();
                            _logout();
                          },
                    icon: Icon(CupertinoIcons.square_arrow_right),
                    label: Text('Cerrar sesión'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB3423D),
                      side: BorderSide(color: Color(0xFFE9D2D0)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _text(dynamic value, [String fallback = 'Sin información']) {
    if (value == null || value.toString().trim().isEmpty) return fallback;
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    final name = _text(widget.employee['first_name'], 'Conductor');
    final currentDateLabel = _todayLabel(DateTime.now());
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: RefreshIndicator(
          color: _green,
          backgroundColor: _surface,
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: AppTheme.greenSoft,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(CupertinoIcons.leaf_arrow_circlepath, color: _green, size: 24),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'RSU  ·  OPERACIONES',
                              style: TextStyle(color: _muted, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.1),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Hola, $name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: _cream, fontSize: 25, fontWeight: FontWeight.w800, letterSpacing: -0.7),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 10),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mis recorridos',
                        style: TextStyle(color: _cream, fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.55),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _todayOnly ? 'Programación del $currentDateLabel.' : 'Consulta tus servicios y su estado.',
                        style: TextStyle(color: _muted, fontSize: 14, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ),
              if (_todayOnly)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 18),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(19),
                    decoration: BoxDecoration(
                      color: AppTheme.greenSoft,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(CupertinoIcons.info_circle, color: _green, size: 21),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            'El recorrido se habilita cuando todo el personal registra su asistencia y estás dentro del horario permitido.',
                            style: TextStyle(color: Color(0xFF315541), fontSize: 13, height: 1.45, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (!_todayOnly)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                  sliver: SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppTheme.greenSoft,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(Icons.tune_rounded, color: _green, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Tus filtros',
                                  style: TextStyle(
                                    color: _cream,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${_dateRange == null ? 'Todas las fechas' : '${_formatDate(_dateRange!.start)} – ${_formatDate(_dateRange!.end)}'} · $_routeFilter',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: _muted, fontSize: 10),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: _showFiltersSheet,
                            icon: Icon(Icons.filter_list_rounded, size: 17),
                            label: Text(
                              (_dateRange != null || _routeFilter != 'Todos')
                                  ? 'Editar'
                                  : 'Filtrar',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _green,
                              side: BorderSide(color: _green),
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              textStyle: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              FutureBuilder<Map<String, dynamic>>(
                future: _programmingFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator(color: _green)),
                    );
                  }
                  if (snapshot.hasError) {
                    final error = snapshot.error;
                    final message = error is ApiException
                        ? error.message
                        : 'No se pudieron cargar las programaciones. Revisa tu conexión.';
                    if (error is ApiException && error.statusCode == 401) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) widget.onLogout();
                      });
                    }
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: 'No se pudo cargar la información',
                        message: message,
                        action: 'Volver a intentar',
                        onTap: () => setState(_loadProgramaciones),
                      ),
                    );
                  }

                  final response = snapshot.data ?? {};
                  final items = (response['data'] as List?) ?? [];
                  final now = DateTime.now();
                  final today = DateTime(now.year, now.month, now.day);
                  final filteredItems = items.where((raw) {
                    if (raw is! Map) return false;
                    final routeStarted = _apiFlag(raw['route_started']);
                    final routeFinished = _apiFlag(raw['route_finished']);
                    final effectiveDate = _effectiveProgrammingDate(raw);

                    if (!_todayOnly && _dateRange != null) {
                      if (effectiveDate == null) return false;
                      final start = DateTime(
                        _dateRange!.start.year,
                        _dateRange!.start.month,
                        _dateRange!.start.day,
                      );
                      final endExclusive = DateTime(
                        _dateRange!.end.year,
                        _dateRange!.end.month,
                        _dateRange!.end.day,
                      ).add(const Duration(days: 1));
                      if (effectiveDate.isBefore(start) || !effectiveDate.isBefore(endExclusive)) {
                        return false;
                      }
                    }

                    if (_todayOnly || _routeFilter == 'Todos') return true;
                    switch (_routeFilter) {
                      case 'En curso':
                        return routeStarted && !routeFinished;
                      case 'Finalizados':
                        return routeFinished;
                      case 'Pendientes':
                        return !routeStarted && !routeFinished;
                      default:
                        return true;
                    }
                  }).toList();

                  int compareBySchedule(
                    Map<String, dynamic> a,
                    Map<String, dynamic> b, {
                    bool newestFirst = false,
                  }) {
                    final aDate = _effectiveProgrammingDate(a, referenceDate: today);
                    final bDate = _effectiveProgrammingDate(b, referenceDate: today);
                    if (aDate == null && bDate != null) return 1;
                    if (aDate != null && bDate == null) return -1;
                    if (aDate != null && bDate != null) {
                      final dateOrder = aDate.compareTo(bDate);
                      if (dateOrder != 0) return newestFirst ? -dateOrder : dateOrder;
                    }
                    final timeOrder = _programmingMinutes(a['hours']).compareTo(
                      _programmingMinutes(b['hours']),
                    );
                    return newestFirst ? -timeOrder : timeOrder;
                  }

                  final activeItems = <Map<String, dynamic>>[];
                  final upcomingItems = <Map<String, dynamic>>[];
                  final historyItems = <Map<String, dynamic>>[];

                  for (final raw in filteredItems) {
                    final item = Map<String, dynamic>.from(raw as Map);
                    final started = _apiFlag(item['route_started']);
                    final finished = _apiFlag(item['route_finished']);
                    final date = _effectiveProgrammingDate(item, referenceDate: today);
                    if (started && !finished) {
                      activeItems.add(item);
                    } else if (!finished && (date == null || !date.isBefore(today))) {
                      upcomingItems.add(item);
                    } else {
                      historyItems.add(item);
                    }
                  }

                  activeItems.sort(compareBySchedule);
                  upcomingItems.sort(compareBySchedule);
                  historyItems.sort((a, b) =>
                      compareBySchedule(a, b, newestFirst: true));

                  if (filteredItems.isEmpty) {
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyState(
                        icon: Icons.event_available_rounded,
                        title: items.isEmpty
                            ? (_todayOnly ? 'Hoy no tienes recorridos' : 'Aún no tienes recorridos')
                            : 'No hay recorridos en este filtro',
                        message: items.isEmpty
                            ? (_todayOnly
                                ? 'No hay recorridos asignados para el día de hoy.'
                                : 'Cuando administración te asigne un recorrido, aparecerá en esta sección.')
                            : 'Prueba con otro estado para consultar tus recorridos.',
                        action: 'Actualizar',
                        onTap: () => setState(_loadProgramaciones),
                      ),
                    );
                  }

                  final allOrderedItems = <Map<String, dynamic>>[
                    ...activeItems,
                    ...upcomingItems,
                    ...historyItems,
                  ];
                  final visibleItems = allOrderedItems.take(_visibleCount).toList();
                  final displayEntries = <Map<String, dynamic>>[
                    {
                      'kind': 'summary',
                      'visible': visibleItems.length,
                      'total': allOrderedItems.length,
                    },
                  ];

                  void appendSection(
                    String title,
                    List<Map<String, dynamic>> sectionItems,
                  ) {
                    if (sectionItems.isEmpty) return;
                    displayEntries.add({
                      'kind': 'section',
                      'label': title,
                      'count': sectionItems.length,
                    });
                    String? previousDateKey;
                    for (final item in sectionItems) {
                      final itemDate = _effectiveProgrammingDate(item, referenceDate: today);
                      final dateKey = itemDate == null
                          ? 'unknown'
                          : '${itemDate.year}-${itemDate.month}-${itemDate.day}';
                      if (dateKey != previousDateKey) {
                        displayEntries.add({
                          'kind': 'date',
                          'label': _dateGroupLabel(itemDate, today),
                        });
                        previousDateKey = dateKey;
                      }
                      displayEntries.add({'kind': 'item', 'data': item});
                    }
                  }

                  final visibleIds = visibleItems.map((item) => item['id'].toString()).toSet();
                  appendSection(
                    'EN CURSO',
                    activeItems.where((item) => visibleIds.contains(item['id'].toString())).toList(),
                  );
                  appendSection(
                    'PRÓXIMOS RECORRIDOS',
                    upcomingItems.where((item) => visibleIds.contains(item['id'].toString())).toList(),
                  );
                  appendSection(
                    'HISTORIAL',
                    historyItems.where((item) => visibleIds.contains(item['id'].toString())).toList(),
                  );

                  if (visibleItems.length < allOrderedItems.length) {
                    displayEntries.add({'kind': 'load_more'});
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 28),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final entry = displayEntries[index];
                          final kind = entry['kind'];
                          if (kind == 'summary') {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 7),
                              child: Row(
                                children: [
                                  Text(
                                    'Mostrando ${entry['visible']} de ${entry['total']} recorridos',
                                    style: TextStyle(
                                      color: _muted,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    'ORDENADOS POR FECHA',
                                    style: TextStyle(
                                      color: _muted,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: .5,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }

                          if (kind == 'section') {
                            return Padding(
                              padding: const EdgeInsets.only(top: 18, bottom: 3),
                              child: _SectionHeader(
                                label: entry['label'] as String,
                                count: entry['count'] as int,
                              ),
                            );
                          }

                          if (kind == 'date') {
                            return Padding(
                              padding: const EdgeInsets.only(top: 13, bottom: 9),
                              child: _DateGroupHeader(label: entry['label'] as String),
                            );
                          }

                          if (kind == 'load_more') {
                            final remaining = allOrderedItems.length - visibleItems.length;
                            final nextBatch = remaining > _pageSize ? _pageSize : remaining;
                            return Padding(
                              padding: const EdgeInsets.only(top: 8, bottom: 12),
                              child: Center(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      _visibleCount = (_visibleCount + _pageSize)
                                          .clamp(0, allOrderedItems.length)
                                          .toInt();
                                    });
                                  },
                                  icon: Icon(Icons.expand_more_rounded, size: 19),
                                  label: Text('Cargar $nextBatch más'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: _green,
                                    side: BorderSide(color: _green),
                                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }

                          final item = Map<String, dynamic>.from(entry['data'] as Map);
                          final programmingId = int.tryParse(item['id'].toString());
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 13),
                            child: _ProgrammingCard(
                              item: item,
                              today: _todayOnly,
                              text: _text,
                              onTap: programmingId == null
                                  ? () {}
                                  : () {
                                      Navigator.of(context)
                                          .push(
                                            MaterialPageRoute<void>(
                                              builder: (_) => ProgrammingDetailScreen(
                                                programmingId: programmingId,
                                              ),
                                            ),
                                          )
                                          .then((_) {
                                            if (mounted) _refresh();
                                          });
                                    },
                            ),
                          );
                        },
                        childCount: displayEntries.length,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: CupertinoTabBar(
        backgroundColor: _surface,
        activeColor: _green,
        inactiveColor: _muted,
        currentIndex: _todayOnly ? 0 : 1,
        onTap: (index) {
          if (index == 0) {
            _changeFilter(true);
          } else if (index == 1) {
            _changeFilter(false);
          } else {
            _showProfileSheet();
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(CupertinoIcons.today), label: 'Hoy'),
          BottomNavigationBarItem(icon: Icon(CupertinoIcons.map), label: 'Recorridos'),
          BottomNavigationBarItem(icon: Icon(CupertinoIcons.person_crop_circle), label: 'Perfil'),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            color: _muted,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: AppTheme.surfaceSoft,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            count.toString(),
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Divider(color: _border, height: 1)),
      ],
    );
  }
}

class _DateGroupHeader extends StatelessWidget {
  const _DateGroupHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(
            color: _green,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 9),
        Text(
          label,
          style: TextStyle(
            color: _cream,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: .75,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Divider(color: _border, height: 1)),
      ],
    );
  }
}

String _formatCardDate(DateTime date) {
  const months = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

class _ProgrammingCard extends StatelessWidget {
  const _ProgrammingCard({
    required this.item,
    required this.today,
    required this.text,
    required this.onTap,
  });

  final Map<String, dynamic> item;
  final bool today;
  final String Function(dynamic, [String]) text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final people = (item['people'] as List?) ?? [];
    final routeStarted = _apiFlag(item['route_started']);
    final routeFinished = _apiFlag(item['route_finished']);
    final ready = _apiFlag(item['can_start_route']);
    final status = routeFinished
        ? 'Finalizado'
        : routeStarted
            ? 'En curso'
            : ready
                ? 'Listo para iniciar'
                : text(item['status'], 'Programado');

    final statusColor = routeFinished
        ? const Color(0xFF64748B)
        : routeStarted
            ? const Color(0xFF16865A)
            : ready
                ? _green
                : const Color(0xFFB7791F);
    final statusBackground = routeFinished
        ? (AppTheme.isDark ? const Color(0xFF2B3540) : const Color(0xFFE9EEF3))
        : routeStarted
            ? AppTheme.greenSoft
            : ready
                ? AppTheme.greenSoft
                : (AppTheme.isDark ? const Color(0xFF49371F) : const Color(0xFFFFF4DE));

    final routeDate = _effectiveProgrammingDate(item);
    final dateText = routeDate == null
        ? text(item['date'], (item['days'] as List?)?.join(' · ') ?? 'Fecha pendiente')
        : _formatCardDate(routeDate);
    final zone = text(item['zone'], 'Zona sin especificar');
    final vehicle = text(item['vehicle'], 'Sin vehículo');
    final plate = text(item['plate'], 'Sin placa');
    final hours = text(item['hours'], 'Horario por confirmar');

    Widget metaItem(IconData icon, String label, String value) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          decoration: BoxDecoration(
            color: AppTheme.surfaceSoft,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            children: [
              Icon(icon, color: _muted, size: 17),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _muted,
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .45,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _cream,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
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

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: AppTheme.isDark ? .10 : .045),
                blurRadius: 18,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.greenSoft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      'RSU  #${text(item['id'])}',
                      style: TextStyle(
                        color: _green,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .5,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusBackground,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Text(
                zone,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _cream,
                  fontSize: 19,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.45,
                ),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  Icon(Icons.calendar_month_rounded, color: _green, size: 17),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      dateText,
                      style: TextStyle(
                        color: _cream,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Icon(Icons.schedule_rounded, color: _green, size: 17),
                  const SizedBox(width: 6),
                  Text(
                    hours,
                    style: TextStyle(
                      color: _cream,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  metaItem(Icons.local_shipping_outlined, 'Vehículo', vehicle),
                  const SizedBox(width: 8),
                  metaItem(Icons.pin_outlined, 'Placa', plate),
                ],
              ),
              if (today && people.isNotEmpty) ...[
                const SizedBox(height: 14),
                Divider(color: _border, height: 1),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.groups_2_outlined, color: _green, size: 18),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Personal asignado',
                        style: TextStyle(
                          color: _cream,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '${item['present_count'] ?? 0}/${people.length} presentes',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    minHeight: 5,
                    value: people.isEmpty
                        ? 0
                        : ((num.tryParse(item['present_count']?.toString() ?? '') ?? 0) /
                                people.length)
                            .clamp(0.0, 1.0),
                    backgroundColor: AppTheme.surfaceSoft,
                    valueColor: AlwaysStoppedAnimation<Color>(_green),
                  ),
                ),
                const SizedBox(height: 9),
                ...people.map((raw) {
                  final person = Map<String, dynamic>.from(raw as Map);
                  final attended = _apiFlag(person['attended']);
                  final role = person['role'] == 'driver' ? 'Conductor' : 'Ayudante';
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          attended ? Icons.check_circle_rounded : Icons.schedule_rounded,
                          color: attended ? _green : _muted,
                          size: 15,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            text(person['name']),
                            style: TextStyle(
                              color: _cream,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(role, style: TextStyle(color: _muted, fontSize: 9)),
                      ],
                    ),
                  );
                }),
              ],
              const SizedBox(height: 14),
              Divider(color: _border, height: 1),
              const SizedBox(height: 11),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'Ver programación',
                    style: TextStyle(
                      color: _green,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.arrow_forward_rounded, color: _green, size: 17),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _muted, size: 17),
          const SizedBox(width: 9),
          SizedBox(width: 76, child: Text(label, style: TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w600))),
          Expanded(child: Text(value, style: TextStyle(color: _cream, fontSize: 13, fontWeight: FontWeight.w600, height: 1.35))),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.title, required this.message, required this.action, required this.onTap});
  final IconData icon;
  final String title;
  final String message;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(30, 35, 30, 35),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 46, color: _muted),
            const SizedBox(height: 15),
            Text(title, textAlign: TextAlign.center, style: TextStyle(color: _cream, fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 7),
            Text(message, textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 13, height: 1.5)),
            const SizedBox(height: 18),
            TextButton(onPressed: onTap, child: Text(action, style: TextStyle(color: _green, fontWeight: FontWeight.w800))),
          ],
        ),
      ),
    );
  }
}
,
    caseSensitive: false,
  ).firstMatch(value.toLowerCase().trim());
  if (textual != null) {
    final day = int.parse(textual.group(1)!);
    final month = monthNames[textual.group(2)!];
    final year = int.parse(textual.group(3)!);
    if (month != null && day >= 1 && day <= 31) {
      return DateTime(year, month, day);
    }
  }
  return null;
}

List<DateTime> _programmingDates(Map<dynamic, dynamic> item) {
  final dates = <DateTime>{};
  final mainDate = _programmingDate(item['date']);
  if (mainDate != null) dates.add(mainDate);

  final rawDays = item['days'];
  if (rawDays is List) {
    for (final rawDay in rawDays) {
      final parsed = _programmingDate(rawDay);
      if (parsed != null) dates.add(parsed);
    }
  } else {
    final parsed = _programmingDate(rawDays);
    if (parsed != null) dates.add(parsed);
  }

  return dates.toList()..sort();
}

DateTime? _effectiveProgrammingDate(
  Map<dynamic, dynamic> item, {
  DateTime? referenceDate,
}) {
  final dates = _programmingDates(item);
  if (dates.isEmpty) return null;
  final now = DateTime.now();
  final reference = referenceDate ?? DateTime(now.year, now.month, now.day);
  final upcoming = dates.where((date) => !date.isBefore(reference)).toList();
  return upcoming.isNotEmpty ? upcoming.first : dates.last;
}

int _programmingMinutes(dynamic raw) {
  if (raw == null) return 0;
  final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(raw.toString());
  if (match == null) return 0;
  return int.parse(match.group(1)!) * 60 + int.parse(match.group(2)!);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.employee,
    required this.onLogout,
  });

  final Map<String, dynamic> employee;
  final Future<void> Function() onLogout;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _todayOnly = true;
  String _routeFilter = 'Todos';
  DateTimeRange? _dateRange;
  late Future<Map<String, dynamic>> _programmingFuture;
  bool _loggingOut = false;
  static const int _pageSize = 10;
  int _visibleCount = _pageSize;

  @override
  void initState() {
    super.initState();
    _loadProgramaciones();
  }

  void _loadProgramaciones() {
    _programmingFuture = _todayOnly
        ? ProgrammingService.today()
        : ProgrammingService.all();
  }

  void _changeFilter(bool today) {
    if (_todayOnly == today) return;
    setState(() {
      _todayOnly = today;
      _routeFilter = 'Todos';
      _dateRange = null;
      _visibleCount = _pageSize;
      _loadProgramaciones();
    });
  }

  Future<void> _showFiltersSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        DateTime? from = _dateRange?.start;
        DateTime? to = _dateRange?.end;
        String status = _routeFilter;

        return StatefulBuilder(
          builder: (context, setSheetState) {
            final now = DateTime.now();
            final today = DateTime(now.year, now.month, now.day);

            Future<void> pickDate({required bool isStart}) async {
              final selected = await showDatePicker(
                context: context,
                locale: const Locale('es', 'PE'),
                initialDate: (isStart ? from : to) ?? today,
                firstDate: DateTime(now.year - 5),
                lastDate: DateTime(now.year + 5),
                helpText: isStart ? 'Selecciona la fecha inicial' : 'Selecciona la fecha final',
                cancelText: 'Cancelar',
                confirmText: 'Aceptar',
                builder: (pickerContext, child) => Theme(
                  data: Theme.of(pickerContext).copyWith(
                    colorScheme: Theme.of(pickerContext).colorScheme.copyWith(
                      primary: _green,
                      onPrimary: Colors.white,
                    ),
                  ),
                  child: child!,
                ),
              );
              if (selected == null) return;
              final date = DateTime(selected.year, selected.month, selected.day);
              setSheetState(() {
                if (isStart) {
                  from = date;
                  if (to == null || to!.isBefore(date)) to = date;
                } else {
                  to = date;
                  if (from == null || from!.isAfter(date)) from = date;
                }
              });
            }

            void choosePreset(String preset) {
              setSheetState(() {
                if (preset == 'Sin filtro') {
                  from = null;
                  to = null;
                  return;
                }
                if (preset == 'Hoy') {
                  from = today;
                  to = today;
                  return;
                }
                if (preset == '7 días') {
                  from = today;
                  to = today.add(const Duration(days: 6));
                  return;
                }
                if (preset == 'Este mes') {
                  from = DateTime(now.year, now.month, 1);
                  to = DateTime(now.year, now.month + 1, 0);
                }
              });
            }

            bool presetSelected(String preset) {
              if (preset == 'Sin filtro') return from == null && to == null;
              if (from == null || to == null) return false;
              if (preset == 'Hoy') return from == today && to == today;
              if (preset == '7 días') {
                return from == today && to == today.add(const Duration(days: 6));
              }
              if (preset == 'Este mes') {
                return from == DateTime(now.year, now.month, 1) &&
                    to == DateTime(now.year, now.month + 1, 0);
              }
              return false;
            }

            Widget dateField({required bool isStart}) {
              final value = isStart ? from : to;
              return Expanded(
                child: Material(
                  color: AppTheme.surfaceSoft,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => pickDate(isStart: isStart),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                      child: Row(
                        children: [
                          Icon(
                            isStart ? Icons.event_available_rounded : Icons.event_rounded,
                            color: _green,
                            size: 20,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isStart ? 'DESDE' : 'HASTA',
                                  style: TextStyle(
                                    color: _muted,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: .8,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  value == null ? 'Elegir fecha' : _formatDate(value),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _cream,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }

            Widget presetChip(String label) {
              final selected = presetSelected(label);
              return ChoiceChip(
                label: Text(label),
                selected: selected,
                showCheckmark: false,
                onSelected: (_) => choosePreset(label),
                backgroundColor: AppTheme.surfaceSoft,
                selectedColor: AppTheme.greenSoft,
                side: BorderSide(color: selected ? _green : _border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                labelStyle: TextStyle(
                  color: selected ? _green : _cream,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              );
            }

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * .86,
              ),
              decoration: const BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _border,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Filtrar recorridos',
                                style: TextStyle(
                                  color: _cream,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -.4,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Elige un periodo y el estado que deseas consultar.',
                                style: TextStyle(color: _muted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Cerrar',
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          icon: Icon(Icons.close_rounded, color: _muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'FECHA DEL RECORRIDO',
                      style: TextStyle(
                        color: _cream,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 7,
                      runSpacing: 2,
                      children: [
                        presetChip('Sin filtro'),
                        presetChip('Hoy'),
                        presetChip('7 días'),
                        presetChip('Este mes'),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        dateField(isStart: true),
                        const SizedBox(width: 10),
                        dateField(isStart: false),
                      ],
                    ),
                    const SizedBox(height: 23),
                    Text(
                      'ESTADO DEL RECORRIDO',
                      style: TextStyle(
                        color: _cream,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 7,
                      runSpacing: 2,
                      children: [
                        for (final option in const ['Todos', 'Pendientes', 'En curso', 'Finalizados'])
                          ChoiceChip(
                            label: Text(option),
                            selected: status == option,
                            showCheckmark: false,
                            onSelected: (_) => setSheetState(() => status = option),
                            backgroundColor: AppTheme.surfaceSoft,
                            selectedColor: AppTheme.greenSoft,
                            side: BorderSide(color: status == option ? _green : _border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            labelStyle: TextStyle(
                              color: status == option ? _green : _cream,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.of(sheetContext).pop();
                              if (!mounted) return;
                              setState(() {
                                _dateRange = null;
                                _routeFilter = 'Todos';
                                _visibleCount = _pageSize;
                              });
                            },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(50),
                              foregroundColor: _cream,
                              side: BorderSide(color: _border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text('Limpiar'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            onPressed: () {
                              DateTimeRange? appliedRange;
                              if (from != null || to != null) {
                                final first = from ?? to!;
                                final last = to ?? from!;
                                appliedRange = DateTimeRange(
                                  start: first.isBefore(last) ? first : last,
                                  end: first.isBefore(last) ? last : first,
                                );
                              }
                              Navigator.of(sheetContext).pop();
                              if (!mounted) return;
                              setState(() {
                                _dateRange = appliedRange;
                                _routeFilter = status;
                                _visibleCount = _pageSize;
                              });
                            },
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(50),
                              backgroundColor: _green,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: Icon(Icons.filter_alt_rounded, size: 18),
                            label: Text(
                              'Aplicar filtros',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _todayLabel(DateTime date) {
    const weekdays = [
      'lunes', 'martes', 'miércoles', 'jueves',
      'viernes', 'sábado', 'domingo',
    ];
    const months = [
      'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
      'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
    ];
    return '${weekdays[date.weekday - 1]} ${date.day} de ${months[date.month - 1]}';
  }

  String _dateGroupLabel(DateTime? date, DateTime today) {
    if (date == null) return 'FECHA POR CONFIRMAR';
    if (date == today) return 'HOY · ${_formatDate(date)}';
    if (date == today.add(const Duration(days: 1))) {
      return 'MAÑANA · ${_formatDate(date)}';
    }
    return _formatDate(date).toUpperCase();
  }

  String _formatDate(DateTime date) {
    const months = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  void _changeRouteFilter(String filter) {
    if (_routeFilter == filter) return;
    setState(() => _routeFilter = filter);
  }

  Future<void> _refresh() async {
    setState(() {
      _visibleCount = _pageSize;
      _loadProgramaciones();
    });
    try {
      await _programmingFuture;
    } catch (_) {
      // El mensaje de error se muestra en la lista.
    }
  }

  Future<void> _logout() async {
    if (_loggingOut) return;
    setState(() => _loggingOut = true);
    await widget.onLogout();
  }

  void _showProfileSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        final first = _text(widget.employee['first_name'], 'Conductor');
        final last = _text(widget.employee['last_name'], '');
        final fullName = '$first $last'.trim();
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tu cuenta',
                  style: TextStyle(
                    color: _cream,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppTheme.greenSoft,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        CupertinoIcons.person_fill,
                        color: _green,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fullName,
                            style: TextStyle(
                              color: _cream,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Conductor · Sesión activa',
                            style: TextStyle(color: _muted, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                ValueListenableBuilder<ThemeMode>(
                  valueListenable: AppTheme.mode,
                  builder: (context, mode, _) {
                    final darkEnabled = mode == ThemeMode.dark;
                    return Container(
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceSoft,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _border),
                      ),
                      child: SwitchListTile(
                        value: darkEnabled,
                        onChanged: AppTheme.setDarkMode,
                        activeColor: _green,
                        secondary: Icon(
                          darkEnabled ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                          color: _green,
                        ),
                        title: Text(
                          'Modo oscuro',
                          style: TextStyle(
                            color: _cream,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        subtitle: Text(
                          darkEnabled
                              ? 'Apariencia oscura activada'
                              : 'Apariencia clara activada',
                          style: TextStyle(color: _muted, fontSize: 11),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: _loggingOut
                        ? null
                        : () {
                            Navigator.of(sheetContext).pop();
                            _logout();
                          },
                    icon: Icon(CupertinoIcons.square_arrow_right),
                    label: Text('Cerrar sesión'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB3423D),
                      side: BorderSide(color: Color(0xFFE9D2D0)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _text(dynamic value, [String fallback = 'Sin información']) {
    if (value == null || value.toString().trim().isEmpty) return fallback;
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    final name = _text(widget.employee['first_name'], 'Conductor');
    final currentDateLabel = _todayLabel(DateTime.now());
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: RefreshIndicator(
          color: _green,
          backgroundColor: _surface,
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: AppTheme.greenSoft,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(CupertinoIcons.leaf_arrow_circlepath, color: _green, size: 24),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'RSU  ·  OPERACIONES',
                              style: TextStyle(color: _muted, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.1),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Hola, $name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: _cream, fontSize: 25, fontWeight: FontWeight.w800, letterSpacing: -0.7),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 10),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mis recorridos',
                        style: TextStyle(color: _cream, fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.55),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _todayOnly ? 'Programación del $currentDateLabel.' : 'Consulta tus servicios y su estado.',
                        style: TextStyle(color: _muted, fontSize: 14, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ),
              if (_todayOnly)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 18),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(19),
                    decoration: BoxDecoration(
                      color: AppTheme.greenSoft,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(CupertinoIcons.info_circle, color: _green, size: 21),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            'El recorrido se habilita cuando todo el personal registra su asistencia y estás dentro del horario permitido.',
                            style: TextStyle(color: Color(0xFF315541), fontSize: 13, height: 1.45, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (!_todayOnly)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                  sliver: SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppTheme.greenSoft,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(Icons.tune_rounded, color: _green, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Tus filtros',
                                  style: TextStyle(
                                    color: _cream,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${_dateRange == null ? 'Todas las fechas' : '${_formatDate(_dateRange!.start)} – ${_formatDate(_dateRange!.end)}'} · $_routeFilter',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: _muted, fontSize: 10),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: _showFiltersSheet,
                            icon: Icon(Icons.filter_list_rounded, size: 17),
                            label: Text(
                              (_dateRange != null || _routeFilter != 'Todos')
                                  ? 'Editar'
                                  : 'Filtrar',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _green,
                              side: BorderSide(color: _green),
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              textStyle: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              FutureBuilder<Map<String, dynamic>>(
                future: _programmingFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator(color: _green)),
                    );
                  }
                  if (snapshot.hasError) {
                    final error = snapshot.error;
                    final message = error is ApiException
                        ? error.message
                        : 'No se pudieron cargar las programaciones. Revisa tu conexión.';
                    if (error is ApiException && error.statusCode == 401) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) widget.onLogout();
                      });
                    }
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: 'No se pudo cargar la información',
                        message: message,
                        action: 'Volver a intentar',
                        onTap: () => setState(_loadProgramaciones),
                      ),
                    );
                  }

                  final response = snapshot.data ?? {};
                  final items = (response['data'] as List?) ?? [];
                  final now = DateTime.now();
                  final today = DateTime(now.year, now.month, now.day);
                  final filteredItems = items.where((raw) {
                    if (raw is! Map) return false;
                    final routeStarted = _apiFlag(raw['route_started']);
                    final routeFinished = _apiFlag(raw['route_finished']);
                    final effectiveDate = _effectiveProgrammingDate(raw);

                    if (!_todayOnly && _dateRange != null) {
                      if (effectiveDate == null) return false;
                      final start = DateTime(
                        _dateRange!.start.year,
                        _dateRange!.start.month,
                        _dateRange!.start.day,
                      );
                      final endExclusive = DateTime(
                        _dateRange!.end.year,
                        _dateRange!.end.month,
                        _dateRange!.end.day,
                      ).add(const Duration(days: 1));
                      if (effectiveDate.isBefore(start) || !effectiveDate.isBefore(endExclusive)) {
                        return false;
                      }
                    }

                    if (_todayOnly || _routeFilter == 'Todos') return true;
                    switch (_routeFilter) {
                      case 'En curso':
                        return routeStarted && !routeFinished;
                      case 'Finalizados':
                        return routeFinished;
                      case 'Pendientes':
                        return !routeStarted && !routeFinished;
                      default:
                        return true;
                    }
                  }).toList();

                  int compareBySchedule(
                    Map<String, dynamic> a,
                    Map<String, dynamic> b, {
                    bool newestFirst = false,
                  }) {
                    final aDate = _effectiveProgrammingDate(a, referenceDate: today);
                    final bDate = _effectiveProgrammingDate(b, referenceDate: today);
                    if (aDate == null && bDate != null) return 1;
                    if (aDate != null && bDate == null) return -1;
                    if (aDate != null && bDate != null) {
                      final dateOrder = aDate.compareTo(bDate);
                      if (dateOrder != 0) return newestFirst ? -dateOrder : dateOrder;
                    }
                    return _programmingMinutes(a['hours']).compareTo(
                      _programmingMinutes(b['hours']),
                    );
                  }

                  final activeItems = <Map<String, dynamic>>[];
                  final upcomingItems = <Map<String, dynamic>>[];
                  final historyItems = <Map<String, dynamic>>[];

                  for (final raw in filteredItems) {
                    final item = Map<String, dynamic>.from(raw as Map);
                    final started = _apiFlag(item['route_started']);
                    final finished = _apiFlag(item['route_finished']);
                    final date = _effectiveProgrammingDate(item, referenceDate: today);
                    if (started && !finished) {
                      activeItems.add(item);
                    } else if (!finished && (date == null || !date.isBefore(today))) {
                      upcomingItems.add(item);
                    } else {
                      historyItems.add(item);
                    }
                  }

                  activeItems.sort(compareBySchedule);
                  upcomingItems.sort(compareBySchedule);
                  historyItems.sort((a, b) =>
                      compareBySchedule(a, b, newestFirst: true));

                  if (filteredItems.isEmpty) {
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyState(
                        icon: Icons.event_available_rounded,
                        title: items.isEmpty
                            ? (_todayOnly ? 'Hoy no tienes recorridos' : 'Aún no tienes recorridos')
                            : 'No hay recorridos en este filtro',
                        message: items.isEmpty
                            ? (_todayOnly
                                ? 'No hay recorridos asignados para el día de hoy.'
                                : 'Cuando administración te asigne un recorrido, aparecerá en esta sección.')
                            : 'Prueba con otro estado para consultar tus recorridos.',
                        action: 'Actualizar',
                        onTap: () => setState(_loadProgramaciones),
                      ),
                    );
                  }

                  final allOrderedItems = <Map<String, dynamic>>[
                    ...activeItems,
                    ...upcomingItems,
                    ...historyItems,
                  ];
                  final visibleItems = allOrderedItems.take(_visibleCount).toList();
                  final displayEntries = <Map<String, dynamic>>[
                    {
                      'kind': 'summary',
                      'visible': visibleItems.length,
                      'total': allOrderedItems.length,
                    },
                  ];

                  void appendSection(
                    String title,
                    List<Map<String, dynamic>> sectionItems,
                  ) {
                    if (sectionItems.isEmpty) return;
                    displayEntries.add({
                      'kind': 'section',
                      'label': title,
                      'count': sectionItems.length,
                    });
                    String? previousDateKey;
                    for (final item in sectionItems) {
                      final itemDate = _effectiveProgrammingDate(item, referenceDate: today);
                      final dateKey = itemDate == null
                          ? 'unknown'
                          : '${itemDate.year}-${itemDate.month}-${itemDate.day}';
                      if (dateKey != previousDateKey) {
                        displayEntries.add({
                          'kind': 'date',
                          'label': _dateGroupLabel(itemDate, today),
                        });
                        previousDateKey = dateKey;
                      }
                      displayEntries.add({'kind': 'item', 'data': item});
                    }
                  }

                  final visibleIds = visibleItems.map((item) => item['id'].toString()).toSet();
                  appendSection(
                    'EN CURSO',
                    activeItems.where((item) => visibleIds.contains(item['id'].toString())).toList(),
                  );
                  appendSection(
                    'PRÓXIMOS RECORRIDOS',
                    upcomingItems.where((item) => visibleIds.contains(item['id'].toString())).toList(),
                  );
                  appendSection(
                    'HISTORIAL',
                    historyItems.where((item) => visibleIds.contains(item['id'].toString())).toList(),
                  );

                  if (visibleItems.length < allOrderedItems.length) {
                    displayEntries.add({'kind': 'load_more'});
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 28),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final entry = displayEntries[index];
                          final kind = entry['kind'];
                          if (kind == 'summary') {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 7),
                              child: Row(
                                children: [
                                  Text(
                                    'Mostrando ${entry['visible']} de ${entry['total']} recorridos',
                                    style: TextStyle(
                                      color: _muted,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    'ORDENADOS POR FECHA',
                                    style: TextStyle(
                                      color: _muted,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: .5,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }

                          if (kind == 'section') {
                            return Padding(
                              padding: const EdgeInsets.only(top: 18, bottom: 3),
                              child: _SectionHeader(
                                label: entry['label'] as String,
                                count: entry['count'] as int,
                              ),
                            );
                          }

                          if (kind == 'date') {
                            return Padding(
                              padding: const EdgeInsets.only(top: 13, bottom: 9),
                              child: _DateGroupHeader(label: entry['label'] as String),
                            );
                          }

                          if (kind == 'load_more') {
                            final remaining = allOrderedItems.length - visibleItems.length;
                            final nextBatch = remaining > _pageSize ? _pageSize : remaining;
                            return Padding(
                              padding: const EdgeInsets.only(top: 8, bottom: 12),
                              child: Center(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      _visibleCount = (_visibleCount + _pageSize)
                                          .clamp(0, allOrderedItems.length)
                                          .toInt();
                                    });
                                  },
                                  icon: Icon(Icons.expand_more_rounded, size: 19),
                                  label: Text('Cargar $nextBatch más'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: _green,
                                    side: BorderSide(color: _green),
                                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }

                          final item = Map<String, dynamic>.from(entry['data'] as Map);
                          final programmingId = int.tryParse(item['id'].toString());
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 13),
                            child: _ProgrammingCard(
                              item: item,
                              today: _todayOnly,
                              text: _text,
                              onTap: programmingId == null
                                  ? () {}
                                  : () {
                                      Navigator.of(context)
                                          .push(
                                            MaterialPageRoute<void>(
                                              builder: (_) => ProgrammingDetailScreen(
                                                programmingId: programmingId,
                                              ),
                                            ),
                                          )
                                          .then((_) {
                                            if (mounted) _refresh();
                                          });
                                    },
                            ),
                          );
                        },
                        childCount: displayEntries.length,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: CupertinoTabBar(
        backgroundColor: _surface,
        activeColor: _green,
        inactiveColor: _muted,
        currentIndex: _todayOnly ? 0 : 1,
        onTap: (index) {
          if (index == 0) {
            _changeFilter(true);
          } else if (index == 1) {
            _changeFilter(false);
          } else {
            _showProfileSheet();
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(CupertinoIcons.today), label: 'Hoy'),
          BottomNavigationBarItem(icon: Icon(CupertinoIcons.map), label: 'Recorridos'),
          BottomNavigationBarItem(icon: Icon(CupertinoIcons.person_crop_circle), label: 'Perfil'),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            color: _muted,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: AppTheme.surfaceSoft,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            count.toString(),
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Divider(color: _border, height: 1)),
      ],
    );
  }
}

class _DateGroupHeader extends StatelessWidget {
  const _DateGroupHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(
            color: _green,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 9),
        Text(
          label,
          style: TextStyle(
            color: _cream,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: .75,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Divider(color: _border, height: 1)),
      ],
    );
  }
}

String _formatCardDate(DateTime date) {
  const months = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

class _ProgrammingCard extends StatelessWidget {
  const _ProgrammingCard({
    required this.item,
    required this.today,
    required this.text,
    required this.onTap,
  });

  final Map<String, dynamic> item;
  final bool today;
  final String Function(dynamic, [String]) text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final people = (item['people'] as List?) ?? [];
    final routeStarted = _apiFlag(item['route_started']);
    final routeFinished = _apiFlag(item['route_finished']);
    final ready = _apiFlag(item['can_start_route']);
    final status = routeFinished
        ? 'Finalizado'
        : routeStarted
            ? 'En curso'
            : ready
                ? 'Listo para iniciar'
                : text(item['status'], 'Programado');

    final statusColor = routeFinished
        ? const Color(0xFF64748B)
        : routeStarted
            ? const Color(0xFF16865A)
            : ready
                ? _green
                : const Color(0xFFB7791F);
    final statusBackground = routeFinished
        ? const Color(0xFFE9EEF3)
        : routeStarted
            ? const Color(0xFFE2F5EA)
            : ready
                ? AppTheme.greenSoft
                : const Color(0xFFFFF4DE);

    final routeDate = _effectiveProgrammingDate(item);
    final dateText = routeDate == null
        ? text(item['date'], (item['days'] as List?)?.join(' · ') ?? 'Fecha pendiente')
        : _formatCardDate(routeDate);
    final zone = text(item['zone'], 'Zona sin especificar');
    final vehicle = text(item['vehicle'], 'Sin vehículo');
    final plate = text(item['plate'], 'Sin placa');
    final hours = text(item['hours'], 'Horario por confirmar');

    Widget metaItem(IconData icon, String label, String value) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          decoration: BoxDecoration(
            color: AppTheme.surfaceSoft,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            children: [
              Icon(icon, color: _muted, size: 17),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _muted,
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .45,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _cream,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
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

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: AppTheme.isDark ? .10 : .045),
                blurRadius: 18,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.greenSoft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      'RSU  #${text(item['id'])}',
                      style: TextStyle(
                        color: _green,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .5,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusBackground,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Text(
                zone,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _cream,
                  fontSize: 19,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.45,
                ),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  Icon(Icons.calendar_month_rounded, color: _green, size: 17),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      dateText,
                      style: TextStyle(
                        color: _cream,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Icon(Icons.schedule_rounded, color: _green, size: 17),
                  const SizedBox(width: 6),
                  Text(
                    hours,
                    style: TextStyle(
                      color: _cream,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  metaItem(Icons.local_shipping_outlined, 'Vehículo', vehicle),
                  const SizedBox(width: 8),
                  metaItem(Icons.pin_outlined, 'Placa', plate),
                ],
              ),
              if (today && people.isNotEmpty) ...[
                const SizedBox(height: 14),
                Divider(color: _border, height: 1),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.groups_2_outlined, color: _green, size: 18),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Personal asignado',
                        style: TextStyle(
                          color: _cream,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '${item['present_count'] ?? 0}/${people.length} presentes',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    minHeight: 5,
                    value: people.isEmpty
                        ? 0
                        : (((item['present_count'] as num?)?.toDouble() ?? 0) /
                                people.length)
                            .clamp(0.0, 1.0),
                    backgroundColor: AppTheme.surfaceSoft,
                    valueColor: AlwaysStoppedAnimation<Color>(_green),
                  ),
                ),
                const SizedBox(height: 9),
                ...people.map((raw) {
                  final person = Map<String, dynamic>.from(raw as Map);
                  final attended = _apiFlag(person['attended']);
                  final role = person['role'] == 'driver' ? 'Conductor' : 'Ayudante';
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          attended ? Icons.check_circle_rounded : Icons.schedule_rounded,
                          color: attended ? _green : _muted,
                          size: 15,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            text(person['name']),
                            style: TextStyle(
                              color: _cream,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(role, style: TextStyle(color: _muted, fontSize: 9)),
                      ],
                    ),
                  );
                }),
              ],
              const SizedBox(height: 14),
              Divider(color: _border, height: 1),
              const SizedBox(height: 11),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'Ver programación',
                    style: TextStyle(
                      color: _green,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.arrow_forward_rounded, color: _green, size: 17),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _muted, size: 17),
          const SizedBox(width: 9),
          SizedBox(width: 76, child: Text(label, style: TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w600))),
          Expanded(child: Text(value, style: TextStyle(color: _cream, fontSize: 13, fontWeight: FontWeight.w600, height: 1.35))),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.title, required this.message, required this.action, required this.onTap});
  final IconData icon;
  final String title;
  final String message;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(30, 35, 30, 35),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 46, color: _muted),
            const SizedBox(height: 15),
            Text(title, textAlign: TextAlign.center, style: TextStyle(color: _cream, fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 7),
            Text(message, textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 13, height: 1.5)),
            const SizedBox(height: 18),
            TextButton(onPressed: onTap, child: Text(action, style: TextStyle(color: _green, fontWeight: FontWeight.w800))),
          ],
        ),
      ),
    );
  }
}
