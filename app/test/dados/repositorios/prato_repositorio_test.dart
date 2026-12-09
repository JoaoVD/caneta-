import 'package:caneta_plus/dados/repositorios/prato_repositorio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('status da função vira um motivo que a tela sabe explicar', () {
    expect(motivoDoErro(429), MotivoErroPrato.limite);
    expect(
      motivoDoErro(429, {'erro': 'limite_diario'}),
      MotivoErroPrato.limiteDiario,
    );
    expect(motivoDoErro(401), MotivoErroPrato.semLogin);
    expect(motivoDoErro(403), MotivoErroPrato.cadastro);
    expect(
      motivoDoErro(403, {'erro': 'consentimento'}),
      MotivoErroPrato.consentimento,
    );
    expect(motivoDoErro(400), MotivoErroPrato.foto);
    expect(motivoDoErro(413), MotivoErroPrato.foto);
    expect(motivoDoErro(502), MotivoErroPrato.modelo);
    expect(motivoDoErro(500), MotivoErroPrato.modelo);
    expect(motivoDoErro(0), MotivoErroPrato.conexao);
  });

  test('tipo da foto pelo nome do arquivo', () {
    expect(tipoDaFoto('/tmp/prato.png', null), 'image/png');
    expect(tipoDaFoto('/tmp/prato.PNG', null), 'image/png');
    expect(tipoDaFoto('/tmp/prato.jpg', null), 'image/jpeg');
    expect(tipoDaFoto('/tmp/prato.heic', null), 'image/jpeg');
    expect(tipoDaFoto('/tmp/x', 'image/png'), 'image/png');
  });
}
