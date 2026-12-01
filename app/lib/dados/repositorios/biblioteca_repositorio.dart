import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'conta_repositorio.dart';

typedef Artigo = ({String titulo, String corpo});
typedef LerArtigos = Future<List<Artigo>> Function();

LerArtigos lerArtigosSupabase(SupabaseClient cliente) => () async {
  final linhas = await cliente
      .from('artigos')
      .select('titulo, corpo')
      .order('titulo');
  return [
    for (final linha in linhas)
      (titulo: linha['titulo'] as String, corpo: linha['corpo'] as String),
  ];
};

final lerArtigosProvider = Provider<LerArtigos?>((ref) => null);

final artigosProvider = FutureProvider.autoDispose<List<Artigo>>((ref) async {
  final id = ref.watch(pacienteIdAtualProvider);
  final ler = ref.watch(lerArtigosProvider);
  if (id == null || ler == null) return [];
  return ler();
});
