// app/test/reglas_test.dart
// Pruebas de las reglas críticas del espejo Dart.
// Las mismas que en Swift (Tests/CitasMedicasCoreTests), para que un fallo en la
// preview signifique un fallo en la app iOS.

import 'package:flutter_test/flutter_test.dart';
import 'package:citas_medicas/core.dart';
import 'package:citas_medicas/demo_state.dart';
import 'package:citas_medicas/diagnostics.dart';

Appointment cita({
  required String id,
  required String ownerId,
  String doctorId = 'doc_01',
  required String date,
  String time = '09:00',
  Status status = Status.confirmed,
  String patientName = 'Paciente',
  int createdAt = 0,
}) =>
    Appointment(
      id: id,
      ownerId: ownerId,
      doctorId: doctorId,
      doctorName: 'Doctor',
      specialtyName: 'General',
      patientName: patientName,
      patientAge: 30,
      date: date,
      time: time,
      status: status,
      createdAt: createdAt,
    );

void main() {
  final hoy = DateISO.hoy();
  final manana = DateISO.addDays(hoy, 1);
  final ayer = DateISO.addDays(hoy, -1);

  group('§6.4 MisCitas · el bug reportado', () {
    test('sólo devuelve las citas del ownerId pedido', () {
      final citas = [
        cita(id: 'a', ownerId: 'uid_laura', date: hoy),
        cita(id: 'b', ownerId: 'uid_sofia', date: hoy),
        cita(id: 'c', ownerId: 'uid_carmen', date: manana),
      ];
      final mias = MisCitas.delPaciente(citas, 'uid_laura');
      expect(mias.length, 1);
      expect(mias.every((c) => c.ownerId == 'uid_laura'), isTrue);
    });

    test('ownerId vacío NO devuelve todas', () {
      final citas = [
        cita(id: 'a', ownerId: 'uid_laura', date: hoy),
        cita(id: 'b', ownerId: 'uid_sofia', date: hoy),
      ];
      expect(MisCitas.delPaciente(citas, ''), isEmpty);
      expect(MisCitas.delPaciente(citas, '   '), isEmpty);
    });

    test('ordena fecha y hora descendente', () {
      final citas = [
        cita(id: 'a', ownerId: 'u', date: ayer),
        cita(id: 'b', ownerId: 'u', date: manana),
        cita(id: 'c', ownerId: 'u', date: hoy, time: '15:00'),
        cita(id: 'd', ownerId: 'u', date: hoy, time: '09:00'),
      ];
      final r = MisCitas.delPaciente(citas, 'u');
      expect(r.map((c) => c.id).toList(), ['b', 'c', 'd', 'a']);
    });

    test('mismo médico, distinto paciente: cada uno ve lo suyo', () {
      final citas = [
        cita(id: 'a', ownerId: 'uid_laura', doctorId: 'doc_02', date: hoy),
        cita(id: 'b', ownerId: 'uid_andres', doctorId: 'doc_02', date: hoy),
      ];
      expect(MisCitas.delPaciente(citas, 'uid_laura').single.id, 'a');
      expect(MisCitas.delPaciente(citas, 'uid_andres').single.id, 'b');
    });

    test('los datos demo usan ownerId distintos', () {
      final d = Demo.i..seed();
      final ids = d.citas.map((c) => c.ownerId).toSet();
      expect(ids.length, greaterThan(1));
    });
  });

  group('§11.7 Agenda estricta por día', () {
    test('una cita del 28 no aparece en la agenda del 27', () {
      final citas = [cita(id: 'a', ownerId: 'u', date: manana)];
      expect(AgendaDia.pendientes(citas, hoy), isEmpty);
      expect(AgendaDia.pendientes(citas, manana).length, 1);
    });

    test('las canceladas no cuentan como pendientes', () {
      final citas = [
        cita(id: 'a', ownerId: 'u', date: hoy, status: Status.cancelled),
      ];
      expect(AgendaDia.pendientes(citas, hoy), isEmpty);
      expect(AgendaDia.canceladas(citas, hoy).length, 1);
    });

    test('noShow sigue siendo pendiente', () {
      final citas = [
        cita(id: 'a', ownerId: 'u', date: hoy, status: Status.noShow),
      ];
      expect(AgendaDia.pendientes(citas, hoy).length, 1);
    });
  });

  group('§11.4 No cerrar citas futuras', () {
    test('una cita de mañana no se puede cerrar', () {
      expect(Status.attended.sePuedeAtenderElDia(manana, hoy), isFalse);
      expect(Status.noShow.sePuedeAtenderElDia(manana, hoy), isFalse);
    });

    test('una cita de hoy sí se puede cerrar', () {
      // `sePuedeAtenderElDia` exige que la cita siga PENDIENTE:
      // confirmed | pending | noShow.
      expect(Status.confirmed.sePuedeAtenderElDia(hoy, hoy), isTrue);
      expect(Status.pending.sePuedeAtenderElDia(hoy, hoy), isTrue);
      expect(Status.noShow.sePuedeAtenderElDia(hoy, hoy), isTrue);
    });

    test('una cita ya cerrada no se vuelve a cerrar', () {
      // Atendida y cancelada no son pendientes ⇒ la guarda las rechaza.
      expect(Status.attended.sePuedeAtenderElDia(hoy, hoy), isFalse);
      expect(Status.attended.sePuedeAtenderElDia(ayer, hoy), isFalse);
      expect(Status.cancelled.sePuedeAtenderElDia(ayer, hoy), isFalse);
      expect(Status.cancelled.sePuedeAtenderElDia(hoy, hoy), isFalse);
    });

    test('una fecha ilegible no bloquea al médico', () {
      expect(StatusX.esHoyOAntes('abc', hoy), isTrue);
      expect(StatusX.esHoyOAntes('', hoy), isTrue);
    });
  });

  group('§11.5 Fechas como texto', () {
    test('ayer < hoy < mañana', () {
      expect(StatusX.esHoyOAntes(ayer, hoy), isTrue);
      expect(StatusX.esHoyOAntes(hoy, hoy), isTrue);
      expect(StatusX.esHoyOAntes(manana, hoy), isFalse);
    });

    test('esFutura detecta el día siguiente', () {
      expect(StatusX.esFutura(manana, hoy), isTrue);
      expect(StatusX.esFutura(hoy, hoy), isFalse);
      expect(StatusX.esFutura(ayer, hoy), isFalse);
    });

    test('isValidISO valida la forma', () {
      expect(DateISO.isValidISO('2026-11-27'), isTrue);
      expect(DateISO.isValidISO('2026-1-27'), isFalse);
      expect(DateISO.isValidISO('27-11-2026'), isFalse);
      expect(DateISO.isValidISO('abc'), isFalse);
    });
  });

  group('§11.6 Contadores del Perfil', () {
    test('próximas = pendientes futuras; totales = pendientes de hoy', () {
      final citas = [
        cita(id: 'a', ownerId: 'u', date: manana),
        cita(id: 'b', ownerId: 'u', date: manana, time: '10:00'),
        cita(id: 'c', ownerId: 'u', date: hoy),
        cita(id: 'd', ownerId: 'u', date: ayer), // pasada: no cuenta
        cita(id: 'e', ownerId: 'u', date: hoy, status: Status.cancelled),
        cita(id: 'f', ownerId: 'u', date: hoy, status: Status.attended),
      ];
      final r = contarCitas(citas);
      expect(r.proximas, 2);
      expect(r.deHoy, 1);
    });

    test('lista vacía ⇒ 0 / 0', () {
      final r = contarCitas([]);
      expect(r.proximas, 0);
      expect(r.deHoy, 0);
    });

    // Lo que pide el médico: un contador con las de HOY y otro con el TOTAL
    // acumulado (hoy + próximas semanas).
    test('médico: deHoy = las de hoy, total = hoy + futuras', () {
      final citas = [
        cita(id: 'a', ownerId: 'u', date: hoy),
        cita(id: 'b', ownerId: 'u', date: hoy, time: '11:00'),
        cita(id: 'c', ownerId: 'u', date: manana),
        cita(id: 'd', ownerId: 'u', date: '2026-12-12'),
        cita(id: 'e', ownerId: 'u', date: hoy, status: Status.cancelled),
        cita(id: 'f', ownerId: 'u', date: manana, status: Status.attended),
      ];
      final r = contarCitas(citas);
      expect(r.deHoy, 2);   // solo las pendientes de hoy
      expect(r.proximas, 2); // mañana + 12 de diciembre
      expect(r.total, 4);   // hoy + futuras, sin canceladas ni atendidas
    });

    test('una cita cancelada no aparece en ninguno de los dos contadores', () {
      final r = contarCitas([
        cita(id: 'x', ownerId: 'u', date: hoy, status: Status.cancelled),
        cita(id: 'y', ownerId: 'u', date: manana, status: Status.cancelled),
      ]);
      expect(r.deHoy, 0);
      expect(r.proximas, 0);
      expect(r.total, 0);
    });

    // El médico puede rellenar su ficha: esos datos son mutables a propósito.
    test('la ficha del médico se puede completar después del alta', () {
      final ficha = Doctor(
        id: 'doc_x',
        fullName: 'Dra. Ana Suárez',
        specialtyId: 'esp_06',
        specialtyName: 'Medicina General',
        bio: '',
        rating: 0,
        years: 0,
        age: 0,
        fee: 0,
        hospital: '',
        email: 'ana@example.com',
      );
      // El administrador la creó sin teléfono ⇒ falta completarla.
      expect(ficha.necesitaCompletarDatos, isTrue);
      expect(ficha.phone, isEmpty);

      // Lo que hace la hoja de edición:
      ficha
        ..phone = '999888777'
        ..hospital = 'Clínica Norte'
        ..bio = 'Medicina general'
        ..fee = 50;

      expect(ficha.necesitaCompletarDatos, isFalse);
      expect(ficha.phone, '999888777');
      expect(ficha.hospital, 'Clínica Norte');
      expect(ficha.fee, 50);
    });
  });

  group('§7.1 Chips', () {
    test('confirmada + futura ⇒ «Programada»', () {
      expect(Status.confirmed.label(isFuture: true), 'Programada');
      expect(Status.confirmed.label(isFuture: false), 'Confirmada');
    });

    test('el resto de etiquetas no cambia por ser futura', () {
      expect(Status.cancelled.label(isFuture: true), 'Cancelada');
      expect(Status.attended.label(isFuture: true), 'Atendida');
      expect(Status.noShow.label(isFuture: true), 'No acudió');
    });

    test('un estado desconocido no se da por atendido', () {
      expect(StatusX.from('no_show'), Status.noShow);
      expect(StatusX.from('NOSHOW'), Status.noShow);
      expect(StatusX.from('lo_que_sea'), Status.confirmed);
      expect(StatusX.from(null), Status.confirmed);
    });
  });

  group('§9.2 Un vacío no borra', () {
    test('guardar «» deja intacto el valor anterior', () {
      final store = <String, String>{'telefono': '+34 611 220 331'};
      guardarSiHay(store, 'telefono', '');
      expect(store['telefono'], '+34 611 220 331');
      guardarSiHay(store, 'telefono', '   ');
      expect(store['telefono'], '+34 611 220 331');
      guardarSiHay(store, 'telefono', '+34 699 000 111');
      expect(store['telefono'], '+34 699 000 111');
    });
  });

  group('§8 Reserva', () {
    test('la tira de fechas salta los domingos', () {
      final fechas = DateISO.selectableDates();
      expect(fechas.length, 7);
      expect(fechas.any(DateISO.esDomingo), isFalse);
    });

    test('el horario no incluye 13:00 ni 14:00', () {
      expect(DateISO.horas.contains('13:00'), isFalse);
      expect(DateISO.horas.contains('14:00'), isFalse);
      expect(DateISO.horas.length, 9);
    });
  });

  group('Auto-diagnóstico', () {
    test('con los datos de la demo no hay ningún fallo', () {
      final d = Demo.i..seed();
      d.entrarComo(Role.patient);
      final diag = ejecutarDiagnostico(d);
      final fallos = diag.chequeos.where((c) => c.nivel == Nivel.fallo).toList();
      expect(fallos, isEmpty,
          reason: 'Fallan: ${fallos.map((c) => c.titulo).join(", ")}');
      expect(diag.total, greaterThanOrEqualTo(18));
    });

    test('el diagnóstico DETECTA el bug si se rompe el filtro', () {
      final d = Demo.i..seed();
      // Se simula el fallo original: todas las citas con el mismo ownerId.
      final rotas = d.citas
          .map((c) => Appointment(
                id: c.id,
                ownerId: 'uid_paciente_demo',
                doctorId: c.doctorId,
                doctorName: c.doctorName,
                specialtyName: c.specialtyName,
                patientName: c.patientName,
                patientAge: c.patientAge,
                date: c.date,
                time: c.time,
                status: c.status,
                reason: c.reason,
                createdAt: c.createdAt,
              ))
          .toList();
      d.citas
        ..clear()
        ..addAll(rotas);
      final diag = ejecutarDiagnostico(d);
      final fallo = diag.chequeos.firstWhere(
          (c) => c.titulo == 'Los datos demo usan ownerId distintos');
      expect(fallo.nivel, Nivel.fallo);
    });
  });
}
