import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'database_helper.dart';
import 'choose_english_page.dart';
import 'choose_article_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '背德语单词',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  bool _isDataLoaded = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    print('--- App 启动，开始初始化数据 ---');
    _checkAndLoadData();
  }

  // 异步加载数据
  Future<void> _checkAndLoadData() async {
    try {
      print('1. 正在获取数据库实例...');
      DatabaseHelper db = DatabaseHelper.instance;

      print('2. 正在查询单词数量...');
      int count = await db.getWordCount();
      print('3. 当前数据库中的单词数量: $count');

      if (count == 0) {
        print('4. 数据库为空，开始从 CSV 文件导入...');
        // 注意：这里必须使用 await，否则会出错
        String csvData = await rootBundle.loadString('assets/A1German.csv');
        print('5. CSV 文件读取成功，文件大小: ${csvData.length} 字符');

        // 解析 CSV（这里简单处理，只按行分割）
        List<String> lines = csvData.split('\n');
        print('6. CSV 文件共有 ${lines.length} 行');

        List<Word> words = [];
        // 跳过第一行表头
        for (int i = 1; i < lines.length; i++) {
          if (lines[i].trim().isEmpty) continue;
          List<String> parts = lines[i].split(',');
          if (parts.length >= 4) {
            words.add(Word(
              german: parts[0].trim(),
              english: parts[1].trim(),
              article: parts[2].trim(),
              type: parts[3].trim(), // 直接读取第4列
            ));
          } else if (parts.length >= 3) {
            // 兼容旧数据：如果没有 type，默认为 'default'
            words.add(Word(
              german: parts[0].trim(),
              english: parts[1].trim(),
              article: parts[2].trim(),
              type: 'default',
            ));
          }

        }
        print('7. 成功解析出 ${words.length} 个单词');

        if (words.isNotEmpty) {
          print('8. 正在将数据插入数据库...');
          await db.insertWords(words);
          print('9. 数据导入完成！');
        } else {
          print('警告：没有解析到任何单词，请检查 CSV 文件格式');
        }
      } else {
        print('数据库已有数据，跳过导入');
      }

      print('10. 数据加载完成，更新 UI');
      if (mounted) {
        setState(() {
          _isDataLoaded = true;
        });
      }
    } catch (e, stackTrace) {
      print('发生错误: $e');
      print('错误堆栈: $stackTrace');
      if (mounted) {
        setState(() {
          _errorMessage = '加载失败: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('背德语单词'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        centerTitle: true,
      ),
      body: Center(
        child: _errorMessage.isNotEmpty
            ? Text(
          _errorMessage,
          style: const TextStyle(color: Colors.red, fontSize: 18),
          textAlign: TextAlign.center,
        )
            : _isDataLoaded
            ? Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              '选择学习模式',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ChooseEnglishPage(),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                textStyle: const TextStyle(fontSize: 20),
              ),
              icon: const Icon(Icons.translate, size: 30),
              label: const Text('德 → 英 选择'),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ChooseArticlePage(),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                textStyle: const TextStyle(fontSize: 20),
              ),
              icon: const Icon(Icons.text_fields, size: 30),
              label: const Text('冠词选择 (der/die/das)'),
            ),
            const SizedBox(height: 40),
            Text(
              '✅ 已就绪，共 20 个单词',
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        )
            : Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            CircularProgressIndicator(),
            SizedBox(height: 20),
            Text('正在加载词库...'),
          ],
        ),
      ),
    );
  }
}