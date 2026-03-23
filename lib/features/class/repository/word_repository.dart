import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import '../model/word_model.dart';

/// 단어장 관련 Repository
class WordRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// 단어 컬렉션 참조
  CollectionReference get _wordsCollection => _firestore.collection('words');

  /// 클래스의 단어 목록 스트림
  Stream<List<WordModel>> getWordsStream(String classId) {
    return _wordsCollection
        .where('classId', isEqualTo: classId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return WordModel.fromJson({...data, 'id': doc.id});
      }).toList();
    });
  }

  /// 클래스의 단어 목록 가져오기
  Future<List<WordModel>> getWords(String classId) async {
    try {
      final snapshot = await _wordsCollection
          .where('classId', isEqualTo: classId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return WordModel.fromJson({...data, 'id': doc.id});
      }).toList();
    } catch (e) {
      debugPrint('단어 목록 가져오기 실패: $e');
      rethrow;
    }
  }

  /// 단어 추가
  Future<WordModel> createWord({
    required String classId,
    required String leaderId,
    required String word,
    required String meaning,
    String? example,
  }) async {
    try {
      final wordRef = _wordsCollection.doc();
      final now = DateTime.now();
      final wordData = {
        'id': wordRef.id,
        'classId': classId,
        'leaderId': leaderId,
        'word': word.trim(),
        'meaning': meaning.trim(),
        'example': example?.trim(),
        'createdAt': Timestamp.fromDate(now),
      };

      await wordRef.set(wordData);
      debugPrint('단어 추가: ${wordRef.id}');

      return WordModel.fromJson({...wordData, 'id': wordRef.id});
    } catch (e) {
      debugPrint('단어 추가 실패: $e');
      rethrow;
    }
  }

  /// 단어 수정
  Future<void> updateWord(WordModel word) async {
    try {
      await _wordsCollection.doc(word.id).update({
        'word': word.word.trim(),
        'meaning': word.meaning.trim(),
        'example': word.example?.trim(),
      });
      debugPrint('단어 수정: ${word.id}');
    } catch (e) {
      debugPrint('단어 수정 실패: $e');
      rethrow;
    }
  }

  /// 단어 삭제
  Future<void> deleteWord(String wordId) async {
    try {
      await _wordsCollection.doc(wordId).delete();
      debugPrint('단어 삭제: $wordId');
    } catch (e) {
      debugPrint('단어 삭제 실패: $e');
      rethrow;
    }
  }

  /// 단어 검색
  Future<List<WordModel>> searchWords(String classId, String query) async {
    try {
      final snapshot = await _wordsCollection
          .where('classId', isEqualTo: classId)
          .where('word', isGreaterThanOrEqualTo: query)
          .where('word', isLessThanOrEqualTo: query + '\uf8ff')
          .orderBy('word')
          .limit(20)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return WordModel.fromJson({...data, 'id': doc.id});
      }).toList();
    } catch (e) {
      debugPrint('단어 검색 실패: $e');
      rethrow;
    }
  }

  /// 클래스의 단어 수 가져오기
  Future<int> getWordCount(String classId) async {
    try {
      final snapshot = await _wordsCollection
          .where('classId', isEqualTo: classId)
          .count()
          .get();

      return snapshot.count ?? 0;
    } catch (e) {
      debugPrint('단어 수 가져오기 실패: $e');
      return 0;
    }
  }
}
