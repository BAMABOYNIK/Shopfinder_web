import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shopfinder/app/data/services/storage_service.dart';

void main() {
  test('upload batches preserve selection order and cap concurrency', () async {
    var active = 0;
    var peak = 0;
    final files = List.generate(5, (i) => XFile('photo$i'));
    final urls = await StorageService.uploadBatch(files, (file) async {
      active++;
      if (active > peak) peak = active;
      await Future<void>.delayed(const Duration(milliseconds: 1));
      active--;
      return file.path;
    });
    expect(peak, 2);
    expect(urls, files.map((file) => file.path).toList());
  });
}
