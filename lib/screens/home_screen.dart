import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons, CupertinoTabBar;
import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import '../services/programming_service.dart';
import 'programming_detail_screen.dart';
import '../theme/app_theme.dart';

const _background = AppColors.background;
const _surface = AppColors.surface;
const _border = AppColors.border;
const _cream = AppColors.text;
const _muted = AppColors.muted;
const _green = AppColors.green;
const _pending = AppColors.muted;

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
    // Las fechas de la API suelen mostrarse como día/mes/año.
    return DateTime(year, second, first);
  }
  return null;
}

DateTime? _effectiveProgrammingDate(Map<dynamic, dynamic> item) {
  return _programmingDate(item['date']) ??
      _programmingDate(
        (item['days'] as List?)?.isNotEmpty == true
            ? (item['days'] as List).first
            : null,
      );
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
                  color: const Color(0xFFF5F7F5),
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
                                  style: const TextStyle(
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
                                  style: const TextStyle(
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
                backgroundColor: const Color(0xFFF5F7F5),
                selectedColor: const Color(0xFFE5F2E9),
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
                        const Expanded(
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
                          icon: const Icon(Icons.close_rounded, color: _muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    const Text(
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
                    const Text(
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
                            backgroundColor: const Color(0xFFF5F7F5),
                            selectedColor: const Color(0xFFE5F2E9),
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
                              side: const BorderSide(color: _border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text('Limpiar'),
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
                            icon: const Icon(Icons.filter_alt_rounded, size: 18),
                            label: const Text(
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
                const Text(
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
                        color: const Color(0xFFEAF3ED),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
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
                            style: const TextStyle(
                              color: _cream,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'Conductor · Sesión activa',
                            style: TextStyle(color: _muted, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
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
                    icon: const Icon(CupertinoIcons.square_arrow_right),
                    label: const Text('Cerrar sesión'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB3423D),
                      side: const BorderSide(color: Color(0xFFE9D2D0)),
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
                          color: const Color(0xFFE8F3EC),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(CupertinoIcons.leaf_arrow_circlepath, color: _green, size: 24),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'RSU  ·  OPERACIONES',
                              style: TextStyle(color: _muted, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.1),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Hola, $name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: _cream, fontSize: 25, fontWeight: FontWeight.w800, letterSpacing: -0.7),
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
                      const Text(
                        'Mis recorridos',
                        style: TextStyle(color: _cream, fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.55),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _todayOnly ? 'Programación del $currentDateLabel.' : 'Consulta tus servicios y su estado.',
                        style: const TextStyle(color: _muted, fontSize: 14, height: 1.4),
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
                      color: const Color(0xFFEAF3ED),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(CupertinoIcons.info_circle, color: _green, size: 21),
                        const SizedBox(width: 11),
                        const Expanded(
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
                              color: const Color(0xFFEAF3ED),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(Icons.tune_rounded, color: _green, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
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
                                  style: const TextStyle(color: _muted, fontSize: 10),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: _showFiltersSheet,
                            icon: const Icon(Icons.filter_list_rounded, size: 17),
                            label: Text(
                              (_dateRange != null || _routeFilter != 'Todos')
                                  ? 'Editar'
                                  : 'Filtrar',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _green,
                              side: const BorderSide(color: _green),
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              textStyle: const TextStyle(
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

                  // Primero los recorridos iniciados; luego los próximos por fecha y hora.
                  // Los históricos quedan al final, del más reciente al más antiguo.
                  filteredItems.sort((a, b) {
                    final aMap = Map<String, dynamic>.from(a as Map);
                    final bMap = Map<String, dynamic>.from(b as Map);
                    final aActive = _apiFlag(aMap['route_started']) && !_apiFlag(aMap['route_finished']);
                    final bActive = _apiFlag(bMap['route_started']) && !_apiFlag(bMap['route_finished']);
                    if (aActive != bActive) return aActive ? -1 : 1;

                    final aDate = _effectiveProgrammingDate(aMap) ?? DateTime(2100);
                    final bDate = _effectiveProgrammingDate(bMap) ?? DateTime(2100);
                    final aPast = aDate.isBefore(today);
                    final bPast = bDate.isBefore(today);
                    if (aPast != bPast) return aPast ? 1 : -1;
                    final dateOrder = aPast ? bDate.compareTo(aDate) : aDate.compareTo(bDate);
                    if (dateOrder != 0) return dateOrder;
                    return _programmingMinutes(aMap['hours']).compareTo(
                      _programmingMinutes(bMap['hours']),
                    );
                  });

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

                  final visibleItems = filteredItems.take(_visibleCount).toList();
                  final displayEntries = <Map<String, dynamic>>[
                    {
                      'kind': 'summary',
                      'visible': visibleItems.length,
                      'total': filteredItems.length,
                    },
                  ];
                  String? previousDateKey;
                  for (final raw in visibleItems) {
                    final item = Map<String, dynamic>.from(raw as Map);
                    final itemDate = _effectiveProgrammingDate(item);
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
                  if (visibleItems.length < filteredItems.length) {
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
                                    style: const TextStyle(
                                      color: _muted,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const Spacer(),
                                  const Text(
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

                          if (kind == 'date') {
                            return Padding(
                              padding: const EdgeInsets.only(top: 13, bottom: 9),
                              child: _DateGroupHeader(label: entry['label'] as String),
                            );
                          }

                          if (kind == 'load_more') {
                            final remaining = filteredItems.length - visibleItems.length;
                            final nextBatch = remaining > _pageSize ? _pageSize : remaining;
                            return Padding(
                              padding: const EdgeInsets.only(top: 8, bottom: 12),
                              child: Center(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      _visibleCount = (_visibleCount + _pageSize)
                                          .clamp(0, filteredItems.length)
                                          .toInt();
                                    });
                                  },
                                  icon: const Icon(Icons.expand_more_rounded, size: 19),
                                  label: Text('Cargar $nextBatch más'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: _green,
                                    side: const BorderSide(color: _green),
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
          style: const TextStyle(
            color: _cream,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: .75,
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(child: Divider(color: _border, height: 1)),
      ],
    );
  }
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
    final days = (item['days'] as List?)?.join(' · ') ?? '';
    final routeStarted = _apiFlag(item['route_started']);
    final routeFinished = _apiFlag(item['route_finished']);
    final status = routeFinished
        ? 'Finalizado'
        : routeStarted
            ? 'Iniciado'
            : text(item['status'], 'Programado');
    final statusColor = routeFinished || routeStarted ? _green : _pending;
    final ready = _apiFlag(item['can_start_route']);
    final canFinish = _apiFlag(item['can_finish_route']);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _border),
            boxShadow: const [
              BoxShadow(color: Color(0x08000000), blurRadius: 18, offset: Offset(0, 5)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _green.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      'RECORRIDO #${text(item['id'])}',
                      style: const TextStyle(
                        color: _green,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Flexible(
                    child: Text(
                      status,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              _InfoLine(
                icon: Icons.calendar_today_rounded,
                label: 'Fecha',
                value: text(item['date'], days.isEmpty ? 'Sin fecha' : days),
              ),
              _InfoLine(icon: Icons.map_rounded, label: 'Zona', value: text(item['zone'])),
              _InfoLine(icon: Icons.local_shipping_rounded, label: 'Vehículo', value: text(item['vehicle'])),
              _InfoLine(icon: Icons.pin_rounded, label: 'Placa', value: text(item['plate'])),
              _InfoLine(
                icon: Icons.schedule_rounded,
                label: 'Turno',
                value: '${text(item['shift'])} · ${text(item['hours'], 'Horario no definido')}',
              ),
              if (item['notes'] != null && item['notes'].toString().trim().isNotEmpty)
                _InfoLine(
                  icon: Icons.notes_rounded,
                  label: 'Indicaciones',
                  value: text(item['notes']),
                ),
              if (today && people.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Divider(color: _border),
                Row(
                  children: [
                    const Text(
                      'Equipo de trabajo',
                      style: TextStyle(
                        color: _cream,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${item['present_count'] ?? 0} de ${people.length} presentes',
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                ...people.map((raw) {
                  final person = Map<String, dynamic>.from(raw as Map);
                  final attended = _apiFlag(person['attended']);
                  final role = person['role'] == 'driver' ? 'Conductor' : 'Ayudante';
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Icon(
                          attended ? Icons.check_circle_rounded : Icons.schedule_rounded,
                          color: attended ? _green : _pending,
                          size: 17,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            text(person['name']),
                            style: const TextStyle(
                              color: _cream,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '$role · ${text(person['attendance_status'], 'Pendiente')}',
                          style: const TextStyle(color: _muted, fontSize: 10),
                        ),
                      ],
                    ),
                  );
                }),
                if (routeStarted && canFinish)
                  Container(
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _green.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.play_circle_fill_rounded, color: _green, size: 17),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Recorrido iniciado. Recuerda finalizarlo al terminar el servicio.',
                            style: TextStyle(
                              color: _green,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (ready)
                  Container(
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _green.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.check_circle_rounded, color: _green, size: 17),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Estás dentro del horario para iniciar el recorrido.',
                            style: TextStyle(
                              color: _green,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 14),
              const Divider(color: _border),
              const Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'Ver detalle de programación',
                    style: TextStyle(
                      color: _green,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(width: 6),
                  Icon(Icons.arrow_forward_rounded, color: _green, size: 16),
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
          SizedBox(width: 76, child: Text(label, style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w600))),
          Expanded(child: Text(value, style: const TextStyle(color: _cream, fontSize: 13, fontWeight: FontWeight.w600, height: 1.35))),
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
            Text(title, textAlign: TextAlign.center, style: const TextStyle(color: _cream, fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 7),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 13, height: 1.5)),
            const SizedBox(height: 18),
            TextButton(onPressed: onTap, child: Text(action, style: const TextStyle(color: _green, fontWeight: FontWeight.w800))),
          ],
        ),
      ),
    );
  }
}
