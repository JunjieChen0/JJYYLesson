import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';
import '../services/gallery_saver_service.dart';

const _wechatAsset = 'assets/donate/wechat.png';
const _alipayAsset = 'assets/donate/alipay.png';

/// The address inside the Alipay code; opens the app to pay.
final _alipayUrl = Uri.parse('https://qr.alipay.com/fkx174267sxcrqpmuxrgc49');

void openDonatePage(BuildContext context) => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const DonatePage()),
    );

/// Payment codes for optional tips towards server and upkeep costs.
class DonatePage extends StatefulWidget {
  const DonatePage({super.key});

  @override
  State<DonatePage> createState() => _DonatePageState();
}

class _DonatePageState extends State<DonatePage> {
  bool _isAlipay = false;

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openAlipay() async {
    final failed = context.l10n.donateOpenFailed;
    try {
      if (await launchUrl(_alipayUrl, mode: LaunchMode.externalApplication)) {
        return;
      }
    } on PlatformException {
      // Reported below.
    }
    _showMessage(failed);
  }

  Future<void> _getWechatImage() async {
    if (kIsWeb) {
      // The page is one canvas, so only a separate image can be long-pressed.
      await launchUrl(Uri.base.resolve('assets/$_wechatAsset'));
      return;
    }
    final data = await rootBundle.load(_wechatAsset);
    final result = await GallerySaverService.saveImage(
      bytes: data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      fileName: 'jjyy_wechat_donate.png',
      mimeType: 'image/png',
    );
    _showMessage(result.message);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.donateTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(l10n.donateBody, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 20),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(value: false, label: Text(l10n.donateWechat)),
                    ButtonSegment(value: true, label: Text(l10n.donateAlipay)),
                  ],
                  selected: {_isAlipay},
                  onSelectionChanged: (selected) =>
                      setState(() => _isAlipay = selected.single),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Container(
                    // Codes need a white margin, in dark mode too.
                    color: Colors.white,
                    padding: const EdgeInsets.all(12),
                    child: Image.asset(
                      _isAlipay ? _alipayAsset : _wechatAsset,
                      width: 240,
                      height: 240,
                      semanticLabel:
                          _isAlipay ? l10n.donateAlipay : l10n.donateWechat,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const ValueKey('donate_action_btn'),
                  onPressed: _isAlipay ? _openAlipay : _getWechatImage,
                  child: Text(
                    _isAlipay
                        ? l10n.donateOpenAlipay
                        : kIsWeb
                            ? l10n.donateOpenImage
                            : l10n.donateSaveImage,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _isAlipay
                      ? l10n.donateAlipayHint
                      : kIsWeb
                          ? l10n.donateWechatWebHint
                          : l10n.donateWechatHint,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
