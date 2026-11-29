import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoTheme, CupertinoThemeData;
import 'package:material_ui/material_ui.dart';
import 'screens/home_screen.dart';
import 'services/auth_service.dart';
import 'services/api_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppTheme.restoreMode();
  runApp(const RsuApp());
}

// ---------- Identidad de la aplicación ----------
const _officialLogoUrl = 'https://jloenlinea.munijlo.gob.pe/denuncia-consumidor/assets/logo-DBHCGE0v.jpeg';

// ---------- Paleta ----------
const bg = Color(0xFFF6F7F5);
const card = Color(0xFFFFFFFF);
const line = Color(0xFFE2E7E3);
const cream = Color(0xFF17221B);
const muted = Color(0xFF748078);
const green = Color(0xFF218653);
const coral = Color(0xFFC64B43);

TextStyle display(
  double size,
  Color color, {
  FontWeight w = FontWeight.w700,
  double? h,
}) => TextStyle(
  fontSize: size,
  color: color,
  fontWeight: w,
  height: h,
  letterSpacing: -0.45,
);

class RsuApp extends StatelessWidget {
  const RsuApp({super.key});

  @override
  Widget build(BuildContext context) {
    // MaterialApp must remain mounted: rebuilding it on each theme toggle
    // recreates the Navigator and can duplicate GlobalKeys in active routes.
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RSU-Project',
      locale: const Locale('es', 'PE'),
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: AppTheme.mode.value,
      themeAnimationDuration: Duration.zero,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [
        Locale('es', 'PE'),
        Locale('es'),
        Locale('en', 'US'),
        Locale('en'),
      ],
      builder: (context, child) => MaterialUiCompatibilityBridge(
        child: ValueListenableBuilder<ThemeMode>(
          valueListenable: AppTheme.mode,
          builder: (context, mode, _) {
            final brightness = mode == ThemeMode.dark
                ? Brightness.dark
                : Brightness.light;

            return CupertinoTheme(
              // Cupertino widgets in this screen use explicit colors.
              // Keep their typography stable while Material switches themes.
              data: CupertinoThemeData(
                brightness: Brightness.light,
                primaryColor: AppColors.green,
              ),
              // Apply the selected theme immediately. AnimatedTheme would
              // interpolate TextStyles between ThemeData instances and can
              // fail when a style's inherit flag differs.
              child: Theme(
                data: mode == ThemeMode.dark ? AppTheme.dark : AppTheme.light,
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
        ),
      ),
      home: const AuthGate(),
    );
  }
}


class _StartupSplash extends StatelessWidget {
  const _StartupSplash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 108,
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: line),
                  ),
                  child: Image.network(
                    _officialLogoUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.account_balance_outlined,
                      size: 48,
                      color: green,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'MUNICIPALIDAD DISTRITAL DE',
                  textAlign: TextAlign.center,
                  style: display(10, muted, w: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Text(
                  'JOSÉ LEONARDO ORTIZ',
                  textAlign: TextAlign.center,
                  style: display(15, cream, w: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Gestión de Residuos Sólidos',
                  textAlign: TextAlign.center,
                  style: display(12, muted, w: FontWeight.w500),
                ),
                const SizedBox(height: 24),
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: green,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  Map<String, dynamic>? _employee;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final employee = await AuthService.restoreSession();
      if (!mounted) return;
      setState(() {
        _employee = employee;
        _checking = false;
      });
    } catch (_) {
      await AuthService.logout();
      if (!mounted) return;
      setState(() => _checking = false);
    }
  }

  void _onLogin(Map<String, dynamic> employee) {
    setState(() => _employee = employee);
  }

  Future<void> _onLogout() async {
    await AuthService.logout();
    if (mounted) setState(() => _employee = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const _StartupSplash();
    }

    if (_employee == null) {
      // El login conserva su tema oscuro original; el resto de la app usa AppTheme.light.
      return Theme(
        data: ThemeData(
          useMaterial3: true,
          brightness: Brightness.light,
          scaffoldBackgroundColor: bg,
          colorScheme: const ColorScheme.light(
            primary: green,
            onPrimary: Colors.white,
            surface: card,
            onSurface: cream,
          ),
        ),
        child: LoginScreen(onLogin: _onLogin),
      );
    }

    return HomeScreen(employee: _employee!, onLogout: _onLogout);
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onLogin});

