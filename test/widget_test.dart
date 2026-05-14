import 'package:flutter_test/flutter_test.dart';

import 'package:no_internet_chat/main.dart';

void main() {
  testWidgets('App boots and shows home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const NoInternetChatApp());
    expect(find.text('인터넷 없이 채팅'), findsOneWidget);
    expect(find.text('방 만들기'), findsOneWidget);
    expect(find.text('방 참여하기'), findsOneWidget);
  });
}
