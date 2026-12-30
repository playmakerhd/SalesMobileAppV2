class MiscChargeType {
  final String code;
  final String label;
  final bool taxable;

  const MiscChargeType(this.code, this.label, this.taxable);

  static const all = <MiscChargeType>[
    MiscChargeType('HC', 'Handling Charges', true),
    MiscChargeType('NTF', 'Non-taxable freight', false),
    MiscChargeType('PACK', 'Custom Packing', true),
    MiscChargeType('TF', 'Taxable freight', true),
  ];
}
