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

    test('Postgrest 22xxx, 23xxx, 42xxx e PGRST2xx viram ErroPermanente', () {
      for (final codigo in [
        '22P02',
        '22003',
        '23514',
        '23505',
        '42501',
        '42703',
        'PGRST204',
      ]) {
        final e = classificarErro(
          PostgrestException(message: 'm', code: codigo),
        );
        expect(e, isA<ErroPermanente>(), reason: codigo);
        expect((e as ErroPermanente).codigo, codigo);
      }
    });

    test(
      'Postgrest com status HTTP 4xx numérico é permanente, menos 401/408/429',
      () {
        for (final codigo in ['400', '403', '404', '409', '422']) {
          expect(
            classificarErro(PostgrestException(message: 'm', code: codigo)),
            isA<ErroPermanente>(),
            reason: codigo,
          );
        }
        for (final codigo in [
          '401',
          '408',
          '429',
          '500',
          '503',
          '4xx',
          '4000',
        ]) {
          expect(
            classificarErro(PostgrestException(message: 'm', code: codigo)),
            isA<ErroRede>(),
            reason: codigo,
          );
        }
      },
    );

    test('auth, 5xx e erros desconhecidos viram ErroRede', () {
      for (final codigo in ['57014', '53300', 'PGRST301', 'PGRST000']) {
        expect(
          classificarErro(PostgrestException(message: 'm', code: codigo)),
          isA<ErroRede>(),
          reason: codigo,
        );
      }
      expect(classificarErro(StateError('x')), isA<ErroRede>());
    });

    test('P0001 (raise sem código num gatilho) é permanente: não trava a '
        'fila', () {
      final e = classificarErro(
        PostgrestException(
          message: 'sinal de alarme desconhecido',
          code: 'P0001',
        ),
      );
      expect(e, isA<ErroPermanente>());
      expect((e as ErroPermanente).codigo, 'P0001');
    });

    test('ErroRede e ErroPermanente passam sem mudança', () {
      const e = ErroRede('a');
      expect(identical(classificarErro(e), e), isTrue);
    });
  });
}
