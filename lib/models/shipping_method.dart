import 'package:flutter/material.dart';

enum ShippingMethod {
  localPickup('Local Pickup', 'Local pickup', Icons.storefront_outlined),
  doorDelivery('Door Delivery', 'Door delivery', Icons.local_shipping_outlined);

  const ShippingMethod(this.id, this.label, this.icon);
  final String id;
  final String label;
  final IconData icon;

  bool get delivers => this == ShippingMethod.doorDelivery;

  static ShippingMethod? fromId(String? id) =>
      ShippingMethod.values.where((m) => m.id.toLowerCase() == id?.toLowerCase()).firstOrNull;
}
