import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/home_screen.dart';
import 'services/api_client.dart';
import 'services/local_store.dart';

late final AppPreferences appPreferences;
late final ApiClient apiClient;
late final LocalStore localStore;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  appPreferences = AppPreferences(prefs);
  apiClient = ApiClient(prefs);
  localStore = LocalStore(prefs);
  runApp(const NovaCinemaApp());
}

const _french = <String, String>{
  'PiP يحتاج Android 8 أو أحدث.':
      'Le mode PiP nécessite Android 8 ou une version ultérieure.',
  'أساطير الشاشة، بين يديك': 'Les légendes du cinéma, à portée de main',
  'أساطير الشاشة، بين يديك.': 'Les légendes du cinéma, à portée de main.',
  'أضف الأعمال التي تحبها لتجدها هنا.':
      'Ajoutez vos titres préférés pour les retrouver ici.',
  'أفلام': 'Films',
  'أُزيل من قائمتك': 'Retiré de votre liste',
  'أُضيف إلى قائمتك': 'Ajouté à votre liste',
  'إخراج': 'Réalisation',
  'إعادة': 'Réessayer',
  'إعادة المحاولة': 'Réessayer',
  'إعداد الخادم': 'Paramètres du serveur',
  'إلغاء': 'Annuler',
  'ابحث عن فيلم أو مسلسل…': 'Rechercher un film ou une série…',
  'اتصال الخادم ناجح.': 'Connexion au serveur réussie.',
  'اختبار الاتصال': 'Tester la connexion',
  'اكتب كلمتين على الأقل للبحث': 'Saisissez au moins deux caractères',
  'اكتشف العالم': 'Explorer',
  'الأحدث': 'Les plus récents',
  'الإصدار 1.0 · تطبيق Android أصلي':
      'Version 1.0 · Application Android native',
  'الإعدادات': 'Paramètres',
  'الاسم': 'Titre',
  'التطبيق': 'Application',
  'التفاصيل والتشغيل': 'Détails et lecture',
  'التقييم': 'Note',
  'الخادم لم يؤكد حالته.': 'Le serveur n’a pas confirmé son état.',
  'الخصوصية والتخزين': 'Confidentialité et stockage',
  'الرئيسية': 'Accueil',
  'السنة': 'Année',
  'الكل': 'Tout',
  'اللغة': 'Langue',
  'المفضلة، متابعة المشاهدة، وسجل البحث':
      'Liste, reprise de lecture et recherches récentes',
  'المواسم والحلقات': 'Saisons et épisodes',
  'الموسم': 'Saison',
  'الموقع يستخدم /api/index نسبياً. أدخل دومين Vercel المنشور؛ لا تضع مفاتيح سرية هنا.':
      'Le site utilise le chemin relatif /api/index. Saisissez le domaine Vercel déployé ; ne mettez pas de secrets ici.',
  'بحث': 'Recherche',
  'بطولة': 'Avec',
  'بنفسجي': 'Violet',
  'تخطي': 'Passer',
  'تصفّح': 'Explorer',
  'تعذر تحميل المحتوى': 'Impossible de charger le contenu',
  'تعذر تحميل المزيد من العناصر': 'Impossible de charger plus de titres',
  'تعذر تشغيل الفيديو': 'Impossible de lire la vidéo',
  'تعذر تشغيل هذا المصدر': 'Impossible de lire cette source',
  'تعذر تفعيل PiP.': 'Impossible d’activer le mode PiP.',
  'تم حفظ عنوان API': 'Adresse API enregistrée',
  'تم حفظ عنوان الخادم.': 'Adresse du serveur enregistrée.',
  'تم مسح البيانات المحلية.': 'Les données locales ont été effacées.',
  'جارٍ تجهيز المشغل…': 'Préparation du lecteur…',
  'جارٍ تحميل المحتوى…': 'Chargement du contenu…',
  'جليدي': 'Glacier',
  'حفظ': 'Enregistrer',
  'حلقة': 'Épisode',
  'ذهبي': 'Or',
  'رابط خادم API المنشور': 'URL du serveur API déployé',
  'صُنع بشغف · By FaresCodeX': 'Créé avec passion · By FaresCodeX',
  'عرض نوفا الأول': 'EN AVANT-PREMIÈRE NOVA',
  'عمليات البحث الأخيرة': 'Recherches récentes',
  'فيلم': 'Film',
  'قائمتك فارغة': 'Votre liste est vide',
  'قائمتي': 'Ma liste',
  'لا توجد حلقات لهذا الموسم.': 'Aucun épisode pour cette saison.',
  'لا توجد نتائج': 'Aucun résultat',
  'لا يتوفر وصف لهذا العمل.': 'Aucun synopsis disponible.',
  'لون التمييز': 'Couleur d’accentuation',
  'متابعة': 'Continuer',
  'متابعة إلى التطبيق': 'Continuer vers Nova',
  'متابعة المشاهدة': 'Reprendre la lecture',
  'مسح': 'Effacer',
  'مسح البيانات المحلية': 'Effacer les données locales',
  'مسح البيانات المحلية؟': 'Effacer les données locales ?',
  'مسلسل': 'Série',
  'مسلسلات': 'Séries',
  'مشاهدة الآن': 'Regarder maintenant',
  'مصدر البيانات': 'Source des données',
  'ملء الشاشة': 'Plein écran',
  'ميزة PiP متاحة على Android فقط.':
      'Le mode PiP est disponible uniquement sur Android.',
  'ناري': 'Ambre',
  'عالم سينمائي بين يديك': 'Un univers de cinéma à portée de main',
  'اكتشف الأفلام والمسلسلات وتصفّح اختيارات NOVA بسهولة.':
      'Découvrez films et séries dans une expérience NOVA fluide.',
  'قائمتك ومشاهدتك محفوظتان': 'Votre liste et votre lecture sont conservées',
  'احفظ ما تحب، وأكمل المشاهدة من آخر موضع على هذا الجهاز.':
      'Enregistrez vos favoris et reprenez ici où vous vous êtes arrêté.',
  'شاهد بطريقتك': 'Regardez à votre façon',
  'مشغّل Android أصلي مع PiP وتقديم أو ترجيع عشر ثوانٍ.':
      'Lecteur Android natif, mode PiP et avance ou retour de 10 secondes.',
};

