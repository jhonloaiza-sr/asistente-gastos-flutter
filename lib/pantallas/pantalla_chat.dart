// Importamos 'image_picker' para abrir la cámara o galería del celular.
import 'package:image_picker/image_picker.dart';

// Importamos 'path_provider' para encontrar la carpeta temporal segura del teléfono.
import 'package:path_provider/path_provider.dart';

// Importamos 'record' para grabar notas de voz con el micrófono del celular.
import 'package:record/record.dart';

// Importamos los componentes visuales estándar (Material Design) de Flutter.
import 'package:flutter/material.dart';

// Importamos nuestro servicio HTTP desde 'api_service.dart'.
import '../servicios/api_service.dart';

// Definimos 'PantallaChat' como StatefulWidget (una pantalla que se redibuja cuando llegan mensajes nuevos).
class PantallaChat extends StatefulWidget {
  // Recibimos el objeto 'api' ya configurado para hablar con el servidor FastAPI.
  final ApiService api;

  // Constructor de la pantalla; 'super.key' es un identificador interno de Flutter.
  const PantallaChat({super.key, required this.api});

  // Creamos el objeto de estado que guardará la lista de mensajes y manejará los clics.
  @override
  // Conectamos este widget con su clase de estado privada '_PantallaChatState'.
  State<PantallaChat> createState() => _PantallaChatState();
  // Cerramos la clase 'PantallaChat'.
}

// Definimos la clase de estado privada ('_') donde vive la memoria visual de la pantalla.
class _PantallaChatState extends State<PantallaChat> {
  // Controlador para leer y limpiar el texto que escribes en la caja de mensaje.
  final TextEditingController _controladorTexto = TextEditingController();
  // Lista de mensajes del chat; cada mensaje es un mapa con 'emisor' ('tu' o 'ia') y 'texto'.
  final List<Map<String, String>> _mensajes = [];
  // Bandera para mostrar una barra de carga mientras la RTX 4060 está pensando.
  bool _cargando = false;
  // Creamos el selector de imágenes de 'image_picker'.
  final ImagePicker _selector = ImagePicker();
  // Creamos el grabador de audio de 'record'.
  final AudioRecorder _grabador = AudioRecorder();
  // Bandera para saber si el micrófono está grabando en este momento.
  bool _grabando = false;

  // Método que abre la cámara (o galería) y envía la foto tomada a POST /recibo.
  Future<void> _enviarFotoRecibo(ImageSource origen) async {
    // Si ya está procesando otra petición, esperamos.
    if (_cargando || _grabando) return;
    // Limitamos el tamaño a 1280px para que los recibos se lean nítidos sin exceder tokens en Ollama.
    final XFile? foto = await _selector.pickImage(
      source: origen,
      imageQuality: 85,
      maxWidth: 1280,
      maxHeight: 1280,
    );
    // Si el usuario canceló sin tomar foto, salimos sin hacer nada.
    if (foto == null) return;

    // Mostramos en el chat que se envió una imagen y activamos la barra de carga.
    setState(() {
      // Agregamos burbuja tuya avisando que enviaste un recibo.
      _mensajes.add({'emisor': 'tu', 'texto': '📷 [Foto de recibo enviada]'});
      // Activamos la barra de carga.
      _cargando = true;
      // Cerramos 'setState'.
    });

    // Enviamos la ruta de la foto al backend FastAPI (qwen3.5:9b Visión + MySQL).
    final String respuesta = await widget.api.enviarRecibo(foto.path);
    // Verificamos que la pantalla siga montada.
    if (!mounted) return;
    // Mostramos la respuesta del agente y quitamos la barra de carga.
    setState(() {
      // Añadimos el resultado leído y guardado en MySQL.
      _mensajes.add({'emisor': 'ia', 'texto': respuesta});
      // Apagamos la barra de carga.
      _cargando = false;
      // Cerramos 'setState'.
    });
    // Cerramos '_enviarFotoRecibo'.
  }

