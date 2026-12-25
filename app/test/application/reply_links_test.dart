import 'package:flutter_test/flutter_test.dart';
import 'package:meri_nashra/application/reply_links.dart';

class _MemoryStore implements ReplyLinkStore {
  Map<String, String> saved = {};

  @override
  Future<Map<String, String>> load() async => Map.of(saved);

  @override
  Future<void> save(Map<String, String> links) async => saved = Map.of(links);
}

void main() {
  test('a link is stored and survives a reload', () async {
    final store = _MemoryStore();
    final links = ReplyLinks(store);
    await links.link('m2', 'm1');
    expect(links.quotedIdFor('m2'), 'm1');
    expect(links.quotedIdFor('other'), isNull);

    final reloaded = ReplyLinks(store);
    await reloaded.load();
    expect(reloaded.quotedIdFor('m2'), 'm1');
  });

  test('the oldest links are dropped past the limit', () async {
    final links = ReplyLinks(_MemoryStore());
    for (var i = 0; i < ReplyLinks.maxLinks + 5; i++) {
      await links.link('m$i', 'q$i');
    }
    expect(links.quotedIdFor('m0'), isNull);
    expect(links.quotedIdFor('m${ReplyLinks.maxLinks + 4}'), isNotNull);
  });
}
