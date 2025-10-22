#!/bin/bash

# Este script es un programa interactivo que no recibe argumentos.
# Debe preguntarle al usuario que etiqueta desea buscar y mostrar por
# pantalla todas las imágenes que tengan esa etiqueta, junto con su descripción.

# 1. Definición de Rutas (Usando $IMAGESDIR, ya que los JSON se guardan allí)
ETIQUETAS_JSON="$IMAGESDIR/etiquetas.json"
IMAGENES_JSON="$IMAGESDIR/imagenes.json"

# 2. Validar existencia de archivos JSON
if [ ! -f "$ETIQUETAS_JSON" ] || [ ! -f "$IMAGENES_JSON" ]; then
    echo "ERROR: No se encontraron los archivos JSON de etiquetado en $IMAGESDIR." >&2
    echo "Asegúrese de ejecutar 'etiquetar.sh' primero." >&2
    exit 1
fi

# 3. Solicitud y Limpieza de la Etiqueta
read -p "Ingrese la etiqueta que desea buscar (ej: person, dog, no_detections): " ETIQUETA_RAW

# Validar entrada vacía
if [ -z "$ETIQUETA_RAW" ]; then
    echo "ERROR: No ingresó ninguna etiqueta." >&2
    exit 1
fi

# Limpiamos espacios y pasamos a minúsculas (mejor práctica para etiquetas)
ETIQUETA=$(echo "$ETIQUETA_RAW" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')

# 4. Búsqueda de IDs de Imágenes asociadas a la etiqueta
# El resultado es una lista de IDs (checksums)
IMGS_IDS=$(jq -r --arg tag "$ETIQUETA" '.[$tag][]?' "$ETIQUETAS_JSON")

if [ -z "$IMGS_IDS" ]; then
    echo "No se encontraron imágenes con la etiqueta '$ETIQUETA_RAW'."
    exit 0
fi

# 5. Mostrar Resultados
echo "---------------------------------------"
echo "Imágenes encontradas con la etiqueta '$ETIQUETA_RAW':"
echo

# Iteramos sobre cada ID encontrado
while read -r ID; do
    
    # 5.1. Definición de rutas basadas en el ID/checksum
    # La imagen debe estar en $IMAGESDIR, y su nombre es el ID.jpg
    IMG_PATH="$IMAGESDIR/$ID.jpg"
    # El archivo de descripción (si existiera) o ASCII (si se genera después)
    # se podría buscar por la misma convención, pero por ahora solo es la imagen
    
    # 5.2. Obtener la descripción usando el ID como clave
    # NOTA: En imagenes.json, la clave es el ID (checksum), no la ruta completa.
    DESC=$(jq -r --arg id "$ID" '.[$id].descripcion // "Descripción no encontrada"' "$IMAGENES_JSON")
    
    # 5.3. Mostrar información
    echo "ID: $ID"
    echo "Archivo: $IMG_PATH"
    echo "Descripción: $DESC"
    
    # 5.4. (Opcional) Mostrar el archivo .ascii (si se implementa la conversión)
    # Este paso es conceptual, ya que el archivo .ascii no se genera en los scripts anteriores,
    # pero aquí se muestra dónde debería buscarse si el proyecto incluye la conversión a ASCII.
    ASCII_PATH="$IMAGESDIR/$ID.ascii"
    
    if [ -f "$ASCII_PATH" ]; then
        echo "--- Arte ASCII ---"
        cat "$ASCII_PATH"
    else
        echo "[INFO] No se encontró el archivo ASCII: $ASCII_PATH"
    fi

    echo "---------------------------------------"
    echo

done <<< "$IMGS_IDS"

exit 0