  // Método que inicia la grabación al primer toque y la detiene/envía al segundo toque.
  Future<void> _alternarGrabacion() async {
    // Si está cargando una respuesta previa y no estamos grabando, salimos.
    if (_cargando && !_grabando) return;

    // Si NO está grabando todavía, pedimos permiso e iniciamos grabación en '.m4a'.
    if (!_grabando) {
      // Verificamos/pedimos permiso de micrófono en Android.
      final bool tienePermiso = await _grabador.hasPermission();
      // Si el usuario rechazó el permiso, avisamos en el chat.
      if (!tienePermiso) {
        // Mostramos aviso en pantalla.
        setState(
          () => _mensajes.add({
            'emisor': 'ia',
            'texto': 'Necesito permiso de micrófono para escucharte.',
          }),
        );
        // Salimos sin grabar.
        return;
        // Cerramos el bloque if.
      }
      // Buscamos la carpeta temporal segura dentro del teléfono.
      final carpetaTemp = await getTemporaryDirectory();
      // Construimos la ruta donde se guardará temporalmente la nota de voz.
      final String rutaAudio = '${carpetaTemp.path}/nota_voz.m4a';
      // Iniciamos la grabación en formato AAC (.m4a, compatible con faster-whisper).
      await _grabador.start(const RecordConfig(), path: rutaAudio);
      // Cambiamos la bandera para que el botón del micrófono se ponga rojo.
      setState(() => _grabando = true);
      // Si YA estaba grabando, detenemos el micrófono y enviamos el audio a FastAPI.
    } else {
      // Detenemos el grabador y recuperamos la ruta del archivo grabado.
      final String? rutaGrabada = await _grabador.stop();
      // Actualizamos la interfaz apagando la grabación y encendiendo la barra de carga.
      setState(() {
        // Apagamos la bandera de grabación.
        _grabando = false;
        // Si sí se grabó un archivo válido, mostramos burbuja y barra de carga.
        if (rutaGrabada != null) {
          // Agregamos burbuja tuya avisando que enviaste un audio.
          _mensajes.add({'emisor': 'tu', 'texto': '🎤 [Nota de voz enviada]'});
          // Activamos la barra de carga.
          _cargando = true;
          // Cerramos el if interno.
        }
        // Cerramos 'setState'.
      });

      // Si no se generó archivo válido, salimos.
      if (rutaGrabada == null) return;
      // Subimos la nota de voz a POST /audio en tu PC (Whisper + LangChain + MySQL).
      final String respuesta = await widget.api.enviarAudio(rutaGrabada);
      // Verificamos que la pantalla siga abierta.
      if (!mounted) return;
      // Mostramos la transcripción + respuesta final de la IA y apagamos la carga.
      setState(() {
        // Añadimos el resultado al chat.
        _mensajes.add({'emisor': 'ia', 'texto': respuesta});
        // Apagamos la barra de carga.
        _cargando = false;
        // Cerramos 'setState'.
      });
      // Cerramos el bloque else.
    }
    // Cerramos '_alternarGrabacion'.
  }

  // Método que se ejecuta al presionar Enviar: manda tu texto a FastAPI y muestra la respuesta.
  Future<void> _enviarPregunta() async {
    // Leemos el texto quitando espacios sobrantes en los bordes.
    final String texto = _controladorTexto.text.trim();
    // Si está vacío o ya estamos esperando una respuesta, salimos sin hacer nada.
    if (texto.isEmpty || _cargando || _grabando) return;

    // 'setState' avisa a Flutter que debe redibujar la pantalla con los nuevos cambios.
    setState(() {
      // Agregamos tu mensaje a la lista visual.
      _mensajes.add({'emisor': 'tu', 'texto': texto});
      // Activamos el indicador de carga.
      _cargando = true;
      // Limpiamos la caja de texto para el siguiente mensaje.
      _controladorTexto.clear();
      // Cerramos el bloque 'setState'.
    });

    // Llamamos de forma asíncrona a 'widget.api.preguntar(texto)' esperando la respuesta de FastAPI.
    final String respuesta = await widget.api.preguntar(texto);

    // Si el usuario cerró esta pantalla mientras esperaba, no intentamos redibujarla.
    if (!mounted) return;
    // Redibujamos la pantalla mostrando la respuesta y quitando la barra de carga.
    setState(() {
      // Agregamos la respuesta del asistente al chat.
      _mensajes.add({'emisor': 'ia', 'texto': respuesta});
      // Apagamos el indicador de carga.
      _cargando = false;
      // Cerramos el bloque 'setState'.
    });
    // Cerramos '_enviarPregunta'.
  }

