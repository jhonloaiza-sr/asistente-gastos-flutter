// Importamos los componentes visuales Material de Flutter.
import 'package:flutter/material.dart';

// Importamos nuestra pantalla de chat desde 'pantalla_chat.dart'.
import 'pantallas/pantalla_chat.dart';

// Importamos la URL privada del servidor desde 'config_servidor.dart'.
import 'config_servidor.dart';

// Importamos nuestro servicio HTTP desde 'api_service.dart'.
import 'servicios/api_service.dart';

// Función principal 'main()': es el punto de entrada donde arranca toda app en Flutter.
void main() {
  // Ejecutamos el widget raíz de nuestra aplicación llamando a 'runApp'.
  runApp(const MiAppFinanciera());
  // Cerramos 'main'.
}

// Definimos 'MiAppFinanciera' como StatelessWidget (una envoltura fija que arranca la app).
class MiAppFinanciera extends StatelessWidget {
  // Constructor constante de la app raíz.
  const MiAppFinanciera({super.key});

  // El método 'build' configura el tema visual y define qué pantalla abre primero.
  @override
  // Construimos el árbol raíz usando 'MaterialApp'.
  Widget build(BuildContext context) {
    // Reemplaza 'TU_IP_AQUI' por la IPv4 de tu PC que sacaste con 'ipconfig' (ej. 'http://192.168.1.15:8000').
    final api = ApiService(urlBase: urlServidor);

    // 'MaterialApp' configura título, colores y la pantalla inicial ('home') de la aplicación.
    return MaterialApp(
      // Ocultamos la cinta roja que dice 'DEBUG' arriba a la derecha.
      debugShowCheckedModeBanner: false,
      // Título interno de la aplicación en Android.
      title: 'Asistente Financiero',
      // Activamos Material Design 3 con un color semilla verde financiero.
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      // Le decimos que la primera pantalla al abrir la app sea 'PantallaChat', entregándole 'api'.
      home: PantallaChat(api: api),
      // Cerramos 'MaterialApp'.
    );
    // Cerramos 'build'.
  }
  // Cerramos 'MiAppFinanciera'.
}
