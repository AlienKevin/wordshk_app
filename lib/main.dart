import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_fgbg/flutter_fgbg.dart';
import 'package:wordshk/l10n/generated/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_portal/flutter_portal.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' show join;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/data.dart';
import 'package:uuid/uuid.dart';
import 'package:uuid/rng.dart';
import 'package:wordshk/models/language.dart';
import 'package:wordshk/pages/about_page.dart';
import 'package:wordshk/pages/dictionary_license_page.dart';
import 'package:wordshk/pages/entry_not_published_page.dart';
import 'package:wordshk/pages/entry_page.dart';
import 'package:wordshk/pages/exercise_page.dart';
import 'package:wordshk/pages/home_page.dart';
import 'package:wordshk/pages/introduction_page.dart';
import 'package:wordshk/pages/login_page.dart';
import 'package:wordshk/pages/privacy_policy_page.dart';
import 'package:wordshk/pages/quality_control_page.dart';
import 'package:wordshk/pages/settings/entry_eg_font_size_page.dart';
import 'package:wordshk/pages/settings/entry_eg_page.dart';
import 'package:wordshk/pages/settings/entry_eg_speech_rate.dart';
import 'package:wordshk/pages/settings/entry_explanation_language.dart';
import 'package:wordshk/pages/settings/entry_header_speech_rate.dart';
import 'package:wordshk/pages/settings/language_page.dart';
import 'package:wordshk/pages/settings/romanization_page.dart';
import 'package:wordshk/pages/settings/script_page.dart';
import 'package:wordshk/pages/settings/search_bar_position_page.dart';
import 'package:wordshk/pages/settings/text_size_page.dart';
import 'package:wordshk/pages/settings_page.dart';
import 'package:wordshk/pages/stories_catalog_page.dart';
import 'package:wordshk/pages/story_page.dart';
import 'package:wordshk/pages/tone_exercise_introduction_page.dart';
import 'package:wordshk/pages/tone_exercise_page.dart';
import 'package:wordshk/pages/verify_otp_page.dart';
import 'package:wordshk/src/rust/api/api.dart';
import 'package:wordshk/src/rust/frb_generated.dart';
import 'package:wordshk/states/analytics_settings_state.dart';
import 'package:wordshk/states/auto_paste_search_state.dart';
import 'package:wordshk/states/bookmark_state.dart';
import 'package:wordshk/states/entry_eg_font_size_state.dart';
import 'package:wordshk/states/entry_eg_jumpy_prs_state.dart';
import 'package:wordshk/states/entry_language_state.dart';
import 'package:wordshk/states/entry_state.dart';
import 'package:wordshk/states/exercise_introduction_state.dart';
import 'package:wordshk/states/history_state.dart';
import 'package:wordshk/states/input_mode_state.dart';
import 'package:wordshk/states/language_state.dart';
import 'package:wordshk/states/login_state.dart';
import 'package:wordshk/states/romanization_state.dart';
import 'package:wordshk/states/search_bar_position_state.dart';
import 'package:wordshk/states/search_query_state.dart';
import 'package:wordshk/states/speech_rate_state.dart';
import 'package:wordshk/utils.dart';
import 'package:wordshk/widgets/scaffold_with_bottom_navigation.dart';
import 'package:wordshk/states/text_size_state.dart';
import 'package:wordshk/models/schema.dart';
import 'package:wordshk/models/sync_mode.dart';

import 'package:wordshk/powersync.dart' as powersync;

import 'aws_service.dart';
import 'constants.dart';
import 'device_info.dart';
import 'dictionary_cache.dart';
import 'dictionary_links.dart';
import 'models/embedded.dart';
import 'states/player_state.dart';

late final Future<Database> bookmarkDatabase;
late final Future<Database> historyDatabase;
late final GoRouter router;
late final ThemeData lightTheme;
late final ThemeData darkTheme;

late final bool isPhone;

final AwsService awsService = AwsService();

final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

Future<void> main() => runMyApp();

