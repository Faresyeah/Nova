import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import '../models/media_item.dart';
import 'player_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final Set<int> _visited = {0};

  List<Widget> get _tabs => [
        const HomeTab(),
        const BrowseScreen(type: 'movie'),
        const BrowseScreen(type: 'series'),
        const BrowseScreen(type: 'all'),
        const FavoritesScreen(),
      ];

  void _select(int index) => setState(() {
        _index = index;
        _visited.add(index);
      });

  Future<void> _openSearch() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SearchScreen()),
    );
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final labels = [
      tr('الرئيسية', 'Home'),
      tr('أفلام', 'Movies'),
      tr('مسلسلات', 'Series'),
      tr('تصفّح', 'Browse'),
      tr('قائمتي', 'My List'),
    ];
    const icons = [
      Icons.home_rounded,
      Icons.movie_creation_outlined,
      Icons.live_tv_rounded,
      Icons.explore_outlined,
      Icons.bookmark_border_rounded,
    ];
    final tabs = _tabs;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 18,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/icon-192.png', width: 31, height: 31),
            const SizedBox(width: 9),
            Text.rich(
              const TextSpan(
                children: [
                  TextSpan(
                      text: 'NOVA ',
                      style: TextStyle(color: Color(0xFFF3C874))),
                  TextSpan(text: 'CINEMA'),
                ],
              ),
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: tr('بحث', 'Search'),
            onPressed: _openSearch,
            icon: const Icon(Icons.search_rounded),
          ),
          IconButton(
            tooltip: tr('الإعدادات', 'Settings'),
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < tabs.length; i++)
            _visited.contains(i) ? tabs[i] : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        backgroundColor: const Color(0xFF070912),
        indicatorColor: appPreferences.accentColor.withValues(alpha: .18),
        destinations: [
          for (var i = 0; i < labels.length; i++)
            NavigationDestination(icon: Icon(icons[i]), label: labels[i]),
        ],
      ),
    );
  }
}

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    localStore.progressVersion.addListener(_onProgressChanged);
    _load();
  }

  void _onProgressChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    localStore.progressVersion.removeListener(_onProgressChanged);
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await apiClient.home();
      if (!mounted || request != _request) return;
      setState(() {
        _data = result;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _data == null) return const _LoadingState();
    if (_error != null && _data == null) {
      return _ErrorState(
        message: _error!,
        onRetry: _load,
        onConfigure: _openSettings,
      );
    }
    final data = _data ?? const <String, dynamic>{};
    final heroRaw = data['hero'] is List ? data['hero'] as List : const [];
    final heroes = heroRaw
        .whereType<Map>()
        .map((item) => MediaItem.fromJson(Map<String, dynamic>.from(item)))
        .toList();
    final rows = data['rows'] is List ? data['rows'] as List : const [];
    final progress = localStore.progress();
    return RefreshIndicator(
      onRefresh: _load,
      color: appPreferences.accentColor,
      backgroundColor: const Color(0xFF111525),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          if (heroes.isNotEmpty) _HeroCarousel(items: heroes),
          if (progress.isNotEmpty) ...[
            _SectionHeader(title: tr('متابعة المشاهدة', 'Continue watching')),
            SizedBox(
              height: 202,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: progress.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) =>
                    _ContinueCard(entry: progress[index]),
              ),
            ),
          ],
          for (final rawRow in rows.whereType<Map>())
            _ContentRow.fromJson(Map<String, dynamic>.from(rawRow)),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _HeroCarousel extends StatefulWidget {
  const _HeroCarousel({required this.items});
  final List<MediaItem> items;
  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  late final PageController _controller;
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
    _timer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (!mounted || !_controller.hasClients || widget.items.length < 2)
        return;
      final next = (_index + 1) % widget.items.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    final height = MediaQuery.sizeOf(context).width > 700 ? 520.0 : 470.0;
    return SizedBox(
      height: height,
      child: PageView.builder(
        controller: _controller,
        itemCount: widget.items.length,
        onPageChanged: (index) => setState(() => _index = index),
        itemBuilder: (context, index) => _HeroPage(
          item: widget.items[index],
          index: index,
          activeIndex: _index,
          count: widget.items.length,
        ),
      ),
    );
  }
}

