import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/ai/ai.dart';

void main() {
  const JournalTidyInput input = JournalTidyInput(
    note: 'M42 很亮 看到 4 顆星',
    targetName: '獵戶座大星雲',
    conditions: <String>['Moon illumination: 27%'],
  );

  test('the request holds the note, target and conditions only', () {
    final ClaudeRequest request = JournalTidy.buildRequest(input);
    expect(
      request.messages.single.text,
      'Target: 獵戶座大星雲\n'
      'Conditions (reference only):\n'
      '- Moon illumination: 27%\n'
      '<note>\n'
      'M42 很亮 看到 4 顆星\n'
      '</note>',
    );
    expect(request.system, contains('Keep the language and script'));
    expect(request.system, contains('Never invent observations'));
    expect(request.system, contains('numbers'));
  });

  test('numbers the note never had are reported', () {
    expect(JournalTidy.addedNumbers(input.note, 'M42 很亮，看到 4 顆星。'), isEmpty);
    expect(
      JournalTidy.addedNumbers(input.note, 'M42 很亮，4 顆星，約 21.4 等。'),
      <String>['21.4'],
    );
  });
}