Future<void> runMyApp({bool? firstTimeUser, Language? language}) async {
  WidgetsFlutterBinding.ensureInitialized();

  final cacheDir = (await getApplicationCacheDirectory()).path;
  final dictPath = join(cacheDir, 'dict.db');
  await prepareDictionary(File(dictPath));
  await RustLib.init();
  if (kDebugMode) {
    createLogStream().listen((msg) => debugPrint('[rust]: $msg'));
  }
  await initApi(dictPath: dictPath, dictZip: Uint8List(0));

  isPhone = await getIsPhone();
  if (isPhone) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }
  await openSyncModeDatabase();
  await powersync.openDatabase();

  final prefs = await SharedPreferences.getInstance();
  if (kDebugMode) {
    print("Opening database...");
  }

  final bool firstTimeUser_ =
      firstTimeUser ?? (prefs.getBool("firstTimeUser") ?? true);

  if (language != null) {
    prefs.setInt("language", language.index);
  }

  initializeRouter(firstTimeUser_, prefs);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AnalyticsSettingsState>(
            create: (_) => AnalyticsSettingsState(prefs), lazy: false),
        ChangeNotifierProvider<AutoPasteSearchState>(
            create: (_) => AutoPasteSearchState(prefs)),
        ChangeNotifierProvider<SearchQueryState>(
            create: (_) => SearchQueryState()),
        ChangeNotifierProvider<SearchBarPositionState>(
            create: (_) => SearchBarPositionState(prefs)),
        ChangeNotifierProvider<InputModeState>(create: (_) => InputModeState()),
        ChangeNotifierProvider<LanguageState>(
            create: (context) => LanguageState(prefs), lazy: false),
        ChangeNotifierProvider<TextSizeState>(
            create: (context) => TextSizeState(prefs), lazy: false),
        ChangeNotifierProvider<EntryLanguageState>(
            create: (_) => EntryLanguageState(prefs)),
        ChangeNotifierProvider<EntryEgFontSizeState>(
            create: (_) => EntryEgFontSizeState(prefs)),
        ChangeNotifierProvider<RomanizationState>(
            create: (context) => RomanizationState(prefs), lazy: false),
        ChangeNotifierProvider<EntryEgJumpyPrsState>(
            create: (_) => EntryEgJumpyPrsState(prefs)),
        ChangeNotifierProvider<PlayerState>(create: (_) => PlayerState()),
        ChangeNotifierProvider<SpeechRateState>(
            create: (_) => SpeechRateState(prefs)),
        ChangeNotifierProvider<BookmarkState>(
            create: (_) => BookmarkState(tableName: bookmarksTable),
            lazy: false),
        ChangeNotifierProvider<HistoryState>(
            create: (_) => HistoryState(tableName: historyTable), lazy: false),
        ChangeNotifierProvider<ExerciseIntroductionState>(
            create: (_) => ExerciseIntroductionState(prefs)),
        ChangeNotifierProvider<EntryState>(create: (_) => EntryState()),
        ChangeNotifierProvider<LoginState>(create: (_) => LoginState()),
      ],
      child: MyApp(firstTimeUser: firstTimeUser_, prefs: prefs),
    ),
  );
}

Widget entryPageBuilder(BuildContext context, GoRouterState state) {
  final entryId = dictionaryId(state.pathParameters['entryId']);
  if (entryId == null) {
    return EntryNotPublishedPage(entryVariant: state.pathParameters['entryId'] ?? '');
  }
  final params = state.uri.queryParameters;
  final key = int.tryParse(params['key'] ?? '');
  return EntryPage(
    key: ValueKey((entryId, key)),
    id: entryId,
    showFirstEntryInGroupInitially: params['showFirstInGroup'] == 'true',
    defIndex: int.tryParse(params['defIndex'] ?? ''),
    egIndex: int.tryParse(params['egIndex'] ?? ''),
    embedded: Embedded.values.asNameMap()[params['embedded']] ?? Embedded.topLevel,
  );
}

String redirectZidinV(BuildContext context, GoRouterState state) {
  final id = fragmentEntryId(state.uri) ??
      dictionaryId(state.pathParameters['entryId']);
  return id == null ? '/' : '/entry/id/$id?key=$id';
}

Future<String> redirectZidinVariant(
    BuildContext context, GoRouterState state) async {
  final fragmentId = fragmentEntryId(state.uri);
  if (fragmentId != null) {
    return '/entry/id/$fragmentId?key=$fragmentId';
  }
  final entryVariant = state.pathParameters['entryVariant']!;
  final id = await getEntryId(query: entryVariant, script: Script.traditional);
  if (id == null) {
    return '/entry/not-published/${Uri.encodeComponent(entryVariant)}';
  }
  return '/entry/id/$id?key=$id&showFirstInGroup=true';
}

