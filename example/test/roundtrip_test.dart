import 'package:example/annotated/book.dart';
import 'package:example/cli/users.dart';
import 'package:test/test.dart';

void main() {
  test('annotated Book round-trips through Firestore maps', () {
    final book = Book(
      id: 'b1',
      title: 'T',
      price: 12.5,
      format: BookFormat.ebook,
      publishedAt: DateTime.utc(2024, 5, 1),
      authors: const [Author(name: 'Ada')],
    );
    final map = book.toFirestore();
    expect(map['format'], 'ebook');
    expect(map['authors'], [
      {'name': 'Ada'},
    ]);
    final back = Book.fromFirestore(map);
    expect(back.publishedAt, book.publishedAt);
    expect(back.authors.single.name, 'Ada');
    expect(back.subtitle, isNull);
  });

  test('CLI-generated User reads Firestore-style values', () {
    final user = User.fromFirestore({
      'id': 'u1',
      'age': 3,
      'createdAt': '2024-01-02T03:04:05Z',
      'displayName': 'X',
      'plan': 'free',
      'profile': {'bio': 'hi'},
      'score': 2, // int from Firestore for a double field
      'tags': ['x'],
    });
    expect(user.score, 2.0);
    expect(user.plan, UserPlan.free);
    expect(user.lastLogin, isNull);
    expect(user.toFirestore()['last-login'], isNull);
  });
}
