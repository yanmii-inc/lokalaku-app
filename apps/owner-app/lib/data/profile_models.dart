// Business profile models (TASK-MOB-003, PRD §6.2). Structured fields go
// to their columns; the §6.2 extras without columns (services, contact
// toggles, auto-reply) live under settings_json.profile — the same
// namespace the future publish pipeline reads. hours_json keeps the
// structured shape the site computes "Buka sekarang" from (§8.3), never
// display strings.
import 'dart:convert';

import 'package:flutter/foundation.dart';

class OpeningHour {
  const OpeningHour({required this.day, required this.open, required this.close});

  final int day; // 0 = Sunday .. 6 = Saturday (schema.org dayOfWeek index)
  final String open; // 'HH:mm'
  final String close; // 'HH:mm'

  Map<String, dynamic> toJson() => {'day': day, 'open': open, 'close': close};

  factory OpeningHour.fromJson(Map<String, dynamic> j) =>
      OpeningHour(day: j['day'] as int, open: j['open'] as String, close: j['close'] as String);

  @override
  bool operator ==(Object other) =>
      other is OpeningHour && other.day == day && other.open == open && other.close == close;

  @override
  int get hashCode => Object.hash(day, open, close);
}

class ServiceItem {
  const ServiceItem({required this.name, this.price = '', this.note = '', this.sort = 0});

  final String name;
  final String price; // free text ('Rp 15.000' / 'mulai 50rb')
  final String note;
  final int sort;

  ServiceItem withSort(int sort) => ServiceItem(name: name, price: price, note: note, sort: sort);

  Map<String, dynamic> toJson() => {'name': name, 'price': price, 'note': note, 'sort': sort};

  factory ServiceItem.fromJson(Map<String, dynamic> j) => ServiceItem(
    name: j['name'] as String,
    price: (j['price'] ?? '') as String,
    note: (j['note'] ?? '') as String,
    sort: (j['sort'] ?? 0) as int,
  );

  @override
  bool operator ==(Object other) =>
      other is ServiceItem &&
      other.name == name &&
      other.price == price &&
      other.note == note &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(name, price, note, sort);
}

class ContactOptions {
  const ContactOptions({
    this.webChat = true,
    this.voiceCall = true,
    this.requestCallback = true,
    this.whatsappNumber = '',
    this.telNumber = '',
  });

  final bool webChat;
  final bool voiceCall;
  final bool requestCallback;
  // M002 wiring: fields exist in the model, the editor keeps them hidden.
  final String whatsappNumber;
  final String telNumber;

  Map<String, dynamic> toJson() => {
    'web_chat': webChat,
    'voice_call': voiceCall,
    'request_callback': requestCallback,
    'whatsapp_number': whatsappNumber,
    'tel_number': telNumber,
  };

  factory ContactOptions.fromJson(Map<String, dynamic> j) => ContactOptions(
    webChat: (j['web_chat'] ?? true) as bool,
    voiceCall: (j['voice_call'] ?? true) as bool,
    requestCallback: (j['request_callback'] ?? true) as bool,
    whatsappNumber: (j['whatsapp_number'] ?? '') as String,
    telNumber: (j['tel_number'] ?? '') as String,
  );

  @override
  bool operator ==(Object other) =>
      other is ContactOptions &&
      other.webChat == webChat &&
      other.voiceCall == voiceCall &&
      other.requestCallback == requestCallback &&
      other.whatsappNumber == whatsappNumber &&
      other.telNumber == telNumber;

  @override
  int get hashCode => Object.hash(webChat, voiceCall, requestCallback, whatsappNumber, telNumber);
}

class BusinessProfile {
  const BusinessProfile({
    this.slug = '',
    required this.name,
    this.category = '',
    this.description = '',
    this.address = '',
    this.lat,
    this.lng,
    this.timezone = 'Asia/Jakarta',
    this.hours = const [],
    this.holidayNote = '',
    this.services = const [],
    this.contact = const ContactOptions(),
    this.autoreplyText = '',
    this.expectedReplyMinutes = 60,
    this.whatsapp = '',
    this.contactPhone = '',
    this.whatsappEnabled = false,
    this.telEnabled = false,
    this.email = '',
    this.instagram = '',
    this.xThreads = '',
    this.websiteUrl = '',
  });

