import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Sur le web (Chrome) : SQLite fonctionne grâce à WebAssembly.
Future<void> configurerBaseWeb() async {
  databaseFactory = databaseFactoryFfiWeb;
}
