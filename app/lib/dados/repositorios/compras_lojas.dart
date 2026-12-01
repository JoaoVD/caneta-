import 'dart:io';

import 'package:purchases_flutter/purchases_flutter.dart';

const _ios = String.fromEnvironment('REVENUECAT_IOS_KEY');
const _android = String.fromEnvironment('REVENUECAT_ANDROID_KEY');

class ComprasLojas {
  static bool get mobile => Platform.isIOS || Platform.isAndroid;

  String get _chave => Platform.isIOS
      ? _ios
      : Platform.isAndroid
      ? _android
      : '';

  bool get disponivel => _chave.isNotEmpty;
  bool _configurado = false;

  Future<void> _identificar(String usuario) async {
    if (!_configurado) {
      await Purchases.configure(
        PurchasesConfiguration(_chave)..appUserID = usuario,
      );
      _configurado = true;
    } else if (await Purchases.appUserID != usuario) {
      await Purchases.logIn(usuario);
    }
  }

  Future<Map<String, Package>> pacotes(String usuario) async {
    await _identificar(usuario);
    final oferta = (await Purchases.getOfferings()).current;
    if (oferta == null) return {};
    return {
      if (oferta.monthly case final mensal?) 'mensal': mensal,
      if (oferta.threeMonth case final trimestral?) 'trimestral': trimestral,
      if (oferta.annual case final anual?) 'anual': anual,
    };
  }

  Future<void> comprar(String usuario, Package pacote) async {
    await _identificar(usuario);
    await Purchases.purchase(PurchaseParams.package(pacote));
  }

  Future<void> restaurar(String usuario) async {
    await _identificar(usuario);
    await Purchases.restorePurchases();
  }

  static Uri get gerenciamento => Platform.isIOS
      ? Uri.https('apps.apple.com', '/account/subscriptions')
      : Uri.https('play.google.com', '/store/account/subscriptions');
}