String tr(String arabic, String english) => switch (appPreferences.language) {
      'en' => english,
      'fr' => _french[arabic] ?? english,
      _ => arabic,
    };

class AppPreferences extends ChangeNotifier {
  AppPreferences(this.prefs);
  final SharedPreferences prefs;

  String get language => prefs.getString('nova.lang.v1') ?? 'ar';
  String get accent => prefs.getString('nova.accent.v1') ?? 'gold';
  bool get introSeen => prefs.getBool('nova.intro_seen.v1') ?? false;
  bool get languageChosen => prefs.getBool('nova.language_chosen.v1') ?? false;

  Color get accentColor => switch (accent) {
        'royal' => const Color(0xFFB7A6FF),
        'ember' => const Color(0xFFFFB37A),
        'ice' => const Color(0xFF9BEEFF),
        _ => const Color(0xFFF3C874),
      };

  Future<void> setLanguage(String value) async {
    await prefs.setString('nova.lang.v1', value);
    await prefs.setBool('nova.language_chosen.v1', true);
    notifyListeners();
  }

  Future<void> setAccent(String value) async {
    await prefs.setString('nova.accent.v1', value);
    notifyListeners();
  }

  Future<void> setIntroSeen() async {
    await prefs.setBool('nova.intro_seen.v1', true);
    notifyListeners();
  }
}

class NovaCinemaApp extends StatelessWidget {
  const NovaCinemaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appPreferences,
      builder: (context, _) {
        final accent = appPreferences.accentColor;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'NOVA CINEMA',
          locale: Locale(appPreferences.language),
          supportedLocales: const [Locale('ar'), Locale('en'), Locale('fr')],
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF04050A),
            colorScheme: ColorScheme.fromSeed(
              seedColor: accent,
              brightness: Brightness.dark,
              surface: const Color(0xFF0B0E19),
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF04050A),
              foregroundColor: Colors.white,
              centerTitle: false,
              elevation: 0,
              surfaceTintColor: Colors.transparent,
            ),
            cardTheme: CardThemeData(
              color: const Color(0xFF0B0E19),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: Colors.white.withValues(alpha: .06)),
              ),
            ),
            dividerColor: Colors.white.withValues(alpha: .08),
            snackBarTheme: const SnackBarThemeData(
              behavior: SnackBarBehavior.floating,
              backgroundColor: Color(0xFF1B2030),
            ),
          ),
          builder: (context, child) => Directionality(
            textDirection: appPreferences.language == 'ar'
                ? TextDirection.rtl
                : TextDirection.ltr,
            child: child ?? const SizedBox.shrink(),
          ),
          home: const AppGate(),
        );
      },
    );
  }
}

