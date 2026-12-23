import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';
import '../services/gallery_saver_service.dart';

const _wechatAsset = 'assets/donate/wechat.png';
const _alipayAsset = 'assets/donate/alipay.png';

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

  String get _asset => _isAlipay ? _alipayAsset : _wechatAsset;

  Future<void> _getImage() async {
    if (kIsWeb) {
      // The page is one canvas, so only a separate image can be long-pressed.
      await launchUrl(Uri.base.resolve('assets/$_asset'));
      return;
    }
    final fileName = 'jjyy_${_isAlipay ? 'alipay' : 'wechat'}_donate.png';
    final data = await rootBundle.load(_asset);
    final result = await GallerySaverService.saveImage(
      bytes: data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      fileName: fileName,
      mimeType: 'image/png',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(result.message)));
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
                      _asset,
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
                  onPressed: _getImage,
                  child: Text(
                    kIsWeb ? l10n.donateOpenImage : l10n.donateSaveImage,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  switch ((_isAlipay, kIsWeb)) {
                    (true, true) => l10n.donateAlipayWebHint,
                    (true, false) => l10n.donateAlipayHint,
                    (false, true) => l10n.donateWechatWebHint,
                    (false, false) => l10n.donateWechatHint,
                  },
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
