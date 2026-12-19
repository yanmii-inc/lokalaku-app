// Counterline custom stroke icons (TASK-MOB-044 AC3).
//
// Every glyph is drawn on a 24x24 grid with rounded 1.75px strokes; the app
// does not depend on Material Symbols or any icon font for these controls.
import 'dart:math' as math;

import 'package:flutter/material.dart';

enum CounterlineIconName {
  activeChat,
  waitingLine,
  customers,
  store,
  team,
  publish,
  insights,
  photo,
  sparkle,
  settings,
  more,
  menu,
  phone,
  checkCircle,
  verified,
  shield,
  bell,
  logout,
  lock,
  plus,
  chevronRight,
  search,
  send,
  close,
  mic,
  micOff,
  speaker,
  hold,
  chevronDown,
  callEnd,
  incoming,
  outgoing,
  missed,
  chat,
  check,
  eyeglasses,
  video,
  repost,
  heart,
  play,
  feed,
  brandMark,
  info,
  pin,
}

/// Named aliases so screens can read like the design language.
abstract final class CounterlineIcons {
  static const activeChat = CounterlineIconName.activeChat;
  static const waitingLine = CounterlineIconName.waitingLine;
  static const customers = CounterlineIconName.customers;
  static const store = CounterlineIconName.store;
  static const team = CounterlineIconName.team;
  static const publish = CounterlineIconName.publish;
  static const insights = CounterlineIconName.insights;
  static const photo = CounterlineIconName.photo;
  static const sparkle = CounterlineIconName.sparkle;
  static const settings = CounterlineIconName.settings;
  static const more = CounterlineIconName.more;
  static const menu = CounterlineIconName.menu;
  static const phone = CounterlineIconName.phone;
  static const checkCircle = CounterlineIconName.checkCircle;
  static const verified = CounterlineIconName.verified;
  static const shield = CounterlineIconName.shield;
  static const bell = CounterlineIconName.bell;
  static const logout = CounterlineIconName.logout;
  static const lock = CounterlineIconName.lock;
  static const plus = CounterlineIconName.plus;
  static const chevronRight = CounterlineIconName.chevronRight;
  static const search = CounterlineIconName.search;
  static const send = CounterlineIconName.send;
  static const close = CounterlineIconName.close;
  static const mic = CounterlineIconName.mic;
  static const micOff = CounterlineIconName.micOff;
  static const speaker = CounterlineIconName.speaker;
  static const hold = CounterlineIconName.hold;
  static const chevronDown = CounterlineIconName.chevronDown;
  static const callEnd = CounterlineIconName.callEnd;
  static const incoming = CounterlineIconName.incoming;
  static const outgoing = CounterlineIconName.outgoing;
  static const missed = CounterlineIconName.missed;
  static const chat = CounterlineIconName.chat;
  static const check = CounterlineIconName.check;
  static const eyeglasses = CounterlineIconName.eyeglasses;
  static const video = CounterlineIconName.video;
  static const repost = CounterlineIconName.repost;
  static const heart = CounterlineIconName.heart;
  static const play = CounterlineIconName.play;
  static const feed = CounterlineIconName.feed;
  static const brandMark = CounterlineIconName.brandMark;
  static const info = CounterlineIconName.info;
  static const pin = CounterlineIconName.pin;
}

/// A Counterline icon rendered with a custom painter on a 24x24 grid.
class CounterlineIcon extends StatelessWidget {
  const CounterlineIcon(
    this.icon, {
    super.key,
    this.size = 24,
    this.color,
    this.strokeWidth = defaultStrokeWidth,
    this.semanticLabel,
  });

  static const double defaultStrokeWidth = 1.75;

  final CounterlineIconName icon;
  final double size;
  final Color? color;
  final double strokeWidth;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final resolvedColor =
        color ?? IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface;
    final painted = CustomPaint(
      size: Size.square(size),
      painter: CounterlineIconPainter(icon: icon, color: resolvedColor, strokeWidth: strokeWidth),
    );
    if (semanticLabel == null) {
      return ExcludeSemantics(child: painted);
    }
    return Semantics(label: semanticLabel, child: painted);
  }
}

