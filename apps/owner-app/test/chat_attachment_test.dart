import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/data/chat_models.dart';
import 'package:lokalaku/design_system/design_system.dart';
import 'package:lokalaku/screens/chat_attachment_view.dart';

void main() {
  test('ChatMessage parses structured attachments and keeps empty default', () {
    final plain = ChatMessage.fromDbRow({
      'id': 'm1',
      'conversation_id': 'c1',
      'sender': 'visitor',
      'body': 'Halo',
    });
    expect(plain.attachments, isEmpty);

    final withAtt = ChatMessage.fromDbRow({
      'id': 'm2',
      'conversation_id': 'c1',
      'sender': 'visitor',
      'body': '',
      'attachments': [
        {
          'id': 'a1',
          'kind': 'audio',
          'name': 'pesan-suara.webm',
          'mime_type': 'audio/webm',
          'size_bytes': 2048,
          'duration_sec': 12.0,
          'url': 'https://api.example/api/v1/chat-attachments/a1?exp=9&sig=x',
        },
        {
          'kind': 'location',
          'lat': -6.2,
          'lng': 106.8166,
          'label': 'Depan pagar',
        },
      ],
    });
    expect(withAtt.attachments, hasLength(2));
    expect(withAtt.attachments[0].kind, 'audio');
    expect(withAtt.attachments[0].durationSec, 12.0);
    expect(withAtt.attachments[1].isLocation, isTrue);
    expect(withAtt.attachments[1].label, 'Depan pagar');
  });

  testWidgets('ChatAttachmentList renders voice, video, file, and location cards', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: ChatAttachmentList(
            foreground: Colors.black,
            onDarkBubble: false,
            attachments: [
              ChatAttachment(
                kind: 'audio',
                sizeBytes: 4096,
                durationSec: 65,
                url: 'https://api.example/voice.webm',
              ),
              ChatAttachment(
                kind: 'video',
                name: 'clip.mp4',
                sizeBytes: 1024 * 1024 * 2,
                url: 'https://api.example/clip.mp4',
              ),
              ChatAttachment(
                kind: 'file',
                name: 'invoice.pdf',
                sizeBytes: 10240,
                url: 'https://api.example/invoice.pdf',
              ),
              ChatAttachment(
                kind: 'location',
                lat: -6.2,
                lng: 106.8166,
                label: 'Rumah biru',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Pesan suara · 01:05'), findsOneWidget);
    expect(find.text('clip.mp4'), findsOneWidget);
    expect(find.text('invoice.pdf'), findsOneWidget);
    expect(find.text('Rumah biru'), findsOneWidget);
    expect(find.text('-6.20000, 106.81660'), findsOneWidget);
  });
}
