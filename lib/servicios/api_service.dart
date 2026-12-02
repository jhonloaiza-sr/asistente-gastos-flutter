// Importamos 'dart:convert' para convertir mapas de Dart a JSON (jsonEncode) y JSON de vuelta a mapas (jsonDecode).
import 'dart:convert';

// Importamos el paquete 'http' (instalado con flutter pub add http) con el apodo 'http'.
import 'package:http/http.dart' as http;

// Definimos la clase 'ApiService', encargada de hablar con nuestro servidor FastAPI en el PC.
class ApiService {
  // Guardamos la URL base del servidor (ej. 'http://192.168.1.15:8000'); 'final' significa que no cambia después de crearse.
  final String urlBase;

  // Constructor en Dart: recibe 'urlBase' y la guarda automáticamente en 'this.urlBase' (equivale a 'self.' en Python).
  ApiService({required this.urlBase});

  // Método asíncrono ('Future<String>') que consulta GET /tarjetas en FastAPI y devuelve el reporte como texto.
  Future<String> obtenerTarjetas() async {
    // Construimos la dirección completa (URI) uniendo la IP base con '/tarjetas'.
    final uri = Uri.parse('$urlBase/tarjetas');
    // Protegemos la llamada de red con try / catch (equivale a try / except en Python).
    try {
      // Enviamos la petición GET y esperamos ('await') hasta máximo 15 segundos.
      final respuesta = await http
          .get(uri)
          .timeout(const Duration(seconds: 15));
      // Si el servidor respondió código HTTP 200 (OK)...
      if (respuesta.statusCode == 200) {
        // Decodificamos los bytes en UTF-8 para que las tildes y eñes salgan perfectas.
        final datos = jsonDecode(utf8.decode(respuesta.bodyBytes));
        // Devolvemos el texto guardado en la clave 'tarjetas' (o aviso si viniera nulo).
        return datos['tarjetas'] ?? 'Sin datos de tarjetas.';
      }
      // Si el servidor respondió otro código (ej. 400 o 500), devolvemos el aviso con el código.
      return 'Error del servidor (${respuesta.statusCode})';
      // Capturamos cualquier fallo de red (ej. si el servidor FastAPI está apagado o cambiaste de Wi-Fi).
    } catch (error) {
      // Devolvemos el error legible para mostrarlo en pantalla sin cerrar la app.
      return 'No pude conectar con tu PC ($urlBase): $error';
    }
  }

