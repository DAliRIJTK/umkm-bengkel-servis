import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umkm_app/data/workshop_store.dart';
import 'package:umkm_app/main.dart';
import 'package:umkm_app/state/workshop_controller.dart';

void main() {
  Future<WorkshopController> buildReadyController() async {
    final controller = WorkshopController(
      store: InMemoryWorkshopStore(),
      clock: () => DateTime(2026, 11, 26, 10, 0),
    );
    await controller.init();
    return controller;
  }

  testWidgets(
    'renders queue safely on 375px phone with 1.3x text scale and searches plates',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = await buildReadyController();
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(375, 812),
            textScaler: TextScaler.linear(1.3),
          ),
          child: BengkelKuApp(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bengkel Mandiri Motor'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('B 4821 KLM'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('B 4821 KLM'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('D 6190 VXZ'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('D 6190 VXZ'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('queue_search_field')),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.byKey(const Key('queue_search_field')),
        '6190',
      );
      await tester.pumpAndSettle();
      expect(find.text('D 6190 VXZ'), findsOneWidget);
      expect(find.text('B 4821 KLM'), findsNothing);

      await tester.tap(find.byKey(const Key('queue_search_clear')));
      await tester.pumpAndSettle();
      expect(find.text('B 4821 KLM'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'creates new work order via FAB and displays inline error for dirty plate',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = await buildReadyController();
      await tester.pumpWidget(BengkelKuApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('fab_new_order')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('new_order_plate')), '123');
      await tester.enterText(
        find.byKey(const Key('new_order_model')),
        'Honda PCX 160',
      );
      await tester.enterText(
        find.byKey(const Key('new_order_customer')),
        'Pak Anton',
      );
      await tester.enterText(
        find.byKey(const Key('new_order_phone')),
        '081233344455',
      );
      await tester.enterText(
        find.byKey(const Key('new_order_odometer')),
        '14200',
      );
      await tester.enterText(
        find.byKey(const Key('new_order_complaint')),
        'Cek kampas ganda dan oli gardan',
      );

      final submitFinder = find.byKey(const Key('new_order_submit'));
      await tester.ensureVisible(submitFinder);
      await tester.tap(submitFinder);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Format plat nomor tidak valid'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('new_order_plate')),
        'B 7788 KMP',
      );
      await tester.ensureVisible(submitFinder);
      await tester.tap(submitFinder);
      await tester.pumpAndSettle();

      expect(find.text('B 7788 KMP'), findsOneWidget);
      expect(find.text('SRV-006'), findsOneWidget);
    },
  );

  testWidgets(
    'enforces payment gate in order detail, unlocks Diambil after settlement, and copies WA receipt',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      String? copiedClipboard;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            copiedClipboard = (methodCall.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      final controller = await buildReadyController();
      await tester.pumpWidget(BengkelKuApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.text('B 4821 KLM'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Lunasi sisa Rp 97.000'), findsOneWidget);

      final payBtn = find.text('Bayar Sisa / DP');
      await tester.ensureVisible(payBtn);
      await tester.tap(payBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Bayar'));
      await tester.pumpAndSettle();

      final pickupBtn = find.widgetWithText(FilledButton, 'Diambil');
      await tester.ensureVisible(pickupBtn);
      await tester.tap(pickupBtn);
      await tester.pumpAndSettle();

      final copyBtn = find.text('Salin Nota WA');
      await tester.ensureVisible(copyBtn);
      await tester.tap(copyBtn);
      await tester.pumpAndSettle();

      expect(copiedClipboard, isNotNull);
      expect(copiedClipboard, contains('B 4821 KLM'));
      expect(copiedClipboard, contains('LUNAS'));
    },
  );

  testWidgets(
    'protects Kas & Admin with PIN gate, supports dark mode, and adapts to tablet NavigationRail',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = await buildReadyController();
      await tester.pumpWidget(BengkelKuApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);

      // Verify 48x48dp minimum touch targets on primary interactive controls
      expect(
        tester.getSize(find.byKey(const Key('fab_new_order'))).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(find.byKey(const Key('theme_toggle_btn'))).width,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(find.byKey(const Key('theme_toggle_btn'))).height,
        greaterThanOrEqualTo(48),
      );

      await tester.tap(find.byKey(const Key('theme_toggle_btn')));
      await tester.pumpAndSettle();
      expect(controller.themeMode, ThemeMode.dark);

      await tester.tap(find.text('Kas & Admin'));
      await tester.pumpAndSettle();

      expect(find.text('Mode Admin Terkunci'), findsOneWidget);

      await tester.tap(find.byKey(const Key('cash_recap_unlock_btn')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('admin_pin_input')),
        '000000',
      );
      await tester.tap(find.byKey(const Key('admin_pin_submit')));
      await tester.pumpAndSettle();
      expect(find.textContaining('PIN tidak sesuai'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('admin_pin_input')),
        '123456',
      );
      await tester.tap(find.byKey(const Key('admin_pin_submit')));
      await tester.pumpAndSettle();

      expect(find.text('Omzet Masuk Aktif'), findsOneWidget);
      expect(find.text('Rp 123.000'), findsOneWidget);

      // Navigate to Sparepart tab and test low-stock filter + Restock dialog
      await tester.tap(find.text('Sparepart'));
      await tester.pumpAndSettle();
      expect(find.textContaining('sparepart stok menipis'), findsOneWidget);

      await tester.tap(find.text('Menipis'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('restock_PART-OLY-YML')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan Stok'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Semua'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('AMAN 9/5'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('AMAN 9/5'), findsOneWidget);

      // Navigate to Setelan tab and verify theme & PIN settings render cleanly
      await tester.tap(find.text('Setelan'));
      await tester.pumpAndSettle();
      expect(find.text('Keamanan & PIN Admin'), findsOneWidget);
      expect(find.byKey(const Key('settings_change_pin_btn')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'renders Sparepart & Setelan without overflow on 375px phone with 1.3x text scale',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = await buildReadyController();
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(375, 812),
            textScaler: TextScaler.linear(1.3),
          ),
          child: BengkelKuApp(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sparepart'));
      await tester.pumpAndSettle();
      expect(find.text('Mode Admin Terkunci'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Setelan'));
      await tester.pumpAndSettle();
      expect(find.text('Profil Bengkel'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Keamanan & PIN Admin'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Keamanan & PIN Admin'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
