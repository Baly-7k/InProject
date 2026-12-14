import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/client/project_draft_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Lee el formato anterior y escribe los campos acordados', () {
    final legacy = ProjectRequestDetails.fromJson({
      'specialty': 'Pintor',
      'coverage': 'departmental',
      'requestType': 'onlineQuote',
      'providerType': 'independent',
    });
    expect(legacy.specialties, ['Pintor']);
    expect(legacy.hasLocation, isFalse);

    const details = ProjectRequestDetails(
      specialties: ['Pintor', 'Mayoliquero'],
      coverage: ProjectCoverage.departmental,
      requestType: ProjectRequestType.onlineQuote,
      providerType: ProjectProviderType.independent,
      department: 'Arequipa',
      province: 'Arequipa',
      district: 'Paucarpata',
    );
    expect(details.toJson(), {
      'specialties': ['Pintor', 'Mayoliquero'],
      'coverageScope': 'departamental',
      'serviceMode': 'cotizacion_online',
      'providerTypeTarget': 'independientes',
      'department': 'Arequipa',
      'province': 'Arequipa',
      'district': 'Paucarpata',
    });
    expect(
      ProjectRequestDetails.fromJson(details.toJson()).hasLocation,
      isTrue,
    );
  });

  Future<ProjectDraft> save(
    ProjectDraftStore store, {
    String? id,
    String title = 'Rejas para cochera',
  }) => store.save(
    id: id,
    title: title,
    category: 'Soldadura y estructuras',
    description: 'Necesito instalar rejas metálicas en mi cochera.',
    location: 'Paucarpata, Arequipa',
    budget: '480,50',
  );

  test('El borrador persiste al reabrir y se edita sin duplicarlo', () async {
    final store = await ProjectDraftStore.open('cliente-1');
    final draft = await save(store);
    expect(draft.budget, 480.5);
    await save(store, id: draft.id, title: 'Rejas para la entrada');
    store.dispose();
    final reopened = await ProjectDraftStore.open('cliente-1');
    expect(reopened.drafts, hasLength(1));
    expect(reopened.drafts.single.title, 'Rejas para la entrada');
    expect(reopened.drafts.single.createdAt, draft.createdAt);
    reopened.dispose();
  });

  test('La revisión se conserva y editar obliga a revisar otra vez', () async {
    final store = await ProjectDraftStore.open('cliente-1');
    final draft = await save(store);
    await store.markReady(draft.id, expectedUpdatedAt: draft.updatedAt);
    expect(store.drafts.single.isReady, isTrue);
    final reopened = await ProjectDraftStore.open('cliente-1');
    expect(reopened.drafts.single.statusLabel, 'Listo para publicar');
    await save(reopened, id: draft.id, title: 'Proyecto con cambios');
    expect(reopened.drafts.single.isReady, isFalse);
    final afterEdit = await ProjectDraftStore.open('cliente-1');
    expect(afterEdit.drafts.single.isReady, isFalse);
    store.dispose();
    reopened.dispose();
    afterEdit.dispose();
  });

  test(
    'Una revisión antigua o un proyecto inexistente no pueden confirmarse',
    () async {
      final store = await ProjectDraftStore.open('cliente-1');
      final draft = await save(store);
      await save(store, id: draft.id, title: 'Datos actualizados');
      await expectLater(
        store.markReady(draft.id, expectedUpdatedAt: draft.updatedAt),
        throwsStateError,
      );
      await expectLater(
        store.markReady('inexistente', expectedUpdatedAt: draft.updatedAt),
        throwsStateError,
      );
      expect(store.drafts.single.isReady, isFalse);
      store.dispose();
    },
  );

  test(
    'Los borradores de la primera versión se cargan sin perder información',
    () async {
      final original = await ProjectDraftStore.open('cliente-1');
      final draft = await save(original);
      final legacy = draft.toJson()..remove('readyAt');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'inproject.client.drafts.v1.cliente-1',
        jsonEncode([legacy]),
      );
      final reopened = await ProjectDraftStore.open('cliente-1');
      expect(reopened.drafts.single.id, draft.id);
      expect(reopened.drafts.single.title, draft.title);
      expect(reopened.drafts.single.isReady, isFalse);
      original.dispose();
      reopened.dispose();
    },
  );

  test('Cada cuenta y la vista previa tienen borradores separados', () async {
    final first = await ProjectDraftStore.open('cliente-1');
    await save(first);
    final second = await ProjectDraftStore.open('cliente-2');
    final preview = await ProjectDraftStore.open('__preview_cliente__');
    expect(second.drafts, isEmpty);
    expect(preview.drafts, isEmpty);
    first.dispose();
    second.dispose();
    preview.dispose();
  });

  test('Rechaza entradas inválidas sin guardar un borrador parcial', () async {
    final store = await ProjectDraftStore.open('cliente-1');
    await expectLater(save(store, title: '  '), throwsArgumentError);
    await expectLater(
      store.save(
        title: 'Proyecto nuevo',
        category: 'No existe',
        description: 'Descripción del trabajo requerido',
        location: 'Arequipa',
      ),
      throwsArgumentError,
    );
    for (final value in ['-1', 'NaN', '0', '12.345', '1,000.00']) {
      expect(validateBudget(value), isNotNull);
    }
    expect(validateBudget(''), isNull);
    expect(store.drafts, isEmpty);
    store.dispose();
  });

  test('Datos dañados provocan error de carga y no se reemplazan', () async {
    SharedPreferences.setMockInitialValues({
      'inproject.client.drafts.v1.cliente-1': '{dañado',
    });
    await expectLater(
      ProjectDraftStore.open('cliente-1'),
      throwsFormatException,
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('inproject.client.drafts.v1.cliente-1'), '{dañado');
  });

  test('No se puede editar un identificador ajeno o inexistente', () async {
    final store = await ProjectDraftStore.open('cliente-1');
    await expectLater(save(store, id: 'ajeno'), throwsStateError);
    final prefs = await SharedPreferences.getInstance();
    expect(
      jsonDecode(
        prefs.getString('inproject.client.drafts.v1.cliente-1') ?? '[]',
      ),
      isEmpty,
    );
    store.dispose();
  });
}
