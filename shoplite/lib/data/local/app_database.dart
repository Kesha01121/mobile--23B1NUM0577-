// Лаборатори 5 — Даалгавар B2. SQLite өгөгдлийн сан нээх.

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

const _dbName = 'shoplite.db';
const _dbVersion = 1;

/// SQLite өгөгдлийн сан нээх. Анх удаа бол хүснэгтүүдийг үүсгэнэ.
/// Тестэд [factory]-д databaseFactoryFfi, [path]-д inMemoryDatabasePath өгнө.
Future<Database> openAppDatabase({DatabaseFactory? factory, String? path}) async {
  final f = factory ?? databaseFactory;
  final dbPath = path ?? p.join(await f.getDatabasesPath(), _dbName);
  return f.openDatabase(
    dbPath,
    options: OpenDatabaseOptions(
      version: _dbVersion,
      // TODO 2.6 onConfigure: FOREIGN KEY-г асаах — 'PRAGMA foreign_keys = ON'
      //          (SQLite-д анхдагчаар унтраалттай, үүнгүйгээр ON DELETE CASCADE ажиллахгүй)
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE orders(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            created_at TEXT NOT NULL,
            status TEXT NOT NULL,
            customer_name TEXT NOT NULL,
            phone TEXT NOT NULL,
            address TEXT NOT NULL,
            delivery TEXT NOT NULL,
            total REAL NOT NULL
          )''');
        // TODO 2.1 order_items хүснэгт үүсгэх:
        //   id          INTEGER PRIMARY KEY AUTOINCREMENT
        //   order_id    INTEGER NOT NULL REFERENCES orders(id) ON DELETE CASCADE
        //   product_id  INTEGER NOT NULL
        //   title       TEXT NOT NULL
        //   price       REAL NOT NULL
        //   quantity    INTEGER NOT NULL
        await db.execute('''
          CREATE TABLE order_items(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            order_id INTEGER NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
            product_id INTEGER NOT NULL,
            title TEXT NOT NULL,
            price REAL NOT NULL,
            quantity INTEGER NOT NULL
          )''');
      },
      // Схем өөрчлөгдөхөд _dbVersion-ийг нэмэгдүүлж энд migration бичнэ (Бонус B1):
      // onUpgrade: (db, oldVersion, newVersion) async {
      //   if (oldVersion < 2) await db.execute('ALTER TABLE orders ADD COLUMN note TEXT');
      // },
    ),
  );
}