class _HeroPage extends StatelessWidget {
  const _HeroPage(
      {required this.item,
      required this.index,
      required this.activeIndex,
      required this.count});
  final MediaItem item;
  final int index;
  final int activeIndex;
  final int count;

  @override
  Widget build(BuildContext context) {
    final image = apiClient.imageUrl(item.poster, width: 1000) ?? item.poster;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (image.isNotEmpty)
          CachedNetworkImage(
            imageUrl: image,
            fit: BoxFit.cover,
            fadeInDuration: const Duration(milliseconds: 180),
            errorWidget: (_, __, ___) => const _HeroFallback(),
          )
        else
          const _HeroFallback(),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x1804050A), Color(0xFF04050A)],
              stops: [0.25, 1],
            ),
          ),
        ),
        Positioned(
          left: 22,
          right: 22,
          bottom: 35,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('عرض نوفا الأول', 'NOVA PREMIERE'),
                style: TextStyle(
                  color: appPreferences.accentColor,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.8,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 30, fontWeight: FontWeight.w900, height: 1.04),
              ),
              const SizedBox(height: 10),
              _MetaLine(item: item),
              const SizedBox(height: 17),
              Row(
                children: [
                  FilledButton.icon(
                    onPressed: () => _openMedia(context, item),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(tr('التفاصيل والتشغيل', 'Details & play')),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: () => _toggleFavorite(context, item),
                    icon: const Icon(Icons.bookmark_add_outlined),
                    label: Text(tr('قائمتي', 'My List')),
                  ),
                ],
              ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 12,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              count,
              (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: i == activeIndex ? 18 : 6,
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: i == activeIndex
                      ? appPreferences.accentColor
                      : Colors.white24,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroFallback extends StatelessWidget {
  const _HeroFallback();
  @override
  Widget build(BuildContext context) => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A1B2B), Color(0xFF05060C)],
          ),
        ),
        child: Center(
            child: Icon(Icons.movie_filter_outlined,
                size: 86, color: Colors.white24)),
      );
}

class _ContentRow extends StatelessWidget {
  const _ContentRow(
      {required this.title, required this.items, this.type = 'all'});
  final String title;
  final List<MediaItem> items;
  final String type;

