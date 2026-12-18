import 'dart:convert';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tolate/core/media/app_image_helper.dart';
import 'package:tolate/core/services/maps_link_helper.dart';
import 'package:tolate/data/repositories/interaction_repository.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('MapsLinkHelper', () {
    test('parses coordinates from Google Maps URLs and plain lat,lng', () {
      final fromAt = MapsLinkHelper.parseLatLng(
        'https://www.google.com/maps/@24.3745,88.6042,17z',
      );
      expect(fromAt?.latitude, closeTo(24.3745, 0.0001));
      expect(fromAt?.longitude, closeTo(88.6042, 0.0001));

      final fromQuery = MapsLinkHelper.parseLatLng(
        'https://maps.google.com/?q=23.7465,90.3760',
      );
      expect(fromQuery?.latitude, closeTo(23.7465, 0.0001));
      expect(fromQuery?.longitude, closeTo(90.3760, 0.0001));

      final fromPlain = MapsLinkHelper.parseLatLng('24.3745, 88.6042');
      expect(fromPlain?.latitude, closeTo(24.3745, 0.0001));
      expect(fromPlain?.longitude, closeTo(88.6042, 0.0001));
    });

    test('builds valid launch URI for link, coordinates, or fallback area', () {
      final direct = MapsLinkHelper.buildLaunchUri(
        googleMapsUrl: 'https://maps.app.goo.gl/xyz123',
      );
      expect(direct.toString(), 'https://maps.app.goo.gl/xyz123');

      final coords = MapsLinkHelper.buildLaunchUri(
        latitude: 24.3745,
        longitude: 88.6042,
      );
      expect(coords.toString(), contains('24.3745,88.6042'));
    });
  });

  group('Tenant-to-Tenant Messaging in InteractionRepository', () {
    test('creates direct tenant chat, reuses existing thread, and persists messages', () async {
      final repo = InteractionRepository();

      final conv = await repo.startOrGetDirectConversation(
        currentUserId: 'tenant_a',
        currentUserName: 'সাকিব',
        otherUserId: 'tenant_b',
        otherUserName: 'রহিম',
        listingId: 'listing_99',
        listingTitle: 'রাজশাহী ২ বেড ফ্ল্যাট',
        isTenantToTenant: true,
      );

      expect(conv.isTenantToTenant, isTrue);
      expect(conv.otherParticipantName('tenant_a'), 'রহিম');
      expect(conv.otherParticipantName('tenant_b'), 'সাকিব');

      // Reuses same conversation for same pair + listing
      final sameConv = await repo.startOrGetDirectConversation(
        currentUserId: 'tenant_b',
        currentUserName: 'রহিম',
        otherUserId: 'tenant_a',
        otherUserName: 'সাকিব',
        listingId: 'listing_99',
        listingTitle: 'রাজশাহী ২ বেড ফ্ল্যাট',
      );
      expect(sameConv.id, conv.id);

      await repo.sendMessage(
        conversationId: conv.id,
        senderUserId: 'tenant_a',
        senderName: 'সাকিব',
        content: 'ভাই, এই বাসায় পানির সমস্যা আছে কি?',
      );

      final msgs = repo.getMessagesForConversation(conv.id);
      expect(msgs.length, 1);
      expect(msgs.first.content, 'ভাই, এই বাসায় পানির সমস্যা আছে কি?');
      expect(
        repo.getConversationById(conv.id)?.lastMessageText,
        'ভাই, এই বাসায় পানির সমস্যা আছে কি?',
      );
    });
  });

  group('AppImageHelper', () {
    test('returns NetworkImage for URLs and MemoryImage for base64 data URIs', () {
      final net = AppImageHelper.provider('https://example.com/avatar.jpg');
      expect(net, isA<NetworkImage>());

      final sampleBytes = base64Encode([137, 80, 78, 71]);
      final mem = AppImageHelper.provider('data:image/jpeg;base64,$sampleBytes');
      expect(mem, isA<MemoryImage>());

      expect(AppImageHelper.provider(null), isNull);
      expect(AppImageHelper.provider(''), isNull);
    });
  });
}