initializeRouter(bool firstTimeUser, SharedPreferences prefs) {
  router = GoRouter(
    initialLocation: firstTimeUser ? '/introduction' : '/',
    routes: [
      GoRoute(
        path: '/introduction',
        builder: (context, state) => IntroductionPage(prefs: prefs),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/verify-otp',
        builder: (context, state) =>
            VerifyOtpPage(email: state.uri.queryParameters['email']!),
      ),
      StatefulShellRoute.indexedStack(
          builder: (BuildContext context, GoRouterState state,
                  StatefulNavigationShell navigationShell) =>
              ScaffoldWithBottomNavigation(navigationShell: navigationShell),
          branches: <StatefulShellBranch>[
            StatefulShellBranch(routes: <RouteBase>[
              GoRoute(
                path: '/exercise',
                builder: (context, state) => const ExercisePage(),
                routes: [
                  GoRoute(
                    path: 'tone',
                    builder: (context, state) => const ToneExercisePage(),
                  ),
                  GoRoute(
                    path: 'tone/introduction',
                    builder: (context, state) => ToneExerciseIntroductionPage(
                        openedInExercise:
                            state.uri.queryParameters['openedInExercise'] ==
                                'true'),
                  ),
                  GoRoute(
                    path: 'stories',
                    builder: (context, state) => const StoriesCatalogPage(),
                  ),
                  GoRoute(
                    path: 'stories/:storyId',
                    builder: (context, state) {
                      final storyId =
                          int.parse(state.pathParameters['storyId']!);
                      return StoryPage(storyId: storyId);
                    },
                  ),
                ],
              ),
            ]),
            StatefulShellBranch(initialLocation: '/', routes: <RouteBase>[
              GoRoute(
                  path: '/',
                  builder: (context, state) =>
                      const HomePage(title: 'words.hk'),
                  routes: [
                    GoRoute(
                        path: 'entry/id/:entryId', builder: entryPageBuilder),
                    // Handle all variations of words.hk website entry URLs
                    // https://words.hk/zidin/v/92598	㗎 / 嘎 第#1條
                    // https://words.hk/zidin/v/92598#w100955	𠿪 / 㗎 第#3條
                    // https://words.hk/zidin/v/92598/㗎	㗎 / 嘎 第#1條
                    // https://words.hk/zidin/v/92598/㗎#w100955	𠿪 / 㗎 第#3條
                    // https://words.hk/zidin/幾	幾 第#1條
                    // https://words.hk/zidin/幾#w96806	幾 第#2條
                    GoRoute(path: 'zidin/v/:entryId', redirect: redirectZidinV),
                    GoRoute(
                        path: 'zidin/v/:entryId/:entryVariant',
                        redirect: redirectZidinV),
                    GoRoute(
                      path: 'zidin/:entryVariant',
                      redirect: redirectZidinVariant,
                    ),
                    GoRoute(
                      path: 'entry/not-published/:entryVariant',
                      builder: (context, state) => EntryNotPublishedPage(
                        entryVariant: state.pathParameters['entryVariant']!,
                      ),
                    ),
                  ])
            ]),
            StatefulShellBranch(
                initialLocation: '/settings',
                routes: <RouteBase>[
                  GoRoute(
                    path: '/about',
                    builder: (context, state) => const AboutPage(),
                  ),
                  GoRoute(
                    path: '/quality-control',
                    builder: (context, state) => const QualityControlPage(),
                  ),
                  GoRoute(
                    path: '/license',
                    builder: (context, state) => const DictionaryLicensePage(),
                  ),
                  GoRoute(
                    path: '/privacy-policy',
                    builder: (context, state) => PrivacyPolicyPage(),
                  ),
                  GoRoute(
                      path: '/settings',
                      builder: (context, state) => const SettingsPage(),
                      routes: [
                        GoRoute(
                          path: 'language',
                          builder: (context, state) =>
                              const LanguageSettingsPage(),
                        ),
                        GoRoute(
                            path: 'script',
                            builder: (context, state) =>
                                const ScriptSettingsPage()),
                        GoRoute(
                            path: 'romanization',
                            builder: (context, state) =>
                                const RomanizationSettingsPage()),
                        GoRoute(
                          path: 'text-size',
                          builder: (context, state) =>
                              const TextSizeSettingsPage(),
                        ),
                        GoRoute(
                          path: 'entry/definition/language',
                          builder: (context, state) =>
                              const EntryExplanationLanguageSettingsPage(),
                        ),
                        GoRoute(
                          path: 'entry/header/speech-rate',
                          builder: (context, state) =>
                              const EntryHeaderSpeechRateSettingsPage(),
                        ),
                        GoRoute(
                          path: 'entry/example',
                          builder: (context, state) =>
                              const EntryEgSettingsPage(),
                        ),
                        GoRoute(
                          path: 'entry/example/speech-rate',
                          builder: (context, state) =>
                              const EntryEgSpeechRateSettingsPage(),
                        ),
                        GoRoute(
                          path: 'entry/example/font-size',
                          builder: (context, state) =>
                              const EntryEgFontSizeSettingsPage(),
                        ),
                        GoRoute(
                          path: 'search-bar-position',
                          builder: (context, state) =>
                              const SearchBarPositionSettingsPage(),
                        ),
                      ]),
                ]),
          ])
    ],
    observers: [SentryNavigatorObserver(routeNameExtractor: diagnosticRoute)],
  );
}