  final String slug;
  final String name;
  final String category;
  final String description;
  final String address;
  final double? lat;
  final double? lng;
  // D-13: WIB / WITA / WIT.
  final String timezone;
  final List<OpeningHour> hours;
  final String holidayNote;
  final List<ServiceItem> services;
  final ContactOptions contact;
  final String autoreplyText;
  final int expectedReplyMinutes;

  // TASK-MOB-013 (§6.7/§6.2): the call/WhatsApp numbers live in their own
  // columns (stored as entered, migration 53); the site toggles share the
  // settings_json.chat namespace the widget reads.
  final String whatsapp;
  final String contactPhone;
  final bool whatsappEnabled;
  final bool telEnabled;

  // Storefront presence fields (§6.2 extras without columns): stored under
  // settings_json.profile so the public site and shop hub share one source.
  final String email;
  final String instagram;
  final String xThreads;
  final String websiteUrl;

  BusinessProfile copyWith({
    String? slug,
    String? name,
    String? category,
    String? description,
    String? address,
    double? lat,
    double? lng,
    String? timezone,
    List<OpeningHour>? hours,
    String? holidayNote,
    List<ServiceItem>? services,
    ContactOptions? contact,
    String? autoreplyText,
    int? expectedReplyMinutes,
    String? whatsapp,
    String? contactPhone,
    bool? whatsappEnabled,
    bool? telEnabled,
    String? email,
    String? instagram,
    String? xThreads,
    String? websiteUrl,
  }) => BusinessProfile(
    slug: slug ?? this.slug,
    name: name ?? this.name,
    category: category ?? this.category,
    description: description ?? this.description,
    address: address ?? this.address,
    lat: lat ?? this.lat,
    lng: lng ?? this.lng,
    timezone: timezone ?? this.timezone,
    hours: hours ?? this.hours,
    holidayNote: holidayNote ?? this.holidayNote,
    services: services ?? this.services,
    contact: contact ?? this.contact,
    autoreplyText: autoreplyText ?? this.autoreplyText,
    expectedReplyMinutes: expectedReplyMinutes ?? this.expectedReplyMinutes,
    whatsapp: whatsapp ?? this.whatsapp,
    contactPhone: contactPhone ?? this.contactPhone,
    whatsappEnabled: whatsappEnabled ?? this.whatsappEnabled,
    telEnabled: telEnabled ?? this.telEnabled,
    email: email ?? this.email,
    instagram: instagram ?? this.instagram,
    xThreads: xThreads ?? this.xThreads,
    websiteUrl: websiteUrl ?? this.websiteUrl,
  );

  /// Mirrors businesses_profile_complete() in migration 44.
  bool get isComplete =>
      name.trim().isNotEmpty &&
      category.trim().isNotEmpty &&
      address.trim().isNotEmpty &&
      lat != null &&
      lng != null &&
      hours.isNotEmpty;

