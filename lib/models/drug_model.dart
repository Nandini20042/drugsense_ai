class DrugModel {
  final String id;
  final String name;
  final String smiles;
  final String formula;
  final double molecularWeight;
  final double clogP;
  final int hBondDonors;
  final int hBondAcceptors;
  final String description;

  DrugModel({
    required this.id,
    required this.name,
    required this.smiles,
    required this.formula,
    required this.molecularWeight,
    required this.clogP,
    required this.hBondDonors,
    required this.hBondAcceptors,
    required this.description,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'smiles': smiles,
      'formula': formula,
      'molecularWeight': molecularWeight,
      'clogP': clogP,
      'hBondDonors': hBondDonors,
      'hBondAcceptors': hBondAcceptors,
      'description': description,
    };
  }

  factory DrugModel.fromMap(Map<dynamic, dynamic> map) {
    return DrugModel(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      smiles: map['smiles'] as String? ?? '',
      formula: map['formula'] as String? ?? '',
      molecularWeight: (map['molecularWeight'] as num? ?? 0.0).toDouble(),
      clogP: (map['clogP'] as num? ?? 0.0).toDouble(),
      hBondDonors: (map['hBondDonors'] as num? ?? 0).toInt(),
      hBondAcceptors: (map['hBondAcceptors'] as num? ?? 0).toInt(),
      description: map['description'] as String? ?? '',
    );
  }
}