  final ValueChanged<Map<String, dynamic>> onLogin;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true;
  bool _loading = false;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final employee = await AuthService.login(_user.text.trim(), _pass.text);
      if (mounted) widget.onLogin(employee);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: coral,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo conectar con el servidor. Revisa tu conexión.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: coral,
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 94,
                        height: 108,
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: card,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: line),
                        ),
                        child: Image.network(
                          _officialLogoUrl,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.account_balance_outlined,
                            size: 48,
                            color: green,
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      Text(
                        'MUNICIPALIDAD DISTRITAL DE',
                        textAlign: TextAlign.center,
                        style: display(10, muted, w: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'JOSÉ LEONARDO ORTIZ',
                        textAlign: TextAlign.center,
                        style: display(17, cream, w: FontWeight.w700),
                      ),
                      const SizedBox(height: 9),
                      Container(
                        width: 42,
                        height: 3,
                        decoration: BoxDecoration(
                          color: green,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Text(
                    'Acceso de conductores',
                    textAlign: TextAlign.center,
                    style: display(23, cream, w: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Ingresa tus credenciales para consultar tu programación y gestionar tus recorridos.',
                    textAlign: TextAlign.center,
                    style: display(13, muted, w: FontWeight.w400, h: 1.45),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: line),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('Correo electrónico'),
                          TextFormField(
                            controller: _user,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autocorrect: false,
                            autofillHints: const [AutofillHints.email],
                            style: display(14, cream, w: FontWeight.w500),
                            decoration: _deco(
                              'Ingresa tu correo',
                              Icons.mail_outline_rounded,
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                    ? 'Ingresa tu correo electrónico'
                                    : null,
                          ),
                          const SizedBox(height: 17),
                          _label('Contraseña'),
                          TextFormField(
                            controller: _pass,
                            obscureText: _hide,
                            onFieldSubmitted: (_) => _login(),
                            autofillHints: const [AutofillHints.password],
                            style: display(14, cream, w: FontWeight.w500),
                            decoration: _deco(
                              'Ingresa tu contraseña',
                              Icons.lock_outline_rounded,
                            ).copyWith(
                              suffixIcon: IconButton(
                                tooltip: _hide ? 'Mostrar' : 'Ocultar',
                                onPressed: () =>
                                    setState(() => _hide = !_hide),
                                icon: Icon(
                                  _hide
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: muted,
                                  size: 20,
                                ),
                              ),
                            ),
                            validator: (value) =>
                                value == null || value.isEmpty
                                    ? 'Escribe tu contraseña'
                                    : null,
                          ),
                          const SizedBox(height: 22),
                          _PressButton(
                            label: _loading ? 'Ingresando…' : 'Iniciar sesión',
                            onTap: _loading ? null : _login,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'SISTEMA DE GESTIÓN DE RESIDUOS SÓLIDOS',
                    textAlign: TextAlign.center,
                    style: display(10, muted, w: FontWeight.w600),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'JLO',
                    textAlign: TextAlign.center,
                    style: display(10, muted, w: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String value) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Text(
          value,
          style: display(12, cream, w: FontWeight.w600),
        ),
      );

  InputDecoration _deco(String hint, IconData icon) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      hintText: hint,
      hintStyle: display(13, muted, w: FontWeight.w400),
      prefixIcon: Icon(icon, color: muted, size: 19),
      filled: true,
      fillColor: const Color(0xFFF8FAF8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 16),
      errorStyle: display(11, coral, w: FontWeight.w500),
      border: border(line),
      enabledBorder: border(line),
      focusedBorder: border(green, 1.5),
      errorBorder: border(coral),
      focusedErrorBorder: border(coral, 1.5),
    );
  }
}

class _PressButton extends StatefulWidget {
  const _PressButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  State<_PressButton> createState() => _PressButtonState();
}

class _PressButtonState extends State<_PressButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onTap == null;

    return GestureDetector(
      onTapDown: disabled ? null : (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        height: 52,
        width: double.infinity,
        margin: EdgeInsets.only(top: _down ? 1 : 0),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: disabled ? green.withValues(alpha: .55) : green,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          widget.label,
          style: display(15, Colors.white, w: FontWeight.w600),
        ),
      ),
    );
  }
}
