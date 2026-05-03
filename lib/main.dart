import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const Color miColorApp = Color(0xFF9A36A0);

    return MaterialApp(
      title: 'Gestor de Lonas ERP',
      theme: ThemeData(
        primaryColor: miColorApp,
        colorScheme: ColorScheme.fromSwatch().copyWith(
          primary: miColorApp,
          secondary: miColorApp,
        ),
        useMaterial3: false,
        scaffoldBackgroundColor: Colors.grey[100],
      ),
      home: const RoleChecker(),
    );
  }
}

// ==========================================
// 1. VERIFICADOR DE IDENTIDAD EN LA NUBE
// ==========================================
class RoleChecker extends StatelessWidget {
  const RoleChecker({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (!authSnapshot.hasData) return const LoginScreen();

        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance.collection('usuarios').doc(authSnapshot.data!.uid).get(),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFF9A36A0))));
            }
            if (userSnapshot.hasData && userSnapshot.data!.exists) {
              String rolGuardado = userSnapshot.data!['rol'];
              return MainNavigator(rol: rolGuardado);
            }
            FirebaseAuth.instance.signOut();
            return const LoginScreen();
          },
        );
      },
    );
  }
}

// ==========================================
// 2. INICIO DE SESIÓN Y REGISTRO SEGURO
// ==========================================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isLogin = true;
  String _rolSeleccionado = 'Ventas'; 

  Future<void> _submit() async {
    try {
      if (_isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(email: _email.text.trim(), password: _password.text.trim());
      } else {
        UserCredential cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: _email.text.trim(), password: _password.text.trim());
        await FirebaseFirestore.instance.collection('usuarios').doc(cred.user!.uid).set({
          'email': _email.text.trim(),
          'rol': _rolSeleccionado,
        });
      }
    } catch (e) {
      if (!mounted) return; 
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.satellite_alt, size: 80, color: Color(0xFF9A36A0)),
              const SizedBox(height: 20),
              const Text('Sistema de Gestión de Lonas', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 30),
              
              if (!_isLogin)
                Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: DropdownButtonFormField<String>(
                    initialValue: _rolSeleccionado, 
                    decoration: const InputDecoration(labelText: 'Asignar Rol Inicial', border: OutlineInputBorder()),
                    items: ['Ventas', 'Almacén', 'Cuadrilla'].map((rol) => DropdownMenuItem(value: rol, child: Text(rol))).toList(),
                    onChanged: (val) => setState(() => _rolSeleccionado = val!),
                  ),
                ),

              TextField(controller: _email, decoration: const InputDecoration(labelText: 'Correo', border: OutlineInputBorder(), prefixIcon: Icon(Icons.email))),
              const SizedBox(height: 15),
              TextField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña', border: OutlineInputBorder(), prefixIcon: Icon(Icons.lock))),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF9A36A0), padding: const EdgeInsets.all(15)), 
                  onPressed: _submit, 
                  child: Text(_isLogin ? 'Iniciar Sesión' : 'Registrar Nuevo Usuario', style: const TextStyle(fontSize: 16))
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _isLogin = !_isLogin), 
                child: Text(_isLogin ? 'Crear nueva cuenta' : 'Ya tengo cuenta, iniciar sesión', style: const TextStyle(color: Color(0xFF9A36A0)))
              )
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// 3. NAVEGADOR PRINCIPAL DINÁMICO
// ==========================================
class MainNavigator extends StatefulWidget {
  final String rol; 
  const MainNavigator({super.key, required this.rol});

  @override
  State<MainNavigator> createState() => _MainNavigatorState();
}

class _MainNavigatorState extends State<MainNavigator> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    List<Widget> pantallas = [];
    List<BottomNavigationBarItem> items = [];

    if (widget.rol == 'Ventas') {
      pantallas = [const DashboardTab(), OrdenesTab(rol: widget.rol), HistorialTab(rol: widget.rol)];
      items = const [
        BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Resumen'),
        BottomNavigationBarItem(icon: Icon(Icons.list_alt), label: 'Órdenes'),
        BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Historial'),
      ];
    } else if (widget.rol == 'Almacén') {
      pantallas = [const AlmacenTab()];
      items = const [BottomNavigationBarItem(icon: Icon(Icons.inventory), label: 'Almacén')];
    } else if (widget.rol == 'Cuadrilla') {
      pantallas = [OrdenesTab(rol: widget.rol), HistorialTab(rol: widget.rol)];
      items = const [
        BottomNavigationBarItem(icon: Icon(Icons.list_alt), label: 'Órdenes'),
        BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Historial'),
      ];
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Panel: ${widget.rol}'),
        backgroundColor: const Color(0xFF9A36A0),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout), 
            onPressed: () => FirebaseAuth.instance.signOut(),
          )
        ],
      ),
      body: pantallas[_currentIndex],
      floatingActionButton: widget.rol == 'Ventas' ? FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const FormScreen())),
        backgroundColor: const Color(0xFF9A36A0),
        icon: const Icon(Icons.add),
        label: const Text('Lona'),
      ) : null,
      bottomNavigationBar: items.length > 1 ? BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: const Color(0xFF9A36A0),
        unselectedItemColor: Colors.grey,
        onTap: (index) => setState(() => _currentIndex = index),
        items: items,
      ) : null,
    );
  }
}

