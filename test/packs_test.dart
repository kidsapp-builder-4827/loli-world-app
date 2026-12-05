import 'package:flutter_test/flutter_test.dart';
import 'package:loli_world/packs.dart';
import 'package:loli_world/content.dart';

String body(List<String> ids) => '{"stories":[' +
    ids.map((i) => '{"id":"$i","title":"t$i","emoji":"x","subject":"s","tags":[],"type":"edu","pages":[{"t":"hello","s":"s","a":"a_$i"}]}').join(',') +
    ']}';

void main() {
  test('story removed from pack disappears in-session', () {
    Packs.apply(body(['zz1', 'zz2']));
    expect(stories.any((s) => s.id == 'zz1'), true);
    expect(stories.any((s) => s.id == 'zz2'), true);
    Packs.apply(body(['zz1']));
    expect(stories.any((s) => s.id == 'zz1'), true);
    expect(stories.any((s) => s.id == 'zz2'), false);
    Packs.apply('{"other":1}');
    expect(stories.any((s) => s.id == 'zz1'), true);
  });
}
