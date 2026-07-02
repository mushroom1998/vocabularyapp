import 'package:flutter/material.dart';
import 'database_helper.dart';
import 'dart:math';

class ChooseEnglishPage extends StatefulWidget {
  const ChooseEnglishPage({super.key});

  @override
  State<ChooseEnglishPage> createState() => _ChooseEnglishPageState();
}

class _ChooseEnglishPageState extends State<ChooseEnglishPage> {
  List<Word> _words = [];              // 当前组的单词列表
  List<Word> _allWordsInDB = [];       // 缓存所有未认识的单词（用于生成干扰项）
  int _currentIndex = 0;
  int _correctCount = 0;
  bool _isAnswered = false;
  String? _selectedAnswer;
  bool _isLoading = true;
  bool _isCompleted = false;
  List<String> _options = [];

  final int _groupSize = 25; // 每组25个单词

  @override
  void initState() {
    super.initState();
    _loadWords();
  }

  // ========== 加载单词 ==========
  Future<void> _loadWords() async {
    print('=== [德→英] 开始加载单词 ===');
    setState(() {
      _isLoading = true;
      _isCompleted = false;
    });

    try {
      DatabaseHelper db = DatabaseHelper.instance;
      print('[1] 获取数据库实例...');

      // 加载所有未认识的单词（全局缓存）
      _allWordsInDB = await db.getUnknownWords();
      print('[2] 查询到 ${_allWordsInDB.length} 个未认识单词');

      // 过滤：必须有英语释义
      _allWordsInDB = _allWordsInDB.where((word) => word.english.isNotEmpty).toList();
      print('[3] 过滤后剩余 ${_allWordsInDB.length} 个单词');

      // 打乱后取前 _groupSize 个作为当前组
      List<Word> shuffled = List.from(_allWordsInDB)..shuffle();
      int count = shuffled.length > _groupSize ? _groupSize : shuffled.length;
      _words = shuffled.take(count).toList();
      print('[4] 本次加载了 ${_words.length} 个单词');

      _currentIndex = 0;
      _correctCount = 0;
      _isAnswered = false;
      _selectedAnswer = null;

      if (_words.isNotEmpty) {
        _generateOptions();
      } else {
        print('[5] 没有符合条件的单词');
      }
    } catch (e) {
      print('❌ [错误] 加载单词失败: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
      print('=== [德→英] 加载流程结束 ===');
    }
  }

  // ========== 生成选项（1个正确 + 2个干扰项，来自同一 type） ==========
  void _generateOptions() {
    if (_words.isEmpty) return;

    Word currentWord = _words[_currentIndex];
    print('[选项生成] 当前单词: ${currentWord.german} -> ${currentWord.english}');
    print('[选项生成] 当前单词的 type: ${currentWord.type}');

    // 从全局缓存中筛选：与当前单词相同 type，且不是当前单词本身
    List<Word> sameTypeWords = _allWordsInDB
        .where((w) => w.type == currentWord.type && w.id != currentWord.id)
        .toList();

    // 提取英语释义作为候选干扰项
    List<String> candidates = sameTypeWords.map((w) => w.english).toList();
    print('[选项生成] 同 type 候选词数: ${candidates.length}');

    List<String> distractors = [];
    if (candidates.length >= 2) {
      candidates.shuffle();
      distractors = candidates.take(2).toList();
      print('[选项生成] 从同 type 中选出的干扰项: $distractors');
    } else {
      // 备用方案：如果同 type 单词不足 2 个，从所有未认识单词中取（但打印警告）
      List<String> fallback = _allWordsInDB
          .where((w) => w.id != currentWord.id)
          .map((w) => w.english)
          .toList();
      fallback.shuffle();
      distractors = fallback.take(2).toList();
      print('[选项生成] ⚠️ 同 type 词不足，使用备用干扰项: $distractors');
    }

    _options = [currentWord.english, ...distractors];
    _options.shuffle();
    print('[选项生成] 最终选项: $_options');
  }

  // ========== 处理选择 ==========
  void _handleOptionTap(String selected) {
    print('=== [点击] 选择了: $selected ===');
    if (_isAnswered) {
      print('[点击] 已经答过，忽略');
      return;
    }
    if (_currentIndex >= _words.length) {
      print('[点击] 索引越界，忽略');
      return;
    }

    Word currentWord = _words[_currentIndex];
    bool isCorrect = selected == currentWord.english;
    print('[点击] 正确答案: ${currentWord.english}，结果: $isCorrect');

    setState(() {
      _isAnswered = true;
      _selectedAnswer = selected;
      if (isCorrect) {
        _correctCount++;
      }
    });

    // 延迟1.2秒后进入下一题
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      print('[延迟] 准备进入下一题，当前索引: $_currentIndex');

      if (_currentIndex < _words.length - 1) {
        setState(() {
          _currentIndex++;
          _isAnswered = false;
          _selectedAnswer = null;
          _generateOptions(); // 重新生成下一题的选项
          print('[延迟] 进入下一题，新索引: $_currentIndex');
        });
      } else {
        print('[延迟] 所有单词已完成，显示结业页面');
        setState(() {
          _isCompleted = true;
        });
      }
    });
  }

  // ========== 标记认识 ==========
  Future<void> _markAsKnown() async {
    if (_currentIndex >= _words.length) return;

    Word currentWord = _words[_currentIndex];
    print('[标记认识] 标记单词: ${currentWord.german}');

    try {
      DatabaseHelper db = DatabaseHelper.instance;
      await db.markAsKnown(currentWord.id!);
      print('[标记认识] ✅ 已标记为认识');

      // 从当前列表和全局缓存中移除该单词
      setState(() {
        _words.removeAt(_currentIndex);
        _allWordsInDB.removeWhere((w) => w.id == currentWord.id);
        if (_words.isEmpty) {
          _isCompleted = true;
        } else if (_currentIndex >= _words.length) {
          _currentIndex = _words.length - 1;
        }
        _isAnswered = false;
        _selectedAnswer = null;
        if (_words.isNotEmpty) {
          _generateOptions();
        }
      });
      print('[标记认识] 剩余 ${_words.length} 个单词');
    } catch (e) {
      print('❌ [标记认识] 失败: $e');
    }
  }

  // ========== 重置练习 ==========
  void _resetPractice() {
    print('[重置] 重新开始练习');
    _loadWords();
  }

  // ========== UI 构建 ==========
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('德 → 英 选择'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          if (!_isLoading && !_isCompleted)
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

    if (_isCompleted || _currentIndex >= _words.length) {
      return _buildCompletionPage();
    }

    Word currentWord = _words[_currentIndex];

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 进度显示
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
          const SizedBox(height: 30),

          // 德语单词（带冠词）
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.deepPurple.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.deepPurple.shade200),
            ),
            child: Center(
              child: Text(
                currentWord.german,
                style: const TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '选择正确的英语意思',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 24),

          // 选项按钮
          ..._options.map((option) {
            return _buildOptionButton(option, currentWord.english);
          }),

          const SizedBox(height: 16),

          // 答案反馈
          if (_isAnswered)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _selectedAnswer == currentWord.english
                    ? Colors.green.shade50
                    : Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _selectedAnswer == currentWord.english
                    ? '✅ 正确！'
                    : '❌ 错误！正确答案是: ${currentWord.english}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _selectedAnswer == currentWord.english
                      ? Colors.green.shade700
                      : Colors.red.shade700,
                ),
              ),
            )
          else
            const SizedBox(height: 10),

          // "标记认识" 按钮
          if (!_isAnswered)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                onPressed: _markAsKnown,
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('😊 标记认识（不再出现）'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.deepPurple,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: BorderSide(color: Colors.deepPurple.shade200),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOptionButton(String option, String correctAnswer) {
    bool isSelected = _selectedAnswer == option;
    bool isCorrect = option == correctAnswer;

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
      padding: const EdgeInsets.only(bottom: 10),
      child: ElevatedButton(
        onPressed: _isAnswered ? null : () => _handleOptionTap(option),
        style: ElevatedButton.styleFrom(
          backgroundColor: buttonColor,
          foregroundColor: textColor,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 18),
          elevation: 2,
          disabledBackgroundColor: buttonColor,
          disabledForegroundColor: textColor,
        ),
        child: Text(option),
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
            const SizedBox(height: 24),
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
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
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
}