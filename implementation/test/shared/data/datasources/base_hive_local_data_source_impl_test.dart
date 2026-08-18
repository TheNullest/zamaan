import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:zamaan/core/error/exceptions/custom_auth_exception.dart';
import 'package:zamaan/shared/data/datasources/local/base_hive_local_data_source_impl.dart';
import 'package:zamaan/shared/data/models/local/bases/hive/base_hive_owned_model.dart';

class _OwnedModel extends BaseHiveOwnedModel {
  _OwnedModel({required super.id, required super.ownerId})
    : super(createdAt: DateTime.utc(2024, 1, 1));
}

class _OwnedModelAdapter extends TypeAdapter<_OwnedModel> {
  @override
  final int typeId = 200;

  @override
  _OwnedModel read(BinaryReader reader) =>
      _OwnedModel(id: reader.readString(), ownerId: reader.readString());

  @override
  void write(BinaryWriter writer, _OwnedModel obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.ownerId);
  }
}

class _DataSource extends BaseHiveLocalDataSourceImpl<_OwnedModel> {
  _DataSource({required super.box});
}

void main() {
  late Box<_OwnedModel> box;
  late _DataSource dataSource;

  setUpAll(() {
    Hive.init(Directory.systemTemp.createTempSync('zamaan_test').path);
    Hive.registerAdapter(_OwnedModelAdapter());
  });

  setUp(() async {
    box = await Hive.openBox<_OwnedModel>('owned_models_${DateTime.now().microsecondsSinceEpoch}');
    dataSource = _DataSource(box: box);
  });

  tearDown(() async => box.deleteFromDisk());

  test('create rejects a write over a record owned by another user', () async {
    await box.put('shared-id', _OwnedModel(id: 'shared-id', ownerId: 'owner-a'));

    final result = await dataSource.create(_OwnedModel(id: 'shared-id', ownerId: 'owner-b'));

    expect(result.isLeft(), isTrue);
    expect(result.fold((failure) => failure, (_) => null), isA<CustomAuthException>());
    expect(box.get('shared-id')!.ownerId, 'owner-a');
  });

  test('createBatch rejects the whole batch when one record is owned by another user', () async {
    await box.put('shared-id', _OwnedModel(id: 'shared-id', ownerId: 'owner-a'));

    final result = await dataSource.createBatch([
      _OwnedModel(id: 'own-id', ownerId: 'owner-b'),
      _OwnedModel(id: 'shared-id', ownerId: 'owner-b'),
    ]);

    expect(result.isLeft(), isTrue);
    expect(box.get('shared-id')!.ownerId, 'owner-a');
    expect(box.get('own-id'), isNull);
  });

  test('create stores a record owned by the writer', () async {
    final result = await dataSource.create(_OwnedModel(id: 'own-id', ownerId: 'owner-a'));

    expect(result.isRight(), isTrue);
    expect(box.get('own-id')!.ownerId, 'owner-a');
  });
}