class MyApp extends StatefulWidget {
  final bool firstTimeUser;
  final SharedPreferences prefs;

  const MyApp({Key? key, required this.firstTimeUser, required this.prefs})
      : super(key: key);

  @override
  State<StatefulWidget> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _sendingAnalytics = false;
  final Map<int, Color> blueColorMap = {
    50: blueColor,
    100: blueColor,
    200: blueColor,
    300: blueColor,
    400: blueColor,
    500: blueColor,
    600: blueColor,
    700: blueColor,
    800: blueColor,
    900: blueColor,
  };

  @override
  void initState() {
    final blueSwatch = MaterialColor(blueColor.value, blueColorMap);
    accentColor(Brightness brightness) =>
        brightness == Brightness.light ? blueColor : lightBlueColor;
    const headlineLarge =
        TextStyle(fontSize: 46.0, fontWeight: FontWeight.w600);
    const headlineMedium =
        TextStyle(fontSize: 36.0, fontWeight: FontWeight.w600);
    const headlineSmall =
        TextStyle(fontSize: 28.0, fontWeight: FontWeight.w600);
    const titleLarge = TextStyle(fontSize: 22.0, fontWeight: FontWeight.w600);
    const titleMedium = TextStyle(fontSize: 18.0, fontWeight: FontWeight.w600);
    const titleSmall = TextStyle(fontSize: 16.0, fontWeight: FontWeight.w600);
    const bodyLarge = TextStyle(fontSize: 22.0);
    const bodyMedium = TextStyle(fontSize: 18.0);
    const bodySmall = TextStyle(fontSize: 16.0);
    var textTheme = const TextTheme(
      headlineLarge: headlineLarge,
      headlineMedium: headlineMedium,
      headlineSmall: headlineSmall,
      titleLarge: titleLarge,
      titleMedium: titleMedium,
      titleSmall: titleSmall,
      bodyLarge: bodyLarge,
      bodyMedium: bodyMedium,
    );
    appBarTheme(Brightness brightness) => AppBarTheme.of(context).copyWith(
          backgroundColor:
              brightness == Brightness.light ? lightGreyColor : null,
          centerTitle: true,
        );
    textSelectionTheme(Brightness brightness) => TextSelectionThemeData(
        selectionColor: lightBlueColor.withAlpha(50),
        selectionHandleColor:
            brightness == Brightness.light ? blueColor : lightBlueColor,
        cursorColor:
            brightness == Brightness.light ? blueColor : lightBlueColor);
    textButtonTheme(Brightness brightness) => TextButtonThemeData(
            style: ButtonStyle(
          textStyle: WidgetStateProperty.all(
              bodyLarge.copyWith(color: accentColor(brightness))),
          foregroundColor:
              WidgetStateProperty.resolveWith((_) => accentColor(brightness)),
        ));
    elevatedButtonTheme(Brightness brightness) => ElevatedButtonThemeData(
            style: ButtonStyle(
          backgroundColor: WidgetStateProperty.all(blueColor),
          textStyle:
              WidgetStateProperty.all(bodyLarge.copyWith(color: Colors.white)),
          foregroundColor: WidgetStateProperty.all(Colors.white),
          padding: WidgetStateProperty.all(
              const EdgeInsets.symmetric(vertical: 20.0, horizontal: 35.0)),
        ));
    dividerColor(Brightness brightness) =>
        brightness == Brightness.light ? lightGreyColor : darkGreyColor;
    dividerTheme(Brightness brightness) => DividerThemeData(
        space: 0, thickness: 1, color: dividerColor(brightness));
    switchTheme(Brightness brightness) => SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith((states) {
            // On Android, the switch is invisible when not selected (because
            // it has the same color as the background), so we need to return
            // a different color for the thumb.
            if (Platform.isAndroid &&
                brightness == Brightness.light &&
                states.isEmpty) {
              return lightGreyColor;
            }
            return null; // Use default color for all other states
          }),
        );

