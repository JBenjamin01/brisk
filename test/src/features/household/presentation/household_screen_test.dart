import 'package:brisk/src/core/firebase/firebase_providers.dart';
import 'package:brisk/src/core/ids.dart';
import 'package:brisk/src/core/share.dart';
import 'package:brisk/src/features/household/application/photo_providers.dart';
import 'package:brisk/src/features/household/application/session_controller.dart';
import 'package:brisk/src/features/household/data/household_providers.dart';
import 'package:brisk/src/features/household/data/in_memory_household_repository.dart';
import 'package:brisk/src/features/household/data/in_memory_photo_repository.dart';
import 'package:brisk/src/features/household/data/photo_picker.dart';
import 'package:brisk/src/features/household/domain/household.dart';
import 'package:brisk/src/features/household/presentation/household_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fake_photos.dart';
import '../../../../helpers/pump_app.dart';

final class _FixedIds implements IdGenerator {
  @override
  String next() => testSession.householdId!;
}

final class _FakeSharer implements TextSharer {
  String? text;
  String? subject;

  @override
  Future<void> share(String text, {String? subject}) async {
    this.text = text;
    this.subject = subject;
  }
}

void main() {
  late _FakeSharer sharer;

  setUp(() => sharer = _FakeSharer());

  late InMemoryHouseholdBackend backend;
  late InMemoryHouseholdRepository mine;
  late Household household;

  setUp(() async {
    backend = InMemoryHouseholdBackend();
    mine = InMemoryHouseholdRepository(
      uid: 'uid-me',
      backend: backend,
      ids: _FixedIds(),
    );
    household = await mine.create(name: 'Casa Norte', memberName: 'Ana');
    await InMemoryHouseholdRepository(
      uid: 'uid-luis',
      backend: backend,
    ).join(code: household.joinCode, memberName: 'Luis');
  });

  Future<ProviderContainer> pump(WidgetTester tester) async {
    await tester.pumpApp(
      const HouseholdScreen(),
      overrides: [
        currentUidProvider.overrideWith((ref) async => 'uid-me'),
        householdRepositoryProvider.overrideWithValue(mine),
        textSharerProvider.overrideWithValue(sharer),
      ],
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(HouseholdScreen)),
    );
  }

  String shownCode(WidgetTester tester) => tester
      .widget<SelectableText>(find.byKey(const Key('household.code')))
      .data!;

  testWidgets('shows the name, code and members', (tester) async {
    await pump(tester);

    expect(find.text('Casa Norte'), findsOneWidget);
    expect(shownCode(tester), contains('-'));
    expect(shownCode(tester).replaceAll('-', ''), household.joinCode);
    expect(find.text('2 miembros'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Luis'), findsOneWidget);
    expect(find.text('Tú'), findsOneWidget);
  });

  testWidgets('copies the code to the clipboard', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pump(tester);

    await tester.tap(find.text('Copiar'));
    await tester.pump();

    expect(copied, shownCode(tester));
    expect(find.text('Código copiado'), findsOneWidget);
  });

  testWidgets('rotating the code asks first and shows the new one', (
    tester,
  ) async {
    await pump(tester);
    final before = shownCode(tester);

    await tester.tap(find.text('Cambiar código'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cambiar código'));
    await tester.pumpAndSettle();

    expect(shownCode(tester), isNot(before));
    expect(find.textContaining('Nuevo código'), findsOneWidget);
  });

  testWidgets('renaming updates the member and the session', (tester) async {
    final container = await pump(tester);

    await tester.tap(find.byTooltip('Cambiar mi nombre'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('household.renameField')),
      ' Ana  María ',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Ana María'), findsOneWidget);
    expect(container.read(sessionProvider).value?.displayName, 'Ana María');
  });

  testWidgets('leaving asks first and clears the session', (tester) async {
    final container = await pump(tester);

    await tester.scrollUntilVisible(
      find.text('Salir de la casa'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salir de la casa'));
    await tester.pumpAndSettle();
    expect(find.text('¿Salir de Casa Norte?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Salir'));
    await tester.pumpAndSettle();

    expect(container.read(currentHouseholdIdProvider), isNull);
  });

  testWidgets('shares an invitation link with the code', (tester) async {
    await pump(tester);

    await tester.tap(find.byKey(const Key('household.share')));
    await tester.pump();

    final code = household.joinCode;
    expect(sharer.text, contains('https://brisk-7a0e7.web.app/join/$code'));
    expect(sharer.text, contains('Casa Norte'));
    expect(
      sharer.text,
      contains('${code.substring(0, 4)}-${code.substring(4)}'),
    );
    expect(sharer.subject, 'Invitación a Casa Norte en Brisk');
  });

  testWidgets('shows the invitation as a QR code', (tester) async {
    await pump(tester);

    await tester.tap(find.byKey(const Key('household.showQr')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('household.qr')), findsOneWidget);
    expect(find.textContaining('Unirme → escanear'), findsOneWidget);

    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('household.qr')), findsNothing);
  });

  group('photos', () {
    final jpeg = img.encodeJpg(img.Image(width: 4, height: 4));

    InMemoryPhotoRepository photos(ProviderContainer container) =>
        container.read(photoRepositoryProvider) as InMemoryPhotoRepository;

    FakePhotoPicker picker(ProviderContainer container) =>
        container.read(photoPickerProvider) as FakePhotoPicker;

    testWidgets('sets the household photo from the gallery', (tester) async {
      final container = await pump(tester);
      picker(container).result = jpeg;

      await tester.tap(find.byKey(const Key('household.photo')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Elegir de la galería'));
      await tester.pumpAndSettle();

      expect(picker(container).sources, [PhotoSource.gallery]);
      expect(photos(container).photos['household'], jpeg);
    });

    testWidgets('only your own member photo can be changed', (tester) async {
      final container = await pump(tester);
      picker(container).result = jpeg;

      await tester.ensureVisible(
        find.byKey(const Key('member.photo.uid-luis')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('member.photo.uid-luis')));
      await tester.pumpAndSettle();
      expect(find.text('Tomar una foto'), findsNothing);

      await tester.tap(find.byKey(const Key('member.photo.uid-me')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tomar una foto'));
      await tester.pumpAndSettle();

      expect(picker(container).sources, [PhotoSource.camera]);
      expect(photos(container).photos.keys, ['member_uid-me']);
    });

    testWidgets('removes a photo', (tester) async {
      final container = await pump(tester);
      await photos(container).setPhoto('household', jpeg);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('household.photo')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quitar foto'));
      await tester.pumpAndSettle();

      expect(photos(container).photos, isEmpty);
    });

    testWidgets('explains a denied camera', (tester) async {
      final container = await pump(tester);
      picker(container).error = const CameraDenied();

      await tester.tap(find.byKey(const Key('household.photo')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tomar una foto'));
      await tester.pumpAndSettle();

      expect(
        find.text('Brisk necesita la cámara para tomar la foto.'),
        findsOneWidget,
      );
    });
  });
}