class AppGate extends StatefulWidget {
  const AppGate({super.key});
  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  bool _splash = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1750), () {
      if (mounted) setState(() => _splash = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_splash) return const NovaSplash();
    if (!appPreferences.languageChosen) {
      return LanguageSelectionScreen(onSelected: (value) async {
        await appPreferences.setLanguage(value);
        if (mounted) setState(() {});
      });
    }
    if (!appPreferences.introSeen) {
      return IntroScreen(onDone: () async {
        await appPreferences.setIntroSeen();
        if (mounted) setState(() {});
      });
    }
    return const HomeShell();
  }
}

class LanguageSelectionScreen extends StatelessWidget {
  const LanguageSelectionScreen({super.key, required this.onSelected});
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(Icons.translate_rounded,
                    size: 54, color: appPreferences.accentColor),
                const SizedBox(height: 18),
                Text(
                  appPreferences.language == 'fr'
                      ? 'Choisissez votre langue'
                      : appPreferences.language == 'en'
                          ? 'Choose your language'
                          : 'اختر لغة التطبيق',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 23, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 20),
                for (final option in const [
                  ('ar', 'العربية'),
                  ('en', 'English'),
                  ('fr', 'Français'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: OutlinedButton(
                      onPressed: () => onSelected(option.$1),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Text(option.$2,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}

class NovaSplash extends StatelessWidget {
  const NovaSplash({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF03040A),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: appPreferences.accentColor.withValues(alpha: .24),
                      blurRadius: 42,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset('assets/icon-512.png', fit: BoxFit.cover),
              ),
              const SizedBox(height: 24),
              const Text(
                'NOVA CINEMA',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                tr('أساطير الشاشة، بين يديك',
                    'Legends on screen, in your hands'),
                style: TextStyle(
                  color: appPreferences.accentColor,
                  fontSize: 13,
                  letterSpacing: .5,
                ),
              ),
            ],
          ),
        ),
      );
}

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  static const _slides = [
    (
      icon: Icons.local_movies_rounded,
      arTitle: 'عالم سينمائي بين يديك',
      enTitle: 'A cinema world, in your hands',
      frTitle: 'Un univers de cinéma à portée de main',
      arBody: 'اكتشف الأفلام والمسلسلات وتصفّح اختيارات NOVA بسهولة.',
      enBody: 'Discover movies and series with a fast, native experience.',
      frBody: 'Découvrez films et séries dans une expérience NOVA fluide.',
    ),
    (
      icon: Icons.bookmark_added_rounded,
      arTitle: 'قائمتك ومشاهدتك محفوظتان',
      enTitle: 'Your list stays with you',
      frTitle: 'Votre liste reste avec vous',
      arBody: 'احفظ ما تحب، وأكمل المشاهدة من آخر موضع على هذا الجهاز.',
      enBody: 'Save favourites and resume locally from where you stopped.',
      frBody:
          'Enregistrez vos favoris et reprenez ici où vous vous êtes arrêté.',
    ),
    (
      icon: Icons.picture_in_picture_alt_rounded,
      arTitle: 'شاهد بطريقتك',
      enTitle: 'Watch your way',
      frTitle: 'Regardez à votre façon',
      arBody: 'مشغّل Android أصلي مع PiP وتقديم أو ترجيع عشر ثوانٍ.',
      enBody: 'Use the native Android player, PiP, and 10-second seeking.',
      frBody:
          'Lecteur Android natif, mode PiP et avance ou retour de 10 secondes.',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _continue() {
    if (_page < _slides.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.onDone();
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = appPreferences.accentColor;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          child: Column(
            children: [
              Row(
                children: [
                  const Spacer(),
                  TextButton(
                    onPressed: widget.onDone,
                    child: Text(tr('تخطي', 'Skip')),
                  ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (value) => setState(() => _page = value),
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 172,
                          height: 172,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(42),
                            color: const Color(0xFF111525),
                            border: Border.all(
                                color: accent.withValues(alpha: .36)),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: .12),
                                blurRadius: 48,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: Icon(slide.icon, size: 76, color: accent),
                        ),
                        const SizedBox(height: 42),
                        Text(
                          appPreferences.language == 'ar'
                              ? slide.arTitle
                              : appPreferences.language == 'fr'
                                  ? slide.frTitle
                                  : slide.enTitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 25, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          appPreferences.language == 'ar'
                              ? slide.arBody
                              : appPreferences.language == 'fr'
                                  ? slide.frBody
                                  : slide.enBody,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Color(0xFF9AA1B5), height: 1.6),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _slides.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _page == index ? 22 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: _page == index ? accent : Colors.white24,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _continue,
                  child: Text(
                    _page == _slides.length - 1
                        ? tr('متابعة إلى التطبيق', 'Continue to Nova')
                        : tr('متابعة', 'Continue'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
