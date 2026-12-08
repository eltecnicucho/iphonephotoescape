# iPhone Photo Escape — by @eltecnicucho

Herramienta gráfica en un único archivo PowerShell (`.ps1`) para respaldar fotos, videos y archivos asociados desde un iPhone hacia Windows mediante MTP (`Shell.Application`), organizándolos por año, mes y usuario sin depender de archivos externos (`.xaml`, `.cs`, `.cmd`) ni de iTunes.

## Características

- **Un solo archivo `.ps1`:** Interfaz WinForms embebida, barra de progreso y consola de registro en tiempo real dentro del mismo script.
- **Organización automática:** Clasifica los archivos en `Destino\AAAA\MM - Mes\Usuario` (o `Destino\Sin_Fecha\Carpeta\Usuario` para carpetas sin formato de fecha).
- **Formatos soportados:** `.jpg`, `.jpeg`, `.mp4`, `.mov`, `.png`, `.heic`, `.heif`, `.dng`, `.gif` y opcionalmente `.aae` (propiedades extendidas / ajustes de edición de iOS).
- **Control inteligente de duplicados:** Omite archivos ya existentes con tamaño mayor a `0` bytes y reintenta limpiar/copiar archivos truncados o vacíos.
- **Cancelación segura y reintentos:** Permite cancelar el proceso en curso y, al terminar, ofrece reintentar en rondas sucesivas únicamente los archivos que fallaron.
- **Registro en archivo (Log):** Genera un archivo `Backup_Log_AAAAMMDD-HHmmss.txt` en la carpeta raíz de destino y permite abrirlo al finalizar si quedaron errores.
- **Prevención de suspensión:** Mantiene el equipo activo durante la transferencia mediante `SetThreadExecutionState`.

## Requisitos

- Windows 10 / Windows 11 con PowerShell 5.1 o superior.
- iPhone conectado por USB, desbloqueado y con *"Confiar en esta computadora"* aceptado.

## Uso

1. Guardá el script como `iPhonePhotoEscape.ps1`.
2. Hacé clic derecho sobre el archivo y seleccioná **Ejecutar con PowerShell** (o ejecutalo desde consola con `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\iPhonePhotoEscape.ps1"`).
3. Completá **Usuario**, **Dispositivo** (tal como figura en *Este equipo*, por ejemplo `Apple iPhone`), seleccioná la **Carpeta Raíz** de destino y marcá o desmarcá **Copiar archivo de propiedades extendidas (.aae)**.
4. Hacé clic en **Iniciar Backup**. Si necesitás frenar antes de tiempo, usá **Cancelar**.

## Limitaciones conocidas de iOS / MTP

- **Sin borrado directo desde Windows:** Por restricciones del protocolo MTP en iOS, el borrado de fotos desde Windows no es confiable ni seguro. La eliminación de fotos ya respaldadas conviene hacerla directamente desde el iPhone.
- **iCloud ("Optimizar almacenamiento"):** Windows solo ve los archivos descargados localmente en el teléfono. Si usás iCloud y faltan fotos, configurá temporalmente **Descargar y conservar originales** en *Configuración > Fotos* del iPhone y dejá sincronizar antes del respaldo.
- **Conversión automática:** Para evitar diferencias de tamaño o reintentos innecesarios entre formatos nativos y convertidos, se recomienda tener *Transferir a Mac o PC* en **Conservar originales** (*Configuración > Fotos*).
