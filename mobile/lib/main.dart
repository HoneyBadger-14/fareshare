import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'auth/auth_repository.dart';
import 'auth/sign_in_screen.dart';
import 'data/fare_api.dart';
import 'ui/groups_page.dart';

const bool previewMode = bool.fromEnvironment('FARESHARE_PREVIEW');
const bool localApiMode = bool.fromEnvironment('FARESHARE_LOCAL_API');
const String configuredApiBaseUrl =
    String.fromEnvironment('FARESHARE_API_BASE_URL');
String get apiBaseUrl => configuredApiBaseUrl.isNotEmpty
    ? configuredApiBaseUrl
    : kIsWeb
        ? 'http://127.0.0.1:8080'
        : 'http://10.0.2.2:8080';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kReleaseMode && (previewMode || localApiMode)) {
    throw StateError('Preview and local API identity are debug-only modes.');
  }
  final locale = WidgetsBinding.instance.platformDispatcher.locale.toString();
  Intl.defaultLocale = locale;
  await initializeDateFormatting(locale);
  runApp(FareShareApp(
    authRepository: localApiMode
        ? const LocalDevAuthRepository()
        : previewMode
            ? const PreviewAuthRepository()
            : const UnconfiguredAuthRepository(),
    previewMode: previewMode,
    localMode: localApiMode,
  ));
}

class FareShareApp extends StatefulWidget {
  const FareShareApp({
    super.key,
    required this.authRepository,
    required this.previewMode,
    this.localMode = false,
  });

  final AuthRepository authRepository;
  final bool previewMode;
  final bool localMode;

  @override
  State<FareShareApp> createState() => _FareShareAppState();
}

class _FareShareAppState extends State<FareShareApp> {
  SignedInUser? _user;
  FareApi? _api;

  void _signedIn(SignedInUser user) {
    setState(() {
      _user = user;
      _api = FareApi(baseUrl: apiBaseUrl, devEmail: user.email);
    });
  }

  void _signOut() {
    _api?.close();
    setState(() {
      _user = null;
      _api = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FareShare',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF176B5B),
          surface: const Color(0xFFF9FAF6),
        ),
        scaffoldBackgroundColor: const Color(0xFFF9FAF6),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 17,
          ),
        ),
      ),
      home: _user != null && _api != null
          ? GroupsPage(api: _api!, onSignOut: _signOut)
          : SignInScreen(
              authRepository: widget.authRepository,
              previewMode: widget.previewMode,
              localMode: widget.localMode,
              onSignedIn: widget.localMode ? _signedIn : null,
            ),
    );
  }
}
