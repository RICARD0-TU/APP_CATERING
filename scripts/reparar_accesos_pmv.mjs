import { readFileSync, existsSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { initializeApp, deleteApp } from 'firebase/app';
import {
  createUserWithEmailAndPassword,
  deleteUser,
  getAuth,
  signInWithEmailAndPassword,
  updatePassword,
} from 'firebase/auth';
import {
  collection,
  deleteDoc,
  doc,
  getDocs,
  getFirestore,
  serverTimestamp,
  setDoc,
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
  throw new Error(
    'No se encontró android/app/google-services.json. Configura Firebase antes de ejecutar este script.',
  );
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

for (const [key, value] of Object.entries(firebaseConfig)) {
  if (!value) {
    throw new Error(`Firebase config incompleta. Falta ${key}.`);
  }
}

const targetUsers = [
  {
    codigo: 'ADM-001',
    email: 'admin@catering.com',
    password: 'Admin12345',
    oldPasswords: ['Admin123456', 'Admin12345'],
    rol: 'admin',
    nombres: 'Rodrigo Vladimir',
    apellidos: 'Arce Curi',
    telefono: '940000001',
    direccion: 'Las Quebradas N°129, El Tambo - Huancayo',
    especialidad: 'Administración general',
    tarifaBase: 0,
  },
  {
    codigo: 'STA-001',
    email: 'staff.1@catering.com',
    password: 'Catering12345',
    oldPasswords: ['Catering12345', 'Staff12345'],
    rol: 'staff',
    nombres: 'Luis Alberto',
    apellidos: 'Poma Ramos',
    telefono: '940000011',
    direccion: 'Huancayo',
    especialidad: 'Atención de salón',
    tarifaBase: 80,
  },
  {
    codigo: 'STA-002',
    email: 'staff.2@catering.com',
    password: 'Catering12345',
    oldPasswords: ['Catering12345', 'Staff12345'],
    rol: 'staff',
    nombres: 'Diana Milagros',
    apellidos: 'Castro Meza',
    telefono: '940000012',
    direccion: 'El Tambo',
    especialidad: 'Montaje y servicio',
    tarifaBase: 80,
  },
  {
    codigo: 'STA-003',
    email: 'staff.3@catering.com',
    password: 'Catering12345',
    oldPasswords: ['Catering12345', 'Staff12345'],
    rol: 'staff',
    nombres: 'Anthony José',
    apellidos: 'Huamaní Ríos',
    telefono: '940000013',
    direccion: 'Chilca',
    especialidad: 'Servicio de bebidas',
    tarifaBase: 85,
  },
  {
    codigo: 'COC-001',
    email: 'cocina.1@catering.com',
    password: 'Catering12345',
    oldPasswords: ['Catering12345', 'Cocina12345'],
    rol: 'cocina',
    nombres: 'Marisol Elena',
    apellidos: 'Quispe Huamán',
    telefono: '940000021',
    direccion: 'Huancayo',
    especialidad: 'Cocina criolla',
    tarifaBase: 120,
  },
  {
    codigo: 'COC-002',
    email: 'cocina.2@catering.com',
    password: 'Catering12345',
    oldPasswords: ['Catering12345', 'Cocina12345'],
    rol: 'cocina',
    nombres: 'Elena Victoria',
    apellidos: 'Rojas Salazar',
    telefono: '940000022',
    direccion: 'El Tambo',
    especialidad: 'Producción caliente',
    tarifaBase: 120,
  },
  {
    codigo: 'COC-003',
    email: 'cocina.3@catering.com',
    password: 'Catering12345',
    oldPasswords: ['Catering12345', 'Cocina12345'],
    rol: 'cocina',
    nombres: 'Carmen Rosa',
    apellidos: 'Paredes Soto',
    telefono: '940000023',
    direccion: 'Chilca',
    especialidad: 'Producción fría',
    tarifaBase: 115,
  },
];

const targetEmails = new Set(targetUsers.map((user) => user.email));
const oldPasswordsToTry = [
  'Catering123456',
  'Catering12345',
  'Staff123456',
  'Staff12345',
  'Cocina123456',
  'Cocina12345',
  'Admin123456',
  'Admin12345',
];

const documents = [
  {
    id: 'DNI-12345678',
    tipoDocumento: 'DNI',
    numeroDocumento: '12345678',
    nombreORazonSocial: 'Juan Carlos Pérez López',
    direccion: 'Av. Los Jardines 145, Lima',
    estado: 'activo',
    condicion: '-',
  },
  {
    id: 'DNI-87654321',
    tipoDocumento: 'DNI',
    numeroDocumento: '87654321',
    nombreORazonSocial: 'María Fernanda Rojas Salas',
    direccion: 'Jr. Los Olivos 220, Huancayo',
    estado: 'activo',
    condicion: '-',
  },
  {
    id: 'DNI-44556677',
    tipoDocumento: 'DNI',
    numeroDocumento: '44556677',
    nombreORazonSocial: 'Rosa Elena Huamán Torres',
    direccion: 'Av. Ferrocarril 580, Huancayo',
    estado: 'activo',
    condicion: '-',
  },
  {
    id: 'DNI-45892136',
    tipoDocumento: 'DNI',
    numeroDocumento: '45892136',
    nombreORazonSocial: 'Luis Alberto Quispe Vargas',
    direccion: 'Jr. Puno 320, El Tambo',
    estado: 'activo',
    condicion: '-',
  },
  {
    id: 'DNI-70214589',
    tipoDocumento: 'DNI',
    numeroDocumento: '70214589',
    nombreORazonSocial: 'Carmen Milagros Rojas Medina',
    direccion: 'Psje. San Carlos 118, Chilca',
    estado: 'activo',
    condicion: '-',
  },
  {
    id: 'RUC-20123456786',
    tipoDocumento: 'RUC',
    numeroDocumento: '20123456786',
    nombreORazonSocial: 'Servicios Generales Andina S.A.C.',
    direccion: 'Av. Industrial 450, Lima',
    estado: 'activo',
    condicion: 'habido',
  },
  {
    id: 'RUC-20601234565',
    tipoDocumento: 'RUC',
    numeroDocumento: '20601234565',
    nombreORazonSocial: 'Catering Eventos del Perú S.A.C.',
    direccion: 'Av. Primavera 780, San Borja',
    estado: 'activo',
    condicion: 'habido',
  },
  {
    id: 'RUC-20567890121',
    tipoDocumento: 'RUC',
    numeroDocumento: '20567890121',
    nombreORazonSocial: 'Distribuidora de Alimentos Valle Verde S.A.C.',
    direccion: 'Av. Huancavelica 1260, Huancayo',
    estado: 'activo',
    condicion: 'habido',
  },
  {
    id: 'RUC-10458921364',
    tipoDocumento: 'RUC',
    numeroDocumento: '10458921364',
    nombreORazonSocial: 'Luis Alberto Quispe Vargas',
    direccion: 'Jr. Puno 320, El Tambo',
    estado: 'activo',
    condicion: 'habido',
  },
  {
    id: 'RUC-20604567891',
    tipoDocumento: 'RUC',
    numeroDocumento: '20604567891',
    nombreORazonSocial: 'Bebidas y Descartables Central S.A.C.',
    direccion: 'Av. Giráldez 755, Huancayo',
    estado: 'activo',
    condicion: 'habido',
  },
];

function photo(query) {
  return `https://source.unsplash.com/900x600/?${encodeURIComponent(query)}`;
}

const supplies = [
  supply('ins_pollo', 'INS-001', 'Pollo', 'Carnes', 'perecible', 'kg', 10.5, true, 1, 'Mercado Modelo Huancayo', 'Pollo fresco entero o trozado.', 'chicken meat food'),
  supply('ins_res', 'INS-002', 'Carne de res', 'Carnes', 'perecible', 'kg', 24, true, 1, 'Carnicería local', 'Corte para guiso, lomo o estofado.', 'beef meat food'),
  supply('ins_cerdo', 'INS-003', 'Carne de cerdo', 'Carnes', 'perecible', 'kg', 18, true, 1, 'Carnicería local', 'Pierna o panceta para guisos.', 'pork meat food'),
  supply('ins_pescado', 'INS-004', 'Filete de pescado', 'Pescados', 'perecible', 'kg', 22, true, 1, 'Terminal pesquero', 'Filete fresco para menú marino.', 'fish fillet food'),
  supply('ins_huevo', 'INS-005', 'Huevo', 'Lácteos y huevos', 'perecible', 'unidad', 0.65, true, 1, 'Granja local', 'Huevo de gallina tamaño mediano.', 'eggs food'),
  supply('ins_queso_fresco', 'INS-006', 'Queso fresco', 'Lácteos y huevos', 'perecible', 'kg', 18, true, 1, 'Proveedor lácteo', 'Queso fresco para entradas y ensaladas.', 'fresh cheese food'),
  supply('ins_leche_evaporada', 'INS-007', 'Leche evaporada', 'Lácteos y huevos', 'no_perecible', 'lata', 4.2, false, 3, 'Mayorista abarrotes', 'Lata de 400 g.', 'evaporated milk can'),
  supply('ins_mantequilla', 'INS-008', 'Mantequilla', 'Lácteos y huevos', 'perecible', 'kg', 24, true, 2, 'Proveedor lácteo', 'Mantequilla para desayunos y repostería.', 'butter food'),
  supply('ins_arroz', 'INS-009', 'Arroz extra', 'Abarrotes', 'no_perecible', 'kg', 4.6, false, 5, 'Mayorista abarrotes', 'Arroz blanco graneado.', 'rice grains food'),
  supply('ins_fideo', 'INS-010', 'Fideo tallarín', 'Abarrotes', 'no_perecible', 'kg', 6.5, false, 5, 'Mayorista abarrotes', 'Pasta seca para guarniciones.', 'pasta spaghetti food'),
  supply('ins_quinua', 'INS-011', 'Quinua', 'Abarrotes', 'no_perecible', 'kg', 12, false, 5, 'Mercado local', 'Quinua perlada lavada.', 'quinoa grains food'),
  supply('ins_frijol', 'INS-012', 'Frijol canario', 'Abarrotes', 'no_perecible', 'kg', 9, false, 5, 'Mayorista abarrotes', 'Menestra seca.', 'beans food'),
  supply('ins_papa_amarilla', 'INS-013', 'Papa amarilla', 'Tubérculos', 'perecible', 'kg', 5, false, 2, 'Mercado local', 'Papa para causa y guarnición.', 'yellow potato food'),
  supply('ins_yuca', 'INS-014', 'Yuca', 'Tubérculos', 'perecible', 'kg', 4.5, false, 2, 'Mercado local', 'Yuca fresca para fritura o sancochado.', 'cassava food'),
  supply('ins_camote', 'INS-015', 'Camote', 'Tubérculos', 'perecible', 'kg', 4.2, false, 2, 'Mercado local', 'Camote amarillo.', 'sweet potato food'),
  supply('ins_cebolla_roja', 'INS-016', 'Cebolla roja', 'Verduras', 'perecible', 'kg', 4.8, false, 2, 'Mercado local', 'Cebolla para aderezos y salsas.', 'red onion food'),
  supply('ins_aji_amarillo', 'INS-017', 'Ají amarillo', 'Verduras', 'perecible', 'kg', 9, false, 2, 'Mercado local', 'Ají amarillo fresco.', 'yellow chili pepper food'),
  supply('ins_aji_panca', 'INS-018', 'Ají panca molido', 'Abarrotes', 'no_perecible', 'kg', 16, false, 5, 'Mayorista abarrotes', 'Pasta o molido de ají panca.', 'chili paste food'),
  supply('ins_ajo', 'INS-019', 'Ajo molido', 'Verduras', 'perecible', 'kg', 13, false, 2, 'Mercado local', 'Base para aderezo.', 'garlic food'),
  supply('ins_tomate', 'INS-020', 'Tomate', 'Verduras', 'perecible', 'kg', 5.5, false, 2, 'Mercado local', 'Tomate para ensaladas y saltados.', 'tomato food'),
  supply('ins_zanahoria', 'INS-021', 'Zanahoria', 'Verduras', 'perecible', 'kg', 4, false, 2, 'Mercado local', 'Zanahoria fresca.', 'carrot food'),
  supply('ins_lechuga', 'INS-022', 'Lechuga', 'Verduras', 'perecible', 'unidad', 2.5, true, 1, 'Mercado local', 'Lechuga americana o crespa.', 'lettuce food'),
  supply('ins_beterraga', 'INS-023', 'Beterraga', 'Verduras', 'perecible', 'kg', 4.2, false, 2, 'Mercado local', 'Para ensalada cocida.', 'beetroot food'),
  supply('ins_palita', 'INS-024', 'Palta', 'Verduras', 'perecible', 'kg', 11, false, 1, 'Mercado local', 'Palta fuerte para ensaladas y panes.', 'avocado food'),
  supply('ins_aceituna', 'INS-025', 'Aceituna negra', 'Abarrotes', 'no_perecible', 'kg', 16, false, 4, 'Mayorista abarrotes', 'Aceituna para entradas criollas.', 'black olives food'),
  supply('ins_limon', 'INS-026', 'Limón', 'Frutas', 'perecible', 'kg', 7, false, 2, 'Mercado local', 'Limón fresco para marinados.', 'lime fruit food'),
  supply('ins_platano', 'INS-027', 'Plátano de seda', 'Frutas', 'perecible', 'kg', 4.8, false, 2, 'Mercado local', 'Fruta para box lunch y desayunos.', 'banana fruit food'),
  supply('ins_manzana', 'INS-028', 'Manzana', 'Frutas', 'perecible', 'kg', 6.5, false, 2, 'Mercado local', 'Fruta para box lunch.', 'apple fruit food'),
  supply('ins_pan_pulman', 'INS-029', 'Pan de molde', 'Panadería', 'perecible', 'paquete', 9, false, 1, 'Panadería local', 'Paquete para sándwiches.', 'sandwich bread food'),
  supply('ins_pan_frances', 'INS-030', 'Pan francés', 'Panadería', 'perecible', 'unidad', 0.45, false, 1, 'Panadería local', 'Pan fresco para desayunos.', 'bread rolls food'),
  supply('ins_jamon', 'INS-031', 'Jamón inglés', 'Embutidos', 'perecible', 'kg', 24, true, 1, 'Proveedor embutidos', 'Jamón para sándwiches.', 'ham slices food'),
  supply('ins_queso_edam', 'INS-032', 'Queso edam', 'Lácteos y huevos', 'perecible', 'kg', 30, true, 1, 'Proveedor lácteo', 'Queso para sándwiches.', 'edam cheese food'),
  supply('ins_cafe', 'INS-033', 'Café molido', 'Bebidas calientes', 'no_perecible', 'kg', 38, false, 7, 'Mayorista abarrotes', 'Café molido para coffee break.', 'ground coffee food'),
  supply('ins_te_filtrante', 'INS-034', 'Infusiones filtrantes', 'Bebidas calientes', 'no_perecible', 'caja', 12, false, 7, 'Mayorista abarrotes', 'Caja de filtrantes surtidos.', 'tea bags food'),
  supply('ins_azucar', 'INS-035', 'Azúcar blanca', 'Abarrotes', 'no_perecible', 'kg', 4.8, false, 7, 'Mayorista abarrotes', 'Azúcar para bebidas.', 'sugar food'),
  supply('ins_chicha_morada', 'INS-036', 'Chicha morada', 'Bebidas', 'bebida', 'l', 4.5, true, 1, 'Proveedor bebidas', 'Bebida preparada por litro.', 'chicha morada drink'),
  supply('ins_refresco_maracuya', 'INS-037', 'Refresco de maracuyá', 'Bebidas', 'bebida', 'l', 4.2, true, 1, 'Proveedor bebidas', 'Refresco natural por litro.', 'passion fruit juice'),
  supply('ins_agua', 'INS-038', 'Agua de mesa', 'Bebidas', 'bebida', 'l', 2.2, false, 3, 'Mayorista bebidas', 'Agua en bidón o botella.', 'bottled water'),
  supply('ins_servilleta', 'INS-039', 'Servilleta', 'Descartables', 'descartable', 'paquete', 5.5, false, 7, 'Descartables Central', 'Paquete de servilletas.', 'paper napkins'),
  supply('ins_set_descartables', 'INS-040', 'Set de descartables', 'Descartables', 'descartable', 'set', 1.2, false, 7, 'Descartables Central', 'Plato, cubierto y vaso por persona.', 'disposable plates cutlery'),
];

const menus = [
  menu('menu_buffet_criollo', 'MENU-001', 'Buffet criollo', 'buffet', 'Entrada criolla, fondo caliente, guarnición, bebida y set de servicio.', 42, 10, 'peruvian buffet criollo food'),
  menu('menu_coffee_break_empresarial', 'MENU-002', 'Coffee break empresarial', 'coffee_break', 'Café, infusiones, jugos, sándwiches pequeños y bocaditos dulces o salados.', 22, 8, 'corporate coffee break catering'),
  menu('menu_box_lunch_ejecutivo', 'MENU-003', 'Box lunch ejecutivo', 'box_lunch', 'Sándwich, fruta, postre individual, bebida y descartables por invitado.', 28, 8, 'box lunch catering sandwich'),
  menu('menu_matrimonio_andino', 'MENU-004', 'Matrimonio andino', 'buffet', 'Servicio festivo con entrada, plato criollo-andino, guarniciones y bebida.', 48, 12, 'peruvian wedding catering'),
  menu('menu_parrilla_familiar', 'MENU-005', 'Parrilla familiar', 'buffet', 'Carnes a la parrilla, papas, ensaladas, salsas y bebida.', 50, 12, 'barbecue catering food'),
  menu('menu_marino_costeno', 'MENU-006', 'Menú marino costeño', 'buffet', 'Propuesta marina con pescado, guarnición fresca y refresco natural.', 46, 10, 'peruvian seafood catering'),
  menu('menu_desayuno_corporativo', 'MENU-007', 'Desayuno corporativo', 'coffee_break', 'Pan fresco, huevos, queso, mantequilla, café, infusiones y fruta.', 24, 8, 'corporate breakfast catering'),
  menu('menu_bocaditos_gourmet', 'MENU-008', 'Bocaditos gourmet', 'bocaditos', 'Bocaditos salados y dulces para reuniones, inauguraciones o capacitaciones.', 26, 10, 'gourmet appetizers catering'),
  menu('menu_mesa_postres', 'MENU-009', 'Mesa de postres', 'mesa_postres', 'Postres individuales, frutas y montaje visual para eventos sociales.', 20, 10, 'dessert table catering'),
  menu('menu_buffet_vegetariano', 'MENU-010', 'Buffet vegetariano', 'buffet', 'Menú con quinua, verduras, menestras, ensaladas y bebida natural.', 38, 10, 'vegetarian buffet catering'),
];

const recipes = [
  recipe('rec_buffet_criollo_base', 'menu_buffet_criollo', 'Base buffet criollo', 1, 'aji de gallina causa chicha morada', [
    ['ins_pollo', 0.25],
    ['ins_arroz', 0.08],
    ['ins_papa_amarilla', 0.12],
    ['ins_cebolla_roja', 0.04],
    ['ins_aji_amarillo', 0.012],
    ['ins_queso_fresco', 0.025],
    ['ins_leche_evaporada', 0.05],
    ['ins_huevo', 0.5],
    ['ins_aceituna', 0.02],
    ['ins_lechuga', 0.02],
    ['ins_chicha_morada', 0.35],
    ['ins_set_descartables', 1],
  ]),
  recipe('rec_coffee_break_empresarial', 'menu_coffee_break_empresarial', 'Base coffee break empresarial', 1, 'coffee break sandwiches cookies', [
    ['ins_cafe', 0.018],
    ['ins_te_filtrante', 0.02],
    ['ins_pan_pulman', 0.08],
    ['ins_jamon', 0.035],
    ['ins_queso_edam', 0.03],
    ['ins_mantequilla', 0.012],
    ['ins_azucar', 0.02],
    ['ins_refresco_maracuya', 0.25],
    ['ins_servilleta', 0.25],
  ]),
  recipe('rec_box_lunch_ejecutivo', 'menu_box_lunch_ejecutivo', 'Base box lunch ejecutivo', 1, 'box lunch sandwich fruit', [
    ['ins_pan_pulman', 0.1],
    ['ins_pollo', 0.08],
    ['ins_lechuga', 0.15],
    ['ins_manzana', 0.18],
    ['ins_refresco_maracuya', 0.3],
    ['ins_set_descartables', 1],
  ]),
  recipe('rec_matrimonio_andino', 'menu_matrimonio_andino', 'Base matrimonio andino', 1, 'wedding peruvian buffet food', [
    ['ins_res', 0.22],
    ['ins_papa_amarilla', 0.12],
    ['ins_yuca', 0.1],
    ['ins_cebolla_roja', 0.04],
    ['ins_aji_panca', 0.018],
    ['ins_quinua', 0.06],
    ['ins_chicha_morada', 0.35],
    ['ins_set_descartables', 1],
  ]),
  recipe('rec_parrilla_familiar', 'menu_parrilla_familiar', 'Base parrilla familiar', 1, 'barbecue grilled meat salad', [
    ['ins_res', 0.18],
    ['ins_cerdo', 0.12],
    ['ins_pollo', 0.12],
    ['ins_papa_amarilla', 0.14],
    ['ins_lechuga', 0.2],
    ['ins_tomate', 0.06],
    ['ins_refresco_maracuya', 0.35],
    ['ins_set_descartables', 1],
  ]),
  recipe('rec_marino_costeno', 'menu_marino_costeno', 'Base menú marino costeño', 1, 'peruvian seafood fish lunch', [
    ['ins_pescado', 0.24],
    ['ins_limon', 0.04],
    ['ins_cebolla_roja', 0.05],
    ['ins_camote', 0.1],
    ['ins_arroz', 0.06],
    ['ins_lechuga', 0.15],
    ['ins_chicha_morada', 0.3],
    ['ins_set_descartables', 1],
  ]),
  recipe('rec_desayuno_corporativo', 'menu_desayuno_corporativo', 'Base desayuno corporativo', 1, 'corporate breakfast eggs coffee bread', [
    ['ins_pan_frances', 2],
    ['ins_huevo', 1],
    ['ins_queso_fresco', 0.035],
    ['ins_mantequilla', 0.012],
    ['ins_cafe', 0.018],
    ['ins_te_filtrante', 0.02],
    ['ins_platano', 0.12],
    ['ins_azucar', 0.02],
    ['ins_servilleta', 0.2],
  ]),
  recipe('rec_bocaditos_gourmet', 'menu_bocaditos_gourmet', 'Base bocaditos gourmet', 1, 'appetizers catering finger food', [
    ['ins_pan_pulman', 0.06],
    ['ins_jamon', 0.025],
    ['ins_queso_edam', 0.025],
    ['ins_pollo', 0.05],
    ['ins_aceituna', 0.015],
    ['ins_refresco_maracuya', 0.25],
    ['ins_servilleta', 0.25],
  ]),
  recipe('rec_mesa_postres', 'menu_mesa_postres', 'Base mesa de postres', 1, 'dessert table fruit catering', [
    ['ins_mantequilla', 0.02],
    ['ins_huevo', 0.35],
    ['ins_leche_evaporada', 0.08],
    ['ins_azucar', 0.05],
    ['ins_manzana', 0.1],
    ['ins_platano', 0.08],
    ['ins_servilleta', 0.2],
  ]),
  recipe('rec_buffet_vegetariano', 'menu_buffet_vegetariano', 'Base buffet vegetariano', 1, 'vegetarian buffet quinoa salad', [
    ['ins_quinua', 0.08],
    ['ins_frijol', 0.07],
    ['ins_papa_amarilla', 0.12],
    ['ins_palita', 0.05],
    ['ins_lechuga', 0.25],
    ['ins_tomate', 0.06],
    ['ins_zanahoria', 0.05],
    ['ins_beterraga', 0.05],
    ['ins_refresco_maracuya', 0.3],
    ['ins_set_descartables', 1],
  ]),
];

function supply(
  id,
  codigo,
  nombre,
  categoria,
  tipoInsumo,
  unidadCompra,
  costoReferencial,
  requiereFrio,
  diasCompraAntesEvento,
  proveedorNombreSnapshot,
  observaciones,
  query,
) {
  return {
    id,
    codigo,
    nombre,
    categoria,
    tipoInsumo,
    unidadCompra,
    costoReferencial,
    requiereFrio,
    diasCompraAntesEvento,
    proveedorSugeridoId: '',
    proveedorNombreSnapshot,
    activo: true,
    observaciones,
    imagenUrl: photo(query),
  };
}

function menu(
  id,
  codigo,
  nombre,
  tipoServicio,
  descripcion,
  precioPorPersona,
  margenSugerido,
  query,
) {
  return {
    id,
    codigo,
    nombre,
    tipoServicio,
    descripcion,
    precioPorPersona,
    margenSugerido,
    activo: true,
    imagenUrl: photo(query),
  };
}

function recipe(id, menuId, nombre, porcionesBase, query, ingredientPairs) {
  return {
    id,
    menuId,
    nombre,
    porcionesBase,
    activo: true,
    imagenUrl: photo(query),
    ingredientPairs,
  };
}

function profileFor(user, uid, creadoPor) {
  const nombreCompleto = `${user.nombres} ${user.apellidos}`.trim();
  return {
    uid,
    id: uid,
    codigo: user.codigo,
    dni: '',
    nombres: user.nombres,
    apellidos: user.apellidos,
    nombreCompleto,
    nombre: nombreCompleto,
    email: user.email,
    correo: user.email,
    telefono: user.telefono,
    rol: user.rol,
    role: user.rol,
    rolPrincipal: user.rol,
    roles: [user.rol],
    activo: true,
    active: true,
    estado: 'activo',
    direccion: user.direccion,
    tarifaBase: user.tarifaBase,
    especialidad: user.especialidad,
    validadoPorApi: false,
    fechaValidacion: null,
    fechaCreacion: serverTimestamp(),
    fechaActualizacion: serverTimestamp(),
    creadoPor,
    actualizadoPor: creadoPor,
  };
}

async function signInWithCandidates(auth, user) {
  const passwords = [
    user.password,
    ...(user.oldPasswords ?? []),
    ...oldPasswordsToTry,
  ];
  let lastError;

  for (const password of [...new Set(passwords)]) {
    try {
      const credential = await signInWithEmailAndPassword(
        auth,
        user.email,
        password,
      );

      if (password !== user.password) {
        await updatePassword(credential.user, user.password);
        console.log(`PASSWORD UPDATED ${user.email}`);
      }

      return credential.user;
    } catch (error) {
      lastError = error;
    }
  }

  throw lastError;
}

async function withTemporaryAuth(label, callback) {
  const app = initializeApp(firebaseConfig, `${label}-${Date.now()}-${Math.random()}`);
  const auth = getAuth(app);

  try {
    return await callback(auth);
  } finally {
    await deleteApp(app);
  }
}

async function ensureTargetAuthUser(user) {
  return withTemporaryAuth(`ensure-${user.codigo}`, async (auth) => {
    try {
      const authUser = await signInWithCandidates(auth, user);
      return authUser.uid;
    } catch (signInError) {
      const canCreate =
        signInError.code === 'auth/user-not-found' ||
        signInError.code === 'auth/invalid-credential';

      if (!canCreate) {
        throw signInError;
      }

      const credential = await createUserWithEmailAndPassword(
        auth,
        user.email,
        user.password,
      );
      console.log(`AUTH CREATED ${user.email}`);
      return credential.user.uid;
    }
  });
}

async function deleteLegacyAuthUsers() {
  const exportCandidates = [
    path.join(rootDir, 'firebase_auth_export_after.json'),
    path.join(rootDir, 'firebase_auth_export_before.json'),
  ];
  const exportPath = exportCandidates.find((candidate) => existsSync(candidate));

  if (!exportPath) {
    console.log('AUTH CLEANUP SKIPPED no existe firebase_auth_export_before.json');
    return { deleted: [], skipped: [] };
  }

  const exported = JSON.parse(readFileSync(exportPath, 'utf8'));
  const authUsers = Array.isArray(exported.users) ? exported.users : [];
  const deleted = [];
  const skipped = [];

  for (const authUser of authUsers) {
    const email = String(authUser.email ?? '').trim();

    if (!email || targetEmails.has(email)) {
      continue;
    }

    let removed = false;
    let lastCode = '';

    for (const password of oldPasswordsToTry) {
      try {
        await withTemporaryAuth(`delete-${email.replace(/[^a-z0-9]/gi, '-')}`, async (auth) => {
          const credential = await signInWithEmailAndPassword(
            auth,
            email,
            password,
          );
          await deleteUser(credential.user);
        });

        deleted.push(email);
        removed = true;
        console.log(`AUTH DELETED ${email}`);
        break;
      } catch (error) {
        lastCode = error.code ?? error.message;
      }
    }

    if (!removed) {
      skipped.push({ email, reason: lastCode || 'password-unknown' });
      console.log(`AUTH SKIPPED ${email} (${lastCode || 'password-unknown'})`);
    }
  }

  return { deleted, skipped };
}

async function pruneNonTargetProfiles(db) {
  const snapshot = await getDocs(collection(db, 'usuarios'));
  let deleted = 0;

  for (const userDoc of snapshot.docs) {
    const data = userDoc.data();
    const email = String(data.email ?? data.correo ?? '').trim();

    if (email && targetEmails.has(email)) {
      continue;
    }

    await deleteDoc(doc(db, 'usuarios', userDoc.id));
    deleted += 1;
  }

  return deleted;
}

async function seedDocuments(db, adminUid) {
  const batch = writeBatch(db);

  for (const item of documents) {
    batch.set(
      doc(db, 'validacionesDocumentos', item.id),
      {
        ...item,
        validado: true,
        fuente: 'Validación local',
        mensaje: 'Documento validado correctamente.',
        consultadoPor: adminUid,
        fechaConsulta: serverTimestamp(),
      },
      { merge: true },
    );
  }

  await batch.commit();
}

async function seedMenusRecipesSupplies(db, adminUid) {
  const suppliesById = new Map(supplies.map((item) => [item.id, item]));

  for (const item of supplies) {
    await setDoc(
      doc(db, 'insumosMaestros', item.id),
      {
        ...item,
        fotoUrl: item.imagenUrl,
        creadoPor: adminUid,
        actualizadoPor: adminUid,
        fechaCreacion: serverTimestamp(),
        fechaActualizacion: serverTimestamp(),
      },
      { merge: true },
    );
  }

  for (const item of menus) {
    await setDoc(
      doc(db, 'menus', item.id),
      {
        ...item,
        fotoUrl: item.imagenUrl,
        creadoPor: adminUid,
        actualizadoPor: adminUid,
        fechaCreacion: serverTimestamp(),
        fechaActualizacion: serverTimestamp(),
      },
      { merge: true },
    );
  }

  for (const item of recipes) {
    const ingredientes = item.ingredientPairs.map(([supplyId, cantidad]) => {
      const found = suppliesById.get(supplyId);

      if (!found) {
        throw new Error(`La receta ${item.id} referencia un insumo inexistente: ${supplyId}`);
      }

      return {
        supplyId,
        nombre: found.nombre,
        tipoInsumo: found.tipoInsumo,
        cantidadPorPorcion: cantidad,
        unidad: found.unidadCompra,
        costoReferencial: found.costoReferencial,
      };
    });

    await setDoc(
      doc(db, 'recetas', item.id),
      {
        id: item.id,
        menuId: item.menuId,
        nombre: item.nombre,
        porcionesBase: item.porcionesBase,
        ingredientes,
        activo: item.activo,
        imagenUrl: item.imagenUrl,
        fotoUrl: item.imagenUrl,
        creadoPor: adminUid,
        actualizadoPor: adminUid,
        fechaCreacion: serverTimestamp(),
        fechaActualizacion: serverTimestamp(),
      },
      { merge: true },
    );
  }
}

async function main() {
  const app = initializeApp(firebaseConfig, 'pmv-repair-main');
  const auth = getAuth(app);
  const db = getFirestore(app);

  try {
    const adminUserConfig = targetUsers[0];
    const adminAuthUser = await signInWithCandidates(auth, adminUserConfig);
    const adminUid = adminAuthUser.uid;

    await setDoc(
      doc(db, 'usuarios', adminUid),
      profileFor(adminUserConfig, adminUid, adminUid),
      { merge: true },
    );
    console.log(`PROFILE UPSERT ${adminUserConfig.email} uid=${adminUid}`);

    const authCleanup = await deleteLegacyAuthUsers();

    for (const targetUser of targetUsers.slice(1)) {
      const uid = await ensureTargetAuthUser(targetUser);
      await setDoc(
        doc(db, 'usuarios', uid),
        profileFor(targetUser, uid, adminUid),
        { merge: true },
      );
      console.log(`PROFILE UPSERT ${targetUser.email} uid=${uid}`);
    }

    const deletedProfiles = await pruneNonTargetProfiles(db);
    await seedDocuments(db, adminUid);
    await seedMenusRecipesSupplies(db, adminUid);

    console.log('');
    console.log('RESUMEN PMV');
    console.log(`Usuarios objetivo: ${targetUsers.length}`);
    console.log(`Autenticaciones antiguas eliminadas: ${authCleanup.deleted.length}`);
    console.log(`Autenticaciones antiguas pendientes: ${authCleanup.skipped.length}`);
    console.log(`Perfiles Firestore no PMV eliminados: ${deletedProfiles}`);
    console.log(`Validaciones DNI/RUC sembradas: ${documents.length}`);
    console.log(`Menús sembrados: ${menus.length}`);
    console.log(`Recetas sembradas: ${recipes.length}`);
    console.log(`Insumos sembrados: ${supplies.length}`);

    if (authCleanup.skipped.length > 0) {
      console.log('');
      console.log('PENDIENTE EN FIREBASE AUTH');
      for (const item of authCleanup.skipped) {
        console.log(`- ${item.email}: ${item.reason}`);
      }
      console.log(
        'Estos correos requieren eliminación manual en Firebase Console o credenciales Admin SDK porque no se conoce su contraseña.',
      );
    }
  } finally {
    await deleteApp(app);
  }
}

main().catch((error) => {
  console.error('ERROR PMV:', error);
  process.exitCode = 1;
});