    const lightThemeAccentColor = blueColor;
    const darkThemeAccentColor = lightBlueColor;

    lightTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSwatch(
        brightness: Brightness.light,
        backgroundColor: Colors.white,
        accentColor: lightThemeAccentColor,
      ),
      primarySwatch: blueSwatch,
      primaryColor: blueColor,
      appBarTheme: appBarTheme(Brightness.light),
      textSelectionTheme: textSelectionTheme(Brightness.light),
      fontFamily: 'ChironHeiHK',
      textTheme: textTheme.copyWith(
          bodySmall: bodySmall.copyWith(color: darkGreyColor)),
      iconTheme: Theme.of(context).iconTheme.copyWith(color: Colors.white),
      textButtonTheme: textButtonTheme(Brightness.light),
      elevatedButtonTheme: elevatedButtonTheme(Brightness.light),
      dividerColor: dividerColor(Brightness.light),
      dividerTheme: dividerTheme(Brightness.light),
      switchTheme: switchTheme(Brightness.light),
    );
    darkTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSwatch(
        brightness: Brightness.dark,
        accentColor: lightBlueColor,
        backgroundColor: darkThemeAccentColor,
      ),
      scaffoldBackgroundColor: Colors.black,
      primarySwatch: blueSwatch,
      primaryColor: blueColor,
      canvasColor: Colors.black,
      appBarTheme: appBarTheme(Brightness.dark),
      textSelectionTheme: textSelectionTheme(Brightness.dark),
      fontFamily: 'ChironHeiHK',
      textTheme: textTheme.copyWith(
          bodySmall: bodySmall.copyWith(color: lightGreyColor)),
      iconTheme: Theme.of(context).iconTheme.copyWith(color: Colors.white),
      textButtonTheme: textButtonTheme(Brightness.dark),
      elevatedButtonTheme: elevatedButtonTheme(Brightness.dark),
      dividerColor: dividerColor(Brightness.dark),
      dividerTheme: dividerTheme(Brightness.dark),
      switchTheme: switchTheme(Brightness.dark),
    );

    super.initState();
  }

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return FGBGNotifier(
      onEvent: (event) async {
        if (!kReleaseMode || event != FGBGType.background ||
            _sendingAnalytics || !mounted) return;
        final analytics = context.read<AnalyticsSettingsState>();
        if (!analytics.enabled) return;
        final request = analytics.generation;
        _sendingAnalytics = true;
        try {
          final language = context.read<LanguageState>().language;
          final romanization =
              context.read<RomanizationState>().romanization.name;
          final textSize = context.read<TextSizeState>().textSize;
          final egJumpyPrs = context.read<EntryEgJumpyPrsState>().isJumpy;
          final numBookmarks = context.read<BookmarkState>().items.length;
          final numHistory = context.read<HistoryState>().items.length;
          final entryEgFontSize = context.read<EntryEgFontSizeState>().size;

          final prefs = widget.prefs;
          final lastSyncTime =
              DateTime.tryParse(prefs.getString("analyticsSyncTime") ?? "");
          final timeNow = DateTime.now().toUtc();
          final timeNowString = timeNow.toIso8601String();
          if (lastSyncTime != null &&
              timeNow.difference(lastSyncTime).inHours < 12) return;

          final device = await getDeviceInfo();
          if (!analytics.permits(request)) return;
          final userId = prefs.getString("userId") ??
              const Uuid().v4(config: V4Options(null, CryptoRNG()));
          if (!prefs.containsKey("userId")) {
            await prefs.setString("userId", userId);
          }
          if (!analytics.permits(request)) return;
          final message = {
            "UserId": userId,
            "Timestamp": timeNowString,
            "deviceInfo": device,
            "language": language,
            "textSize": textSize,
            "romanization": romanization,
            "egJumpyPrs": egJumpyPrs,
            "numBookmarks": numBookmarks,
            "numHistory": numHistory,
            "entryEgFontSize": entryEgFontSize,
            ...analytics.events.toJson(),
          };
          final ok = await awsService.sendMessage(jsonEncode(message),
              permitted: () => analytics.permits(request));
          if (ok && analytics.permits(request)) {
            analytics.events.clear();
            await prefs.setString("analyticsSyncTime", timeNowString);
          }
        } catch (_) {
          // The next background transition can retry optional diagnostics.
        } finally {
          _sendingAnalytics = false;
        }
      },
      child: Portal(child: Builder(builder: (context) {
        // Get the current text scale factor from your TextSizeState
        final textSize = context.watch<TextSizeState>().textSize;

        return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: textSize == null
                  ? null
                  : TextScaler.linear(textSize.toDouble() / 100),
            ),
            child: MaterialApp.router(
              scaffoldMessengerKey: scaffoldMessengerKey,
              debugShowCheckedModeBanner: false,
              locale: context.watch<LanguageState>().language?.toLocale,
              title: 'words.hk',
              localizationsDelegates: const [
                ...AppLocalizations.localizationsDelegates,
                MaterialLocalizationYueDelegate(),
                CupertinoLocalizationYueDelegate(),
              ],
              localeListResolutionCallback: (
                locales,
                supportedLocales,
              ) {
                if (kDebugMode) {
                  print("Detected locales: $locales");
                }
                for (final locale in locales ?? []) {
                  if (locale.languageCode == 'en') {
                    return context
                        .read<LanguageState>()
                        .initLanguage(Language.en);
                  } else if (locale.languageCode == 'yue') {
                    return context
                        .read<LanguageState>()
                        .initLanguage(Language.yue);
                  } else if (locale.languageCode == 'zh') {
                    if (locale.scriptCode == 'Hant') {
                      return context
                          .read<LanguageState>()
                          .initLanguage(Language.zhHant);
                    } else {
                      return context
                          .read<LanguageState>()
                          .initLanguage(Language.zhHans);
                    }
                  }
                }
                // fallback to English
                return Language.en.toLocale;
              },
              supportedLocales: const [
                Locale.fromSubtags(
                    languageCode:
                        'en'), // generic English (defaults to American English)
                Locale.fromSubtags(
                    languageCode:
                        'yue'), // generic Cantonese 'yue' (traditional script)
                Locale.fromSubtags(
                    languageCode:
                        'zh'), // generic Chinese 'zh' (defaults to zh_Hans)
                Locale.fromSubtags(
                    languageCode: 'zh',
                    scriptCode: 'Hans'), // generic simplified Chinese 'zh_Hans'
                Locale.fromSubtags(
                    languageCode: 'zh',
                    scriptCode:
                        'Hant'), // generic traditional Chinese 'zh_Hant'
              ],
              theme: lightTheme,
              darkTheme: darkTheme,
              routerConfig: router,
            ));
      })),
    );
  }
}

class MaterialLocalizationYueDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const MaterialLocalizationYueDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'yue';

  @override
  Future<MaterialLocalizations> load(Locale locale) async {
    // Here we load the 'zh_Hant_HK' locale instead.
    return await GlobalMaterialLocalizations.delegate
        .load(const Locale('zh', 'HK'));
  }

  @override
  bool shouldReload(MaterialLocalizationYueDelegate old) => false;
}

class CupertinoLocalizationYueDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const CupertinoLocalizationYueDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'yue';

  @override
  Future<CupertinoLocalizations> load(Locale locale) async {
    // Here we load the 'zh_Hant_HK' locale instead.
    return await DefaultCupertinoLocalizations.delegate
        .load(const Locale('zh', 'HK'));
  }

  @override
  bool shouldReload(CupertinoLocalizationYueDelegate old) => false;
}