  // Método que consulta rápido GET /tarjetas al tocar el ícono de tarjeta arriba a la derecha.
  Future<void> _verTarjetas() async {
    // Si ya está cargando otra consulta, esperamos.
    if (_cargando || _grabando) return;
    // Activamos la barra de carga.
    setState(() => _cargando = true);
    // Consultamos directo el endpoint rápido de MySQL.
    final String reporte = await widget.api.obtenerTarjetas();
    // Verificamos que la pantalla siga abierta.
    if (!mounted) return;
    // Mostramos el reporte como un mensaje del asistente en el chat y quitamos la carga.
    setState(() {
      // Añadimos el reporte de tarjetas al historial visual.
      _mensajes.add({'emisor': 'ia', 'texto': 'Estado de Tarjetas:\n$reporte'});
      // Apagamos la barra de carga.
      _cargando = false;
      // Cerramos 'setState'.
    });
    // Cerramos '_verTarjetas'.
  }

  // Liberamos la memoria del controlador de texto y del grabador cuando se destruya esta pantalla.
  @override
  // Sobrescribimos 'dispose' para limpiar recursos.
  void dispose() {
    // Limpiamos el controlador de texto.
    _controladorTexto.dispose();
    // Liberamos el grabador de audio.
    _grabador.dispose();
    // Llamamos al 'dispose' original de la clase padre.
    super.dispose();
    // Cerramos 'dispose'.
  }

