import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/widgets/asset_cards.dart';

void main() {
  final png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0, 0, 0, 0]);
  final jpg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 0, 0, 0]);

  group('the name a saved letterhead is downloaded under', () {
    test('keeps the uploaded name and ends in .docx', () {
      expect(
        assetDownloadName('Digal Letterhead (1).docx', Uint8List(0), letterhead: true),
        'Digal Letterhead (1).docx',
      );
    });

    test('a PDF name becomes .docx, because the letterhead is kept as Word', () {
      expect(assetDownloadName('head.pdf', Uint8List(0), letterhead: true), 'head.docx');
    });

    test('an empty name gets a plain one', () {
      expect(assetDownloadName('', Uint8List(0), letterhead: true), 'letterhead.docx');
    });
  });

  group('the name a saved picture is downloaded under', () {
    test('a picture keeps its own kind', () {
      expect(assetDownloadName('seal.PNG', png, letterhead: false), 'seal.png');
      expect(assetDownloadName('sign.jpeg', jpg, letterhead: false), 'sign.jpeg');
      expect(assetDownloadName('sign.jpg', jpg, letterhead: false), 'sign.jpg');
    });

    test('a name with no usable ending takes it from the first bytes', () {
      expect(assetDownloadName('seal', png, letterhead: false), 'seal.png');
      expect(assetDownloadName('photo.heic', jpg, letterhead: false), 'photo.jpg');
    });

    test('a path or odd signs in the name are made safe', () {
      expect(assetDownloadName(r'C:\users\me\seal.png', png, letterhead: false), 'seal.png');
      expect(assetDownloadName('a<b>.png', png, letterhead: false), 'a b.png');
      expect(assetDownloadName('', png, letterhead: false), 'image.png');
    });
  });
}
