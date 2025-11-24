// lib/utils/institution_utils.dart

String detectInstitution(String email) {
  final parts = email.split('@');
  if (parts.length != 2) return 'OTRA';

  final domain = parts[1].toLowerCase();

  // UNAM
  if (domain == 'unam.mx' ||
      domain.endsWith('.unam.mx') ||
      domain.contains('comunidad.unam.mx')) {
    return 'UNAM';
  }

  // IPN
  if (domain == 'ipn.mx' ||
      domain.endsWith('.ipn.mx') ||
      domain == 'alumno.ipn.mx') {
    return 'IPN';
  }

  // UAM (tus ejemplos)
  if (domain.contains('azc.uam.mx') ||
      domain.contains('uam.mx') ||
      domain.contains('uam.es')) {
    return 'UAM';
  }

  return 'OTRA';
}

bool isInstitutionalEmail(String email) {
  final inst = detectInstitution(email);
  return inst == 'UNAM' || inst == 'IPN' || inst == 'UAM';
}
