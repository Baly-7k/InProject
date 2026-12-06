
class DniData {
  final String numeroDni;
  final String nombres;
  final String apellidoPaterno;
  final String apellidoMaterno;
  final DateTime? fechaNacimiento;
  final String? fechaEmision;
  final String? fechaCaducidad;

  DniData({
    required this.numeroDni,
    required this.nombres,
    required this.apellidoPaterno,
    required this.apellidoMaterno,
    this.fechaNacimiento,
    this.fechaEmision,
    this.fechaCaducidad,
  });

  // DNI peruano: exactamente 8 dígitos.
  bool get numeroDniValido {
    return RegExp(r'^\d{8}$').hasMatch(numeroDni.trim());
  }

  bool get isValid {
    return numeroDniValido &&
        nombres.trim().isNotEmpty &&
        apellidoPaterno.trim().isNotEmpty;
  }

  Map<String, dynamic> toMap() {
    return {
      'numeroDni': numeroDni.trim(),
      'nombres': nombres.trim(),
      'apellidoPaterno': apellidoPaterno.trim(),
      'apellidoMaterno': apellidoMaterno.trim(),
      'fechaNacimiento': fechaNacimiento?.toIso8601String(),
      'fechaEmision': fechaEmision,
      'fechaCaducidad': fechaCaducidad,
    };
  }

  factory DniData.fromMap(Map<String, dynamic> map) {
    return DniData(
      numeroDni: map['numeroDni']?.toString() ?? '',
      nombres: map['nombres']?.toString() ?? '',
      apellidoPaterno: map['apellidoPaterno']?.toString() ?? '',
      apellidoMaterno: map['apellidoMaterno']?.toString() ?? '',
      fechaNacimiento: map['fechaNacimiento'] != null
          ? DateTime.tryParse(map['fechaNacimiento'].toString())
          : null,
      fechaEmision: map['fechaEmision']?.toString(),
      fechaCaducidad: map['fechaCaducidad']?.toString(),
    );
  }
}
