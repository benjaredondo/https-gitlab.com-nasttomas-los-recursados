#!/bin/bash


DOWNLOAD_URL="https://tuia-edp.org/random-image"
CLASS="${1:-}"


IMAGESDIR="./imagenes"

if [ ! -d "$IMAGESDIR" ]; then           
    echo "Creando directorio de imágenes: $IMAGESDIR"
    mkdir -p "$IMAGESDIR"                
    if [ $? -ne 0 ]; then               
        echo "ERROR: No se pudo crear el directorio de imágenes." >&2
        exit 1                           
    fi
fi

# 2. Descargar imagen temporal
TEMP_FILE=$(mktemp --suffix=.jpg)
echo "Descargando imagen desde $DOWNLOAD_URL..."
if ! curl -s -L -f -o "$TEMP_FILE" "$DOWNLOAD_URL"; then
    echo "ERROR: Falló la descarga de la imagen." >&2
    rm -f "$TEMP_FILE"
    exit 1
fi



# 4. Generar nombre único
CHECKSUM=$(sha256sum "$TEMP_FILE" | awk '{print $1}')
FINAL_NAME="${CHECKSUM}.jpg"
RUTA_FINAL="$IMAGESDIR/$FINAL_NAME"

# 5. Evitar duplicados
if [ -f "$RUTA_FINAL" ]; then
    echo "ADVERTENCIA: La imagen ($CHECKSUM) ya existe en $IMAGESDIR. No se descargó nuevamente."
    rm -f "$TEMP_FILE"
    exit 0
fi

# 6. Guardar imagen y etiqueta opcional
if mv "$TEMP_FILE" "$RUTA_FINAL"; then
    echo "ÉXITO: Imagen guardada como $RUTA_FINAL"
    if [ -n "$CLASS" ]; then
        echo "$CLASS" > "${RUTA_FINAL%.jpg}.txt"
        echo "Etiqueta '$CLASS' guardada."
    fi
    exit 0
else
    echo "ERROR: No se pudo mover la imagen al destino." >&2
    rm -f "$TEMP_FILE"
    exit 1
fi

