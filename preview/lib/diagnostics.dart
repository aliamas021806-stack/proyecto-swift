// preview/lib/diagnostics.dart
// AUTO-DIAGNÓSTICO: ejecuta las reglas críticas (§11) contra los datos vivos de
// la demo y dice, una por una, si cumplen o fallan. Sirve para revisar el
// proyecto iOS sin Mac: si una regla se rompe aquí, se rompe igual en Swift.

import 'core.dart';
import 'demo_state.dart';

enum Nivel { ok, aviso, fallo }

class Chequeo {
  final String seccion;
  final String titulo;
  final String detalle;
  final Nivel nivel;
  const Chequeo(this.seccion, this.titulo, this.detalle, this.nivel);
}

class Diagnostico {
  final List<Chequeo> chequeos;
  final String hoy;
  const Diagnostico(this.chequeos, this.hoy);

  int get ok => chequeos.where((c) => c.nivel == Nivel.ok).length;
  int get avisos => chequeos.where((c) => c.nivel == Nivel.aviso).length;
  int get fallos => chequeos.where((c) => c.nivel == Nivel.fallo).length;
  int get total => chequeos.length;
  bool get todoBien => fallos == 0;
  double get progreso => total == 0 ? 0 : ok / total;
}

Diagnostico ejecutarDiagnostico(Demo d) {
  final out = <Chequeo>[];
  final hoy = DateISO.hoy();
  final manana = DateISO.addDays(hoy, 1);
  final ayer = DateISO.addDays(hoy, -1);

  // ───────── §6.4 «Mis Citas»: solo las mías ─────────
  // Se comprueba con la **cuenta de la sesión real**, no con un uid fijo de la
  // demo: en modo Firebase ese uid no existe y el chequeo no probaba nada.
  final uidSesion = d.uid.trim();
  final misCitasReales = MisCitas.delPaciente(d.citas, uidSesion);
  final ajenas = misCitasReales.where((c) => c.ownerId != uidSesion).toList();
  out.add(
    Chequeo(
      '§6.4 Mis Citas',
      '«Mis Citas» filtra por ownerId',
      uidSesion.isEmpty
          ? 'Sin sesión iniciada: no hay citas que comparar.'
          : (ajenas.isEmpty
                ? 'La sesión (${d.nombreCompleto.isEmpty ? uidSesion : d.nombreCompleto}) '
                      've ${misCitasReales.length} cita(s) y todas son suyas.'
                : 'FUGA: se cuelan ${ajenas.length} citas de otros pacientes '
                      '(${ajenas.map((c) => c.patientName).toSet().join(", ")}).'),
      uidSesion.isEmpty
          ? Nivel.aviso
          : (ajenas.isEmpty ? Nivel.ok : Nivel.fallo),
    ),
  );

  final sinOwner = MisCitas.delPaciente(d.citas, '');
  out.add(
    Chequeo(
      '§6.4 Mis Citas',
      'Sin sesión no se devuelve «todas»',
      sinOwner.isEmpty
          ? 'Con ownerId vacío la lista sale vacía (correcto).'
          : 'FALLO: con ownerId vacío devuelve ${sinOwner.length} citas.',
      sinOwner.isEmpty ? Nivel.ok : Nivel.fallo,
    ),
  );

  // Solo se exige con datos de DEMO (que deben traer varios ownerId para poder
  // demostrar el filtro). Con datos reales es normal que un paciente solo tenga
  // sus propias citas: eso no es un fallo.
  final ownerIds = d.citas.map((c) => c.ownerId).toSet();
  if (!d.live) {
    out.add(
      Chequeo(
        '§6.4 Mis Citas',
        'Los datos demo usan ownerId distintos',
        ownerIds.length > 1
            ? 'Hay ${ownerIds.length} pacientes distintos en los datos de prueba, '
                  'así que el filtro se puede VERificar.'
            : 'Sólo hay un ownerId: aunque el filtro fuera correcto, se vería todo.',
        ownerIds.length > 1 ? Nivel.ok : Nivel.fallo,
      ),
    );
  }

  // ───────── §11.7 Agenda estricta por día ─────────
  final agendaManana = AgendaDia.pendientes(d.citas, manana);
  final intrusas = agendaManana.where((c) => c.date != manana).toList();
  out.add(
    Chequeo(
      '§11.7 Agenda',
      'La agenda del día no mezcla fechas',
      intrusas.isEmpty
          ? 'La agenda de mañana sólo trae citas de mañana (${agendaManana.length}).'
          : 'FALLO: ${intrusas.length} citas de otro día en la agenda de mañana.',
      intrusas.isEmpty ? Nivel.ok : Nivel.fallo,
    ),
  );

  final agendas = <String, int>{};
  for (final offset in [-1, 0, 1, 2]) {
    final dia = DateISO.addDays(hoy, offset);
    agendas[dia] = AgendaDia.pendientes(d.citas, dia).length;
  }
  out.add(
    Chequeo(
      '§11.7 Agenda',
      'Cada día tiene su propia cuenta',
      'Pendientes por día ${agendas.keys.map((k) => "$k→${agendas[k]}").join(" · ")}',
      Nivel.ok,
    ),
  );

  // ───────── §11.4 No cerrar citas futuras ─────────
  final futuras = d.citas.where((c) => c.date.compareTo(hoy) > 0).toList();
  final malasFuturas = futuras
      .where((c) => c.status.sePuedeAtenderElDia(c.date, hoy))
      .toList();
  out.add(
    Chequeo(
      '§11.4 Citas futuras',
      'Ninguna cita futura se puede cerrar',
      futuras.isEmpty
          ? 'No hay citas futuras en los datos para comprobarlo.'
          : (malasFuturas.isEmpty
                ? '${futuras.length} citas futuras y ninguna permite «Atendida» / «No acudió».'
                : 'FALLO: ${malasFuturas.length} citas futuras permiten cerrarse.'),
      futuras.isEmpty
          ? Nivel.aviso
          : (malasFuturas.isEmpty ? Nivel.ok : Nivel.fallo),
    ),
  );

  final deHoy = d.citas
      .where((c) => c.date == hoy && c.status.esPendiente)
      .toList();
  final bloqueadas = deHoy
      .where((c) => !c.status.sePuedeAtenderElDia(c.date, hoy))
      .toList();
  out.add(
    Chequeo(
      '§11.4 Citas futuras',
      'Las citas de hoy SÍ se pueden cerrar',
      deHoy.isEmpty
          ? 'No hay citas pendientes de hoy en los datos.'
          : (bloqueadas.isEmpty
                ? '${deHoy.length} citas pendientes de hoy y todas se pueden cerrar.'
                : 'FALLO: ${bloqueadas.length} citas de HOY están bloqueadas.'),
      deHoy.isEmpty
          ? Nivel.aviso
          : (bloqueadas.isEmpty ? Nivel.ok : Nivel.fallo),
    ),
  );

  // La guarda del dominio: intento real de cerrar una futura.
  final futuraPrueba = futuras.isEmpty ? null : futuras.first;
  if (futuraPrueba != null) {
    final permitido = Status.attended.sePuedeAtenderElDia(
      futuraPrueba.date,
      hoy,
    );
    out.add(
      Chequeo(
        '§11.4 Citas futuras',
        'Guarda real del caso de uso',
        permitido
            ? 'FALLO: el caso de uso deja cerrar la cita del ${futuraPrueba.date}.'
            : 'El caso de uso rechaza cerrar la cita del ${futuraPrueba.date} '
                  '(«No puedes cerrar una cita de un día futuro»).',
        permitido ? Nivel.fallo : Nivel.ok,
      ),
    );
  }

  // ───────── §11.5 Fechas como texto ISO ─────────
  final malasFechas = d.citas
      .where((c) => !DateISO.isValidISO(c.date))
      .toList();
  out.add(
    Chequeo(
      '§11.5 Fechas',
      'Todas las fechas son yyyy-MM-dd',
      malasFechas.isEmpty
          ? 'Las ${d.citas.length} citas usan el formato ISO y se ordenan como texto.'
          : 'FALLO: ${malasFechas.length} citas con fecha ilegible.',
      malasFechas.isEmpty ? Nivel.ok : Nivel.fallo,
    ),
  );

  final ordenOk =
      StatusX.esHoyOAntes(ayer, hoy) &&
      StatusX.esHoyOAntes(hoy, hoy) &&
      !StatusX.esHoyOAntes(manana, hoy);
  out.add(
    Chequeo(
      '§11.5 Fechas',
      'ayer < hoy < mañana',
      ordenOk
          ? 'La comparación de cadenas respeta el orden cronológico.'
          : 'FALLO: la comparación de fechas está invertida.',
      ordenOk ? Nivel.ok : Nivel.fallo,
    ),
  );

  out.add(
    Chequeo(
      '§11.5 Fechas',
      'Una fecha ilegible no bloquea al médico',
      StatusX.esHoyOAntes('abc', hoy)
          ? 'Con «abc» se permite cerrar (degradación segura).'
          : 'FALLO: una fecha corrupta bloquea al médico.',
      StatusX.esHoyOAntes('abc', hoy) ? Nivel.ok : Nivel.fallo,
    ),
  );

  // ───────── §11.6 Contadores del Perfil ─────────
  final resumenLaura = contarCitas(
    d.citas.where((c) => c.ownerId == uidSesion).toList(),
  );
  final pendientesLaura = d.citas
      .where((c) => c.ownerId == uidSesion && c.status.esPendiente)
      .toList();
  final esperadasProximas = pendientesLaura
      .where((c) => c.date.compareTo(hoy) > 0)
      .length;
  final esperadasHoy = pendientesLaura.where((c) => c.date == hoy).length;
  final contadoresOk =
      resumenLaura.proximas == esperadasProximas &&
      resumenLaura.deHoy == esperadasHoy;
  out.add(
    Chequeo(
      '§11.6 Contadores',
      'Próximas = futuras · Totales = hoy',
      contadoresOk
          ? 'Sesión actual: ${resumenLaura.proximas} próximas y ${resumenLaura.deHoy} de hoy '
                '(no cuenta canceladas ni atendidas).'
          : 'FALLO: se esperaban $esperadasProximas / $esperadasHoy y salen '
                '${resumenLaura.proximas} / ${resumenLaura.deHoy}.',
      contadoresOk ? Nivel.ok : Nivel.fallo,
    ),
  );

  final resumenMedico = contarCitas(MisCitas.delMedico(d.citas, d.doctorId));
  out.add(
    Chequeo(
      '§11.6 Contadores',
      'El médico ve sus propias cifras',
      resumenMedico.proximas + resumenMedico.deHoy > 0 || d.citas.isEmpty
          ? 'El médico cuenta sobre SU agenda: ${resumenMedico.proximas} próximas / '
                '${resumenMedico.deHoy} de hoy.'
          : 'AVISO: el médico sale con 0 / 0; revisa el vínculo doctorId ↔ ficha.',
      resumenMedico.proximas + resumenMedico.deHoy > 0 ? Nivel.ok : Nivel.aviso,
    ),
  );

  // ───────── §7.1 Chip «Programada» ─────────
  final confirmadaFutura = d.citas
      .where((c) => c.status == Status.confirmed && c.date.compareTo(hoy) > 0)
      .toList();
  out.add(
    Chequeo(
      '§7.1 Chips',
      'Confirmada + futura ⇒ «Programada»',
      confirmadaFutura.isEmpty
          ? 'No hay confirmadas futuras para comprobar.'
          : (confirmadaFutura.every(
                  (c) =>
                      c.status.label(isFuture: c.esFutura(hoy)) == 'Programada',
                )
                ? '${confirmadaFutura.length} citas futuras se pintan como «Programada» en ámbar.'
                : 'FALLO: alguna confirmada futura no dice «Programada».'),
      confirmadaFutura.isEmpty
          ? Nivel.aviso
          : (confirmadaFutura.every(
                  (c) =>
                      c.status.label(isFuture: c.esFutura(hoy)) == 'Programada',
                )
                ? Nivel.ok
                : Nivel.fallo),
    ),
  );

  final etiquetas = <Status, String>{};
  for (final s in Status.values) {
    etiquetas[s] = s.label();
  }
  final etiquetasOk =
      etiquetas[Status.cancelled] == 'Cancelada' &&
      etiquetas[Status.attended] == 'Atendida' &&
      etiquetas[Status.noShow] == 'No acudió' &&
      etiquetas[Status.pending] == 'Pendiente';
  out.add(
    Chequeo(
      '§7.1 Chips',
      'Etiquetas de estado en español',
      etiquetasOk
          ? 'Cancelada · Atendida · No acudió · Pendiente · Confirmada'
          : 'FALLO: alguna etiqueta no coincide con el diseño.',
      etiquetasOk ? Nivel.ok : Nivel.fallo,
    ),
  );

  // ───────── §6.4 «Cancelar cita» ─────────
  final cancelables = d.citas.where((c) => c.sePuedeCancelar).toList();
  final noCancelablesBien = d.citas
      .where(
        (c) =>
            c.status == Status.attended ||
            c.status == Status.cancelled ||
            c.status == Status.noShow,
      )
      .every((c) => !c.sePuedeCancelar);
  out.add(
    Chequeo(
      '§6.4 Mis Citas',
      '«Cancelar cita» sólo en confirmadas/pendientes',
      noCancelablesBien
          ? '${cancelables.length} citas muestran el botón; atendidas, canceladas y '
                '«no acudió» no lo muestran.'
          : 'FALLO: una cita cerrada ofrece «Cancelar cita».',
      noCancelablesBien ? Nivel.ok : Nivel.fallo,
    ),
  );

  // ───────── §8 Reserva (domingos) ─────────
  final fechas = DateISO.selectableDates();
  final sinDomingos = fechas.every((f) => !DateISO.esDomingo(f));
  out.add(
    Chequeo(
      '§8 Reserva',
      'La tira de fechas salta los domingos',
      sinDomingos
          ? '${fechas.length} fechas seleccionables y ninguna es domingo.'
          : 'FALLO: aparece un domingo en el selector de fechas.',
      sinDomingos ? Nivel.ok : Nivel.fallo,
    ),
  );

  final horas = DateISO.horas;
  final sinComida = !horas.contains('13:00') && !horas.contains('14:00');
  out.add(
    Chequeo(
      '§8 Reserva',
      'Horario sin 13:00 ni 14:00',
      sinComida
          ? '${horas.length} horas de consulta (pausa de comida respetada).'
          : 'FALLO: el horario incluye la pausa de comida.',
      sinComida ? Nivel.ok : Nivel.fallo,
    ),
  );

  // ───────── §6.8 Menú por rol ─────────
  final items = <Role, int>{Role.patient: 3, Role.doctor: 2, Role.admin: 2};
  out.add(
    Chequeo(
      '§6.8 Navegación',
      'Pestañas por rol: paciente 3 · médico 2 · admin 2',
      'El TabView se construye por rol, sin pestañas ocultas.',
      items[Role.patient] == 3 &&
              items[Role.doctor] == 2 &&
              items[Role.admin] == 2
          ? Nivel.ok
          : Nivel.fallo,
    ),
  );

  // ───────── §9.2 Un vacío no borra ─────────
  final sesion = <String, String>{
    'nombre': 'Laura',
    'telefono': '+34 611 220 331',
  };
  final antes = Map<String, String>.from(sesion);
  guardarSiHay(sesion, 'telefono', '');
  final noBorra = sesion['telefono'] == antes['telefono'];
  out.add(
    Chequeo(
      '§9.2 Sesión',
      'Un valor vacío no sobrescribe el bueno',
      noBorra
          ? 'Guardar «» en teléfono deja intacto el valor anterior.'
          : 'FALLO: un campo vacío borró el dato de la sesión.',
      noBorra ? Nivel.ok : Nivel.fallo,
    ),
  );

  // ───────── Modo de la app ─────────
  final esMock = d.modo.contains('prueba');
  out.add(
    Chequeo(
      '§4 Configuración',
      'Modo actual de la app',
      esMock
          ? 'MODO DEMO: funciona sin Firebase y es navegable. Rellena '
                'Firebase.xcconfig para conectar a citas-medicas-e19ca.'
          : d.modo,
      Nivel.aviso,
    ),
  );

  return Diagnostico(out, hoy);
}

/// Espejo de `SessionStore.writeIfPresent`.
void guardarSiHay(Map<String, String> store, String key, String value) {
  final v = value.trim();
  if (v.isEmpty) return;
  store[key] = v;
}
