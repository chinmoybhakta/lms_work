import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:learn_relay/core/network/network_logger.dart';
import 'package:learn_relay/core/providers/dependencies.dart';
import 'package:learn_relay/core/theme/theme.dart';
import 'package:learn_relay/core/utils/common_widget/common_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// Dev-only in-app version of the same redacted events sent to DevTools.
class NetworkDebugPage extends ConsumerStatefulWidget {
  const NetworkDebugPage({super.key});
  @override
  ConsumerState<NetworkDebugPage> createState() => _NetworkDebugPageState();
}

class _NetworkDebugPageState extends ConsumerState<NetworkDebugPage> {
  String query = '';
  bool errorsOnly = false;
  Future<void> copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sanitized diagnostics copied')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final logger = ref.watch(networkLoggerProvider);
    final entries = logger.entries
        .where((e) =>
            (!errorsOnly || !e.succeeded) &&
            e.summary.toLowerCase().contains(query.toLowerCase().trim()))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Network diagnostics'), actions: [
        IconButton(
            tooltip: 'Copy visible traces',
            onPressed: entries.isEmpty
                ? null
                : () => copy(entries.map((e) => e.details).join('\n\n')),
            icon: const Icon(Icons.copy_outlined)),
        IconButton(
            tooltip: 'Clear diagnostics',
            onPressed: logger.entries.isEmpty ? null : logger.clear,
            icon: const Icon(Icons.delete_outline)),
      ]),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(padding: const EdgeInsets.all(20), children: [
                Panel(
                    color: mint,
                    child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Development diagnostics',
                              style: TextStyle(
                                  color: green,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16)),
                          SizedBox(height: 8),
                          Text(
                              'Inspect backend request attempts, status codes, durations and request IDs. Credentials, payload values and media links are never recorded. This tool is not included in release builds.',
                              style: TextStyle(fontSize: 13, color: ink)),
                        ])),
                const SizedBox(height: 16),
                TextField(
                    onChanged: (v) => setState(() => query = v),
                    decoration: const InputDecoration(
                        hintText: 'Search method, endpoint or code',
                        prefixIcon: Icon(Icons.search))),
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Errors only'),
                    value: errorsOnly,
                    onChanged: (v) => setState(() => errorsOnly = v)),
                Text('${entries.length} of ${logger.entries.length} attempts',
                    style: const TextStyle(
                        color: muted,
                        fontWeight: FontWeight.w700,
                        fontSize: 12)),
                const SizedBox(height: 10),
                if (entries.isEmpty)
                  Empty(
                      Icons.bug_report_outlined,
                      'No matching requests',
                      logger.entries.isEmpty
                          ? 'Use live sign-in or sync to generate HTTP traces. Demo mode does not call the server.'
                          : 'Adjust the search or turn off the error filter.')
                else
                  ...entries.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _TraceCard(e, onCopy: () => copy(e.details)))),
              ]))),
    );
  }
}

class _TraceCard extends StatelessWidget {
  const _TraceCard(this.entry, {required this.onCopy});
  final NetworkTrace entry;
  final VoidCallback onCopy;
  @override
  Widget build(BuildContext context) => Panel(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text(entry.title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, color: ink))),
          Tag(entry.status?.toString() ?? 'ERR',
              color: entry.succeeded ? green : Colors.deepOrange,
              background: entry.succeeded ? mint : const Color(0xFFFFEBDA))
        ]),
        const SizedBox(height: 6),
        Text(
            '${entry.id} • ${entry.milliseconds} ms • Attempt ${entry.attempt}',
            style: const TextStyle(color: muted, fontSize: 12)),
        const SizedBox(height: 8),
        Text(entry.outcome,
            style: TextStyle(
                color: entry.succeeded ? green : Colors.deepOrange,
                fontWeight: FontWeight.w700)),
        Text(entry.phase, style: const TextStyle(color: muted, fontSize: 12)),
        const Divider(height: 20),
        Text(entry.requestShape, style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 5),
        Text(entry.responseShape, style: const TextStyle(fontSize: 12)),
        if (entry.serverRequestId.isNotEmpty) ...[
          const SizedBox(height: 7),
          SelectableText('Request ID: ${entry.serverRequestId}',
              style: const TextStyle(color: muted, fontSize: 11))
        ],
        Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
                onPressed: onCopy,
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('Copy trace'))),
      ]));
}
