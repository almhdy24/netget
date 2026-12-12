import '../../l10n/strings.dart';
import '../widgets/brand_mark.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../core/constants.dart';

Future<void> showNetGetAboutDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final colorScheme = theme.colorScheme;

      return AlertDialog(
        title: Row(
          children: [
            const NetGetMark(),
            const SizedBox(width: 10),
            Flexible(child: Text(ctx.strings.appName)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ctx.strings.appFullName,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Version ${NetGetConstants.appVersion}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => _showLicenses(ctx),
            child: const Text('Licenses'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(ctx.strings.close),
          ),
        ],
      );
    },
  );
}

void _showLicenses(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (ctx) => Scaffold(
        appBar: AppBar(title: const Text('Licenses')),
        body: FutureBuilder<List<LicenseEntry>>(
          future: LicenseRegistry.licenses.toList(),
          builder: (ctx, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final entries = snapshot.data ?? [];
            if (entries.isEmpty) {
              return const Center(child: Text('No licenses found'));
            }
            final packageMap = <String, List<String>>{};
            for (final entry in entries) {
              for (final pkg in entry.packages) {
                final text = entry.paragraphs.map((p) => p.text).join('\n\n');
                packageMap.putIfAbsent(pkg, () => []).add(text);
              }
            }
            final packageNames = packageMap.keys.toList()..sort();
            return ListView.separated(
              itemCount: packageNames.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (ctx, index) {
                final pkg = packageNames[index];
                final texts = packageMap[pkg]!;
                return ExpansionTile(
                  title: Text(
                    pkg,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${texts.length} license ${texts.length == 1 ? "entry" : "entries"}',
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: SelectableText(
                        texts.join('\n\n---\n\n'),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    ),
  );
}
