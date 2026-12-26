import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/neyhra_theme.dart';
import '../../data/models/models.dart';
import '../../state/providers.dart';

class CommunityScreen extends ConsumerStatefulWidget {
  const CommunityScreen({super.key});

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen> {
  String _room = 'umum';
  int _online = 1;
  List<ChatMessageItem> _messages = [];
  bool _loading = true;
  final _msgCtrl = TextEditingController();

  static const _rooms = ['umum', 'rekomendasi', 'spoiler', 'request'];

  @override
  void initState() {
    super.initState();
    _loadChat();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadChat() async {
    setState(() => _loading = true);
    try {
      final res = await ref.read(repositoryProvider).fetchChat(_room);
      if (mounted) {
        setState(() {
          _messages = res.messages;
          _online = res.online;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final txt = _msgCtrl.text.trim();
    if (txt.isEmpty) return;
    _msgCtrl.clear();
    try {
      final msg = await ref.read(repositoryProvider).sendChat(_room, txt);
      HapticFeedback.lightImpact();
      if (mounted) setState(() => _messages = [..._messages, msg]);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final accent = Theme.of(context).colorScheme.primary;

    if (!auth.isAuthenticated) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.forum_outlined, size: 44, color: NeyhraColors.muted),
              const SizedBox(height: 10),
              const Text('Masuk akun untuk bergabung di obrolan Community.', textAlign: TextAlign.center),
              const SizedBox(height: 14),
              ElevatedButton(onPressed: () => context.push('/login'), child: const Text('Masuk Akun')),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: const BoxDecoration(
            color: NeyhraColors.bgElevated,
            border: Border(bottom: BorderSide(color: NeyhraColors.line)),
          ),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _rooms.map((r) {
                      final active = r == _room;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text('#$r'),
                          selected: active,
                          onSelected: (_) {
                            setState(() => _room = r);
                            _loadChat();
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(NeyhraColors.rXs),
                ),
                child: Text('$_online online', style: TextStyle(fontSize: 11, color: accent, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadChat,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length,
                    itemBuilder: (_, i) {
                      final m = _messages[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkWell(
                              onTap: () => context.push('/u/${m.author}'),
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: NeyhraColors.surface2,
                                  borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                                  border: Border.all(color: NeyhraColors.lineStrong),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: m.pfpUrl.isNotEmpty
                                    ? CachedNetworkImage(imageUrl: m.pfpUrl, fit: BoxFit.cover)
                                    : const Icon(Icons.person, size: 18),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: NeyhraColors.surface,
                                  borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                                  border: Border.all(color: NeyhraColors.line),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(m.author,
                                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: accent)),
                                    const SizedBox(height: 3),
                                    Text(m.text, style: const TextStyle(fontSize: 13.5, height: 1.4)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            decoration: const BoxDecoration(
              color: NeyhraColors.bgElevated,
              border: Border(top: BorderSide(color: NeyhraColors.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _msgCtrl,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: 'Tulis pesan di #$_room...',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(NeyhraColors.rSm)),
                  ),
                  icon: const Icon(Icons.send_rounded, size: 19),
                  onPressed: _send,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
