class SessionUser {
  final String id;
  final String rut;
  final String firstName;
  final String lastName;
  final String fullName;
  final String birthdate;
  final String phone;
  final String email;
  final String address;
  final String comuna;
  final String vecinoId;
  final String status;
  final String validUntil;

  SessionUser({
    required this.id,
    required this.rut,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.birthdate,
    required this.phone,
    required this.email,
    required this.address,
    required this.comuna,
    required this.vecinoId,
    required this.status,
    required this.validUntil,
  });

  factory SessionUser.fromJson(Map<String, dynamic> json) {
    final fullNameFromServer = (json['fullName'] ?? json['nombre_completo'] ?? '').toString();
    final fallbackFirstName = fullNameFromServer.split(' ').where((s) => s.isNotEmpty).isNotEmpty
        ? fullNameFromServer.split(' ').where((s) => s.isNotEmpty).first
        : '';
    final fallbackLastName = fullNameFromServer.split(' ').where((s) => s.isNotEmpty).length > 1
        ? fullNameFromServer.split(' ').where((s) => s.isNotEmpty).skip(1).join(' ')
        : '';

    final firstName = (json['firstName'] ?? json['first_name'] ?? fallbackFirstName).toString();
    final lastName = (json['lastName'] ?? json['last_name'] ?? fallbackLastName).toString();
    final fullName = fullNameFromServer.isNotEmpty
        ? fullNameFromServer
        : '$firstName $lastName'.trim();

    return SessionUser(
      id: (json['id'] ?? '').toString(),
      rut: (json['rut'] ?? '').toString(),
      firstName: firstName,
      lastName: lastName,
      fullName: fullName,
      birthdate: (json['birthdate'] ?? json['fecha_nacimiento'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      comuna: (json['comuna'] ?? 'Padre Hurtado').toString(),
      vecinoId: (json['vecinoId'] ?? json['vecino_id'] ?? '').toString(),
      status: (json['status'] ?? json['estado_tarjeta'] ?? 'activo').toString(),
      validUntil: (json['validUntil'] ?? json['valid_until'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'rut': rut,
        'firstName': firstName,
        'lastName': lastName,
        'fullName': fullName,
        'birthdate': birthdate,
        'phone': phone,
        'email': email,
        'address': address,
        'comuna': comuna,
        'vecinoId': vecinoId,
        'status': status,
        'validUntil': validUntil,
      };
}
