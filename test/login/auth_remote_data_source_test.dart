import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:krishi_sech/features/login/data/datasources/auth_remote_data_source.dart';
import 'package:krishi_sech/features/login/domain/repositories/auth_repository.dart';

void main() {
  test(
    'auth request converts an HTTP timeout to retryable AuthFailure',
    () async {
      final pending = Completer<http.Response>();
      final dataSource = AuthRemoteDataSource(
        baseUrl: 'http://127.0.0.1:3000',
        client: MockClient((_) => pending.future),
        requestTimeout: const Duration(milliseconds: 10),
      );

      await expectLater(
        dataSource.verifyOtp('+919999999999', '123456'),
        throwsA(
          isA<AuthFailure>().having(
            (failure) => failure.type,
            'type',
            AuthFailureType.timeout,
          ),
        ),
      );
    },
  );
}