  // Método asíncrono que envía una pregunta a POST /preguntar y devuelve la respuesta de LangChain.
  Future<String> preguntar(String pregunta) async {
    // Construimos la URI apuntando a '/preguntar'.
    final uri = Uri.parse('$urlBase/preguntar');
    // Protegemos con try / catch la petición de red.
    try {
      // Enviamos la petición POST con cabecera JSON y el cuerpo codificado como {"pregunta": "..."}.
      final respuesta = await http
          // Llamamos a 'http.post' pasando URL, cabeceras y JSON.
          .post(
            // Dirección destino.
            uri,
            // Indicamos a FastAPI que estamos enviando datos en formato JSON.
            headers: {'Content-Type': 'application/json; charset=UTF-8'},
            // Convertimos el mapa {'pregunta': pregunta} a texto JSON.
            body: jsonEncode({'pregunta': pregunta}),
            // Cerramos 'post' y damos hasta 90 segundos porque el LLM local puede tardar unos segundos pensando.
          )
          .timeout(const Duration(seconds: 90));

      // Si FastAPI respondió código HTTP 200 (éxito)...
      if (respuesta.statusCode == 200) {
        // Decodificamos el JSON respetando UTF-8 (tildes, eñes y emojis).
        final datos = jsonDecode(utf8.decode(respuesta.bodyBytes));
        // Retornamos la respuesta de la IA contenida en la clave 'respuesta'.
        return datos['respuesta'] ?? 'Sin respuesta.';
      }
      // Si llegó un error HTTP (ej. 400 o 422), mostramos el código y detalle.
      return 'Error del servidor (${respuesta.statusCode}): ${utf8.decode(respuesta.bodyBytes)}';
      // Si falló la conexión Wi-Fi o el servidor estaba apagado...
    } catch (error) {
      // Retornamos mensaje explicativo claro.
      return 'No pude conectar con tu PC ($urlBase): $error';
    }
  }
  // Método asíncrono que sube la foto de un recibo a POST /recibo usando MultipartRequest.
  Future<String> enviarRecibo(String rutaImagen) async {
    // Construimos la URI apuntando al endpoint '/recibo' de FastAPI.
    final uri = Uri.parse('$urlBase/recibo');
    // Protegemos la subida con try / catch.
    try {
      // 'MultipartRequest' empaqueta archivos binarios reales igual que un formulario web.
      final peticion = http.MultipartRequest('POST', uri);
      // Adjuntamos el archivo bajo el campo 'archivo' (debe llamarse igual que en api.py).
      peticion.files.add(
        await http.MultipartFile.fromPath('archivo', rutaImagen),
      );
      // Enviamos la foto por red dando hasta 90 segundos porque qwen3.5:9b Visión la leerá.
      final respuestaStream = await peticion.send().timeout(
        const Duration(seconds: 90),
      );
      // Leemos la respuesta completa que devolvió FastAPI.
      final respuesta = await http.Response.fromStream(respuestaStream);

      // Si FastAPI respondió código HTTP 200 (éxito)...
      if (respuesta.statusCode == 200) {
        // Decodificamos el JSON en UTF-8 para leer las tildes limpias.
        final datos = jsonDecode(utf8.decode(respuesta.bodyBytes));
        // Devolvemos la respuesta de la IA.
        return datos['respuesta'] ?? 'Recibo procesado.';
        // Cerramos el bloque if.
      }
      // Si llegó un error HTTP (ej. 400), mostramos código y detalle.
      return 'Error del servidor (${respuesta.statusCode}): ${utf8.decode(respuesta.bodyBytes)}';
      // Capturamos cualquier fallo de red o timeout.
    } catch (error) {
      // Devolvemos el error legible en pantalla.
      return 'No pude enviar el recibo: $error';
      // Cerramos el bloque catch.
    }
    // Cerramos 'enviarRecibo'.
  }
  // Método asíncrono que sube un archivo de audio a POST /audio y devuelve transcripción + respuesta.
  Future<String> enviarAudio(String rutaAudio) async {
    // Construimos la URI apuntando al endpoint '/audio' de FastAPI.
    final uri = Uri.parse('$urlBase/audio');
    // Protegemos la subida con try / catch.
    try {
      // 'MultipartRequest' envía el archivo de audio binario igual que en Swagger.
      final peticion = http.MultipartRequest('POST', uri);
      // Adjuntamos el archivo bajo el campo 'archivo' (debe llamarse igual que en api.py).
      peticion.files.add(
        await http.MultipartFile.fromPath('archivo', rutaAudio),
      );
      // Enviamos el audio dando hasta 90 segundos para Whisper + LangChain.
      final respuestaStream = await peticion.send().timeout(
        const Duration(seconds: 90),
      );
      // Leemos la respuesta completa que devolvió FastAPI.
      final respuesta = await http.Response.fromStream(respuestaStream);

      // Si FastAPI respondió código HTTP 200 (éxito)...
      if (respuesta.statusCode == 200) {
        // Decodificamos el JSON en UTF-8 para leer tildes y eñes limpias.
        final datos = jsonDecode(utf8.decode(respuesta.bodyBytes));
        // Sacamos lo que escuchó Whisper desde la clave 'transcripcion'.
        final String escuchado = datos['transcripcion'] ?? '';
        // Sacamos la respuesta final del asistente desde la clave 'respuesta'.
        final String respIa = datos['respuesta'] ?? '';
        // Devolvemos ambos textos formateados para mostrarlos bonito en el chat.
        return '🎤 "$escuchado"\n\n$respIa';
        // Cerramos el bloque if.
      }
      // Si llegó un error HTTP (ej. 400), mostramos código y detalle.
      return 'Error del servidor (${respuesta.statusCode}): ${utf8.decode(respuesta.bodyBytes)}';
      // Capturamos cualquier fallo de red o timeout.
    } catch (error) {
      // Devolvemos el error legible en pantalla.
      return 'No pude enviar el audio: $error';
      // Cerramos el bloque catch.
    }
    // Cerramos 'enviarAudio'.
  }

}   

