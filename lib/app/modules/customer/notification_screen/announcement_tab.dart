import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../data/services/announcement_service.dart';
import '../../../data/services/notification_actions.dart';

class AnnouncementTab extends StatefulWidget {
  const AnnouncementTab({super.key});
  @override
  State<AnnouncementTab> createState() => _FeedState();
}

class _FeedState extends State<AnnouncementTab>
    with AutomaticKeepAliveClientMixin {
  final service = Announcements.instance;
  List<Post> rows = [];
  Set<String> read = {};
  int revision = -1, request = 0;
  bool loading = false, more = false, error = false;
  @override
  bool get wantKeepAlive => true;
  @override
  void initState() {
    super.initState();
    service.addListener(changed);
    changed();
  }

  @override
  void dispose() {
    service.removeListener(changed);
    super.dispose();
  }

  void changed() {
    if (revision == service.revision) {
      refreshRead();
      return;
    }
    revision = service.revision;
    rows = [];
    read = {};
    if (DateTime.now().millisecondsSinceEpoch - service.cachedAt < 30000) {
      rows = [...service.cache];
      more = service.cachedMore;
      refreshRead();
    } else {
      load(true);
    }
  }

  Future<void> refreshRead() async {
    final rev = revision;
    final ids =
        await service.prefs.getStringList('announcement_read_${service.uid}') ??
        [];
    if (mounted && rev == revision) setState(() => read = ids.toSet());
  }

  Future<void> load(bool reset) async {
    final nonce = ++request;
    setState(() {
      loading = true;
      error = false;
    });
    final groups = service.topics.toList();
    final cursor = reset || rows.isEmpty ? null : rows.last;
    try {
      await refreshRead();
      final merged = <Post>[];
      bool next = false;
      for (int i = 0; i < groups.length; i += 30) {
        if (!mounted || nonce != request) return;
        Query<Map<String, dynamic>> q = service.db
            .collection('announcementFeed')
            .where('topic', whereIn: groups.skip(i).take(30).toList())
            .orderBy('createdAt', descending: true)
            .limit(20);
        if (cursor != null) q = q.startAfterDocument(cursor);
        final page = await q.get();
        next = next || page.docs.length == 20;
        merged.addAll(page.docs);
      }
      merged.sort((a, b) {
        final diff = (b['createdAt'] as Timestamp).compareTo(
          a['createdAt'] as Timestamp,
        );
        return diff != 0 ? diff : b.id.compareTo(a.id);
      });
      if (!mounted || nonce != request) return;
      setState(() {
        if (reset) rows = [];
        rows.addAll(merged.take(20));
        more = next || merged.length > 20;
        if (reset) {
          service.cache = [...rows];
          service.cachedMore = more;
          service.cachedAt = DateTime.now().millisecondsSinceEpoch;
        }
      });
    } catch (_) {
      if (mounted && nonce == request) setState(() => error = true);
    } finally {
      if (mounted && nonce == request) setState(() => loading = false);
    }
  }

  void preferences() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder:
          (context) => SafeArea(
            child: ListenableBuilder(
              listenable: service,
              builder: (context, _) {
                final entries = service.shops?.entries.toList() ?? [];
                return ListView.builder(
                  itemCount: entries.length + 1,
                  itemBuilder: (context, i) {
                    if (i == 0)
                      return ListTile(
                        title: const Text('Shop alerts'),
                        subtitle: Text(
                          entries.isEmpty
                              ? 'No followed shops yet.'
                              : 'Mute alerts without unfollowing a shop.',
                        ),
                      );
                    final e = entries[i - 1];
                    return SwitchListTile(
                      title: Text((e.value['shopName'] ?? e.key).toString()),
                      value: e.value['notificationsEnabled'] == true,
                      onChanged: (v) async {
                        try {
                          await service.mute(e.key, !v);
                        } catch (_) {
                          if (context.mounted)
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Could not update alerts. Try again.',
                                ),
                              ),
                            );
                        }
                      },
                    );
                  },
                );
              },
            ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final unread = rows.where((d) => !read.contains(d.id)).length;
    return RefreshIndicator(
      onRefresh: () => load(true),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: rows.length + 2,
        itemBuilder: (context, i) {
          if (i == 0)
            return Column(
              children: [
                ListTile(
                  title: Text('$unread unread on this device'),
                  subtitle: const Text('In loaded announcements'),
                  trailing: IconButton(
                    icon: const Icon(Icons.tune),
                    tooltip: 'Shop alerts',
                    onPressed: preferences,
                  ),
                ),
                if (unread > 0)
                  TextButton(
                    onPressed: () => service.mark(rows.map((d) => d.id)),
                    child: const Text('Mark loaded announcements read'),
                  ),
                if (service.topics.length > 1990)
                  const ListTile(
                    title: Text(
                      'Some shop updates are available here only. Mute less important shops to free push slots.',
                    ),
                  ),
              ],
            );
          if (i <= rows.length) return card(rows[i - 1]);
          if (loading) return const LinearProgressIndicator();
          if (error)
            return TextButton(
              onPressed: () => load(rows.isEmpty),
              child: const Text('Unable to load announcements. Retry'),
            );
          if (more)
            return TextButton(
              onPressed: () => load(false),
              child: const Text('Load earlier announcements'),
            );
          return rows.isEmpty
              ? const ListTile(title: Text('No announcements yet'))
              : const SizedBox.shrink();
        },
      ),
    );
  }

  Widget card(Post row) {
    final data = {
      ...row.data(),
      'notificationId': row.id,
      'topicKey': row['topic'],
    };
    final stamp = DateFormat(
      'd MMM y, h:mm a',
    ).format((row['createdAt'] as Timestamp).toDate());
    final actions = NotificationActions.instance;
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 6),
      child: Column(
        children: [
          ListTile(
            onTap: () => actions.perform(data, ''),
            isThreeLine: true,
            leading: Icon(
              read.contains(row.id)
                  ? Icons.mark_email_read_outlined
                  : Icons.campaign,
              color: read.contains(row.id) ? Colors.grey : Colors.teal,
            ),
            title: Text(
              data['title'].toString(),
              style: TextStyle(
                fontWeight:
                    read.contains(row.id) ? FontWeight.normal : FontWeight.bold,
              ),
            ),
            subtitle: Text(
              "${data['shopName'] ?? 'MonoMart'} · $stamp\n${data['message']}",
            ),
          ),
          Wrap(
            children: [
              for (final b in notificationButtons(data))
                TextButton(
                  onPressed: () => actions.perform(data, b['id'] as String),
                  child: Text(b['label'] as String),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
