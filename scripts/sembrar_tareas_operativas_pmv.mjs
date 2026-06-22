import { readFileSync, existsSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { initializeApp, deleteApp } from 'firebase/app';
import { getAuth, signInWithEmailAndPassword } from 'firebase/auth';
import {
  collection,
  doc,
  getDocs,
  getFirestore,
  orderBy,
  query,
  serverTimestamp,
  writeBatch,
} from 'firebase/firestore';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, '..');
const googleServicesPath = path.join(
  rootDir,
  'android',
  'app',
  'google-services.json',
);

if (!existsSync(googleServicesPath)) {
  throw new Error('No se encontró android/app/google-services.json.');
}

const googleServices = JSON.parse(readFileSync(googleServicesPath, 'utf8'));
const androidClient = googleServices.client?.[0];
const firebaseConfig = {
  apiKey: androidClient?.api_key?.[0]?.current_key,
  appId: androidClient?.client_info?.mobilesdk_app_id,
  messagingSenderId: googleServices.project_info?.project_number,
  projectId: googleServices.project_info?.project_id,
  storageBucket: googleServices.project_info?.storage_bucket,
};

const adminEmail = 'admin@catering.com';
const adminPassword = 'Admin12345';

const staffFunctions = [
  {
    funcion: 'mozo',
    vestimenta: 'Camisa blanca, pantalón negro y zapatos cerrados',
    pagoAcordado: 85,
  },
  {
    funcion: 'apoyo_montaje',
    vestimenta: 'Polo negro institucional y pantalón oscuro',
    pagoAcordado: 80,
  },
  {
    funcion: 'bartender',
    vestimenta: 'Camisa negra y mandil de servicio',
    pagoAcordado: 95,
  },
];

function fullName(data) {
  return (
    data.nombreCompleto ||
    data.nombre ||
    `${data.nombres ?? ''} ${data.apellidos ?? ''}`.trim() ||
    data.email ||
    'Usuario PMV'
  );
}

function readDateTime(data) {
  const raw = data.fechaEvento;

  if (raw?.toDate) {
    return raw.toDate();
  }

  if (typeof raw === 'string') {
    return new Date(raw);
  }

  return new Date('2026-06-20T12:00:00-05:00');
}

function timeOr(value, fallback) {
  return typeof value === 'string' && value.trim() ? value.trim() : fallback;
}

function checklistItem({
  eventId,
  title,
  description,
  role,
  userId,
  stage,
  priority,
  adminUid,
}) {
  return {
    eventId,
    titulo: title,
    descripcion: description,
    rolAsignado: role,
    usuarioAsignadoId: userId,
    etapa: stage,
    prioridad: priority,
    estado: 'pendiente',
    obligatoria: true,
    creadoPor: adminUid,
    completadoPor: '',
    fechaCreacion: serverTimestamp(),
    fechaActualizacion: serverTimestamp(),
    fechaCompletado: null,
  };
}

