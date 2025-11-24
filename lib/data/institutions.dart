// lib/data/institutions.dart

class SchoolInfo {
  final String name;
  final String logoAsset;

  const SchoolInfo({
    required this.name,
    required this.logoAsset,
  });
}

const Map<String, List<SchoolInfo>> schoolsByInstitution = {
  'IPN': [
    // Ciencias físico-matemáticas y computación
    SchoolInfo(
      name: 'ESFM',
      logoAsset: 'assets/logos/ipn/esfm.png',
    ),
    SchoolInfo(
      name: 'ESCOM',
      logoAsset: 'assets/logos/ipn/escom.png',
    ),

    // ESIA 
    SchoolInfo(
      name: 'ESIA Zacatenco',
      logoAsset: 'assets/logos/ipn/esia.png',
    ),
    SchoolInfo(
      name: 'ESIA Tecamachalco',
      logoAsset: 'assets/logos/ipn/esia.png',
    ),
    SchoolInfo(
      name: 'ESIA Ticomán',
      logoAsset: 'assets/logos/ipn/esia.png',
    ),

    // ESIME 
    SchoolInfo(
      name: 'ESIME Azcapotzalco',
      logoAsset: 'assets/logos/ipn/esime.png',
    ),
    SchoolInfo(
      name: 'ESIME Culhuacán',
      logoAsset: 'assets/logos/ipn/esime.png',
    ),
    SchoolInfo(
      name: 'ESIME Ticomán',
      logoAsset: 'assets/logos/ipn/esime.png',
    ),
    SchoolInfo(
      name: 'ESIME Zacatenco',
      logoAsset: 'assets/logos/ipn/esime.png',
    ),

    // Otras escuelas
    SchoolInfo(
      name: 'ESIQIE',
      logoAsset: 'assets/logos/ipn/esiqie.png',
    ),
    SchoolInfo(
      name: 'ESIT',
      logoAsset: 'assets/logos/ipn/esit.png',
    ),
    SchoolInfo(
      name: 'ESCA Santo Tomás',
      logoAsset: 'assets/logos/ipn/esca.png',
    ),
    SchoolInfo(
      name: 'ESCA Tepepan',
      logoAsset: 'assets/logos/ipn/esca_tepepan.png',
    ),
    SchoolInfo(
      name: 'ESE',
      logoAsset: 'assets/logos/ipn/ese.png',
    ),
    SchoolInfo(
      name: 'EST',
      logoAsset: 'assets/logos/ipn/est.png',
    ),

    // Ciencias médico-biológicas
    SchoolInfo(
      name: 'ENCB', // Aqui esta mi ex :D
      logoAsset: 'assets/logos/ipn/encb.png',
    ),
    SchoolInfo(
      name: 'ENMH',
      logoAsset: 'assets/logos/ipn/enmh.png',
    ),
    SchoolInfo(
      name: 'ESEO',
      logoAsset: 'assets/logos/ipn/eseo.png',
    ),
    SchoolInfo(
      name: 'ESM',
      logoAsset: 'assets/logos/ipn/esm.png',
    ),
    SchoolInfo(
      name: 'UPIBI',
      logoAsset: 'assets/logos/ipn/upibi.png',
    ),
    SchoolInfo(
      name: 'UPIICSA',
      logoAsset: 'assets/logos/ipn/upiicsa.png',
    ),
    SchoolInfo(
      name: 'UPIITA',
      logoAsset: 'assets/logos/ipn/upiita.png',
    ),

    // CICS 
    SchoolInfo(
      name: 'CICS Milpa Alta',
      logoAsset: 'assets/logos/ipn/cics.png',
    ),
    SchoolInfo(
      name: 'CICS Santo Tomás',
      logoAsset: 'assets/logos/ipn/cics.png',
    ),
  ],

    'UNAM': [
    // 🔹 Facultades
    SchoolInfo(
      name: 'Facultad de Arquitectura',
      logoAsset: 'assets/logos/unam/fac_arquitectura.png',
    ),
    SchoolInfo(
      name: 'Facultad de Artes y Diseño',
      logoAsset: 'assets/logos/unam/fac_artes_diseno.png',
    ),
    SchoolInfo(
      name: 'Facultad de Ciencias',
      logoAsset: 'assets/logos/unam/fac_ciencias.png',
    ),
    SchoolInfo(
      name: 'Facultad de Ciencias Políticas y Sociales',
      logoAsset: 'assets/logos/unam/fac_ciencias_politicas.png',
    ),
    SchoolInfo(
      name: 'Facultad de Contaduría y Administración',
      logoAsset: 'assets/logos/unam/fac_contaduria.png',
    ),
    SchoolInfo(
      name: 'Facultad de Derecho',
      logoAsset: 'assets/logos/unam/fac_derecho.png',
    ),
    SchoolInfo(
      name: 'Facultad de Economía',
      logoAsset: 'assets/logos/unam/fac_economia.png',
    ),
    SchoolInfo(
      name: 'Facultad de Filosofía y Letras',
      logoAsset: 'assets/logos/unam/fac_filosofia.png',
    ),
    SchoolInfo(
      name: 'Facultad de Ingeniería',
      logoAsset: 'assets/logos/unam/fac_ingenieria.png',
    ),
    SchoolInfo(
      name: 'Facultad de Medicina',
      logoAsset: 'assets/logos/unam/fac_medicina.png',
    ),
    SchoolInfo(
      name: 'Facultad de Medicina Veterinaria y Zootecnia',
      logoAsset: 'assets/logos/unam/fac_mvz.png',
    ),
    SchoolInfo(
      name: 'Facultad de Música',
      logoAsset: 'assets/logos/unam/fac_musica.png',
    ),
    SchoolInfo(
      name: 'Facultad de Odontología',
      logoAsset: 'assets/logos/unam/fac_odontologia.png',
    ),
    SchoolInfo(
      name: 'Facultad de Psicología',
      logoAsset: 'assets/logos/unam/fac_psicologia.png',
    ),
    SchoolInfo(
      name: 'Facultad de Química',
      logoAsset: 'assets/logos/unam/fac_quimica.png',
    ),

    // 🔹 Facultades de Estudios Superiores (FES)
    SchoolInfo(
      name: 'FES Acatlán',
      logoAsset: 'assets/logos/unam/fes.png',
    ),
    SchoolInfo(
      name: 'FES Aragón',
      logoAsset: 'assets/logos/unam/fes.png',
    ),
    SchoolInfo(
      name: 'FES Cuautitlán',
      logoAsset: 'assets/logos/unam/fes.png',
    ),
    SchoolInfo(
      name: 'FES Iztacala',
      logoAsset: 'assets/logos/unam/fes.png',
    ),
    SchoolInfo(
      name: 'FES Zaragoza',
      logoAsset: 'assets/logos/unam/fes.png',
    ),
  ],

  'UAM': [
    SchoolInfo(
      name: 'UAM Azcapotzalco',
      logoAsset: 'assets/logos/uam/uam.png',
    ),
    SchoolInfo(
      name: 'UAM Cuajimalpa',
      logoAsset: 'assets/logos/uam/uam.png',
    ),
    SchoolInfo(
      name: 'UAM Iztapalapa',
      logoAsset: 'assets/logos/uam/uam.png',
    ),
    SchoolInfo(
      name: 'UAM Lerma',
      logoAsset: 'assets/logos/uam/uam.png',
    ),
    SchoolInfo(
      name: 'UAM Xochimilco',
      logoAsset: 'assets/logos/uam/uam.png',
    ),
  ],
};
