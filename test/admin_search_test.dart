import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendene/features/admin/screens/admin_dashboard_screen.dart';
import 'package:mendene/features/auth/models/user_model.dart';
import 'package:mendene/features/auth/providers/auth_provider.dart';

class _FakeAdminAuthNotifier extends AuthNotifier {
  @override
  Future<UserModel?> build() async => const UserModel(
        id: 1,
        firstName: 'Admin',
        lastName: 'Mendene',
        phone: '+24177000000',
        role: 'admin',
      );
}

void main() {
  testWidgets('Admin Users and Houses tabs filter and show house cover',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_FakeAdminAuthNotifier.new),
          adminDashboardProvider.overrideWith((ref) async => {
                'stats': {},
                'visitors': {},
                'history': [],
              }),
          adminDetailedStatsProvider.overrideWith(
            (ref, period) async => {'daily_signups': [], 'daily_visits': []},
          ),
          adminUsersProvider.overrideWith((ref) async => [
                {
                  'id': 10,
                  'first_name': 'Alice',
                  'last_name': 'Mba',
                  'phone': '+24174112233',
                  'role': 'owner',
                  'is_banned': false,
                },
                {
                  'id': 11,
                  'first_name': 'Brice',
                  'last_name': 'Ondo',
                  'phone': '+24166445566',
                  'role': 'seeker',
                  'is_banned': false,
                },
              ]),
          adminHousesProvider.overrideWith((ref) async => [
                {
                  'id': 101,
                  'title': 'Studio Moderne Akanda',
                  'city': 'Akanda',
                  'district': 'Angondjé',
                  'price': 150000,
                  'status': 'active',
                  'owner': {
                    'first_name': 'Alice',
                    'last_name': 'Mba',
                    'phone': '+24174112233',
                  },
                  'images': [
                    {
                      'id': 1,
                      'image_path': 'houses/cover_akanda.jpg',
                      'is_cover': true,
                    },
                  ],
                },
                {
                  'id': 102,
                  'title': 'Chambre Libreville',
                  'city': 'Libreville',
                  'district': 'Nzeng-Ayong',
                  'price': 80000,
                  'status': 'rented',
                  'owner': {
                    'first_name': 'Paul',
                    'last_name': 'Ndong',
                    'phone': '+24177998877',
                  },
                  'images': [],
                },
              ]),
          adminUnlocksProvider.overrideWith((ref) async => []),
          adminBannedPhonesProvider.overrideWith((ref) async => []),
        ],
        child: const MaterialApp(home: AdminDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Switch to Utilisateurs tab
    await tester.tap(find.widgetWithText(Tab, 'Utilisateurs'));
    await tester.pumpAndSettle();

    expect(find.text('Alice Mba'), findsOneWidget);
    expect(find.text('Brice Ondo'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '074112233');
    await tester.pumpAndSettle();

    expect(find.text('Alice Mba'), findsOneWidget);
    expect(find.text('Brice Ondo'), findsNothing);

    // Switch to Annonces tab
    await tester.tap(find.widgetWithText(Tab, 'Annonces'));
    await tester.pumpAndSettle();

    expect(find.text('Studio Moderne Akanda'), findsOneWidget);
    expect(find.text('Chambre Libreville'), findsOneWidget);
    // Cover image widget attempts to load resolved cover URL; second item shows placeholder
    final imgWidget = tester.widget<Image>(find.byType(Image));
    expect(
      (imgWidget.image as NetworkImage).url,
      'https://mendenelocation.de/api/storage/houses/cover_akanda.jpg',
    );
    expect(find.byIcon(Icons.home_work_outlined), findsNWidgets(2));

    // Filter by price 80000
    await tester.enterText(find.byType(TextField).first, '80000');
    await tester.pumpAndSettle();

    expect(find.text('Chambre Libreville'), findsOneWidget);
    expect(find.text('Studio Moderne Akanda'), findsNothing);
  });
}