async function main() {
  const app = initializeApp(firebaseConfig, 'pmv-operational-tasks');
  const auth = getAuth(app);
  const db = getFirestore(app);

  try {
    const credential = await signInWithEmailAndPassword(
      auth,
      adminEmail,
      adminPassword,
    );
    const adminUid = credential.user.uid;

    const usersSnapshot = await getDocs(collection(db, 'usuarios'));
    const users = usersSnapshot.docs.map((userDoc) => ({
      uid: userDoc.id,
      ...userDoc.data(),
    }));

    const kitchenUsers = users
      .filter((user) => user.rol === 'cocina' || user.role === 'cocina')
      .sort((first, second) => String(first.codigo).localeCompare(second.codigo));

    const staffUsers = users
      .filter((user) => user.rol === 'staff' || user.role === 'staff')
      .sort((first, second) => String(first.codigo).localeCompare(second.codigo));

    if (kitchenUsers.length === 0 || staffUsers.length === 0) {
      throw new Error('Faltan usuarios cocina o staff para generar tareas.');
    }

    const eventsSnapshot = await getDocs(
      query(collection(db, 'eventos'), orderBy('fechaEvento')),
    );
    const events = eventsSnapshot.docs.map((eventDoc) => ({
      id: eventDoc.id,
      ...eventDoc.data(),
    }));

    if (events.length === 0) {
      throw new Error('No hay eventos para asociar tareas operativas.');
    }

    const batch = writeBatch(db);
    let kitchenAssignments = 0;
    let staffAssignments = 0;
    let checklistItems = 0;

    events.forEach((event, eventIndex) => {
      const kitchenUser = kitchenUsers[eventIndex % kitchenUsers.length];
      const date = readDateTime(event);
      const eventMenu = event.menuGeneral || 'Menú asignado';
      const eventName = event.clienteNombre || 'Evento operativo';
      const horaIngreso = timeOr(event.horaMontaje, '08:00');
      const horaServicio = timeOr(event.horaServicio, '13:00');
      const horaSalida = timeOr(event.horaDesmontaje, '18:00');
      const restricciones = Array.isArray(event.restricciones)
        ? event.restricciones
        : [];

      const productionData = {
        eventId: event.id,
        responsableId: kitchenUser.uid,
        responsableNombre: fullName(kitchenUser),
        estado: 'pendiente',
        menu: eventMenu,
        restricciones,
        horaDespacho: horaServicio,
        observaciones: `Producción pendiente para ${eventName}. Revisar requerimientos de compra y mise en place del ${eventMenu}.`,
        asignadoPor: adminUid,
        fechaAsignacion: serverTimestamp(),
        fechaActualizacion: serverTimestamp(),
      };

      batch.set(
        doc(db, 'eventos', event.id, 'produccion', 'principal'),
        productionData,
        { merge: true },
      );
      batch.set(
        doc(db, 'usuarios', kitchenUser.uid, 'asignacionesCocina', event.id),
        productionData,
        { merge: true },
      );
      kitchenAssignments += 1;

      const selectedStaff = [
        staffUsers[eventIndex % staffUsers.length],
        staffUsers[(eventIndex + 1) % staffUsers.length],
      ];

      selectedStaff.forEach((staffUser, staffIndex) => {
        const functionInfo =
          staffFunctions[(eventIndex + staffIndex) % staffFunctions.length];
        const staffData = {
          eventId: event.id,
          usuarioId: staffUser.uid,
          nombreSnapshot: fullName(staffUser),
          funcion: functionInfo.funcion,
          horaIngreso,
          horaSalidaEstimada: horaSalida,
          pagoAcordado: functionInfo.pagoAcordado,
          vestimenta: functionInfo.vestimenta,
          observaciones: `Pendiente de confirmar asistencia para ${eventName}. Hora de servicio: ${horaServicio}.`,
          checkIn: {
            realizado: false,
            horaServidor: null,
            ubicacionGeo: { lat: null, lng: null },
          },
          checkOut: {
            realizado: false,
            horaServidor: null,
            ubicacionGeo: { lat: null, lng: null },
          },
          estado: 'asignado',
          asignadoPor: adminUid,
          fechaAsignacion: serverTimestamp(),
          fechaActualizacion: serverTimestamp(),
        };

        batch.set(
          doc(db, 'eventos', event.id, 'staff', staffUser.uid),
          staffData,
          { merge: true },
        );
        batch.set(
          doc(db, 'usuarios', staffUser.uid, 'asignacionesStaff', event.id),
          staffData,
          { merge: true },
        );
        staffAssignments += 1;
      });

      const mainStaffUser = selectedStaff[0];
      const supportStaffUser = selectedStaff[1];
      const formattedDate = date.toLocaleDateString('es-PE');

      const checklist = [
        [
          'cocina_mise_en_place',
          checklistItem({
            eventId: event.id,
            title: `Mise en place: ${eventMenu}`,
            description: `Preparar bases, cortes y porcionado para ${eventName} del ${formattedDate}.`,
            role: 'cocina',
            userId: kitchenUser.uid,
            stage: 'produccion',
            priority: 'alta',
            adminUid,
          }),
        ],
        [
          'cocina_control_frio',
          checklistItem({
            eventId: event.id,
            title: 'Control de frío y empaque',
            description: 'Verificar insumos perecibles, rotulado y conservación antes del despacho.',
            role: 'cocina',
            userId: kitchenUser.uid,
            stage: 'despacho',
            priority: 'alta',
            adminUid,
          }),
        ],
        [
          'cocina_lista_despacho',
          checklistItem({
            eventId: event.id,
            title: 'Lista de despacho de cocina',
            description: 'Confirmar bandejas, guarniciones, bebidas y descartables asociados al menú.',
            role: 'cocina',
            userId: kitchenUser.uid,
            stage: 'despacho',
            priority: 'media',
            adminUid,
          }),
        ],
        [
          'staff_montaje_area',
          checklistItem({
            eventId: event.id,
            title: 'Montaje del área de atención',
            description: 'Ordenar mesa, mantelería, menaje y estación de servicio antes de recibir invitados.',
            role: 'staff',
            userId: mainStaffUser.uid,
            stage: 'montaje',
            priority: 'alta',
            adminUid,
          }),
        ],
        [
          'staff_checkin_uniforme',
          checklistItem({
            eventId: event.id,
            title: 'Check-in y uniforme completo',
            description: 'Registrar llegada desde la app y validar presentación personal antes del servicio.',
            role: 'staff',
            userId: mainStaffUser.uid,
            stage: 'inicio_servicio',
            priority: 'alta',
            adminUid,
          }),
        ],
        [
          'staff_cierre_servicio',
          checklistItem({
            eventId: event.id,
            title: 'Cierre de servicio y recojo',
            description: 'Recolectar descartables, ordenar menaje y reportar incidencias antes del check-out.',
            role: 'staff',
            userId: supportStaffUser.uid,
            stage: 'cierre',
            priority: 'media',
            adminUid,
          }),
        ],
      ];

      checklist.forEach(([itemId, itemData]) => {
        batch.set(
          doc(db, 'eventos', event.id, 'checklist', itemId),
          itemData,
          { merge: true },
        );
        checklistItems += 1;
      });
    });

    await batch.commit();

    console.log('TAREAS OPERATIVAS PMV');
    console.log(`Eventos procesados: ${events.length}`);
    console.log(`Asignaciones de cocina: ${kitchenAssignments}`);
    console.log(`Asignaciones de staff: ${staffAssignments}`);
    console.log(`Tareas checklist pendientes: ${checklistItems}`);
  } finally {
    await deleteApp(app);
  }
}

main().catch((error) => {
  console.error('ERROR TAREAS PMV:', error);
  process.exitCode = 1;
});
