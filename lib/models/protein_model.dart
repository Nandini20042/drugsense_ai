class ProteinModel {
  final String id;
  final String name;
  final String uniprotId;
  final String geneName;
  final String organism;
  final String fastaSequence;
  final double molecularWeight;
  final String description;

  ProteinModel({
    required this.id,
    required this.name,
    required this.uniprotId,
    required this.geneName,
    required this.organism,
    required this.fastaSequence,
    required this.molecularWeight,
    required this.description,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'uniprotId': uniprotId,
      'geneName': geneName,
      'organism': organism,
      'fastaSequence': fastaSequence,
      'molecularWeight': molecularWeight,
      'description': description,
    };
  }

  factory ProteinModel.fromMap(Map<dynamic, dynamic> map) {
    return ProteinModel(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      uniprotId: map['uniprotId'] as String? ?? '',
      geneName: map['geneName'] as String? ?? '',
      organism: map['organism'] as String? ?? '',
      fastaSequence: map['fastaSequence'] as String? ?? '',
      molecularWeight: (map['molecularWeight'] as num? ?? 0.0).toDouble(),
      description: map['description'] as String? ?? '',
    );
  }
}
