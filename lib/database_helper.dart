import 'dart:async';
import 'dart:io';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';

// 定义一个单词模型类，方便代码中传递数据
class Word {
  int? id;
  String german;
  String english;
  String article;
  int isKnown;
  String type; // 新增字段

  Word({
    this.id,
    required this.german,
    required this.english,
    required this.article,
    this.isKnown = 0,
    this.type = 'default', // 提供默认值
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'german': german,
      'english': english,
      'article': article,
      'isKnown': isKnown,
      'type': type, // 新增
    };
  }

  factory Word.fromMap(Map<String, dynamic> map) {
    return Word(
      id: map['id'],
      german: map['german'],
      english: map['english'],
      article: map['article'],
      isKnown: map['isKnown'],
      type: map['type'] ?? 'default', // 兼容旧数据
    );
  }
}

class DatabaseHelper {
  // 单例模式，确保全局只有一个数据库连接
  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  // 获取数据库实例
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  // 初始化数据库
  Future<Database> _initDatabase() async {
    // 获取应用文档目录路径
    Directory documentsDirectory = await getApplicationDocumentsDirectory();
    String path = join(documentsDirectory.path, 'german_words.db');

    // 打开数据库（如果不存在则创建）
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  // 创建数据表
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
    CREATE TABLE words(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      german TEXT NOT NULL,
      english TEXT NOT NULL,
      article TEXT NOT NULL,
      isKnown INTEGER DEFAULT 0,
      type TEXT DEFAULT 'default'
    )
  ''');
  }

  // ---- 增删改查方法 ----

  // 插入一条单词记录
  Future<int> insertWord(Word word) async {
    Database db = await instance.database;
    return await db.insert('words', word.toMap());
  }

  // 批量插入单词列表（用于首次导入）
  Future<void> insertWords(List<Word> words) async {
    Database db = await instance.database;
    for (var word in words) {
      await db.insert('words', word.toMap());
    }
  }

  // 查询所有单词
  Future<List<Word>> getAllWords() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query('words');
    return List.generate(maps.length, (i) => Word.fromMap(maps[i]));
  }

  // 查询不认识且未学习的单词（用于学习模式）
  Future<List<Word>> getUnknownWords() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'words',
      where: 'isKnown = 0',
    );
    return List.generate(maps.length, (i) => Word.fromMap(maps[i]));
  }

  // 按 type 获取未认识的单词（用于生成同组单词）
  Future<List<Word>> getUnknownWordsByType(String type) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'words',
      where: 'isKnown = 0 AND type = ?',
      whereArgs: [type],
    );
    return List.generate(maps.length, (i) => Word.fromMap(maps[i]));
  }

  // 获取所有单词的 type 列表（用于选择当前练习的类型）
  Future<List<String>> getAllTypes() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.rawQuery('''
    SELECT DISTINCT type FROM words WHERE type IS NOT NULL AND type != ''
  ''');
    return maps.map((e) => e['type'] as String).toList();
  }

  // 将某个单词标记为“认识”
  Future<int> markAsKnown(int id) async {
    Database db = await instance.database;
    return await db.update(
      'words',
      {'isKnown': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // 获取单词总数
  Future<int> getWordCount() async {
    Database db = await instance.database;
    final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM words')
    );
    return count ?? 0;
  }
}