import 'package:brisk/src/features/household/domain/invite_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('links to the join page with the bare code', () {
    expect(
      InviteLink.forCode('k7p2-qx9m').toString(),
      'https://brisk-7a0e7.web.app/join/K7P2QX9M',
    );
  });

  test('reads the code back from a link', () {
    expect(
      InviteLink.codeFrom(InviteLink.forCode('K7P2QX9M').toString()),
      'K7P2QX9M',
    );
    expect(
      InviteLink.codeFrom('https://brisk-7a0e7.web.app/join/k7p2qx9m?x=1'),
      'K7P2QX9M',
    );
  });

  test('accepts a bare code', () {
    expect(InviteLink.codeFrom(' k7p2-qx9m '), 'K7P2QX9M');
  });

  test('rejects other links and invalid codes', () {
    expect(InviteLink.codeFrom('https://example.com/join/K7P2QX9M'), isNull);
    expect(InviteLink.codeFrom('https://brisk-7a0e7.web.app/K7P2QX9M'), isNull);
    expect(InviteLink.codeFrom('https://brisk-7a0e7.web.app/join/ABC'), isNull);
    expect(InviteLink.codeFrom('hello'), isNull);
  });
}