  // El método 'build' dibuja toda la interfaz gráfica cada vez que cambia el estado.
  @override
  // Recibe el contexto visual de Flutter y devuelve el árbol de widgets.
  Widget build(BuildContext context) {
    // 'Scaffold' es el esqueleto clásico de una pantalla móvil (barra arriba + cuerpo).
    return Scaffold(
      // Barra superior de la app con el título y un botón rápido para ver tarjetas.
      appBar: AppBar(
        // Título visible arriba.
        title: const Text('Asistente Financiero'),
        // Lista de botones a la derecha de la barra superior.
        actions: [
          // Botón con ícono de tarjeta que consulta GET /tarjetas al instante.
          IconButton(
            icon: const Icon(Icons.credit_card),
            tooltip: 'Ver tarjetas',
            onPressed: _verTarjetas,
          ),
          // Cerramos la lista de acciones.
        ],
        // Cerramos 'AppBar'.
      ),
      // Cuerpo vertical principal: barra de carga + lista de chat + caja de escribir abajo.
      body: Column(
        // Lista de bloques verticales.
        children: [
          // Si está cargando, mostramos una barrita animada delgada arriba.
          if (_cargando) const LinearProgressIndicator(),
          // 'Expanded' hace que la lista de mensajes ocupe todo el espacio disponible en pantalla.
          Expanded(
            // 'ListView.builder' construye eficientemente cada burbuja de chat.
            child: ListView.builder(
              // Espaciado interno alrededor de la lista.
              padding: const EdgeInsets.all(12),
              // Cantidad total de mensajes a dibujar.
              itemCount: _mensajes.length,
              // Función que dibuja un mensaje individual según su índice.
              itemBuilder: (context, index) {
                // Obtenemos el mensaje actual.
                final msg = _mensajes[index];
                // Verificamos si lo envió el usuario ('tu') o la IA ('ia').
                final bool esTu = msg['emisor'] == 'tu';
                // Alineamos a la derecha si es tuyo, o a la izquierda si es de la IA.
                return Align(
                  // Derecha para ti, izquierda para el asistente.
                  alignment: esTu
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  // Contenedor con fondo de color y bordes redondeados tipo burbuja de WhatsApp.
                  child: Container(
                    // Separación vertical entre burbujas.
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    // Relleno interno del texto dentro de la burbuja.
                    padding: const EdgeInsets.all(12),
                    // Decoración visual: azul suave para ti, gris claro para la IA, esquinas redondeadas.
                    decoration: BoxDecoration(
                      // Color según quién envió el mensaje.
                      color: esTu ? Colors.blue.shade100 : Colors.grey.shade200,
                      // Esquinas redondeadas de 12 píxeles.
                      borderRadius: BorderRadius.circular(12),
                      // Cerramos 'BoxDecoration'.
                    ),
                    // Texto del mensaje con tamaño legible.
                    child: Text(
                      msg['texto'] ?? '',
                      style: const TextStyle(fontSize: 15),
                    ),
                    // Cerramos 'Container'.
                  ),
                  // Cerramos 'Align'.
                );
                // Cerramos 'itemBuilder'.
              },
              // Cerramos 'ListView.builder'.
            ),
            // Cerramos 'Expanded'.
          ),
          // 'SafeArea' evita que la caja de escribir quede tapada por la barra inferior de Android.
          SafeArea(
            // Margen alrededor de la barra inferior de entrada.
            child: Padding(
              // Espacio de 8 píxeles en todos los lados.
              padding: const EdgeInsets.all(8),
              // Fila horizontal: cámara + galería + micrófono + caja de texto + botón enviar.
              child: Row(
                // Elementos de izquierda a derecha.
                children: [
                  // Botón para tomar foto directa con la cámara del celular.
                  IconButton(
                    icon: const Icon(Icons.camera_alt),
                    tooltip: 'Tomar foto de recibo',
                    onPressed: () => _enviarFotoRecibo(ImageSource.camera),
                  ),
                  // Botón para elegir una captura o recibo de la galería.
                  IconButton(
                    icon: const Icon(Icons.photo_library),
                    tooltip: 'Elegir de galería',
                    onPressed: () => _enviarFotoRecibo(ImageSource.gallery),
                  ),
                  // Botón de micrófono: cambia a rojo mientras graba y se detiene al volver a tocar.
                  IconButton(
                    // Muestra ícono de parada rojo si está grabando, o micrófono normal si está en reposo.
                    icon: Icon(
                      _grabando ? Icons.stop_circle : Icons.mic,
                      color: _grabando ? Colors.red : null,
                    ),
                    // Texto de ayuda al mantener presionado.
                    tooltip: _grabando
                        ? 'Detener y enviar'
                        : 'Grabar nota de voz',
                    // Conectamos con '_alternarGrabacion'.
                    onPressed: _alternarGrabacion,
                    // Cerramos 'IconButton'.
                  ),
                  // 'Expanded' estira el campo de texto para llenar el ancho disponible.
                  Expanded(
                    // Campo de texto donde escribes tu pregunta o gasto.
                    child: TextField(
                      // Conectamos el controlador de texto.
                      controller: _controladorTexto,
                      // Decoración con borde y texto guía.
                      decoration: const InputDecoration(
                        hintText: 'Mensaje...',
                        border: OutlineInputBorder(),
                      ),
                      // Permite enviar también tocando el botón "Enviar" del teclado del celular.
                      onSubmitted: (_) => _enviarPregunta(),
                      // Cerramos 'TextField'.
                    ),
                    // Cerramos 'Expanded'.
                  ),
                  // Pequeño espacio horizontal de 8 píxeles entre la caja y el botón.
                  const SizedBox(width: 8),
                  // Botón circular con ícono de avión de papel para enviar la pregunta.
                  IconButton.filled(
                    icon: const Icon(Icons.send),
                    onPressed: _enviarPregunta,
                  ),
                  // Cerramos 'children' del Row.
                ],
                // Cerramos 'Row'.
              ),
              // Cerramos 'Padding'.
            ),
            // Cerramos 'SafeArea'.
          ),
          // Cerramos 'children' del Column.
        ],
        // Cerramos 'Column'.
      ),
      // Cerramos 'Scaffold'.
    );
    // Cerramos 'build'.
  }
  // Cerramos '_PantallaChatState'.
}