  factory _ContentRow.fromJson(Map<String, dynamic> json) {
    final values = json['items'] is List ? json['items'] as List : const [];
    return _ContentRow(
      title: (json['title'] ?? '').toString(),
      type: (json['type'] ?? 'all').toString(),
      items: values
          .whereType<Map>()
          .map((item) => MediaItem.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(title: title),
        SizedBox(
          height: 238,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) => PosterCard(item: items[index]),
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 11),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 22,
              decoration: BoxDecoration(
                color: appPreferences.accentColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      );
}

class PosterCard extends StatelessWidget {
  const PosterCard({super.key, required this.item});
  final MediaItem item;

  @override
  Widget build(BuildContext context) {
    final image = apiClient.imageUrl(item.poster, width: 360) ?? item.poster;
    final width = MediaQuery.sizeOf(context).width < 380 ? 128.0 : 142.0;
    return SizedBox(
      width: width,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openMedia(context, item),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: image.isEmpty
                        ? const _PosterFallback()
                        : CachedNetworkImage(
                            imageUrl: image,
                            fit: BoxFit.cover,
                            memCacheWidth: 420,
                            placeholder: (_, __) =>
                                const _PosterFallback(loading: true),
                            errorWidget: (_, __, ___) =>
                                const _PosterFallback(),
                          ),
                  ),
                  if (item.rating > 0)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: .72),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.star_rounded,
                                color: appPreferences.accentColor, size: 14),
                            const SizedBox(width: 3),
                            Text(item.rating.toStringAsFixed(1),
                                style: const TextStyle(fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700, height: 1.25),
            ),
            const SizedBox(height: 2),
            Text(
              [
                item.year,
                item.isSeries ? tr('مسلسل', 'Series') : tr('فيلم', 'Movie')
              ].where((value) => value.isNotEmpty).join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF9AA1B5), fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}

class _PosterFallback extends StatelessWidget {
  const _PosterFallback({this.loading = false});
  final bool loading;
  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xFF111525),
        child: Center(
          child: loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(Icons.movie_outlined,
                  size: 40,
                  color: appPreferences.accentColor.withValues(alpha: .55)),
        ),
      );
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.item});
  final MediaItem item;
  @override
  Widget build(BuildContext context) {
    final parts = <String>[
      if (item.year.isNotEmpty) item.year,
      if (item.rating > 0) '★ ${item.rating.toStringAsFixed(1)}',
      if (item.isSeries) tr('مسلسل', 'Series') else tr('فيلم', 'Movie'),
    ];
    return Text(parts.join('   ·   '),
        style: const TextStyle(color: Color(0xFFD4D7E2), fontSize: 12));
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.entry});
  final WatchProgress entry;
  @override
  Widget build(BuildContext context) {
    final image =
        apiClient.imageUrl(entry.item.poster, width: 360) ?? entry.item.poster;
    return SizedBox(
      width: 146,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) =>
              PlayerScreen(item: entry.item, resumeSeconds: entry.seconds),
        )),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: image.isEmpty
                        ? const _PosterFallback()
                        : CachedNetworkImage(
                            imageUrl: image,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) =>
                                const _PosterFallback()),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: LinearProgressIndicator(
                      value: entry.fraction,
                      backgroundColor: Colors.white24,
                      color: appPreferences.accentColor,
                      minHeight: 4,
                    ),
                  ),
                  const Center(
                      child: Icon(Icons.play_circle_fill_rounded,
                          size: 48, color: Colors.white)),
                ],
              ),
            ),
            const SizedBox(height: 7),
            Text(entry.item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            Text(
              tr('متبقي ${entry.remainingMinutes} د',
                  '${entry.remainingMinutes} min left'),
              style: const TextStyle(fontSize: 10, color: Color(0xFF9AA1B5)),
            ),
          ],
        ),
      ),
    );
  }
}

