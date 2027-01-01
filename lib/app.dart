import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'providers/activity_providers.dart';
import 'providers/admin_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/catalogue_provider.dart';
import 'providers/clubs_provider.dart';
import 'providers/loans_provider.dart';
import 'providers/settings_provider.dart';
import 'services/auth_service.dart';
import 'services/book_service.dart';
import 'services/chat_service.dart';
import 'services/club_service.dart';
import 'services/event_service.dart';
import 'services/file_service.dart';
import 'services/loan_service.dart';
import 'services/moderation_service.dart';
import 'services/notification_service.dart';
import 'services/pdf_service.dart';
import 'services/push_service.dart';
import 'services/reminder_service.dart';
import 'utils/theme.dart';
import 'views/shell/main_shell.dart';

class BookShareApp extends StatelessWidget {
  final SharedPreferences preferences;

  /// Remplacés par des versions simulées dans les tests.
  final AuthService? auth;
  final FirebaseFirestore? db;

  const BookShareApp({
    super.key,
    required this.preferences,
    this.auth,
    this.db,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Services
        Provider(create: (_) => auth ?? AuthService()),
        Provider(create: (_) => BookService(db: db)),
        Provider(create: (_) => ChatService(db: db)),
        Provider(create: (_) => ClubService(db: db)),
        Provider(create: (_) => EventService(db: db)),
        Provider(create: (_) => FileService(db: db)),
        Provider(create: (_) => ModerationService(db: db)),
        Provider(create: (_) => NotificationService(db: db)),
        Provider(create: (_) => PdfService()),
        Provider(
          create: (context) =>
              LoanService(context.read<NotificationService>(), db: db),
        ),
        // État de l'application
        ChangeNotifierProvider(create: (_) => SettingsProvider(preferences)),
        ChangeNotifierProvider(
          create: (context) =>
              AppAuthProvider(context.read<AuthService>(), PushService()),
        ),
        ChangeNotifierProxyProvider<AppAuthProvider, CatalogueProvider>(
          create: (context) => CatalogueProvider(context.read<BookService>()),
          update: (_, auth, provider) => provider!..bind(auth.member),
        ),
        ChangeNotifierProxyProvider<AppAuthProvider, LoansProvider>(
          create: (context) => LoansProvider(
            context.read<LoanService>(),
            context.read<NotificationService>(),
            ReminderService(),
          ),
          update: (_, auth, provider) => provider!..bind(auth.member),
        ),
        ChangeNotifierProxyProvider<AppAuthProvider, EventsProvider>(
          create: (context) => EventsProvider(context.read<EventService>()),
          update: (_, auth, provider) => provider!..bind(auth.member),
        ),
        ChangeNotifierProxyProvider<AppAuthProvider, ClubsProvider>(
          create: (context) => ClubsProvider(context.read<ClubService>()),
          update: (_, auth, provider) => provider!..bind(auth.member),
        ),
        ChangeNotifierProxyProvider<AppAuthProvider, ChatProvider>(
          create: (context) => ChatProvider(context.read<ChatService>()),
          update: (_, auth, provider) => provider!..bind(auth.member),
        ),
        ChangeNotifierProxyProvider<AppAuthProvider, NotificationsProvider>(
          create: (context) =>
              NotificationsProvider(context.read<NotificationService>()),
          update: (_, auth, provider) => provider!..bind(auth.member),
        ),
        ChangeNotifierProxyProvider<AppAuthProvider, AdminProvider>(
          create: (context) => AdminProvider(
            context.read<LoanService>(),
            context.read<AuthService>(),
            context.read<ModerationService>(),
          ),
          update: (_, auth, provider) => provider!..bind(auth.member),
        ),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'BookShare',
          theme: buildTheme(settings.color, Brightness.light),
          darkTheme: buildTheme(settings.color, Brightness.dark),
          themeMode: settings.themeMode,
          locale: Locale(settings.language),
          supportedLocales: const [Locale('fr'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const MainShell(),
        ),
      ),
    );
  }
}

/// Affiché si Firebase n'est pas configuré, au lieu d'un écran blanc.
class FirebaseErrorApp extends StatelessWidget {
  final String details;
  const FirebaseErrorApp({super.key, required this.details});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: SingleChildScrollView(
                  child: Text(
                    'Firebase n’est pas configuré.\n\n'
                    'Sur Android, place google-services.json dans '
                    'android/app/ puis relance l’application.\n\n$details',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
