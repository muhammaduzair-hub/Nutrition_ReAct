import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nutrition_react/screens/chat_screen.dart';
import 'package:nutrition_react/services/api_service.dart';

const question = 'I want to lose weight, I eat 3 meals a day';

http.Response reply(String content) => http.Response(
    jsonEncode({
      'type': 'final_response',
      'content': content,
      'timestamp': '2026-12-08T10:00:00'
    }),
    200);

http.Response failure(int status, String detail) =>
    http.Response(jsonEncode({'detail': detail}), status);

/// Signs in and shows the Chat tab; [onChat] answers every POST /api/chat.
Future<void> withChat(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) onChat,
  Future<void> Function() body,
) async {
  await http.runWithClient(() async {
    await ApiService().login('a@b.co', 'secret123');
    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: ChatScreen())));
    await body();
  }, () => MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response(jsonEncode({'access_token': 'tok'}), 200);
        }
        return onChat(request);
      }));
}

Future<void> send(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.byIcon(Icons.send));
  await tester.pump();
}

void main() {
  testWidgets('shows Thinking while waiting, then the model reply',
      (tester) async {
    final gate = Completer<http.Response>();
    late http.Request seen;
    await withChat(tester, (request) {
      seen = request;
      return gate.future;
    }, () async {
      await send(tester, question);
      expect(find.text(question), findsOneWidget);
      expect(find.text('Thinking…'), findsOneWidget);

      gate.complete(reply('Eat more protein.'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Thinking…'), findsNothing);
      expect(find.text('Eat more protein.'), findsOneWidget);
      expect(seen.headers['Authorization'], 'Bearer tok');
      expect(jsonDecode(seen.body), {'content': question});
    });
  });

  testWidgets('server error shows message, icon and Retry; Retry recovers',
      (tester) async {
    var calls = 0;
    await withChat(tester, (request) async {
      calls++;
      return calls == 1
          ? failure(503, 'AI is not configured on the server.')
          : reply('Second try works.');
    }, () async {
      await send(tester, question);
      await tester.pump();

      expect(find.text('AI is not configured on the server.'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump();

      expect(calls, 2);
      expect(find.text('Second try works.'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      expect(find.byIcon(Icons.error_outline), findsNothing);
      // the question is shown once: Retry does not duplicate it
      expect(find.text(question), findsOneWidget);
    });
  });

  testWidgets('a new question replaces the old error, so Retry is never stale',
      (tester) async {
    var calls = 0;
    await withChat(tester, (_) async {
      calls++;
      return calls == 1 ? failure(502, 'The AI service is unavailable.') : reply('ok');
    }, () async {
      await send(tester, 'first');
      await tester.pump();
      expect(find.text('Retry'), findsOneWidget);

      await send(tester, 'second');
      await tester.pump();

      expect(find.text('ok'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      expect(find.text('The AI service is unavailable.'), findsNothing);
    });
  });

  testWidgets('a server that never answers ends in an error, not a spinner',
      (tester) async {
    await withChat(tester, (_) => Completer<http.Response>().future, () async {
      await send(tester, question);
      expect(find.text('Thinking…'), findsOneWidget);

      await tester.pump(const Duration(seconds: 16));

      expect(find.text('Thinking…'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      final button = tester.widget<IconButton>(
          find.widgetWithIcon(IconButton, Icons.send));
      expect(button.onPressed, isNotNull);
    });
  });

  testWidgets('cannot send a second message while one is pending',
      (tester) async {
    final gate = Completer<http.Response>();
    var calls = 0;
    await withChat(tester, (_) {
      calls++;
      return gate.future;
    }, () async {
      await send(tester, 'one');
      expect(
          tester
              .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.send))
              .onPressed,
          isNull);

      await tester.enterText(find.byType(TextField), 'two');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(calls, 1);
      // typed text is kept so the user can send it after the reply
      expect(find.widgetWithText(TextField, 'two'), findsOneWidget);

      gate.complete(reply('done'));
      await tester.pump();
      await tester.pump();
    });
  });

  testWidgets('reply without a content string shows the error bubble',
      (tester) async {
    await withChat(tester, (_) async => http.Response('{}', 200), () async {
      await send(tester, question);
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });
  });

  testWidgets('blank input sends nothing', (tester) async {
    var calls = 0;
    await withChat(tester, (_) async {
      calls++;
      return reply('x');
    }, () async {
      await send(tester, '   ');
      expect(calls, 0);
      expect(find.text('Thinking…'), findsNothing);
    });
  });

  testWidgets('a rejected message (422) shows readable text, not a status code',
      (tester) async {
    final detail = [
      {'loc': ['body', 'content'], 'msg': 'too long', 'type': 'string_too_long'}
    ];
    await withChat(
        tester, (_) async => http.Response(jsonEncode({'detail': detail}), 422),
        () async {
      await send(tester, question);
      await tester.pump();

      expect(
          find.text('Your message is empty or too long. Shorten it and try again.'),
          findsOneWidget);
      expect(find.textContaining('Request failed'), findsNothing);
    });
  });

  testWidgets('error and reply bubbles are live regions for screen readers',
      (tester) async {
    final semantics = tester.ensureSemantics();
    var calls = 0;
    await withChat(tester, (_) async {
      calls++;
      return calls == 1
          ? failure(503, 'AI is not configured on the server.')
          : reply('Announce me.');
    }, () async {
      await send(tester, question);
      await tester.pump();
      expect(
          tester
              .getSemantics(find.text('AI is not configured on the server.'))
              .flagsCollection
              .isLiveRegion,
          isTrue);

      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump();
      expect(
          tester
              .getSemantics(find.text('Announce me.'))
              .flagsCollection
              .isLiveRegion,
          isTrue);
      semantics.dispose();
    });
  });

  testWidgets('401 signs the user out and shows no error bubble',
      (tester) async {
    await withChat(
        tester, (_) async => failure(401, 'Invalid or missing authentication token'),
        () async {
      await send(tester, question);
      await tester.pump();
      await tester.pump();

      expect(ApiService().loggedIn.value, isFalse);
      expect(find.text('Retry'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  testWidgets('input is capped at 1000 characters', (tester) async {
    await withChat(tester, (_) async => reply('x'), () async {
      await tester.enterText(find.byType(TextField), 'a' * 1001);
      await tester.pump();
      final text = tester.widget<TextField>(find.byType(TextField)).controller!.text;
      expect(text.length, 1000);
    });
  });

  testWidgets('leaving the tab mid-request does not throw', (tester) async {
    final gate = Completer<http.Response>();
    await withChat(tester, (_) => gate.future, () async {
      await send(tester, question);
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      gate.complete(reply('late'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}
