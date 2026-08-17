import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/api_service.dart';
import 'providers/session_provider.dart';
import 'screens/beneficios_screen.dart';
import 'screens/cuenta_screen.dart';
import 'screens/favoritos_screen.dart';
import 'screens/historial_screen.dart';
import 'screens/inicio_screen.dart';
import 'screens/mis_datos_screen.dart';
import 'screens/notificaciones_screen.dart';
import 'screens/noticias_screen.dart';
import 'screens/portada_screen.dart';
import 'screens/scan_qr_screen.dart';
import 'screens/tarjeta_screen.dart';
import 'screens/validacion_screen.dart';
import 'theme.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SessionProvider()),
      ],
      child: const MphApp(),
    ),
  );
}

class MphApp extends StatelessWidget {
  const MphApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mi Padre Hurtado',
      debugShowCheckedModeBanner: false,
      navigatorKey: appNavigatorKey,
      theme: PhTheme.light,
      home: const MainNavigator(),
    );
  }
}

class MainNavigator extends StatefulWidget {
  const MainNavigator({super.key});

  @override
  State<MainNavigator> createState() => _MainNavigatorState();
}

class _MainNavigatorState extends State<MainNavigator> {
  String _currentScreen = 'portada';
  final ApiService _apiService = ApiService();
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSubscription;
  String? _pendingRedeemToken;
  bool _openingRedeemScreen = false;
  int _unreadNotifications = 0;
  bool _loadingUnread = false;
  int _selectedTabIndex = 0;

  static const Set<String> _publicScreens = {'portada', 'validacion'};

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initDeepLinks() async {
    _linkSubscription = _appLinks.uriLinkStream.listen(
      _handleDeepLink,
      onError: (_) {},
    );

    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        _handleDeepLink(initialUri);
      }
    } catch (_) {
      // Sin link inicial o plataforma sin soporte.
    }
  }

  void _handleDeepLink(Uri uri) {
    if (uri.scheme != 'tarjetavecino' || uri.host != 'redeem') return;

    final token = (uri.queryParameters['token'] ?? '').trim();
    if (token.isEmpty) return;

    _pendingRedeemToken = token;
    WidgetsBinding.instance.addPostFrameCallback((_) => _processPendingRedeem());
  }

  void _processPendingRedeem() {
    final token = _pendingRedeemToken;
    if (token == null || !mounted || _openingRedeemScreen) return;

    final session = context.read<SessionProvider>();
    if (session.restoringSession) return;

    if (session.user == null) {
      // Se conserva el token pendiente hasta que el vecino inicie sesión.
      if (!_publicScreens.contains(_currentScreen) || _currentScreen == 'portada') {
        _goTo('validacion');
      }
      return;
    }

    _pendingRedeemToken = null;
    _openingRedeemScreen = true;
    appNavigatorKey.currentState
        ?.push(
          MaterialPageRoute(
            builder: (_) => ScanQrScreen(deepLinkToken: token),
          ),
        )
        .whenComplete(() => _openingRedeemScreen = false);
  }

  void _goTo(String screen) {
    if (!mounted) return;
    setState(() => _currentScreen = screen);
  }

  void _goToShellTab(int index) {
    if (!mounted) return;
    setState(() {
      _selectedTabIndex = index;
      _currentScreen = 'shell';
    });
  }

  Future<void> _refreshUnreadCount() async {
    if (_loadingUnread) return;

    setState(() => _loadingUnread = true);
    try {
      final count = await _apiService.fetchUnreadNotificationsCount();
      if (!mounted) return;
      setState(() {
        _unreadNotifications = count;
      });
    } catch (_) {
      // No bloquear UI por un fallo de badge.
    } finally {
      if (mounted) {
        setState(() => _loadingUnread = false);
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final session = context.watch<SessionProvider>();
    if (session.restoringSession) {
      return;
    }

    if (session.user != null && _publicScreens.contains(_currentScreen)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goTo('shell'));
      WidgetsBinding.instance.addPostFrameCallback((_) => _refreshUnreadCount());
      WidgetsBinding.instance.addPostFrameCallback((_) => _processPendingRedeem());
      return;
    }

    if (session.user != null && _pendingRedeemToken != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _processPendingRedeem());
    }

    if (session.user == null && !_publicScreens.contains(_currentScreen)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goTo('validacion'));
      _unreadNotifications = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    if (session.restoringSession) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: PhColors.blue),
        ),
      );
    }

    return Scaffold(
      body: _buildCurrentScreen(),
    );
  }

  Widget _buildCurrentScreen() {
    switch (_currentScreen) {
      case 'portada':
        return PortadaScreen(
          onContinue: () => _goTo('validacion'),
        );
      case 'validacion':
        return ValidacionScreen(
          onBack: () => _goTo('portada'),
          onSuccess: () {
            _refreshUnreadCount();
            _goTo('shell');
          },
        );
      case 'beneficios':
        return BeneficiosScreen(
          onBack: () => _goTo('shell'),
        );
      case 'favoritos':
        return FavoritosScreen(
          onBack: () => _goTo('shell'),
        );
      case 'historial':
        return HistorialScreen(
          onBack: () => _goTo('shell'),
        );
      case 'mis_datos':
        return MisDatosScreen(
          onBack: () => _goTo('shell'),
        );
      case 'notificaciones':
        return NotificacionesScreen(
          onBack: () {
            _goTo('shell');
            _refreshUnreadCount();
          },
          onUnreadChanged: (count) {
            if (!mounted) return;
            setState(() => _unreadNotifications = count);
          },
        );
      case 'ayuda':
        return _AyudaScreen(
          onBack: () => _goTo('shell'),
        );
      case 'shell':
        return _AuthenticatedShell(
          selectedTabIndex: _selectedTabIndex,
          unreadNotifications: _unreadNotifications,
          loadingUnread: _loadingUnread,
          onSelectTab: _goToShellTab,
          onOpenBenefits: () => _goTo('beneficios'),
          onOpenHistory: () => _goTo('historial'),
          onOpenNewsTab: () => _goToShellTab(2),
          onOpenFavorites: () => _goTo('favoritos'),
          onOpenNotifications: () => _goTo('notificaciones'),
          onOpenMisDatos: () => _goTo('mis_datos'),
          onOpenAyuda: () => _goTo('ayuda'),
          onLogout: () async {
            await context.read<SessionProvider>().logout();
            _goTo('validacion');
          },
        );
      default:
        return const Center(child: Text("Pantalla no encontrada"));
    }
  }
}

