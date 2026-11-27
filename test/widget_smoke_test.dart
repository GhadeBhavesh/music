import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:music/main.dart';
import 'package:music/services/itunes_api_service.dart';
import 'package:music/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'App renders Discover, Search, and Library without overflow on 320dp at 1.3x text scale',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.create();

      final mockClient = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'results': [
              {
                'trackId': 1,
                'trackName': 'A Very Long Track Title That Should Ellipsize Cleanly',
                'artistName': 'An Artist With A Rather Long Name As Well',
                'collectionName': 'Long Album Name',
                'previewUrl': 'https://example.com/1.m4a',
              },
              {
                'trackId': 2,
                'trackName': 'Unavailable Track',
                'artistName': 'Silent Artist',
                'collectionName': 'No Preview',
                'previewUrl': null,
              },
            ],
          }),
          200,
          headers: {'content-type': 'text/javascript'},
        );
      });

      final api = ItunesApiService(client: mockClient);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: PulseApp(storage: storage, api: api),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Featured Picks'), findsOneWidget);
      expect(find.text('Fresh Previews'), findsOneWidget);
      expect(find.text('Preview unavailable'), findsOneWidget);

      // Navigate to Search
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.text('Find your next favourite preview'), findsOneWidget);

      // Navigate to Library
      await tester.tap(find.text('Library'));
      await tester.pumpAndSettle();
      expect(find.text('No favourites yet'), findsOneWidget);
    },
  );
}