// ==========================================
// 4. MÓDULOS DE INTERFAZ (TABS)
// ==========================================

class DashboardTab extends StatelessWidget {
  const DashboardTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseFirestore.instance.collection('lonas').where('estado', isEqualTo: 'Pendiente').snapshots(),
      builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        int pendientes = snapshot.data!.docs.length;

        var docs = snapshot.data!.docs;
        docs.sort((a, b) => a['fecha'].toString().compareTo(b['fecha'].toString()));

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: const Color(0xFF9A36A0),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Text('RESUMEN DE ACTIVIDAD', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Text('$pendientes Lonas Pendientes', style: const TextStyle(color: Colors.white, fontSize: 24)),
                  ],
                ),
              ),
            ),
            const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text('Alertas de Instalación', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            if (pendientes == 0) const Text('No hay alertas urgentes.'),
            ...docs.map((doc) {
              return ListTile(
                leading: const Icon(Icons.warning, color: Colors.amber),
                title: Text('Pendiente: ${doc['cliente']}'),
                subtitle: Text('Programado: ${doc['fecha']}'),
              );
            }) 
          ],
        );
      },
    );
  }
}

class OrdenesTab extends StatelessWidget {
  final String rol;
  const OrdenesTab({super.key, required this.rol});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseFirestore.instance.collection('lonas').where('estado', isEqualTo: 'Pendiente').snapshots(),
      builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        
        var docs = snapshot.data!.docs;
        if (rol == 'Cuadrilla') {
          docs = docs.where((doc) => doc['almacen'] == 'Disponible').toList();
        }

        if (docs.isEmpty) {
          return Center(child: Text(rol == 'Cuadrilla' ? 'No hay órdenes liberadas por almacén.' : 'No hay instalaciones pendientes.'));
        }

        docs.sort((a, b) => a['fecha'].toString().compareTo(b['fecha'].toString()));

        return ListView(
          padding: const EdgeInsets.all(10),
          children: docs.map((doc) => LonaCardWidget(doc: doc, rol: rol)).toList(),
        );
      },
    );
  }
}