class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key, required this.type});
  final String type;
  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  final ScrollController _scroll = ScrollController();
  final List<MediaItem> _items = [];
  List<Map<String, dynamic>> _categories = [];
  String _category = '';
  String _sort = 'latest';
  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _loadCategories();
    _load(reset: true);
  }

  @override
  void didUpdateWidget(covariant BrowseScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.type != widget.type) _load(reset: true);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.extentAfter < 500 && !_loading && _hasMore) _load();
  }

  Future<void> _loadCategories() async {
    try {
      final data = await apiClient.getJson(const {'route': 'categories'});
      final raw = data is Map && data['categories'] is List
          ? data['categories'] as List
          : const [];
      if (mounted) {
        setState(() {
          _categories = raw
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading && !reset) return;
    if (reset) {
      _generation++;
      _items.clear();
      _page = 0;
      _hasMore = true;
      _error = null;
    }
    final generation = _generation;
    setState(() => _loading = true);
    try {
      final result = await apiClient.posts(
        type: widget.type,
        category: _category,
        page: _page + 1,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _items.addAll(result.items);
        _page = result.page;
        _hasMore = result.hasMore && result.items.isNotEmpty;
        _error = null;
        _sortItems();
      });
    } catch (error) {
      if (mounted && generation == _generation)
        setState(() {
          _error = error.toString();
          _hasMore = false;
        });
    } finally {
      if (mounted && generation == _generation)
        setState(() => _loading = false);
    }
  }

  void _sortItems() {
    switch (_sort) {
      case 'rating':
        _items.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case 'year':
        _items.sort((a, b) =>
            (int.tryParse(b.year) ?? 0).compareTo(int.tryParse(a.year) ?? 0));
        break;
      case 'title':
        _items.sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      default:
        break;
    }
  }

  String get _title => widget.type == 'movie'
      ? tr('أفلام', 'Movies')
      : widget.type == 'series'
          ? tr('مسلسلات', 'Series')
          : tr('اكتشف العالم', 'Explore');

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              Expanded(
                  child: Text(_title,
                      style: const TextStyle(
                          fontSize: 21, fontWeight: FontWeight.w900))),
              DropdownButton<String>(
                value: _sort,
                underline: const SizedBox.shrink(),
                items: [
                  DropdownMenuItem(
                      value: 'latest', child: Text(tr('الأحدث', 'Latest'))),
                  DropdownMenuItem(
                      value: 'rating', child: Text(tr('التقييم', 'Rating'))),
                  DropdownMenuItem(
                      value: 'year', child: Text(tr('السنة', 'Year'))),
                  DropdownMenuItem(
                      value: 'title', child: Text(tr('الاسم', 'Title'))),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _sort = value;
                    _sortItems();
                  });
                },
              ),
            ],
          ),
        ),
        if (_categories.isNotEmpty)
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _CategoryChip(
                    label: tr('الكل', 'All'),
                    selected: _category.isEmpty,
                    onTap: () => _selectCategory('')),
                for (final category in _categories)
                  if (widget.type == 'all' || category['type'] == widget.type)
                    _CategoryChip(
                      label: (category['name'] ?? '').toString(),
                      selected:
                          _category == (category['name'] ?? '').toString(),
                      onTap: () =>
                          _selectCategory((category['name'] ?? '').toString()),
                    ),
              ],
            ),
          ),
        if (_error != null && _items.isNotEmpty)
          MaterialBanner(
            content: Text(tr(
                'تعذر تحميل المزيد من العناصر', 'Could not load more items')),
            actions: [
              TextButton(
                  onPressed: () => _load(), child: Text(tr('إعادة', 'Retry')))
            ],
          ),
        Expanded(
          child: _items.isEmpty && _loading
              ? const _LoadingState()
              : _items.isEmpty && _error != null
                  ? _ErrorState(
                      message: _error!, onRetry: () => _load(reset: true))
                  : _items.isEmpty
                      ? _EmptyState(title: tr('لا توجد نتائج', 'No results'))
                      : RefreshIndicator(
                          onRefresh: () => _load(reset: true),
                          color: appPreferences.accentColor,
                          child: GridView.builder(
                            controller: _scroll,
                            padding: const EdgeInsets.fromLTRB(14, 10, 14, 22),
                            physics: const AlwaysScrollableScrollPhysics(),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount:
                                  MediaQuery.sizeOf(context).width > 700
                                      ? 5
                                      : 3,
                              crossAxisSpacing: 11,
                              mainAxisSpacing: 14,
                              childAspectRatio: .57,
                            ),
                            itemCount: _items.length + (_loading ? 3 : 0),
                            itemBuilder: (context, index) =>
                                index >= _items.length
                                    ? const _PosterSkeleton()
                                    : PosterCard(item: _items[index]),
                          ),
                        ),
        ),
      ],
    );
  }

  void _selectCategory(String value) {
    if (_category == value) return;
    _category = value;
    _load(reset: true);
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip(
      {required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        child: ChoiceChip(
          label: Text(label, style: const TextStyle(fontSize: 11)),
          selected: selected,
          onSelected: (_) => onTap(),
          selectedColor: appPreferences.accentColor.withValues(alpha: .2),
          side: BorderSide(
              color: selected ? appPreferences.accentColor : Colors.white12),
          backgroundColor: const Color(0xFF0B0E19),
          showCheckmark: false,
        ),
      );
}

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});
  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: localStore.favoritesVersion,
      builder: (context, _, __) {
        final items = localStore.favorites();
        if (items.isEmpty) {
          return _EmptyState(
            title: tr('قائمتك فارغة', 'Your list is empty'),
            subtitle: tr('أضف الأعمال التي تحبها لتجدها هنا.',
                'Save a title and it will appear here.'),
            icon: Icons.bookmark_border_rounded,
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(14),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: MediaQuery.sizeOf(context).width > 700 ? 5 : 3,
            crossAxisSpacing: 11,
            mainAxisSpacing: 14,
            childAspectRatio: .57,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) => PosterCard(item: items[index]),
        );
      },
    );
  }
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  List<MediaItem> _results = [];
  String _type = 'all';
  String? _error;
  bool _loading = false;
  int _searchRequest = 0;

  @override
  void dispose() {
    _searchRequest++;
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQuery(String value) {
    _debounce?.cancel();
    final query = value.trim();
    if (query.length < 2) {
      _searchRequest++;
      setState(() {
        _results = [];
        _error = null;
        _loading = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 280), () => _search(query));
  }

  Future<void> _search(String query) async {
    final request = ++_searchRequest;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await apiClient.search(query, type: _type);
      if (!mounted || request != _searchRequest) return;
      setState(() {
        _results = result.items;
        _loading = false;
      });
      await localStore.addRecentSearch(query);
    } catch (error) {
      if (mounted)
        setState(() {
          _error = error.toString();
          _loading = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final recent = localStore.recentSearches();
    return Scaffold(
      appBar: AppBar(
          title: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.search,
        onChanged: _onQuery,
        onSubmitted: _search,
        decoration: InputDecoration(
          hintText: tr('ابحث عن فيلم أو مسلسل…', 'Search movies or series…'),
          border: InputBorder.none,
          suffixIcon: IconButton(
            onPressed: () {
              _controller.clear();
              _onQuery('');
            },
            icon: const Icon(Icons.close),
          ),
        ),
      )),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'all', label: Text(tr('الكل', 'All'))),
                ButtonSegment(
                    value: 'movie', label: Text(tr('أفلام', 'Movies'))),
                ButtonSegment(
                    value: 'series', label: Text(tr('مسلسلات', 'Series'))),
              ],
              selected: {_type},
              onSelectionChanged: (values) {
                setState(() => _type = values.first);
                if (_controller.text.trim().length >= 2)
                  _search(_controller.text.trim());
              },
            ),
          ),
          Expanded(
            child: _controller.text.trim().length < 2
                ? recent.isEmpty
                    ? _EmptyState(
                        title: tr('اكتب كلمتين على الأقل للبحث',
                            'Type at least two characters'))
                    : ListView(
                        children: [
                          ListTile(
                            title: Text(
                                tr('عمليات البحث الأخيرة', 'Recent searches')),
                            trailing: TextButton(
                              onPressed: () async {
                                await localStore.clearRecentSearches();
                                setState(() {});
                              },
                              child: Text(tr('مسح', 'Clear')),
                            ),
                          ),
                          for (final query in recent)
                            ListTile(
                              leading: const Icon(Icons.history),
                              title: Text(query),
                              onTap: () {
                                _controller.text = query;
                                _search(query);
                              },
                            ),
                        ],
                      )
                : _loading
                    ? const _LoadingState()
                    : _error != null
                        ? _ErrorState(
                            message: _error!,
                            onRetry: () => _search(_controller.text.trim()))
                        : _results.isEmpty
                            ? _EmptyState(
                                title: tr('لا توجد نتائج', 'No results'))
                            : GridView.builder(
                                padding: const EdgeInsets.all(14),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount:
                                      MediaQuery.sizeOf(context).width > 700
                                          ? 5
                                          : 3,
                                  crossAxisSpacing: 11,
                                  mainAxisSpacing: 14,
                                  childAspectRatio: .57,
                                ),
                                itemCount: _results.length,
                                itemBuilder: (context, index) =>
                                    PosterCard(item: _results[index]),
                              ),
          ),
        ],
      ),
    );
  }
}

