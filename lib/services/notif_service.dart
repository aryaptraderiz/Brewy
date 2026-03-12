// lib/services/notif_service.dart
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../theme/app_theme.dart';

class NotifService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static int _idCounter = 0;

  // ── Init — panggil sekali di main() ─────────────────────
  static Future<void> init() async {
    if (_initialized) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _plugin.initialize(settings);

    // Request permission (Android 13+)
    await _plugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.requestNotificationsPermission();

    _initialized = true;
  }

  // ── Stok Menipis ────────────────────────────────────────
  static Future<void> showLowStock(String bahanName, double stock, String unit) async {
    await _show(
      title: '⚠️ Stok Menipis',
      body: '$bahanName tersisa ${stock.toInt()} $unit — segera restock',
      channelId: 'low_stock',
      channelName: 'Stok Menipis',
      importance: Importance.high,
      color: AppColors.orange,
    );
  }

  // ── Stok Habis ──────────────────────────────────────────
  static Future<void> showOutOfStock(String bahanName) async {
    await _show(
      title: '🚨 Stok Habis!',
      body: '$bahanName sudah habis, segera lakukan pembelian',
      channelId: 'out_of_stock',
      channelName: 'Stok Habis',
      importance: Importance.max,
      color: AppColors.red,
    );
  }

  // ── Sukses (opsional) ────────────────────────────────────
  static Future<void> showSuccess(String title, String body) async {
    await _show(
      title: title,
      body: body,
      channelId: 'general',
      channelName: 'Umum',
      importance: Importance.defaultImportance,
      color: AppColors.green,
    );
  }

  // ── Internal ─────────────────────────────────────────────
  static Future<void> _show({
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    required Importance importance,
    required Color color,
  }) async {
    if (!_initialized) await init();

    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      importance: importance,
      priority: importance == Importance.max ? Priority.max : Priority.high,
      color: color,
      enableLights: true,
      ledColor: color,
      ledOnMs: 500,
      ledOffMs: 500,
      playSound: true,
      enableVibration: true,
    );

    await _plugin.show(
      _idCounter++,
      title,
      body,
      NotificationDetails(android: androidDetails),
    );
  }

  // ── Batalkan semua notif ─────────────────────────────────
  static Future<void> cancelAll() => _plugin.cancelAll();
}

// ── In-app overlay banner (tetap ada sebagai fallback) ────
class NotifOverlay {
  static OverlayEntry? _entry;
  static final List<_NotifData> _queue = [];
  static bool _showing = false;

  static void showLowStock(BuildContext context, String bahanName, double stock, String unit) {
    _queue.add(_NotifData(
      icon: Icons.warning_amber_rounded, color: AppColors.orange, bgColor: AppColors.orangeLight,
      title: 'Stok Menipis', message: '$bahanName tersisa ${stock.toInt()} $unit'));
    _processQueue(context);
  }

  static void showOutOfStock(BuildContext context, String bahanName) {
    _queue.add(_NotifData(
      icon: Icons.cancel_rounded, color: AppColors.red, bgColor: AppColors.redLight,
      title: 'Stok Habis!', message: '$bahanName sudah habis, segera restock'));
    _processQueue(context);
  }

  static void _processQueue(BuildContext context) {
    if (_showing || _queue.isEmpty) return;
    _showing = true;
    final data = _queue.removeAt(0);
    _show(context, data);
  }

  static void _show(BuildContext context, _NotifData data) {
    final overlay = Overlay.of(context);
    _entry?.remove();
    _entry = OverlayEntry(builder: (_) => _NotifBanner(
      data: data,
      onDismiss: () {
        _entry?.remove(); _entry = null; _showing = false;
        if (_queue.isNotEmpty && context.mounted)
          Future.delayed(const Duration(milliseconds: 300), () => _processQueue(context));
      }));
    overlay.insert(_entry!);
  }

  static void dismiss() { _entry?.remove(); _entry = null; _showing = false; _queue.clear(); }
}

class _NotifData {
  final IconData icon; final Color color, bgColor; final String title, message;
  const _NotifData({required this.icon, required this.color, required this.bgColor, required this.title, required this.message});
}

class _NotifBanner extends StatefulWidget {
  final _NotifData data; final VoidCallback onDismiss;
  const _NotifBanner({required this.data, required this.onDismiss});
  @override State<_NotifBanner> createState() => _NotifBannerState();
}
class _NotifBannerState extends State<_NotifBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;
  @override void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
    _slide = Tween<Offset>(begin: const Offset(0, -1), end: Offset.zero)
      .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();
    Future.delayed(const Duration(seconds: 4), _dismiss);
  }
  void _dismiss() async {
    if (!mounted) return;
    await _ctrl.reverse();
    widget.onDismiss();
  }
  @override void dispose() { _ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Positioned(top: top + 10, left: 16, right: 16,
      child: SlideTransition(position: _slide, child: FadeTransition(opacity: _fade,
        child: Material(color: Colors.transparent,
          child: GestureDetector(onTap: _dismiss,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: widget.data.color.withOpacity(0.3)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 16, offset: const Offset(0, 4))]),
              child: Row(children: [
                Container(width: 40, height: 40,
                  decoration: BoxDecoration(color: widget.data.bgColor, borderRadius: BorderRadius.circular(10)),
                  child: Icon(widget.data.icon, color: widget.data.color, size: 20)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.data.title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: widget.data.color)),
                  const SizedBox(height: 2),
                  Text(widget.data.message, style: const TextStyle(fontSize: 12, color: AppColors.textSub)),
                ])),
                Icon(Icons.close, size: 16, color: AppColors.textFaint),
              ])))))));
  }
}