class _AuthenticatedShell extends StatelessWidget {
  const _AuthenticatedShell({
    required this.selectedTabIndex,
    required this.unreadNotifications,
    required this.loadingUnread,
    required this.onSelectTab,
    required this.onOpenBenefits,
    required this.onOpenHistory,
    required this.onOpenNewsTab,
    required this.onOpenFavorites,
    required this.onOpenNotifications,
    required this.onOpenMisDatos,
    required this.onOpenAyuda,
    required this.onLogout,
  });

  final int selectedTabIndex;
  final int unreadNotifications;
  final bool loadingUnread;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onOpenBenefits;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenNewsTab;
  final VoidCallback onOpenFavorites;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenMisDatos;
  final VoidCallback onOpenAyuda;
  final Future<void> Function() onLogout;

  static const Color _activeNavColor = Color(0xFF008A4B);
  static const Color _inactiveNavColor = Color(0xFF828282);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: selectedTabIndex,
        children: [
          InicioScreen(
            onOpenBenefits: onOpenBenefits,
            onOpenHistory: onOpenHistory,
            onOpenNews: onOpenNewsTab,
            onOpenNotifications: onOpenNotifications,
            unreadNotifications: unreadNotifications,
            loadingUnread: loadingUnread,
          ),
          const _TarjetaTabView(),
          const NoticiasScreen(),
          CuentaScreen(
            onOpenMisDatos: onOpenMisDatos,
            onOpenFavoritos: onOpenFavorites,
            onOpenNotificaciones: onOpenNotifications,
            onOpenHistorial: onOpenHistory,
            onOpenAyuda: onOpenAyuda,
            unreadNotifications: unreadNotifications,
            onLogout: onLogout,
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Color(0xFFE6E6E6)),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: selectedTabIndex,
          onTap: onSelectTab,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: _activeNavColor,
          unselectedItemColor: _inactiveNavColor,
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 12,
          ),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Inicio',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.badge_outlined),
              activeIcon: Icon(Icons.badge),
              label: 'Tarjeta',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.newspaper_outlined),
              activeIcon: Icon(Icons.newspaper),
              label: 'Noticias',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Mi Cuenta',
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaTabView extends StatelessWidget {
  const _TarjetaTabView();

  @override
  Widget build(BuildContext context) {
    return TarjetaScreen(
      onBack: () {},
    );
  }
}

class _AyudaScreen extends StatelessWidget {
  const _AyudaScreen({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PhColors.bg,
      appBar: AppBar(
        leading: IconButton(
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Volver',
        ),
        title: const Text(
          'Ayuda / Preguntas Frecuentes',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: PhColors.blue,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          _FaqTile(
            question: '¿Cómo uso mi Tarjeta Vecino Digital?',
            answer: 'Ingresa a la pestaña Tarjeta y presenta el código QR al momento de validar tus beneficios o atenciones.',
          ),
          _FaqTile(
            question: '¿Cómo actualizo mis datos?',
            answer: 'Desde Mi Cuenta puedes entrar a Mis Datos, editar teléfono, correo y dirección, y guardar los cambios.',
          ),
          _FaqTile(
            question: '¿Dónde veo mis notificaciones?',
            answer: 'Presiona la campana en Inicio o abre la opción Notificaciones desde Mi Cuenta.',
          ),
        ],
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: ExpansionTile(
        title: Text(
          question,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF111827),
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text(
            answer,
            style: const TextStyle(
              color: PhColors.greyText,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
