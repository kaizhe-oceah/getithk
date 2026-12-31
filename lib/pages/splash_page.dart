// Project imports:
import '../components/splash_view.dart';
import '../components/update_card.dart';
import '../controllers/home_controller.dart';
import '../imports.dart';
import '../services/app_update_service.dart';
import '../services/network_service.dart';
import '../services/notification_service.dart';
import '../services/socket_service.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  AppUpdate? _update;

  /// Light icons, on the dark splash.
  static const SystemUiOverlayStyle _overlayStyle = SystemUiOverlayStyle.light;

  late final AnimationController _introController = AnimationController(
    vsync: this,
    duration: SplashView.introDuration,
  );

  @override
  void initState() {
    super.initState();

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final Future<void> precache = SplashView.precache(context);
      final Future<AppUpdate?> updateCheck = AppUpdateService.check();

      // live or staging API first, so nothing loads from the wrong one
      await ApiService.loadApiMode();
      HomeController.preload().ignore();

      await precache;
      if (!mounted) return;

      context.read<AppController>().loadSocialLogins().ignore();

      await _introController.forward();
      final AppUpdate? update = await updateCheck;
      if (!mounted) return;

      if (update != null) {
        setState(() => _update = update);
        return;
      }
      await _openHome();
    });
  }

  Future<void> _openHome() async {
    // access some services
    await 0.001.delay();
    NotificationService.shouldListenNotification();
    SocketService.start();
    NetworkService.start();

    if (AppPreferences.getUser() != null) {
      await context.read<ThemeController>().loadTheme();
      if (!mounted) return;
      context.read<AppController>().setUser = AppPreferences.getUser()!;

      ApiService.updateApiBaseUrl(role: AppPreferences.getThemeRole());
      SocketService.joinSession();
    }

    AppNavigator.pushReplacementNamedWithFade(
      context,
      RouteName.mainPage,
      fromStyle: _overlayStyle,
    );
  }

  @override
  void dispose() {
    _introController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppUpdate? update = _update;

    return AppScaffold.basic(
      backgroundColor: AppColors.darkBackgroundColor,
      forceOverlayStyle: _overlayStyle,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: update == null ? 0 : 1),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        builder: (context, cardIn, _) => Stack(
          fit: StackFit.expand,
          children: [
            AnimatedBuilder(
              animation: _introController,
              builder: (context, _) => SplashView(
                progress: _introController.value,
                alignment: Alignment(0, -0.55 * cardIn),
              ),
            ),
            if (update != null)
              Align(
                alignment: Alignment.bottomCenter,
                child: FractionalTranslation(
                  translation: Offset(0, 1 - cardIn),
                  child: UpdateCard(update: update, onContinue: _openHome),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
