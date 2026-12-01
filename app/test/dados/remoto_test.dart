import 'dart:async';
import 'dart:io';

import 'package:caneta_plus/dados/sync/remoto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('classificarErro', () {
    test('SocketException e timeout viram ErroRede', () {
      expect(classificarErro(const SocketException('x')), isA<ErroRede>());
      expect(classificarErro(TimeoutException('x')), isA<ErroRede>());
    });

    test('Postgrest 23xxx e 42501 viram ErroPermanente', () {
      for (final codigo in ['23514', '23505', '42501']) {
        final e = classificarErro(
          PostgrestException(message: 'm', code: codigo),
        );
        expect(e, isA<ErroPermanente>(), reason: codigo);
        expect((e as ErroPermanente).codigo, codigo);
      }
    });

    test('Postgrest de outro código e erros desconhecidos viram ErroRede', () {
      expect(
        classificarErro(PostgrestException(message: 'm', code: '57014')),
        isA<ErroRede>(),
      );
      expect(classificarErro(StateError('x')), isA<ErroRede>());
    });

    test('ErroRede e ErroPermanente passam sem mudança', () {
      const e = ErroRede('a');
      expect(identical(classificarErro(e), e), isTrue);
    });
  });
}