class CounterlineIconPainter extends CustomPainter {
  const CounterlineIconPainter({
    required this.icon,
    required this.color,
    this.strokeWidth = CounterlineIcon.defaultStrokeWidth,
  });

  final CounterlineIconName icon;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (icon) {
      case CounterlineIconName.activeChat:
        canvas.drawPath(
          Path()
            ..moveTo(4.5, 11.5)
            ..cubicTo(4.5, 7.6, 7.85, 4.5, 12, 4.5)
            ..cubicTo(16.15, 4.5, 19.5, 7.6, 19.5, 11.5)
            ..cubicTo(19.5, 15.4, 16.15, 18.5, 12, 18.5)
            ..cubicTo(10.87, 18.5, 9.8, 18.25, 8.85, 17.82)
            ..lineTo(4.75, 19.5)
            ..lineTo(5.8, 15.95)
            ..cubicTo(4.97, 14.7, 4.5, 13.17, 4.5, 11.5)
            ..close(),
          stroke,
        );
        canvas.drawLine(const Offset(9, 11.5), const Offset(9.3, 11.5), stroke);
        canvas.drawLine(const Offset(11.85, 11.5), const Offset(12.15, 11.5), stroke);
        canvas.drawLine(const Offset(14.7, 11.5), const Offset(15, 11.5), stroke);
      case CounterlineIconName.waitingLine:
        canvas.drawCircle(const Offset(12, 12), 7.75, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(12, 7.75)
            ..lineTo(12, 12.2)
            ..lineTo(15.1, 14),
          stroke,
        );
      case CounterlineIconName.customers:
        canvas.drawCircle(const Offset(9.5, 8), 3.1, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(3.75, 19)
            ..cubicTo(3.75, 15.95, 6.25, 14, 9.5, 14)
            ..cubicTo(12.75, 14, 15.25, 15.95, 15.25, 19),
          stroke,
        );
        canvas.drawCircle(const Offset(16.5, 9.25), 2.25, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(16.9, 14.2)
            ..cubicTo(19.25, 14.45, 20.75, 16.1, 20.75, 18.5),
          stroke,
        );
      case CounterlineIconName.store:
        canvas.drawPath(
          Path()
            ..moveTo(4, 9.5)
            ..lineTo(5.6, 4.5)
            ..lineTo(18.4, 4.5)
            ..lineTo(20, 9.5)
            ..close(),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(4.75, 9.5)
            ..lineTo(5.5, 19.5)
            ..lineTo(18.5, 19.5)
            ..lineTo(19.25, 9.5),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(9.5, 19.5)
            ..lineTo(9.5, 14.5)
            ..lineTo(14.5, 14.5)
            ..lineTo(14.5, 19.5),
          stroke,
        );
      case CounterlineIconName.team:
        canvas.drawCircle(const Offset(12, 8), 3.1, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(6, 19.25)
            ..cubicTo(6, 16.15, 8.7, 14.25, 12, 14.25)
            ..cubicTo(15.3, 14.25, 18, 16.15, 18, 19.25),
          stroke,
        );
        canvas.drawCircle(const Offset(5.3, 9.2), 2.1, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(2.75, 17.5)
            ..cubicTo(3, 15.5, 4.3, 14.25, 6.1, 14),
          stroke,
        );
        canvas.drawCircle(const Offset(18.7, 9.2), 2.1, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(21.25, 17.5)
            ..cubicTo(21, 15.5, 19.7, 14.25, 17.9, 14),
          stroke,
        );
      case CounterlineIconName.publish:
        canvas.drawCircle(const Offset(12, 12), 8, stroke);
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(12, 12), width: 7.5, height: 16),
          stroke,
        );
        canvas.drawLine(const Offset(4, 12), const Offset(20, 12), stroke);
      case CounterlineIconName.insights:
        canvas.drawLine(const Offset(6, 19), const Offset(6, 14), stroke);
        canvas.drawLine(const Offset(12, 19), const Offset(12, 9), stroke);
        canvas.drawLine(const Offset(18, 19), const Offset(18, 5), stroke);
        canvas.drawLine(const Offset(3.5, 19.5), const Offset(20.5, 19.5), stroke);
      case CounterlineIconName.photo:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4, 5.2, 16, 13.6),
            const Radius.circular(2.4),
          ),
          stroke,
        );
        canvas.drawCircle(const Offset(9, 10), 1.6, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(5.5, 17)
            ..lineTo(10, 12.6)
            ..lineTo(13.2, 15.2)
            ..lineTo(15.4, 13)
            ..lineTo(19, 16.6),
          stroke,
        );
      case CounterlineIconName.sparkle:
        canvas.drawPath(
          Path()
            ..moveTo(12, 3.5)
            ..cubicTo(12.6, 7.6, 14.4, 9.4, 18.5, 10)
            ..cubicTo(14.4, 10.6, 12.6, 12.4, 12, 16.5)
            ..cubicTo(11.4, 12.4, 9.6, 10.6, 5.5, 10)
            ..cubicTo(9.6, 9.4, 11.4, 7.6, 12, 3.5)
            ..close(),
          stroke,
        );
        canvas.drawLine(const Offset(18, 16), const Offset(18, 20), stroke);
        canvas.drawLine(const Offset(16, 18), const Offset(20, 18), stroke);
      case CounterlineIconName.settings:
        canvas.drawLine(const Offset(4, 7), const Offset(20, 7), stroke);
        canvas.drawCircle(const Offset(9, 7), 2.1, fill);
        canvas.drawLine(const Offset(4, 12), const Offset(20, 12), stroke);
        canvas.drawCircle(const Offset(15, 12), 2.1, fill);
        canvas.drawLine(const Offset(4, 17), const Offset(20, 17), stroke);
        canvas.drawCircle(const Offset(10.5, 17), 2.1, fill);
      case CounterlineIconName.more:
        canvas.drawCircle(const Offset(6, 12), 1.35, fill);
        canvas.drawCircle(const Offset(12, 12), 1.35, fill);
        canvas.drawCircle(const Offset(18, 12), 1.35, fill);
      case CounterlineIconName.menu:
        canvas.drawLine(const Offset(4.5, 7), const Offset(19.5, 7), stroke);
        canvas.drawLine(const Offset(4.5, 12), const Offset(19.5, 12), stroke);
        canvas.drawLine(const Offset(4.5, 17), const Offset(19.5, 17), stroke);
      case CounterlineIconName.phone:
        canvas.drawPath(
          Path()
            ..moveTo(6.2, 4.2)
            ..lineTo(9.1, 4.2)
            ..lineTo(10.2, 8)
            ..lineTo(8.35, 9.5)
            ..cubicTo(9.55, 11.75, 12.25, 14.45, 14.5, 15.65)
            ..lineTo(16, 13.8)
            ..lineTo(19.8, 14.9)
            ..lineTo(19.8, 17.8)
            ..cubicTo(19.8, 18.9, 18.95, 19.8, 17.85, 19.8)
            ..cubicTo(10.45, 19.55, 4.45, 13.55, 4.2, 6.15)
            ..cubicTo(4.2, 5.05, 5.1, 4.2, 6.2, 4.2)
            ..close(),
          stroke,
        );
      case CounterlineIconName.checkCircle:
        canvas.drawCircle(const Offset(12, 12), 8, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(8.2, 12.2)
            ..lineTo(10.9, 14.9)
            ..lineTo(15.9, 9.6),
          stroke,
        );
      case CounterlineIconName.verified:
        canvas.drawPath(
          Path()
            ..moveTo(12, 3.8)
            ..lineTo(18.8, 6.5)
            ..lineTo(18.8, 12)
            ..cubicTo(18.8, 16.1, 15.9, 19.1, 12, 20.5)
            ..cubicTo(8.1, 19.1, 5.2, 16.1, 5.2, 12)
            ..lineTo(5.2, 6.5)
            ..close(),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(8.8, 12.2)
            ..lineTo(11.1, 14.5)
            ..lineTo(15.4, 9.9),
          stroke,
        );
      case CounterlineIconName.shield:
        canvas.drawPath(
          Path()
            ..moveTo(12, 3.8)
            ..lineTo(19, 6.5)
            ..lineTo(19, 12)
            ..cubicTo(19, 16.1, 16, 19.2, 12, 20.5)
            ..cubicTo(8, 19.2, 5, 16.1, 5, 12)
            ..lineTo(5, 6.5)
            ..close(),
          stroke,
        );
      case CounterlineIconName.bell:
        canvas.drawPath(
          Path()
            ..moveTo(6.2, 16.5)
            ..lineTo(6.2, 11.2)
            ..cubicTo(6.2, 7.9, 8.6, 5.5, 12, 5.5)
            ..cubicTo(15.4, 5.5, 17.8, 7.9, 17.8, 11.2)
            ..lineTo(17.8, 16.5)
            ..lineTo(19.2, 18)
            ..lineTo(4.8, 18)
            ..close(),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(10, 20.2)
            ..cubicTo(10.4, 21, 11.1, 21.4, 12, 21.4)
            ..cubicTo(12.9, 21.4, 13.6, 21, 14, 20.2),
          stroke,
        );
      case CounterlineIconName.logout:
        canvas.drawPath(
          Path()
            ..moveTo(10.5, 4.5)
            ..lineTo(5.5, 4.5)
            ..lineTo(5.5, 19.5)
            ..lineTo(10.5, 19.5),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(9.5, 12)
            ..lineTo(19.5, 12)
            ..moveTo(16, 8.5)
            ..lineTo(19.5, 12)
            ..lineTo(16, 15.5),
          stroke,
        );
      case CounterlineIconName.lock:
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(5, 10.5, 14, 9.5), const Radius.circular(2)),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(8.2, 10.5)
            ..lineTo(8.2, 8)
            ..arcToPoint(const Offset(15.8, 8), radius: const Radius.circular(3.8))
            ..lineTo(15.8, 10.5),
          stroke,
        );
      case CounterlineIconName.plus:
        canvas.drawLine(const Offset(12, 5), const Offset(12, 19), stroke);
        canvas.drawLine(const Offset(5, 12), const Offset(19, 12), stroke);
      case CounterlineIconName.chevronRight:
        canvas.drawPath(
          Path()
            ..moveTo(9.5, 5.5)
            ..lineTo(16, 12)
            ..lineTo(9.5, 18.5),
          stroke,
        );
      case CounterlineIconName.search:
        canvas.drawCircle(const Offset(10.5, 10.5), 5.75, stroke);
        canvas.drawLine(const Offset(15, 15), const Offset(19.5, 19.5), stroke);
      case CounterlineIconName.send:
        canvas.drawPath(
          Path()
            ..moveTo(20, 4.5)
            ..lineTo(3.8, 10.7)
            ..lineTo(10.2, 13.3)
            ..lineTo(12.8, 19.7)
            ..close(),
          stroke,
        );
        canvas.drawLine(const Offset(10.2, 13.3), const Offset(20, 4.5), stroke);
      case CounterlineIconName.close:
        const angle = math.pi / 4;
        canvas.save();
        canvas.translate(12, 12);
        canvas.rotate(angle);
        canvas.drawLine(const Offset(-6, 0), const Offset(6, 0), stroke);
        canvas.rotate(math.pi / 2);
        canvas.drawLine(const Offset(-6, 0), const Offset(6, 0), stroke);
        canvas.restore();
      case CounterlineIconName.chevronDown:
        canvas.drawPath(
          Path()
            ..moveTo(6, 9.5)
            ..lineTo(12, 15.5)
            ..lineTo(18, 9.5),
          stroke,
        );
      case CounterlineIconName.callEnd:
        canvas.drawPath(
          Path()
            ..moveTo(4, 15.5)
            ..cubicTo(8.6, 11.6, 15.4, 11.6, 20, 15.5)
            ..lineTo(17.6, 18.1)
            ..lineTo(14.9, 16.3)
            ..cubicTo(13.1, 15.6, 10.9, 15.6, 9.1, 16.3)
            ..lineTo(6.4, 18.1)
            ..close(),
          stroke,
        );
      case CounterlineIconName.mic:
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(9, 3.5, 6, 10.5), const Radius.circular(3)),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(5.5, 11.5)
            ..cubicTo(5.5, 15.1, 8.4, 18, 12, 18)
            ..cubicTo(15.6, 18, 18.5, 15.1, 18.5, 11.5),
          stroke,
        );
        canvas.drawLine(const Offset(12, 18), const Offset(12, 21), stroke);
        canvas.drawLine(const Offset(9, 21), const Offset(15, 21), stroke);
      case CounterlineIconName.micOff:
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(9, 3.5, 6, 10.5), const Radius.circular(3)),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(5.5, 11.5)
            ..cubicTo(5.5, 15.1, 8.4, 18, 12, 18)
            ..cubicTo(15.6, 18, 18.5, 15.1, 18.5, 11.5),
          stroke,
        );
        canvas.drawLine(const Offset(12, 18), const Offset(12, 21), stroke);
        canvas.drawLine(const Offset(9, 21), const Offset(15, 21), stroke);
        canvas.drawLine(const Offset(4.5, 4.5), const Offset(19.5, 19.5), stroke);
      case CounterlineIconName.speaker:
        canvas.drawPath(
          Path()
            ..moveTo(4, 9.5)
            ..lineTo(8, 9.5)
            ..lineTo(12.5, 5.5)
            ..lineTo(12.5, 18.5)
            ..lineTo(8, 14.5)
            ..lineTo(4, 14.5)
            ..close(),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(15.5, 9)
            ..cubicTo(17.2, 10.7, 17.2, 13.3, 15.5, 15),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(18, 6.5)
            ..cubicTo(21, 9.5, 21, 14.5, 18, 17.5),
          stroke,
        );
      case CounterlineIconName.hold:
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(7, 5, 3.5, 14), const Radius.circular(1.2)),
          stroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(13.5, 5, 3.5, 14),
            const Radius.circular(1.2),
          ),
          stroke,
        );
      case CounterlineIconName.incoming:
        canvas.drawLine(const Offset(17, 7), const Offset(7, 17), stroke);
        canvas.drawPath(
          Path()
            ..moveTo(7, 10.5)
            ..lineTo(7, 17)
            ..lineTo(13.5, 17),
          stroke,
        );
      case CounterlineIconName.outgoing:
        canvas.drawLine(const Offset(7, 17), const Offset(17, 7), stroke);
        canvas.drawPath(
          Path()
            ..moveTo(10.5, 7)
            ..lineTo(17, 7)
            ..lineTo(17, 13.5),
          stroke,
        );
      case CounterlineIconName.missed:
        canvas.drawPath(
          Path()
            ..moveTo(19, 7)
            ..lineTo(12, 14)
            ..lineTo(5, 7),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(11, 7)
            ..lineTo(5, 7)
            ..lineTo(5, 13),
          stroke,
        );
      case CounterlineIconName.chat:
        canvas.drawPath(
          Path()
            ..moveTo(6.5, 5)
            ..lineTo(17.5, 5)
            ..cubicTo(18.9, 5, 20, 6.1, 20, 7.5)
            ..lineTo(20, 14.5)
            ..cubicTo(20, 15.9, 18.9, 17, 17.5, 17)
            ..lineTo(11, 17)
            ..lineTo(6.5, 20.5)
            ..lineTo(6.5, 17)
            ..cubicTo(5.1, 17, 4, 15.9, 4, 14.5)
            ..lineTo(4, 7.5)
            ..cubicTo(4, 6.1, 5.1, 5, 6.5, 5)
            ..close(),
          stroke,
        );
      case CounterlineIconName.check:
        canvas.drawPath(
          Path()
            ..moveTo(5.5, 12.5)
            ..lineTo(10, 17)
            ..lineTo(18.5, 7.5),
          stroke,
        );
      case CounterlineIconName.eyeglasses:
        canvas.drawCircle(const Offset(7.2, 13), 3.3, stroke);
        canvas.drawCircle(const Offset(16.8, 13), 3.3, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(10.5, 12.5)
            ..quadraticBezierTo(12, 11.2, 13.5, 12.5),
          stroke,
        );
        canvas.drawLine(const Offset(4, 12.2), const Offset(2.5, 10.5), stroke);
        canvas.drawLine(const Offset(20, 12.2), const Offset(21.5, 10.5), stroke);
      case CounterlineIconName.video:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 6.5, 12.5, 11),
            const Radius.circular(2.5),
          ),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(15.5, 10.2)
            ..lineTo(21, 7.5)
            ..lineTo(21, 16.5)
            ..lineTo(15.5, 13.8)
            ..close(),
          stroke,
        );
      case CounterlineIconName.repost:
        canvas.drawPath(
          Path()
            ..moveTo(17, 4.5)
            ..lineTo(19.5, 7)
            ..lineTo(17, 9.5),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(5, 11)
            ..lineTo(5, 8.5)
            ..quadraticBezierTo(5, 7, 6.5, 7)
            ..lineTo(19.5, 7),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(7, 19.5)
            ..lineTo(4.5, 17)
            ..lineTo(7, 14.5),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(19, 13)
            ..lineTo(19, 15.5)
            ..quadraticBezierTo(19, 17, 17.5, 17)
            ..lineTo(4.5, 17),
          stroke,
        );
      case CounterlineIconName.heart:
        canvas.drawPath(
          Path()
            ..moveTo(12, 19.5)
            ..cubicTo(12, 19.5, 4, 14.2, 4, 8.8)
            ..cubicTo(4, 6.2, 6, 4.5, 8.2, 4.5)
            ..cubicTo(9.8, 4.5, 11.2, 5.4, 12, 6.8)
            ..cubicTo(12.8, 5.4, 14.2, 4.5, 15.8, 4.5)
            ..cubicTo(18, 4.5, 20, 6.2, 20, 8.8)
            ..cubicTo(20, 14.2, 12, 19.5, 12, 19.5)
            ..close(),
          stroke,
        );
      case CounterlineIconName.play:
        canvas.drawPath(
          Path()
            ..moveTo(8, 5.5)
            ..lineTo(18.5, 12)
            ..lineTo(8, 18.5)
            ..close(),
          fill,
        );
      case CounterlineIconName.feed:
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(4, 4, 16, 16), const Radius.circular(3)),
          stroke,
        );
        canvas.drawLine(const Offset(8, 9), const Offset(16, 9), stroke);
        canvas.drawLine(const Offset(8, 13), const Offset(16, 13), stroke);
        canvas.drawLine(const Offset(8, 17), const Offset(13, 17), stroke);
      case CounterlineIconName.brandMark:
        // Botanical leaf + counter arch emblem distinct from Shop storefront.
        canvas.drawPath(
          Path()
            ..moveTo(5, 19)
            ..cubicTo(5, 10, 10, 5, 19, 5)
            ..cubicTo(19, 14, 14, 19, 5, 19)
            ..close(),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(5, 19)
            ..quadraticBezierTo(11, 13, 16, 8),
          stroke,
        );
      case CounterlineIconName.info:
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
        canvas.drawLine(const Offset(12, 11), const Offset(12, 16), stroke);
        canvas.drawCircle(const Offset(12, 7.8), 0.8, fill);
      case CounterlineIconName.pin:
        canvas.drawPath(
          Path()
            ..moveTo(12, 21)
            ..cubicTo(12, 21, 5.5, 14.8, 5.5, 9.8)
            ..cubicTo(5.5, 6.2, 8.4, 3.5, 12, 3.5)
            ..cubicTo(15.6, 3.5, 18.5, 6.2, 18.5, 9.8)
            ..cubicTo(18.5, 14.8, 12, 21, 12, 21)
            ..close(),
          fill,
        );
        canvas.drawCircle(const Offset(12, 9.8), 2.2, Paint()..color = Colors.white);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CounterlineIconPainter oldDelegate) {
    return oldDelegate.icon != icon ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
