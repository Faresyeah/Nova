import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../main.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _apiController;
  bool _testing = false;
  String? _testMessage;
  bool _testOk = false;

  @override
  void initState() {
    super.initState();
    _apiController = TextEditingController(text: apiClient.baseUrl);
  }

  @override
  void dispose() {
    _apiController.dispose();
    super.dispose();
  }

  Future<void> _saveApi() async {
    try {
      await apiClient.saveBaseUrl(_apiController.text);
      if (!mounted) return;
      setState(
          () => _testMessage = tr('تم حفظ عنوان الخادم.', 'Server URL saved.'));
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('تم حفظ عنوان API', 'API address saved'))));
    } catch (error) {
      if (mounted) setState(() => _testMessage = error.toString());
    }
  }

  Future<void> _testApi() async {
    setState(() {
      _testing = true;
      _testMessage = null;
    });
    try {
      await apiClient.saveBaseUrl(_apiController.text);
      final ok = await apiClient.health();
      if (!mounted) return;
      setState(() {
        _testing = false;
        _testOk = ok;
        _testMessage = ok
            ? tr('اتصال الخادم ناجح.', 'Server connection is healthy.')
            : tr('الخادم لم يؤكد حالته.',
                'The server did not confirm its health.');
      });
    } catch (error) {
      if (mounted)
        setState(() {
          _testing = false;
          _testOk = false;
          _testMessage = error.toString();
        });
    }
  }

  Future<void> _clearLocalData() async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('مسح البيانات المحلية؟', 'Clear local data?')),
        content: Text(tr(
          'سيتم حذف قائمتك ومتابعة المشاهدة وعمليات البحث المحفوظة من هذا الجهاز.',
          'This removes your saved list, watch progress, and recent searches from this device.',
        )),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr('إلغاء', 'Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr('مسح', 'Clear'))),
        ],
      ),
    );
    if (accepted != true) return;
    await localStore.clearFavorites();
    await localStore.clearProgress();
    await localStore.clearRecentSearches();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text(tr('تم مسح البيانات المحلية.', 'Local data cleared.'))));
    }
  }

  Future<void> _openInstagram() async {
    final uri = Uri.parse('https://instagram.com/sxnaxke');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('الإعدادات', 'Settings'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          _Heading(title: tr('التطبيق', 'App')),
          Card(
            child: ListTile(
              leading:
                  Image.asset('assets/icon-192.png', width: 42, height: 42),
              title: const Text('NOVA CINEMA'),
              subtitle: Text(tr('الإصدار 1.0 · تطبيق Android أصلي',
                  'Version 1.0 · Native Android app')),
              trailing: const Icon(Icons.info_outline),
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'NOVA CINEMA',
                applicationVersion: '1.0.0',
                applicationIcon:
                    Image.asset('assets/icon-192.png', width: 48, height: 48),
                children: [
                  Text(tr('أساطير الشاشة، بين يديك.',
                      'Legends on screen, in your hands.')),
                  const SizedBox(height: 8),
                  const Text('By FaresCodeX'),
                ],
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('By FaresCodeX'),
              subtitle: const Text('@sxnaxke · Instagram'),
              trailing: const Icon(Icons.open_in_new),
              onTap: _openInstagram,
            ),
          ),
          const SizedBox(height: 8),
          _Heading(title: tr('اللغة', 'Language')),
          Card(
            child: Column(
              children: [
                RadioListTile<String>(
                  value: 'ar',
                  groupValue: appPreferences.language,
                  title: const Text('العربية'),
                  onChanged: (value) => appPreferences.setLanguage(value!),
                ),
                const Divider(height: 1),
                RadioListTile<String>(
                  value: 'en',
                  groupValue: appPreferences.language,
                  title: const Text('English'),
                  onChanged: (value) => appPreferences.setLanguage(value!),
                ),
                const Divider(height: 1),
                RadioListTile<String>(
                  value: 'fr',
                  groupValue: appPreferences.language,
                  title: const Text('Français'),
                  onChanged: (value) => appPreferences.setLanguage(value!),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _Heading(title: tr('لون التمييز', 'Accent color')),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _ColorChoice(
                      id: 'gold',
                      label: tr('ذهبي', 'Gold'),
                      color: const Color(0xFFF3C874)),
                  _ColorChoice(
                      id: 'royal',
                      label: tr('بنفسجي', 'Violet'),
                      color: const Color(0xFFB7A6FF)),
                  _ColorChoice(
                      id: 'ember',
                      label: tr('ناري', 'Ember'),
                      color: const Color(0xFFFFB37A)),
                  _ColorChoice(
                      id: 'ice',
                      label: tr('جليدي', 'Ice'),
                      color: const Color(0xFF9BEEFF)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          _Heading(title: tr('مصدر البيانات', 'Content API')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('رابط خادم API المنشور', 'Deployed API server URL'),
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(
                    tr('الموقع يستخدم /api/index نسبياً. أدخل دومين Vercel المنشور؛ لا تضع مفاتيح سرية هنا.',
                        'The website uses relative /api/index. Enter your deployed Vercel domain; do not put secret keys here.'),
                    style: const TextStyle(
                        color: Color(0xFF9AA1B5), fontSize: 12, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _apiController,
                    keyboardType: TextInputType.url,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      hintText: 'https://your-app.vercel.app/api/index',
                      hintStyle:
                          const TextStyle(fontSize: 12, color: Colors.white38),
                      filled: true,
                      fillColor: const Color(0xFF070912),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                          child: OutlinedButton.icon(
                              onPressed: _saveApi,
                              icon: const Icon(Icons.save_outlined),
                              label: Text(tr('حفظ', 'Save')))),
                      const SizedBox(width: 10),
                      Expanded(
                          child: FilledButton.icon(
                              onPressed: _testing ? null : _testApi,
                              icon: _testing
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2))
                                  : const Icon(Icons.wifi_tethering),
                              label: Text(tr('اختبار الاتصال', 'Test API')))),
                    ],
                  ),
                  if (_testMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(_testMessage!,
                        style: TextStyle(
                            color: _testOk
                                ? Colors.greenAccent
                                : Colors.orangeAccent,
                            fontSize: 12)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          _Heading(title: tr('الخصوصية والتخزين', 'Privacy & storage')),
          Card(
            child: ListTile(
              leading: const Icon(Icons.delete_sweep_outlined),
              title: Text(tr('مسح البيانات المحلية', 'Clear local data')),
              subtitle: Text(tr('المفضلة، متابعة المشاهدة، وسجل البحث',
                  'Saved list, watch progress, and search history')),
              onTap: _clearLocalData,
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              tr('صُنع بشغف · By FaresCodeX', 'Made with care · By FaresCodeX'),
              style: const TextStyle(color: Color(0xFF8B91A4), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(3, 12, 3, 8),
        child: Text(title,
            style: TextStyle(
                color: appPreferences.accentColor,
                fontWeight: FontWeight.w900)),
      );
}

class _ColorChoice extends StatelessWidget {
  const _ColorChoice(
      {required this.id, required this.label, required this.color});
  final String id;
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final selected = appPreferences.accent == id;
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => appPreferences.setAccent(id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: selected ? color.withValues(alpha: .15) : Colors.transparent,
          border: Border.all(color: selected ? color : Colors.white12),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          CircleAvatar(radius: 8, backgroundColor: color),
          const SizedBox(width: 7),
          Text(label, style: const TextStyle(fontSize: 12)),
          if (selected) ...[
            const SizedBox(width: 5),
            Icon(Icons.check, size: 14, color: color)
          ],
        ]),
      ),
    );
  }
}
