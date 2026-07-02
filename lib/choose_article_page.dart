import 'package:flutter/material.dart';
import 'database_helper.dart';

class ChooseArticlePage extends StatefulWidget {
  const ChooseArticlePage({super.key});

  @override
  State<ChooseArticlePage> createState() => _ChooseArticlePageState();
}

class _ChooseArticlePageState extends State<ChooseArticlePage> {
  List<Word> _words = [];
  int _currentIndex = 0;
  int _correctCount = 0;
  bool _isAnswered = false;
  String? _selectedArticle;
  bool _isLoading = true;
  bool _isCompleted = false; // 新增：标记是否完成一组

  final List<String> _articles = ['der', 'die', 'das'];

  @override
  void initState() {
    super.initState();
    _loadWords();
  }

  Future<void> _loadWords() async {
    debugPrint('=== 开始加载单词 ===');
    setState(() {
      _isLoading = true;
      _isCompleted = false;
    });

    try {
      debugPrint('1. 获取数据库实例...');
      DatabaseHelper db = DatabaseHelper.instance;

      debugPrint('2. 查询未认识的单词...');
      List<Word> allWords = await db.getUnknownWords();
      debugPrint('2.1 查询到 ${allWords.length} 个未认识单词');

      debugPrint('3. 过滤冠词为空的单词...');
      allWords = allWords.where((word) => word.article.isNotEmpty).toList();
      debugPrint('3.1 过滤后剩余 ${allWords.length} 个单词');

      debugPrint('4. 打乱顺序...');
      allWords.shuffle();

      debugPrint('5. 取前5个...');
      int count = allWords.length > 25 ? 25 : allWords.length;
      _words = allWords.take(count).toList();
      debugPrint('5.1 本次加载了 ${_words.length} 个单词');

      debugPrint('6. 重置状态变量...');
      _currentIndex = 0;
      _correctCount = 0;
      _isAnswered = false;
      _selectedArticle = null;

      if (_words.isEmpty) {
        debugPrint('7. 没有符合条件的单词，显示空状态页面');
      } else {
        debugPrint('7. 加载完成，准备显示第一个单词');
      }
    } catch (e) {
      debugPrint('❌ 加载单词失败: $e');
      debugPrint('❌ 错误堆栈: ${StackTrace.current}');
    } finally {
      debugPrint('8. 设置 _isLoading = false');
      setState(() {
        _isLoading = false;
      });
      debugPrint('=== 加载流程结束 ===');
    }
  }

  void _handleArticleTap(String article) {
    debugPrint('=== 点击冠词: $article ===');
    debugPrint('当前索引: $_currentIndex, 总单词数: ${_words.length}');
    debugPrint('_isAnswered: $_isAnswered');

    if (_isAnswered) {
      debugPrint('已经答过，忽略');
      return;
    }

    if (_currentIndex >= _words.length) {
      debugPrint('索引越界，忽略');
      return;
    }

    Word currentWord = _words[_currentIndex];
    debugPrint('当前单词: ${currentWord.german}, 正确答案: ${currentWord.article}');

    bool isCorrect = article == currentWord.article;
    debugPrint('是否选对: $isCorrect');

    setState(() {
      _isAnswered = true;
      _selectedArticle = article;
      if (isCorrect) {
        _correctCount++;
      }
    });

    debugPrint('setState 完成，准备延迟跳转...');

    Future.delayed(const Duration(milliseconds: 1500), () {
      debugPrint('=== 延迟回调执行 ===');
      debugPrint('当前索引: $_currentIndex');
      debugPrint('mounted: $mounted');

      if (!mounted) {
        debugPrint('Widget 已销毁，退出');
        return;
      }

      if (_currentIndex < _words.length - 1) {
        debugPrint('进入下一题...');
        setState(() {
          _currentIndex++;
          _isAnswered = false;
          _selectedArticle = null;
        });
        debugPrint('新索引: $_currentIndex');
      } else {
        debugPrint('所有单词已完成，显示结业页面');
        setState(() {
          _isCompleted = true;
        });
      }
    });
    debugPrint('=== 点击处理完成 ===');
  }

  void _resetPractice() {
    debugPrint('重置练习');
    _loadWords();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('冠词选择'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          if (!_isLoading)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _resetPractice,
              tooltip: '重新开始',
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_words.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.celebration, size: 64, color: Colors.green),
              SizedBox(height: 16),
              Text(
                '🎉 太棒了！所有单词都认识了！',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8),
              Text(
                '点击刷新按钮重新开始',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    // 使用 _isCompleted 标记来判断是否完成
    if (_isCompleted || _currentIndex >= _words.length) {
      return _buildCompletionPage();
    }

    Word currentWord = _words[_currentIndex];

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_currentIndex + 1} / ${_words.length}',
                style: const TextStyle(fontSize: 16, color: Colors.grey),
              ),
              Text(
                '✅ 正确: $_correctCount',
                style: const TextStyle(fontSize: 16, color: Colors.green),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (_currentIndex + 1) / _words.length,
            backgroundColor: Colors.grey.shade300,
            color: Colors.deepPurple,
          ),
          const SizedBox(height: 40),

          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.deepPurple.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.deepPurple.shade100),
            ),
            child: Center(
              child: Text(
                _removeArticle(currentWord.german),
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),
          Text(
            '选择正确的冠词 (der / die / das)',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 32),

          ..._articles.map((article) {
            return _buildArticleButton(article, currentWord);
          }),

          const SizedBox(height: 16),

          if (_isAnswered)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _selectedArticle == currentWord.article
                    ? Colors.green.shade50
                    : Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _selectedArticle == currentWord.article
                    ? '✅ 正确！冠词是 " ${currentWord.article} "'
                    : '❌ 错误！正确答案是 " ${currentWord.article} "，你选了 " $_selectedArticle "',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _selectedArticle == currentWord.article
                      ? Colors.green.shade700
                      : Colors.red.shade700,
                ),
              ),
            )
          else
            const SizedBox(height: 50),
        ],
      ),
    );
  }

  Widget _buildArticleButton(String article, Word currentWord) {
    bool isSelected = _selectedArticle == article;
    bool isCorrect = article == currentWord.article;

    Color buttonColor = Colors.grey.shade200;
    Color textColor = Colors.black87;

    if (_isAnswered) {
      if (isSelected) {
        if (isCorrect) {
          buttonColor = Colors.green;
          textColor = Colors.white;
        } else {
          buttonColor = Colors.red;
          textColor = Colors.white;
        }
      } else if (isCorrect && !isSelected) {
        buttonColor = Colors.green.shade100;
        textColor = Colors.green.shade700;
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ElevatedButton(
        onPressed: _isAnswered ? null : () => _handleArticleTap(article),
        style: ElevatedButton.styleFrom(
          backgroundColor: buttonColor,
          foregroundColor: textColor,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          elevation: 2,
          disabledBackgroundColor: buttonColor,
          disabledForegroundColor: textColor,
        ),
        child: Text(article),
      ),
    );
  }

  Widget _buildCompletionPage() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.emoji_events, size: 80, color: Colors.amber),
            const SizedBox(height: 16),
            Text(
              '🎉 完成一组！',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '正确: $_correctCount / ${_words.length}',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              '正确率: ${(_correctCount / _words.length * 100).toStringAsFixed(0)}%',
              style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: _resetPractice,
                  icon: const Icon(Icons.refresh),
                  label: const Text('再来一组'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.home),
                  label: const Text('返回首页'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _removeArticle(String german) {
    for (String article in _articles) {
      if (german.startsWith('$article ')) {
        return german.substring(article.length + 1);
      }
    }
    return german;
  }
}