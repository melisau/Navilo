part of '../main.dart';

/// Shows the bundled docs/PRIVACY_POLICY.md, so the text in the app and in the
/// repository cannot drift apart. Works offline.
class PrivacyPolicyPage extends StatelessWidget {
  final bool english;
  const PrivacyPolicyPage({super.key, required this.english});

  static const asset = 'docs/PRIVACY_POLICY.md';

  /// The Turkish and English texts are separated by this marker.
  static const languageMarker = '<!-- en -->';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(english ? 'Privacy policy' : 'Gizlilik politikası')),
        body: SafeArea(
            child: FutureBuilder<String>(
                future: rootBundle.loadString(asset),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                        child: Text(english
                            ? 'The policy could not be loaded.'
                            : 'Politika yüklenemedi.'));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final parts = snapshot.requireData.split(languageMarker);
                  final text = english ? parts.last : parts.first;
                  return SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: SelectionArea(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                            for (final line in text.trim().split('\n'))
                              _line(context, line.replaceAll('**', '')),
                          ])));
                })),
      );

  // Only the Markdown the policy uses: two heading levels and bullets.
  Widget _line(BuildContext context, String line) {
    final styles = Theme.of(context).textTheme;
    if (line.startsWith('## ')) {
      return Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Text(line.substring(3), style: styles.titleMedium));
    }
    if (line.startsWith('# ')) {
      return Text(line.substring(2), style: styles.titleLarge);
    }
    if (line.startsWith('- ')) {
      return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text('• ${line.substring(2)}'));
    }
    if (line.isEmpty) return const SizedBox(height: 8);
    return Text(line);
  }
}
