import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dominio/prato.dart';

/// Foto escolhida no aparelho, pronta para enviar (JPEG ou PNG, ≤ 1024 px).
class FotoEscolhida {
  const FotoEscolhida(this.bytes, this.tipo);

  final Uint8List bytes;
  final String tipo;
}

enum OrigemFoto { camera, galeria }

typedef EscolherFoto = Future<FotoEscolhida?> Function(OrigemFoto origem);

/// `image/png` só para PNG; o resto vai como JPEG (o seletor reencoda ao
/// reduzir a foto).
String tipoDaFoto(String caminho, String? mime) {
  if (mime == 'image/png' || caminho.toLowerCase().endsWith('.png')) {
    return 'image/png';
  }
  return 'image/jpeg';
}

Future<FotoEscolhida?> escolherFotoDoAparelho(OrigemFoto origem) async {
  final arquivo = await ImagePicker().pickImage(
    source: origem == OrigemFoto.camera
        ? ImageSource.camera
        : ImageSource.gallery,
    maxWidth: 1024,
    maxHeight: 1024,
    imageQuality: 80,
  );
  if (arquivo == null) return null;
  return FotoEscolhida(
    await arquivo.readAsBytes(),
    tipoDaFoto(arquivo.path, arquivo.mimeType),
  );
}

final escolherFotoProvider = Provider<EscolherFoto>(
  (ref) => escolherFotoDoAparelho,
);

enum MotivoErroPrato {
  limite,
  semLogin,
  cadastro,
  consentimento,
  foto,
  modelo,
  conexao,
}

class ErroPrato implements Exception {
  const ErroPrato(this.motivo);

  final MotivoErroPrato motivo;

  @override
  String toString() => 'ErroPrato(${motivo.name})';
}

MotivoErroPrato motivoDoErro(int status, [Object? detalhes]) =>
    switch (status) {
      0 => MotivoErroPrato.conexao,
      429 => MotivoErroPrato.limite,
      401 => MotivoErroPrato.semLogin,
      403 when detalhes is Map && detalhes['erro'] == 'consentimento' =>
        MotivoErroPrato.consentimento,
      403 => MotivoErroPrato.cadastro,
      400 || 413 => MotivoErroPrato.foto,
      _ => MotivoErroPrato.modelo,
    };

/// Envia a foto à função `analisar-prato`. Lança [ErroPrato].
typedef AnalisarPrato = Future<AnalisePrato> Function(FotoEscolhida foto);

final analisarPratoProvider = Provider<AnalisarPrato?>((ref) => null);

AnalisarPrato analisarPratoSupabase(SupabaseClient cliente) => (foto) async {
  try {
    final resposta = await cliente.functions.invoke(
      'analisar-prato',
      body: {'imagem': base64Encode(foto.bytes), 'tipo': foto.tipo},
    );
    return AnalisePrato.fromJson(
      Map<String, dynamic>.from(resposta.data as Map),
    );
  } on FunctionException catch (e) {
    throw ErroPrato(motivoDoErro(e.status, e.details));
  } on ErroPrato {
    rethrow;
  } catch (_) {
    throw const ErroPrato(MotivoErroPrato.modelo);
  }
};

/// Versão do texto de consentimento para enviar a foto à análise.
const versaoConsentimentoFoto = 'foto-2026-12-09';

/// Registra o consentimento `analise_foto`.
typedef AceitarEnvioDaFoto = Future<void> Function();

final aceitarEnvioDaFotoProvider = Provider<AceitarEnvioDaFoto?>((ref) => null);

AceitarEnvioDaFoto aceitarEnvioDaFotoSupabase(SupabaseClient cliente) =>
    () async {
      await cliente.rpc(
        'registrar_consentimento',
        params: {
          'p_finalidade': 'analise_foto',
          'p_versao': versaoConsentimentoFoto,
        },
      );
    };
