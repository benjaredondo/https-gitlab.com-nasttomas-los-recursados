#!/bin/bash

# Script: clasificar.sh
# Lee etiquetas.json y clasifica las imágenes copiándolas a subdirectorios
# dentro de un directorio de salida llamado 'clasificados'.

# 1. Definición de Rutas
ETIQUETAS_JSON="$IMAGESDIR/etiquetas.json"
OUTPUT_DIR="$SOURCEDIR/../clasificados" # Crea el directorio 'clasificados' un nivel arriba de 'scripts'

# 2. Verificación de Archivos y Directorios
if [ ! -f "$ETIQUETAS_JSON" ]; then
    echo "ERROR: Archivo de etiquetas no encontrado: $ETIQUETAS_JSON" >&2
    echo "Ejecute 'etiquetar.sh' primero." >&2
    exit 1
fi

# 3. Creación del Directorio de Salida
if [ ! -d "$OUTPUT_DIR" ]; then
    echo "Creando directorio de clasificación: $OUTPUT_DIR"
    mkdir -p "$OUTPUT_DIR"
    if [ $? -ne 0 ]; then
        echo "ERROR: No se pudo crear el directorio de salida $OUTPUT_DIR." >&2
        exit 1
    fi
fi

echo "Iniciando clasificación de imágenes..."

# 4. Procesamiento de etiquetas.json usando 'jq'
# Obtiene un listado de todas las etiquetas disponibles en el archivo JSON.
# Ejemplo de salida: "perro\ncoche\npersona"
TAGS=$(jq -r 'keys[]' "$ETIQUETAS_JSON")

if [ -z "$TAGS" ]; then
    echo "ADVERTENCIA: No se encontraron etiquetas válidas en $ETIQUETAS_JSON."
    exit 0
fi

# Itera sobre cada etiqueta encontrada
for TAG in $TAGS; do
    
    # Crea el subdirectorio para la etiqueta (reemplaza espacios/caracteres especiales con guiones bajos)
    CLEAN_TAG=$(echo "$TAG" | tr '[:space:]/&' '_' | tr -cd '[:alnum:]_')
    TAG_DIR="$OUTPUT_DIR/$CLEAN_TAG"
    
    echo "-----------------------------------------------------"
    echo "Procesando etiqueta: '$TAG' (-> Carpeta: $CLEAN_TAG)"
    
    # Crea la carpeta de la etiqueta si no existe
    mkdir -p "$TAG_DIR"

    # Obtiene la lista de IDs (checksums) para esta etiqueta
    # Ejemplo de salida: "id123\nid456\nid789"
    IDS=$(jq -r --arg tag "$TAG" '.[$tag][]' "$ETIQUETAS_JSON")

    COPIED_COUNT=0
    
    # Itera sobre cada ID (checksum) asociado a la etiqueta
    for ID in $IDS; do
        SOURCE_IMG="$IMAGESDIR/$ID.jpg"
        DEST_IMG="$TAG_DIR/$ID.jpg"

        # Verifica que el archivo de imagen original exista
        if [ -f "$SOURCE_IMG" ]; then
            # Copia la imagen al directorio de la etiqueta
            cp "$SOURCE_IMG" "$DEST_IMG"
            if [ $? -eq 0 ]; then
                COPIED_COUNT=$((COPIED_COUNT + 1))
            else
                echo "ADVERTENCIA: Falló la copia de $ID.jpg a $TAG_DIR." >&2
            fi
        else
            echo "ADVERTENCIA: Imagen de origen no encontrada: $SOURCE_IMG (ID: $ID)." >&2
        fi
    done
    
    echo "  -> Imágenes copiadas: $COPIED_COUNT"

done

echo "-----------------------------------------------------"
echo "Clasificación completada. Resultados en $OUTPUT_DIR"
exit 0