  /// Parse from an owned API `businesses` row.
  factory BusinessProfile.fromDbRow(Map<String, dynamic> row) {
    // The API gives JSON objects as Map<String, dynamic>; nulls and the `const {}`
    // literals must not hit a cast (Map<dynamic,dynamic> is not one).
    Map<String, dynamic> strMap(Object? v) =>
        v == null ? const {} : Map<String, dynamic>.from(v as Map);
    final hoursJson = strMap(row['hours_json']);
    final days = (hoursJson['days'] as List<dynamic>? ?? const [])
        .map((h) => OpeningHour.fromJson(Map<String, dynamic>.from(h as Map)))
        .toList();
    final settings = strMap(row['settings_json']);
    final profile = strMap(settings['profile']);
    final chat = strMap(settings['chat']);
    return BusinessProfile(
      slug: (row['slug'] ?? '') as String,
      name: (row['name'] ?? '') as String,
      category: (row['category'] ?? '') as String,
      description: (row['description'] ?? '') as String,
      address: (row['address'] ?? '') as String,
      lat: (row['lat'] as num?)?.toDouble(),
      lng: (row['lng'] as num?)?.toDouble(),
      timezone: (row['timezone'] ?? 'Asia/Jakarta') as String,
      hours: days,
      holidayNote: (hoursJson['holiday_note'] ?? '') as String,
      services: (profile['services'] as List<dynamic>? ?? const [])
          .map((s) => ServiceItem.fromJson(Map<String, dynamic>.from(s as Map)))
          .toList(),
      contact: ContactOptions.fromJson(strMap(profile['contact'])),
      autoreplyText: (profile['autoreply_text'] ?? '') as String,
      expectedReplyMinutes: (profile['expected_reply_minutes'] ?? 60) as int,
      whatsapp: (row['whatsapp'] ?? '') as String,
      contactPhone: (row['contact_phone'] ?? '') as String,
      whatsappEnabled: (chat['whatsapp_enabled'] ?? false) as bool,
      telEnabled: (chat['tel_enabled'] ?? false) as bool,
      email: (profile['email'] ?? '') as String,
      instagram: (profile['instagram'] ?? '') as String,
      xThreads: (profile['x_threads'] ?? '') as String,
      websiteUrl: (profile['website_url'] ?? '') as String,
    );
  }

  /// Column patch for update(); [currentSettings] is the row's live
  /// settings_json so keys owned by other features (e.g. `push`, the chat
  /// keys the widget reads) survive.
  Map<String, dynamic> toDbPatch(Map<String, dynamic> currentSettings) {
    final currentChat = Map<String, dynamic>.from((currentSettings['chat'] ?? const {}) as Map);
    return {
      'name': name.trim(),
      'category': category.trim().isEmpty ? null : category.trim(),
      'description': description.trim(),
      'address': address.trim(),
      'lat': lat,
      'lng': lng,
      'timezone': timezone,
      'hours_json': jsonEncode({
        'days': hours.map((h) => h.toJson()).toList(),
        'holiday_note': holidayNote,
      }),
      'whatsapp': whatsapp,
      'contact_phone': contactPhone,
      'settings_json': {
        ...currentSettings,
        'profile': {
          'services': services.map((s) => s.toJson()).toList(),
          'contact': contact.toJson(),
          'autoreply_text': autoreplyText,
          'expected_reply_minutes': expectedReplyMinutes,
          'email': email.trim(),
          'instagram': instagram.trim(),
          'x_threads': xThreads.trim(),
          'website_url': websiteUrl.trim(),
        },
        'chat': {...currentChat, 'whatsapp_enabled': whatsappEnabled, 'tel_enabled': telEnabled},
      },
    };
  }

  @override
  bool operator ==(Object other) =>
      other is BusinessProfile &&
      other.slug == slug &&
      other.name == name &&
      other.category == category &&
      other.description == description &&
      other.address == address &&
      other.lat == lat &&
      other.lng == lng &&
      other.timezone == timezone &&
      listEquals(other.hours, hours) &&
      other.holidayNote == holidayNote &&
      listEquals(other.services, services) &&
      other.contact == contact &&
      other.autoreplyText == autoreplyText &&
      other.expectedReplyMinutes == expectedReplyMinutes &&
      other.whatsapp == whatsapp &&
      other.contactPhone == contactPhone &&
      other.whatsappEnabled == whatsappEnabled &&
      other.telEnabled == telEnabled &&
      other.email == email &&
      other.instagram == instagram &&
      other.xThreads == xThreads &&
      other.websiteUrl == websiteUrl;

  @override
  int get hashCode => Object.hash(
    slug,
    name,
    category,
    description,
    address,
    lat,
    lng,
    timezone,
    holidayNote,
    contact,
    autoreplyText,
    expectedReplyMinutes,
    whatsapp,
    contactPhone,
    whatsappEnabled,
    telEnabled,
    email,
    instagram,
    xThreads,
    websiteUrl,
  );
}
