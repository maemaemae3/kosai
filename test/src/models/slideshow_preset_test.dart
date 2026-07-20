// Tests for the slideshow preset model
//
// Under test: PresetItem / SlideshowPreset / encodePresetExport / decodePresetExport
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/models/slideshow_preset.dart';

void main() {
  group('PresetItem', () {
    test('パスが空の場合はArgumentErrorを投げる', () {
      expect(
        () => PresetItem(type: PresetItemType.directory, path: ''),
        throwsArgumentError,
      );
    });

    test('toMapとfromMapで往復できる', () {
      final original = PresetItem(
        type: PresetItemType.image,
        path: '/a/b/c.jpg',
      );

      final result = PresetItem.fromMap(original.toMap());

      expect(result, original);
    });

    test('同じtypeとpathを持つ項目は等しい', () {
      final a = PresetItem(type: PresetItemType.directory, path: '/a');
      final b = PresetItem(type: PresetItemType.directory, path: '/a');

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('typeが異なる項目は等しくない', () {
      final a = PresetItem(type: PresetItemType.directory, path: '/a');
      final b = PresetItem(type: PresetItemType.image, path: '/a');

      expect(a == b, isFalse);
    });
  });

  group('SlideshowPreset 生成', () {
    test('idが空の場合はArgumentErrorを投げる', () {
      expect(() => SlideshowPreset(id: '', name: '旅行'), throwsArgumentError);
    });

    test('名前が空白のみの場合はArgumentErrorを投げる', () {
      expect(
        () => SlideshowPreset(id: '1', name: '   '),
        throwsArgumentError,
      );
    });

    test('itemsを省略すると空リストになる', () {
      final sut = SlideshowPreset(id: '1', name: '旅行');

      expect(sut.items, isEmpty);
    });
  });

  group('SlideshowPreset シリアライズ', () {
    test('toMapとfromMapで往復できる', () {
      final original = SlideshowPreset(
        id: '1',
        name: '旅行',
        items: [
          PresetItem(type: PresetItemType.directory, path: '/dir'),
          PresetItem(type: PresetItemType.image, path: '/img.jpg'),
        ],
      );

      final result = SlideshowPreset.fromMap(original.toMap());

      expect(result, original);
    });
  });

  group('SlideshowPreset.addItems', () {
    test('新しいアイテムが末尾に追加される', () {
      final sut = SlideshowPreset(
        id: '1',
        name: '旅行',
        items: [PresetItem(type: PresetItemType.directory, path: '/a')],
      );

      final result = sut.addItems([
        PresetItem(type: PresetItemType.directory, path: '/b'),
      ]);

      expect(result.items, [
        PresetItem(type: PresetItemType.directory, path: '/a'),
        PresetItem(type: PresetItemType.directory, path: '/b'),
      ]);
    });

    test('重複するアイテムは追加されない', () {
      final sut = SlideshowPreset(
        id: '1',
        name: '旅行',
        items: [PresetItem(type: PresetItemType.directory, path: '/a')],
      );

      final result = sut.addItems([
        PresetItem(type: PresetItemType.directory, path: '/a'),
      ]);

      expect(result.items, hasLength(1));
    });

    test('元のプリセットは変更されない', () {
      final sut = SlideshowPreset(id: '1', name: '旅行');

      sut.addItems([PresetItem(type: PresetItemType.directory, path: '/a')]);

      expect(sut.items, isEmpty);
    });
  });

  group('SlideshowPreset.removeItems', () {
    test('指定したアイテムだけが消える', () {
      final a = PresetItem(type: PresetItemType.directory, path: '/a');
      final b = PresetItem(type: PresetItemType.directory, path: '/b');
      final sut = SlideshowPreset(id: '1', name: '旅行', items: [a, b]);

      final result = sut.removeItems({a});

      expect(result.items, [b]);
    });
  });

  group('SlideshowPreset.copyWith', () {
    test('名前だけを変更できる', () {
      final sut = SlideshowPreset(id: '1', name: '旅行');

      final result = sut.copyWith(name: '旅行2');

      expect(result.name, '旅行2');
      expect(result.id, '1');
    });

    test('指定しなかった項目は元の値のまま', () {
      final sut = SlideshowPreset(
        id: '1',
        name: '旅行',
        items: [PresetItem(type: PresetItemType.directory, path: '/a')],
      );

      final result = sut.copyWith(name: '旅行2');

      expect(result.items, sut.items);
    });
  });

  group('プリセットのエクスポート・インポート', () {
    test('エクスポートしたJSONをインポートすると同じプリセットが復元される', () {
      final presets = [
        SlideshowPreset(
          id: '1',
          name: '旅行',
          items: [PresetItem(type: PresetItemType.directory, path: '/a')],
        ),
        SlideshowPreset(id: '2', name: '仕事'),
      ];

      final result = decodePresetExport(encodePresetExport(presets));

      expect(result, presets);
    });

    test('不正なJSONの場合はFormatExceptionを投げる', () {
      expect(() => decodePresetExport('not json'), throwsFormatException);
    });

    test('エンベロープにpresetsが無い場合はFormatExceptionを投げる', () {
      expect(
        () => decodePresetExport('{"kosai_presets": 1}'),
        throwsFormatException,
      );
    });

    test('kosai_presetsキーが無い場合はFormatExceptionを投げる', () {
      expect(
        () => decodePresetExport('{"presets": []}'),
        throwsFormatException,
      );
    });
  });
}
