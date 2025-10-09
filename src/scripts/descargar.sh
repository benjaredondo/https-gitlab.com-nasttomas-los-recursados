#!/bin/bash

IMAGES_DIR="/imagenes"
BASE_URL="https://tuia-edp.org/random-image"
CLASS="$1"

if [ -n "$CLASS" ]; then
    URL="$BASE_URL?category=$CLASS"
else
    URL="$BASE_URL"
fi

# Descarga la imagen a un archivo temporal
TMPFILE=$(mktemp)
if ! wget -q -O "$TMPFILE" "$URL"; then
    echo "Error: No se pudo descargar la imagen." >&2
    rm -f "$TMPFILE"
    exit 2
fi

# Calcula el hash para nombre único
HASH=$(sha256sum "$TMPFILE" | awk '{print $1}')

if [ -n "$CLASS" ]; then
    FILENAME="${CLASS}_${HASH}.jpg"
else
    FILENAME="${HASH}.jpg"
fi

DEST="$IMAGES_DIR/$FILENAME"

# Si ya existe, no sobrescribe
if [ -e "$DEST" ]; then
    echo "La imagen ya existe: $DEST"
    rm -f "$TMPFILE"
    exit 0
fi

mv "$TMPFILE" "$DEST"
chmod 666 "$DEST"
echo "Imagen guardada en: $DEST"
exit 0