class MediaDetailScreen extends StatefulWidget {
  const MediaDetailScreen({super.key, required this.item});
  final MediaItem item;
  @override
  State<MediaDetailScreen> createState() => _MediaDetailScreenState();
}

class _MediaDetailScreenState extends State<MediaDetailScreen> {
  Map<String, dynamic>? _detail;
  List<Map<String, dynamic>> _seasons = [];
  List<MediaItem> _episodes = [];
  int _seasonIndex = 0;
  bool _loading = true;
  bool _episodeLoading = false;
  String? _error;
  int _episodeRequest = 0;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    try {
      final result = await apiClient.detail(widget.item.id);
      if (!mounted) return;
      final post = result['post'] is Map
          ? Map<String, dynamic>.from(result['post'] as Map)
          : widget.item.raw;
      final rawSeasons =
          result['seasons'] is List ? result['seasons'] as List : const [];
      setState(() {
        _detail = post;
        _seasons = rawSeasons
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _loading = false;
      });
      if (_seasons.isNotEmpty) _loadEpisodes(0);
    } catch (error) {
      if (mounted)
        setState(() {
          _error = error.toString();
          _loading = false;
        });
    }
  }

  Future<void> _loadEpisodes(int index) async {
    if (index < 0 || index >= _seasons.length) return;
    final request = ++_episodeRequest;
    final slug = (_seasons[index]['slug'] ?? '').toString();
    setState(() {
      _seasonIndex = index;
      _episodeLoading = true;
    });
    try {
      final result = await apiClient.episodes(slug);
      if (mounted && request == _episodeRequest)
        setState(() {
          _episodes = result;
          _episodeLoading = false;
        });
    } catch (_) {
      if (mounted && request == _episodeRequest)
        setState(() {
          _episodes = [];
          _episodeLoading = false;
        });
    }
  }

  MediaItem get _item => _detail == null
      ? widget.item
      : MediaItem.fromJson(
          {...widget.item.raw, ..._detail!, 'id': widget.item.id});

  @override
  Widget build(BuildContext context) {
    final item = _item;
    final image = apiClient.imageUrl(item.poster, width: 1000) ?? item.poster;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 340,
            leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back)),
            actions: [
              IconButton(
                onPressed: () async {
                  await localStore.toggleFavorite(item);
                  if (mounted) setState(() {});
                },
                icon: Icon(localStore.isFavorite(item.id)
                    ? Icons.bookmark_added
                    : Icons.bookmark_add_outlined),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (image.isNotEmpty)
                    CachedNetworkImage(
                        imageUrl: image,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => const _HeroFallback())
                  else
                    const _HeroFallback(),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x33000000), Color(0xFF04050A)]),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 18,
                    child: Text(item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 27, fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _MetaLine(item: item),
                  if (item.genres.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: item.genres
                            .map((genre) => Chip(
                                label: Text(genre,
                                    style: const TextStyle(fontSize: 11))))
                            .toList()),
                  ],
                  const SizedBox(height: 18),
                  Text(
                      item.story.isNotEmpty
                          ? item.story
                          : tr('لا يتوفر وصف لهذا العمل.',
                              'No description is available.'),
                      style: const TextStyle(
                          color: Color(0xFFCDD0DA), height: 1.55)),
                  if (item.actors.isNotEmpty || item.directors.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    if (item.actors.isNotEmpty)
                      Text(
                          '${tr('بطولة', 'Cast')}: ${item.actors.take(8).join('، ')}',
                          style: const TextStyle(color: Color(0xFF9AA1B5))),
                    if (item.directors.isNotEmpty)
                      Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                              '${tr('إخراج', 'Director')}: ${item.directors.join('، ')}',
                              style:
                                  const TextStyle(color: Color(0xFF9AA1B5)))),
                  ],
                  const SizedBox(height: 20),
                  if (!item.isSeries || _seasons.isEmpty)
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: () => _play(item),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(tr('مشاهدة الآن', 'Watch now')),
                      ),
                    ),
                  if (_loading)
                    const Padding(
                        padding: EdgeInsets.all(18),
                        child: Center(child: CircularProgressIndicator())),
                  if (_error != null && item.isSeries)
                    Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Text(_error!,
                            style:
                                const TextStyle(color: Colors.orangeAccent))),
                  if (_seasons.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    Text(tr('المواسم والحلقات', 'Seasons & episodes'),
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 46,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (var i = 0; i < _seasons.length; i++)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: ChoiceChip(
                                label: Text((_seasons[i]['name'] ??
                                        '${tr('الموسم', 'Season')} ${i + 1}')
                                    .toString()),
                                selected: i == _seasonIndex,
                                onSelected: (_) => _loadEpisodes(i),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (_episodeLoading)
                      const Padding(
                          padding: EdgeInsets.all(20),
                          child: Center(child: CircularProgressIndicator())),
                    if (!_episodeLoading && _episodes.isEmpty)
                      Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(tr('لا توجد حلقات لهذا الموسم.',
                              'No episodes in this season.'))),
                    for (var i = 0; i < _episodes.length; i++)
                      Card(
                        child: ListTile(
                          leading: CircleAvatar(
                              backgroundColor: appPreferences.accentColor
                                  .withValues(alpha: .16),
                              child: Text(_episodes[i].episodeNumber.isEmpty
                                  ? '${i + 1}'
                                  : _episodes[i].episodeNumber)),
                          title: Text(_episodes[i].title.isEmpty
                              ? '${tr('حلقة', 'Episode')} ${i + 1}'
                              : _episodes[i].title),
                          trailing: const Icon(Icons.play_circle_outline),
                          onTap: () => _play(_episodes[i]),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _play(MediaItem item) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => PlayerScreen(item: item)));
  }
}

