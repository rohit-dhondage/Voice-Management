import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadhna_tracker/features/registration/data/dio_registration_repository.dart';
import 'package:sadhna_tracker/features/registration/data/mock_registration_repository.dart';
import 'package:sadhna_tracker/features/registration/data/registration_dtos.dart';
import 'package:sadhna_tracker/features/registration/domain/registration_models.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      _handler(options);
}

void main() {
  test('POST /registrations/preachers works via Dio and mock repositories', () async {
    Map<String, dynamic>? capturedBody;
    final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
    dio.httpClientAdapter = _FakeAdapter((options) async {
      expect(options.method, 'POST');
      expect(options.path, '/registrations/preachers');
      capturedBody = options.data as Map<String, dynamic>;
      return ResponseBody.fromString(
        '{"success":true,"message":"Created","data":{"id":"pre-1","status":"PENDING","submittedAt":"2026-12-25T10:00:00Z"},"meta":null}',
        201,
        headers: const <String, List<String>>{
          Headers.contentTypeHeader: <String>['application/json'],
        },
      );
    });

    const dto = PreacherOnboardingRequestDto(
      verificationToken: 'ver-tok-1',
      fullName: 'HG Madhava Das',
      email: 'madhava@example.com',
      centreId: 'c-ggd',
    );

    final dioRepo = DioRegistrationRepository(dio);
    final dioRes = await dioRepo.submitPreacherOnboarding(dto);
    expect(dioRes, isA<RegistrationSuccess<RegistrationStatusRecord>>());
    expect(
      (dioRes as RegistrationSuccess<RegistrationStatusRecord>).value.status,
      RegistrationWorkflowStatus.pending,
    );
    expect(capturedBody, <String, dynamic>{
      'verificationToken': 'ver-tok-1',
      'fullName': 'HG Madhava Das',
      'email': 'madhava@example.com',
      'centreId': 'c-ggd',
    });

    final mockRepo = MockRegistrationRepository(simulatedDelay: Duration.zero);
    final mockRes = await mockRepo.submitPreacherOnboarding(dto);
    expect(mockRes, isA<RegistrationSuccess<RegistrationStatusRecord>>());
  });
}
