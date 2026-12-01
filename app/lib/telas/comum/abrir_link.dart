import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Abre um link fora do app (ex.: `tel:192`). Devolve false se não abriu.
typedef AbrirLink = Future<bool> Function(Uri uri);

/// Testes trocam por um falso.
final abrirLinkProvider = Provider<AbrirLink>((ref) => launchUrl);