class AlmacenTab extends StatelessWidget {
  const AlmacenTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseFirestore.instance.collection('lonas').where('estado', isEqualTo: 'Pendiente').snapshots(),
      builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.docs.isEmpty) return const Center(child: Text('No hay lonas futuras registradas.'));

        var docs = snapshot.data!.docs;
        docs.sort((a, b) => a['fecha'].toString().compareTo(b['fecha'].toString()));

        return ListView(
          padding: const EdgeInsets.all(10),
          children: docs.map((doc) {
            bool disponible = doc['almacen'] == 'Disponible';
            return Card(
              child: SwitchListTile(
                title: Text('${doc['cliente']} - ${doc['sitio']}'),
                subtitle: Text('Fecha a instalar: ${doc['fecha']}'),
                value: disponible,
                activeThumbColor: const Color(0xFF9A36A0), 
                onChanged: (bool val) {
                  FirebaseFirestore.instance.collection('lonas').doc(doc.id).update({
                    'almacen': val ? 'Disponible' : 'No disponible'
                  });
                },
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class HistorialTab extends StatelessWidget {
  final String rol;
  const HistorialTab({super.key, required this.rol});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseFirestore.instance.collection('lonas').where('estado', isEqualTo: 'Instalada').snapshots(),
      builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.docs.isEmpty) return const Center(child: Text('El historial está vacío.'));

        var docs = snapshot.data!.docs;
        docs.sort((a, b) => b['fecha'].toString().compareTo(a['fecha'].toString())); 

        return ListView(
          padding: const EdgeInsets.all(10),
          children: docs.map((doc) => LonaCardWidget(doc: doc, rol: rol)).toList(),
        );
      },
    );
  }
}

// ==========================================
// 5. TARJETA INTELIGENTE CON REGLAS ESTRICTAS
// ==========================================
class LonaCardWidget extends StatelessWidget {
  final QueryDocumentSnapshot doc;
  final String rol;
  const LonaCardWidget({super.key, required this.doc, required this.rol});

  @override
  Widget build(BuildContext context) {
    Widget? botonAccion;

    if (rol == 'Ventas' && doc['estado'] != 'Instalada') {
      botonAccion = IconButton(
        icon: const Icon(Icons.calendar_month, color: Color(0xFF9A36A0)),
        onPressed: () async {
          DateTime inicial = DateTime.tryParse(doc['fecha']) ?? DateTime.now();
          final DateTime? nuevaFecha = await showDatePicker(
            context: context,
            initialDate: inicial,
            firstDate: DateTime(2020),
            lastDate: DateTime(2030),
            builder: (context, child) {
              return Theme(
                data: Theme.of(context).copyWith(colorScheme: const ColorScheme.light(primary: Color(0xFF9A36A0))),
                child: child!,
              );
            },
          );
          if (nuevaFecha != null) {
            FirebaseFirestore.instance.collection('lonas').doc(doc.id).update({'fecha': DateFormat('yyyy-MM-dd').format(nuevaFecha)});
          }
        },
      );
    } 
    else if (rol == 'Cuadrilla' && doc['estado'] == 'Pendiente') {
      botonAccion = IconButton(
        icon: const Icon(Icons.check_circle, color: Colors.green, size: 30),
        tooltip: 'Marcar como Instalada',
        onPressed: () {
          FirebaseFirestore.instance.collection('lonas').doc(doc.id).update({'estado': 'Instalada'});
        },
      );
    }

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(
          Icons.image,
          color: doc['estado'] == 'Instalada' ? Colors.green : (doc['estado'] == 'Pendiente' ? Colors.orange : Colors.grey),
        ),
        title: Text('${doc['cliente']} - ${doc['sitio']}', style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('Fecha: ${doc['fecha']}\nEstado: ${doc['estado']}\nAlmacén: ${doc['almacen']}'),
        isThreeLine: true,
        trailing: botonAccion,
      ),
    );
  }
}

// ==========================================
// 6. FORMULARIO DE REGISTRO
// ==========================================
class FormScreen extends StatefulWidget {
  const FormScreen({super.key});

  @override
  State<FormScreen> createState() => _FormScreenState();
}

class _FormScreenState extends State<FormScreen> {
  final _clienteController = TextEditingController();
  final _sitioController = TextEditingController();
  DateTime _fechaSeleccionada = DateTime.now();

  Future<void> _seleccionarFecha(BuildContext context) async {
    final DateTime? seleccion = await showDatePicker(
      context: context, 
      initialDate: _fechaSeleccionada, 
      firstDate: DateTime(2020), 
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(colorScheme: const ColorScheme.light(primary: Color(0xFF9A36A0))),
          child: child!,
        );
      },
    );
    if (seleccion != null) setState(() => _fechaSeleccionada = seleccion);
  }

  Future<void> _guardarLona() async {
    if (_clienteController.text.isNotEmpty && _sitioController.text.isNotEmpty) {
      await FirebaseFirestore.instance.collection('lonas').add({
        'cliente': _clienteController.text,
        'sitio': _sitioController.text,
        'fecha': DateFormat('yyyy-MM-dd').format(_fechaSeleccionada),
        'estado': 'Pendiente',
        'almacen': 'No disponible',
      });
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registrar Nueva Lona'), backgroundColor: const Color(0xFF9A36A0)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(controller: _clienteController, decoration: const InputDecoration(labelText: 'Cliente', border: OutlineInputBorder())),
            const SizedBox(height: 15),
            TextField(controller: _sitioController, decoration: const InputDecoration(labelText: 'Sitio / Ubicación', border: OutlineInputBorder())),
            const SizedBox(height: 20),
            const Text('Fecha de instalación:', style: TextStyle(fontWeight: FontWeight.bold)),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(DateFormat('yyyy-MM-dd').format(_fechaSeleccionada)),
              trailing: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF9A36A0)),
                onPressed: () => _seleccionarFecha(context), 
                icon: const Icon(Icons.calendar_month), 
                label: const Text('Programar')
              ),
            ),
            const Divider(),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF9A36A0), padding: const EdgeInsets.all(15)),
                onPressed: _guardarLona,
                child: const Text('Guardar Registro', style: TextStyle(fontSize: 18)),
              ),
            )
          ],
        ),
      ),
    );
  }
}