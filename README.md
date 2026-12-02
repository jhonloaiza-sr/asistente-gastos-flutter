# Asistente Financiero Móvil (Flutter + FastAPI + IA Multimodal)

Aplicación móvil en **Flutter (Dart)** diseñada con arquitectura modular orientada a objetos para conectarse de forma privada (vía **Tailscale**) a un backend local en **FastAPI + LangChain + MySQL 8.4**.

## Funcionalidades

* **Chat Financiero Inteligente:** Registra gastos, ingresos, suscripciones, liquidez real y simulaciones de cuotas en lenguaje natural (`POST /preguntar`).
* **Consulta Rápida de Tarjetas:** Botón superior para consultar fechas de corte, días límite de pago y deuda pendiente en MySQL (`GET /tarjetas`).
* **Escáner Visual de Recibos:** Captura desde cámara o galería (optimizado a 1280px) y extracción automática con `qwen3.5:9b` Visión (`POST /recibo`).
* **Notas de Voz sin límite:** Grabación `.m4a` nativa con transcripción offline vía `faster-whisper` (`POST /audio`).

## Estructura Modular

```text
asistente_gastos_app/
├── lib/
│   ├── main.dart                        # Punto de entrada y tema Material 3
│   ├── config_servidor.example.dart     # Plantilla de URL del servidor (sin IP real)
│   ├── servicios/
│   │   └── api_service.dart             # Clase ApiService (GET, POST JSON y MultipartRequest)
│   └── pantallas/
│       └── pantalla_chat.dart           # Pantalla interactiva con burbujas, cámara, galería y micrófono
└── android/app/src/main/AndroidManifest.xml  # Permisos de red local, cámara y micrófono
```

## Cómo ejecutarla

```powershell
# 1. Instalar paquetes de Dart/Flutter
flutter pub get

# 2. Copiar lib/config_servidor.example.dart a lib/config_servidor.dart y colocar la IP de tu servidor

# 3. Compilar y ejecutar en tu dispositivo Android
flutter run
```
