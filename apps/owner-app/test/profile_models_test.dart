// Model tests for the TASK-MOB-003 profile payload: parsing from a
// PostgREST row, the patch that merges into settings_json without touching
// sibling namespaces, and the isComplete mirror of migration 44.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/data/profile_models.dart';

Map<String, dynamic> get fullRow => {
  'name': 'Warung Budi Jaya',
  'category': 'Makanan & Minuman',
  'description': 'Masakan rumahan',
  'address': 'Jl. Melati No. 12',
  'lat': -6.4,
  'lng': 106.8,
  'timezone': 'Asia/Makassar',
  'hours_json': {
    'days': [
      {'day': 1, 'open': '08:00', 'close': '17:00'},
      {'day': 0, 'open': '09:00', 'close': '15:00'},
    ],
    'holiday_note': 'Libur lebaran',
  },
  'settings_json': {
    'push': {'expo': 'keep-me'},
    'profile': {
      'services': [
        {'name': 'Kopi Susu', 'price': 'Rp 15.000', 'note': '', 'sort': 0},
      ],
      'contact': {
        'web_chat': true,
        'voice_call': false,
        'request_callback': true,
        'whatsapp_number': '+62 811',
        'tel_number': '+62 812',
      },
      'autoreply_text': 'Halo, om',
      'expected_reply_minutes': 30,
      'email': 'hello@warung.id',
      'instagram': 'instagram.com/warung',
      'x_threads': '@warung',
      'website_url': 'https://warung.id',
    },
  },
};

void main() {
  test('fromDbRow parses columns + settings_json.profile', () {
    final p = BusinessProfile.fromDbRow(fullRow);
    expect(p.name, 'Warung Budi Jaya');
    expect(p.category, 'Makanan & Minuman');
    expect(p.lat, -6.4);
    expect(p.lng, 106.8);
    expect(p.timezone, 'Asia/Makassar');
    expect(p.hours, hasLength(2));
    expect(p.hours.first, const OpeningHour(day: 1, open: '08:00', close: '17:00'));
    expect(p.holidayNote, 'Libur lebaran');
    expect(p.services.single.name, 'Kopi Susu');
    expect(p.contact.voiceCall, isFalse);
    expect(p.contact.whatsappNumber, '+62 811');
    expect(p.autoreplyText, 'Halo, om');
    expect(p.expectedReplyMinutes, 30);
    expect(p.email, 'hello@warung.id');
    expect(p.instagram, 'instagram.com/warung');
    expect(p.xThreads, '@warung');
    expect(p.websiteUrl, 'https://warung.id');
  });

  test('missing keys fall back to defaults', () {
    final p = BusinessProfile.fromDbRow({'name': 'X'});
    expect(p.category, '');
    expect(p.hours, isEmpty);
    expect(p.timezone, 'Asia/Jakarta');
    expect(p.contact.webChat, isTrue); // toggles default to enabled
    expect(p.expectedReplyMinutes, 60);
    expect(p.isComplete, isFalse); // no pin/hours yet
  });

  test('toDbPatch preserves sibling settings namespaces', () {
    final p = BusinessProfile.fromDbRow(fullRow);
    final patch = p.toDbPatch(fullRow['settings_json'] as Map<String, dynamic>);
    final settings = patch['settings_json'] as Map<String, dynamic>;
    expect(settings['push'], {'expo': 'keep-me'}); // untouched
    expect((settings['profile'] as Map)['autoreply_text'], 'Halo, om');
    expect((settings['profile'] as Map)['email'], 'hello@warung.id');
    expect((settings['profile'] as Map)['instagram'], 'instagram.com/warung');
    expect((settings['profile'] as Map)['x_threads'], '@warung');
    expect((settings['profile'] as Map)['website_url'], 'https://warung.id');
    expect(patch['hours_json'], isA<String>()); // encoded for PostgREST
  });

  test('patch round-trips back into an equal profile', () {
    final p = BusinessProfile.fromDbRow(fullRow);
    final patch = p.toDbPatch(fullRow['settings_json'] as Map<String, dynamic>);
    final reparsed = BusinessProfile.fromDbRow({
      ...fullRow,
      'hours_json': jsonDecode(patch['hours_json'] as String),
      'settings_json': patch['settings_json'],
    });
    expect(reparsed, p); // value equality incl. hours/services lists
  });

  test('isComplete mirrors businesses_profile_complete()', () {
    // name+category+address+pin+hours all present.
    expect(BusinessProfile.fromDbRow(fullRow).isComplete, isTrue);
    for (final missing in ['name', 'category', 'address', 'lat', 'lng', 'hours_json']) {
      final row = {...fullRow}..remove(missing);
      expect(
        BusinessProfile.fromDbRow(row).isComplete,
        isFalse,
        reason: 'missing $missing must keep the profile incomplete',
      );
    }
    // Blank/whitespace address counts as absent.
    final blank = {...fullRow}..['address'] = '   ';
    expect(BusinessProfile.fromDbRow(blank).isComplete, isFalse);
  });
}
