#!/bin/bash

# Este script trabaja sobre archivos .jpg en $IMAGESDIR,
# clasificándolos usando YOLO y agregando una descripción de la imagen usando Moondream.
# NO requiere un script de Python auxiliar, ya que llama a 'yolo' y 'ollama' directamente.

# 1. Definición de Rutas (usando $IMAGESDIR como requiere el proyecto)
ETIQUETAS_FILE="$IMAGESDIR/etiquetas.json"
IMAGENES_FILE="$IMAGESDIR/imagenes.json"
EXIT_CODE=0

# 2. Inicializar archivos JSON si no existen
[ ! -f "$ETIQUETAS_FILE" ] && echo "{}" > "$ETIQUETAS_FILE"
[ ! -f "$IMAGENES_FILE" ] && echo "{}" > "$IMAGENES_FILE"

# 3. Verificación de Imágenes
if ! ls "$IMAGESDIR"/*.jpg &> /dev/null; then
    echo "No se encontraron imágenes .jpg en $IMAGESDIR para etiquetar."
    exit 1
fi

echo "Iniciando proceso de etiquetado masivo..."

for img_path in "$IMAGESDIR"/*.jpg; do
    
    # Extraer ID (el checksum/nombre de archivo sin la extensión .jpg)
    FILENAME=$(basename "$img_path")
    ID="${FILENAME%.jpg}"

    echo "-----------------------------------------------------"
    echo "Procesando ID: $ID"

    # Verificar si ya está etiquetada (usando el ID/checksum)
    if jq -e "has(\"$ID\")" "$IMAGENES_FILE" > /dev/null; then
        echo "  -> La imagen ya está etiquetada. Saltando."
        continue
    fi

    # 1. Etiquetado con YOLO
    # Se usa 'yolo predict' para detectar objetos y capturar la salida.
    yolo_output=$(yolo predict source="$img_path" save=False 2>/dev/null) # Silencia errores de YOLO
    labels_line=$(echo "$yolo_output" | grep "$FILENAME:")

    if echo "$labels_line" | grep -q "(no detections)"; then
        # Si no hay detecciones, usa una etiqueta de respaldo.
        labels=("no_detections")
    else
        # --- PARSEO DE ETIQUETAS YOLO ---
        clean_labels=$(echo "$labels_line" \
            | sed -E 's/.*[0-9]+x[0-9]+ //' \
            | sed -E 's/ [0-9]+\.[0-9]+ms//g' \
            | sed -E 's/[0-9]+ //g' \
            | sed 's/, /,/g')
        IFS=',' read -r -a labels <<< "$clean_labels"
    fi
    echo "  -> Etiquetas YOLO: ${labels[@]}"

    # 2. Descripción con Moondream
    echo "  -> Generando descripción con Moondream..."
    JSON_PAYLOAD=$(jq -n --arg path "$img_path" \
                     '{content: "Describe in detail the content of this image, mentioning the main subjects, objects, actions (if any), background elements, and overall context. Be concise but informative.", images: ["data:image/jpeg;base64,'$(base64 -w 0 "$img_path")'"]}')

    # Llamada directa a Ollama (Moondream)
    # Se añade 'head -n 1' para intentar obtener la primera línea de la descripción
    descripcion=$(echo "$JSON_PAYLOAD" | ollama run moondream 2>/dev/null)
    
    # Limpieza de la descripción (elimina el nombre del modelo o espacios iniciales)
    descripcion=$(echo "$descripcion" | sed 's/^moondream: //; s/^[[:space:]]*//')

    echo "  -> Descripción Moondream: $descripcion"

    # 3. Actualización de JSON con JQ

    # a) Construir el array JSON de etiquetas para la entrada 'imagenes.json'
    TAGS_JSON=$(printf '%s\n' "${labels[@]}" | jq -R . | jq -sl .)

    # b) Actualizar IMAGENES_FILE: ID (checksum) -> {descripcion: ..., etiquetas: [...]}
    NEW_ENTRY=$(jq -n --arg desc "$descripcion" --argjson tags "$TAGS_JSON" \
        '{descripcion: $desc, etiquetas: $tags}')
    jq --arg id "$ID" --argjson entry "$NEW_ENTRY" '.[$id] = $entry' "$IMAGENES_FILE" > "$IMAGENES_FILE.tmp" 
    if [ $? -eq 0 ]; then
        mv "$IMAGENES_FILE.tmp" "$IMAGENES_FILE"
    else
        echo "ERROR: Falló la actualización de $IMAGENES_FILE." >&2
        EXIT_CODE=1
    fi
    
    # c) Actualizar ETIQUETAS_FILE: Etiqueta -> [ID1, ID2, ...]
    for label in "${labels[@]}"; do
        jq --arg lbl "$label" --arg id "$ID" 'if .[$lbl] == null then .[$lbl] = [] else . end | .[$lbl] |= (. + [$id] | unique)' "$ETIQUETAS_FILE" > "$ETIQUETAS_FILE.tmp"
        if [ $? -eq 0 ]; then
            mv "$ETIQUETAS_FILE.tmp" "$ETIQUETAS_FILE"
        else
            echo "ERROR: Falló la actualización de $ETIQUETAS_FILE para la etiqueta '$label'." >&2
            EXIT_CODE=1
        fi
    done
done

echo "-----------------------------------------------------"
if [ "$EXIT_CODE" -eq 0 ]; then
    echo "Proceso de etiquetado completado con éxito."
else
    echo "Proceso de etiquetado completado con errores." >&2
fi
exit "$EXIT_CODE"