void _openMedia(BuildContext context, MediaItem item) {
  Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => MediaDetailScreen(item: item)));
}

Future<void> _toggleFavorite(BuildContext context, MediaItem item) async {
  final added = await localStore.toggleFavorite(item);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(added
        ? tr('أُضيف إلى قائمتك', 'Added to your list')
        : tr('أُزيل من قائمتك', 'Removed from your list')),
    duration: const Duration(seconds: 2),
  ));
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();
  @override
  Widget build(BuildContext context) => Center(
          child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: appPreferences.accentColor),
          const SizedBox(height: 14),
          Text(tr('جارٍ تحميل المحتوى…', 'Loading content…'),
              style: const TextStyle(color: Color(0xFF9AA1B5)))
        ],
      ));
}

class _ErrorState extends StatelessWidget {
  const _ErrorState(
      {required this.message, required this.onRetry, this.onConfigure});
  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onConfigure;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded,
                  size: 48, color: appPreferences.accentColor),
              const SizedBox(height: 14),
              Text(tr('تعذر تحميل المحتوى', 'Could not load content'),
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 7),
              Text(message,
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(color: Color(0xFF9AA1B5), fontSize: 12)),
              const SizedBox(height: 18),
              Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh),
                        label: Text(tr('إعادة المحاولة', 'Retry'))),
                    if (onConfigure != null)
                      OutlinedButton.icon(
                          onPressed: onConfigure,
                          icon: const Icon(Icons.settings),
                          label: Text(tr('إعداد الخادم', 'Server settings'))),
                  ]),
            ],
          ),
        ),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState(
      {required this.title,
      this.subtitle,
      this.icon = Icons.movie_filter_outlined});
  final String title;
  final String? subtitle;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Center(
          child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon,
              size: 52,
              color: appPreferences.accentColor.withValues(alpha: .65)),
          const SizedBox(height: 14),
          Text(title,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF9AA1B5)))
          ],
        ]),
      ));
}

class _PosterSkeleton extends StatelessWidget {
  const _PosterSkeleton();
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
            color: const Color(0xFF111525),
            borderRadius: BorderRadius.circular(14)),
      );
}
