#Objetivo y contexto
Estamos construyendo un juego de batalla de cartas en Godot 4 inspirado en la 
estética visual de Balatro. Esta primera fase cubre exclusivamente:

  1. Definición del mazo y repartición a dos jugadores
  2. Renderizado visual de las cartas en escena
  3. Efectos de interacción: hover, arrastre, zoom e impacto al jugar

No se implementa lógica de combate, turnos, ni win condition en esta fase.
El objetivo es una escena jugable que se sienta visualmente rica desde el inicio.
Estructura de nodos — Nodo Card
Crea un nodo Card (Control o Node2D) con esta jerarquía:

  Card (Control)
  ├── CardBack         (TextureRect · visible cuando la carta está boca abajo)
  ├── CardFront        (Control · visible cuando está boca arriba)
  │   ├── ArtworkRect  (TextureRect · placeholder = ColorRect con gradiente)
  │   ├── NameLabel    (Label)
  │   ├── CostBadge    (Panel + Label circular)
  │   ├── StatsRow     (HBoxContainer · ATK / DEF)
  │   └── RarityBar    (ColorRect · color según rareza)
  ├── GlareLayer       (ColorRect c/ ShaderMaterial · efecto holográfico)
  ├── FireParticles    (GPUParticles2D · inactivo por defecto)
  ├── ElectricLines    (Node2D contenedor de Line2D · inactivo por defecto)
  └── ShadowRect       (ColorRect desplazado detrás de la carta)

Tamaño de carta: 120 × 180 px (ajustable por exported var).
Usa @export para: card_data, card_size, is_face_up, is_player_card.
Datos del mazo
Define un Resource (CardData) con los campos:

  class_name CardData extends Resource
  @export var id: String
  @export var card_name: String
  @export var cost: int
  @export var attack: int
  @export var defense: int
  @export var type: CardType    # enum: CREATURE, SPELL, ARTIFACT
  @export var rarity: Rarity    # enum: COMMON, RARE, EPIC, LEGENDARY
  @export var artwork: Texture2D  # null = usar placeholder por tipo

Crea un DeckManager (Autoload o nodo en escena) con:
  — Array de 40 CardData definidos inline (datos ficticios creativos)
  — Función shuffle() con Fisher-Yates
  — Función deal(n: int) -> Array[CardData] que extrae n cartas del tope
  — Señal deck_changed(remaining: int)

Al inicio de la escena: barajar → repartir 5 a P1 → repartir 5 a P2 (boca abajo).
Layout de la escena principal
La escena GameScene tiene tres zonas verticales sobre un fondo oscuro tipo Balatro 
(verde/negro con viñeta en los bordes, usa un ColorRect + shader de viñeta):

  Zona P2  (top   · HBoxContainer centrado · cartas boca abajo volteadas 180°)
  Campo   (centro · zona con borde sutil · donde van las cartas jugadas)
  Zona P1  (bottom · HBoxContainer centrado · cartas boca arriba e interactuables)

El espaciado entre cartas debe ser dinámico: si hay 5 cartas, se abre el abanico. 
Si hay 3, se centran con más espacio. Usa anchors y separation del HBoxContainer.

Las cartas de P1 deben aplicar una leve rotación en arco (la del extremo izquierdo 
rota -8°, la del centro 0°, la del extremo derecho +8°) para simular la mano en Balatro.
Efecto 1 — Hover (Tween)
Conectar señales mouse_entered y mouse_exited en el nodo Card.

Al entrar (mouse_entered):
  — Matar tweens activos anteriores → crear nuevo Tween
  — Scale: 1.0 → 1.12 en 0.15s con EASE_OUT
  — TranslateY: subir -20px desde posición base en 0.15s
  — Rotation: calcular ángulo suave hacia el centro del mouse respecto al centro de la carta
      (get_local_mouse_position() → normalizar → rotar máx ±6°)
  — Z-index: z_index = 10 inmediatamente (sin tween)
  — ShadowRect: desplazar +6px en Y y aumentar opacidad

Al salir (mouse_exited):
  — Tween de regreso a transform base en 0.20s con EASE_IN_OUT
  — Z-index: restaurar al índice de posición en la mano
  — ShadowRect: volver a posición y opacidad base
Efecto 2 — Arrastre con inercia (Shader)
Cuando el jugador arrastra una carta (_input con MOUSE_BUTTON_LEFT pressed):

  — La carta sigue al cursor con lerp() suave (weight ~0.25) en _process
  — Calcular velocity del mouse: delta_pos / delta_time
  — Pasar velocity.x al ShaderMaterial del Sprite principal:

  Shader GLSL (vertex):
    uniform float shear_amount = 0.0;
    void vertex() {
      VERTEX.x += VERTEX.y * shear_amount * 0.003;
    }
  
  — Shear_amount = clamp(velocity.x, -60.0, 60.0) → suavizar con lerp hacia 0 al soltar
  — ShadowRect: desplazar dinámicamente +10px en X según dirección del movimiento
  — Al soltar: tween de regreso a posición base o cancelar drag si no llegó a zona de juego
Efecto 3 — Zoom / Inspección
Al mantener presionado clic derecho sobre una carta de P1:

  — La carta vuela al centro de la pantalla con tween en 0.3s (TRANS_BACK, EASE_OUT)
  — Scale → 2.2×
  — El resto de la escena: aplicar BackBufferCopy + shader de blur gaussiano 
    suave al CanvasLayer de fondo (o usar SubViewport con blur)

  GlareLayer shader (holográfico Balatro):
    uniform float time_offset = 0.0;  # se pasa TIME desde GDScript
    void fragment() {
      vec2 uv = UV;
      float angle = atan(uv.y - 0.5, uv.x - 0.5);
      float rainbow = sin(angle * 3.0 + time_offset * 2.0) * 0.5 + 0.5;
      vec3 glare = vec3(rainbow, 1.0 - rainbow, sin(rainbow * PI));
      COLOR = vec4(glare, 0.25 * sin(time_offset + uv.x * 4.0));
    }
  — Actualizar time_offset en _process solo cuando la carta está en modo zoom
  — Al soltar clic derecho: tween de regreso, desactivar blur, desactivar glare shader


## Efectos al jugar carta — 5 tipos diferenciados
Asignar efecto según card_type y rarity. Implementar como enum PlayEffect en Card.gd.
La función play_card() detecta qué efecto lanzar y llama al método correspondiente.

---

### EFECTO 01 · FIRE — Disolución ígnea
Trigger: type == CREATURE, rarity en [COMMON, RARE]
Visual diferencial: la carta se consume de bordes hacia centro, borde naranja incandescente, cenizas suben.

Fases:
  [0–80ms]   Drop → FireParticles activos (60 part., naranja→rojo, UP, lifetime 0.8s)
  [80–800ms] Shader dissolve: threshold 0.0→1.2 con TRANS_SINE. Borde = mix(naranja, texcolor, smoothstep)
  [800–1000ms] Flash naranja en P2 (modulate Color(1,0.5,0,0.6) → normal en 200ms)
  [1000ms]   queue_free(), emitir card_played(data)

Shader FireDissolve.gdshader:
  uniform sampler2D noise_tex; uniform float threshold = 0.0;
  void fragment() { float n = texture(noise_tex,UV).r; if(n<threshold) discard;
    float e = smoothstep(threshold, threshold+0.09, n);
    COLOR = mix(vec4(1.0,0.35,0.0,1.0), texture(TEXTURE,UV), e); }

---

### EFECTO 02 · ELECTRIC — Descarga eléctrica
Trigger: type == SPELL, rarity en [RARE, EPIC]
Visual diferencial: arcos Line2D fractales regenerándose cada 80ms, textura glitchea horizontalmente, flash blanco cegador en toda pantalla.

Fases:
  [0–100ms]   Shake rotation ±3° × 3 ciclos rápidos
  [100–600ms] 4–6 Line2D fractales (segmentos 8–12px, ±45° aleatorio), regenerar cada 80ms via Timer
  [100–600ms] Shader glitch: franjas horizontales desplazan UV.x ±0.06 basado en TIME
  [600–800ms] Overlay blanco pantalla completa: opacity 0→0.85→0 en 200ms. P2 shake 8px en X.
  [800–1000ms] Limpiar Line2D, desactivar shader, queue_free()

Shader ElectricGlitch.gdshader:
  uniform float intensity = 0.0;
  void fragment() { vec2 uv = UV;
    float band = step(0.96, fract(sin(uv.y*180.0+TIME*25.0)*3500.0));
    uv.x += band * intensity * (fract(sin(TIME*100.0)*999.0)*2.0-1.0) * 0.06;
    COLOR = texture(TEXTURE, uv);
    COLOR.rgb = mix(COLOR.rgb, vec3(0.7,0.9,1.0), band*intensity*0.4); }

---

### EFECTO 03 · VOID — Colapso de singularidad
Trigger: type == ARTIFACT, rarity en [EPIC]
Visual diferencial: distorsión gravitatoria del fondo (BackBufferCopy warp), la carta se encoge a punto, anillo de choque expansivo violeta.

Fases:
  [0–400ms]   Shader warp en BackBufferCopy: UV atraído hacia centro de carta, pull 0→0.08
  [400–650ms] Carta: scale 1.0→0.0 con TRANS_CIRC EASE_IN en 250ms
  [650–900ms] Instanciar anillo (Line2D circular): scale 0→3 + opacity 1→0 en 250ms, color violeta #1a0040
  [800–1000ms] Mini-warp en zona P2 + tinte violeta fugaz 200ms

Shader VoidWarp.gdshader (en BackBufferCopy):
  uniform vec2 center = vec2(0.5,0.5); uniform float pull = 0.0;
  void fragment() { vec2 uv = SCREEN_UV; vec2 dir = center - uv; float d = length(dir);
    uv += normalize(dir)*pull/(d*d+0.02); COLOR = textureLod(SCREEN_TEXTURE,uv,0.0); }

---

### EFECTO 04 · CRYSTAL — Fragmentación de cristal
Trigger: type == ARTIFACT, rarity en [RARE, LEGENDARY]
Visual diferencial: shader Voronoi revela grietas, 8–14 fragmentos Polygon2D salen disparados con física simple y shader holográfico individual.

Fases:
  [0–200ms]   Shader Voronoi: bordes de celdas se revelan como grietas brillantes, threshold 0→1
  [200–700ms] Generar 8–14 Polygon2D con UV recortado de la textura. Cada uno: velocidad radial 200–500px/s, rotation aleatoria, shader GlareLayer activo
  [200–700ms] _process: pos += vel*delta, vel *= 0.85, rot += rot_speed*delta. Al salir de pantalla: fade y queue_free
  [600–800ms] Flash celeste/blanco en P2 + mini-fragmentos (3–4px) en arco hacia zona P2

Shader CrystalVoronoi.gdshader:
  uniform float crack_reveal = 0.0;
  void fragment() { vec2 uv = UV*6.0; vec2 cell=floor(uv); vec2 local=fract(uv)-0.5;
    float md=1.0; for(int x=-1;x<=1;x++) for(int y=-1;y<=1;y++){
      vec2 rp=vec2(fract(sin(dot(cell+vec2(x,y),vec2(127.1,311.7)))*43758.5));
      md=min(md,length(local-(rp-0.5+vec2(x,y)))); }
    float glow=(1.0-step(0.06,md))*crack_reveal;
    COLOR=mix(texture(TEXTURE,UV),vec4(0.8,0.95,1.0,1.0),glow); }

---

### EFECTO 05 · BLOOD — Invocación sanguínea
Trigger: type == CREATURE, rarity == LEGENDARY
Visual diferencial: filamentos rojos gotean hacia abajo de la carta, dissolve de abajo-arriba con borde carmesí, carta reaparece en zona de juego emergiendo desde el suelo.

Fases:
  [0–500ms]   Shader drip: UV.y offset por ruido horizontal simula goteo. GPUParticles2D gotas #8B0000 DOWN gravity 300, 40 partículas.
  [500–800ms] Dissolve rojo de abajo-arriba: noise_uv.y = 1.0-UV.y, borde vec4(0.55,0,0.02,1). threshold 0→1.0
  [800–1000ms] P2: modulate #4a0000 alpha 0.7 durante 400ms. Viñeta escena se intensifica. 6–8 gotas en arco parabolico hacia P2.
  [1000–1400ms] Carta reaparece en zona juego: scale_y 0→1 con TRANS_ELASTIC EASE_OUT. Partículas humo rojo ascendente.

Shader BloodDrip.gdshader:
  uniform sampler2D noise_tex; uniform float drip_amount=0.0; uniform float threshold=0.0;
  void fragment() { vec2 uv=UV; float nx=texture(noise_tex,vec2(uv.x*3.0,0.5)).r;
    uv.y += drip_amount*nx*(1.0-uv.y); vec4 col=texture(TEXTURE,uv);
    float n=texture(noise_tex,vec2(uv.x,1.0-uv.y)).r; if(n<threshold) discard;
    float e=smoothstep(threshold,threshold+0.09,n);
    COLOR=mix(vec4(0.55,0.0,0.02,1.0),col,e); }

---

## Implementación en Card.gd

enum PlayEffect { FIRE, ELECTRIC, VOID, CRYSTAL, BLOOD }

func get_effect() -> PlayEffect:
    if card_data.rarity == Rarity.LEGENDARY and card_data.type == CardType.CREATURE:
        return PlayEffect.BLOOD
    if card_data.rarity == Rarity.LEGENDARY or card_data.rarity == Rarity.EPIC:
        if card_data.type == CardType.ARTIFACT: return PlayEffect.CRYSTAL
        return PlayEffect.VOID
    if card_data.type == CardType.SPELL: return PlayEffect.ELECTRIC
    return PlayEffect.FIRE

func play_card():
    match get_effect():
        PlayEffect.FIRE:    await _play_fire()
        PlayEffect.ELECTRIC: await _play_electric()
        PlayEffect.VOID:    await _play_void()
        PlayEffect.CRYSTAL: await _play_crystal()
        PlayEffect.BLOOD:   await _play_blood()
    card_played.emit(card_data)
    queue_free()


Aquí tienes el contenido limpio convertido a **Markdown**:

````markdown
## Efectos al jugar carta — 5 tipos diferenciados
Asignar efecto según card_type y rarity. Implementar como enum PlayEffect en Card.gd.  
La función play_card() detecta qué efecto lanzar y llama al método correspondiente.

---

### EFECTO 01 · FIRE — Disolución ígnea
**Trigger:** type == CREATURE, rarity en [COMMON, RARE]  
**Visual:** la carta se consume de bordes hacia centro, borde naranja incandescente, cenizas suben.

**Fases:**
- [0–80ms] Drop → FireParticles activos (60 part., naranja→rojo, UP, lifetime 0.8s)
- [80–800ms] Shader dissolve: threshold 0.0→1.2 con TRANS_SINE
- [800–1000ms] Flash naranja en P2
- [1000ms] queue_free(), emitir card_played(data)

```glsl
// FireDissolve.gdshader
uniform sampler2D noise_tex;
uniform float threshold = 0.0;

void fragment() {
  float n = texture(noise_tex,UV).r;
  if(n<threshold) discard;
  float e = smoothstep(threshold, threshold+0.09, n);
  COLOR = mix(vec4(1.0,0.35,0.0,1.0), texture(TEXTURE,UV), e);
}
````

---

### EFECTO 02 · ELECTRIC — Descarga eléctrica

**Trigger:** type == SPELL, rarity en [RARE, EPIC]
**Visual:** arcos eléctricos fractales, glitch horizontal, flash blanco global.

**Fases:**

* [0–100ms] Shake rotation ±3°
* [100–600ms] Line2D fractales regenerándose
* [100–600ms] Shader glitch UV.x
* [600–800ms] Flash blanco pantalla completa
* [800–1000ms] Cleanup

```glsl
// ElectricGlitch.gdshader
uniform float intensity = 0.0;

void fragment() {
  vec2 uv = UV;
  float band = step(0.96, fract(sin(uv.y*180.0+TIME*25.0)*3500.0));
  uv.x += band * intensity * (fract(sin(TIME*100.0)*999.0)*2.0-1.0) * 0.06;
  COLOR = texture(TEXTURE, uv);
  COLOR.rgb = mix(COLOR.rgb, vec3(0.7,0.9,1.0), band*intensity*0.4);
}
```

---

### EFECTO 03 · VOID — Colapso de singularidad

**Trigger:** type == ARTIFACT, rarity en [EPIC]
**Visual:** distorsión gravitatoria + implosión + onda expansiva.

**Fases:**

* [0–400ms] Warp del fondo hacia centro
* [400–650ms] Scale 1.0→0.0
* [650–900ms] Anillo expansivo
* [800–1000ms] Distorsión en P2

```glsl
// VoidWarp.gdshader
uniform vec2 center = vec2(0.5,0.5);
uniform float pull = 0.0;

void fragment() {
  vec2 uv = SCREEN_UV;
  vec2 dir = center - uv;
  float d = length(dir);
  uv += normalize(dir)*pull/(d*d+0.02);
  COLOR = textureLod(SCREEN_TEXTURE,uv,0.0);
}
```

---

### EFECTO 04 · CRYSTAL — Fragmentación de cristal

**Trigger:** type == ARTIFACT, rarity en [RARE, LEGENDARY]
**Visual:** grietas Voronoi + fragmentos físicos.

**Fases:**

* [0–200ms] Grietas con shader Voronoi
* [200–700ms] Fragmentos Polygon2D
* [200–700ms] Física simple
* [600–800ms] Flash + mini fragmentos

```glsl
// CrystalVoronoi.gdshader
uniform float crack_reveal = 0.0;

void fragment() {
  vec2 uv = UV*6.0;
  vec2 cell=floor(uv);
  vec2 local=fract(uv)-0.5;
  float md=1.0;
  for(int x=-1;x<=1;x++)
  for(int y=-1;y<=1;y++){
    vec2 rp=vec2(fract(sin(dot(cell+vec2(x,y),vec2(127.1,311.7)))*43758.5));
    md=min(md,length(local-(rp-0.5+vec2(x,y))));
  }
  float glow=(1.0-step(0.06,md))*crack_reveal;
  COLOR=mix(texture(TEXTURE,UV),vec4(0.8,0.95,1.0,1.0),glow);
}
```

---

### EFECTO 05 · BLOOD — Invocación sanguínea

**Trigger:** type == CREATURE, rarity == LEGENDARY
**Visual:** goteo, dissolve invertido, reaparición desde el suelo.

**Fases:**

* [0–500ms] Goteo con shader + partículas
* [500–800ms] Dissolve rojo
* [800–1000ms] Impacto en P2
* [1000–1400ms] Reaparición

```glsl
// BloodDrip.gdshader
uniform sampler2D noise_tex;
uniform float drip_amount=0.0;
uniform float threshold=0.0;

void fragment() {
  vec2 uv=UV;
  float nx=texture(noise_tex,vec2(uv.x*3.0,0.5)).r;
  uv.y += drip_amount*nx*(1.0-uv.y);

  vec4 col=texture(TEXTURE,uv);
  float n=texture(noise_tex,vec2(uv.x,1.0-uv.y)).r;
  if(n<threshold) discard;

  float e=smoothstep(threshold,threshold+0.09,n);
  COLOR=mix(vec4(0.55,0.0,0.02,1.0),col,e);
}
```

---

## Implementación en Card.gd

```gdscript
enum PlayEffect { FIRE, ELECTRIC, VOID, CRYSTAL, BLOOD }

func get_effect() -> PlayEffect:
    if card_data.rarity == Rarity.LEGENDARY and card_data.type == CardType.CREATURE:
        return PlayEffect.BLOOD
    if card_data.rarity == Rarity.LEGENDARY or card_data.rarity == Rarity.EPIC:
        if card_data.type == CardType.ARTIFACT:
            return PlayEffect.CRYSTAL
        return PlayEffect.VOID
    if card_data.type == CardType.SPELL:
        return PlayEffect.ELECTRIC
    return PlayEffect.FIRE

func play_card():
    match get_effect():
        PlayEffect.FIRE:
            await _play_fire()
        PlayEffect.ELECTRIC:
            await _play_electric()
        PlayEffect.VOID:
            await _play_void()
        PlayEffect.CRYSTAL:
            await _play_crystal()
        PlayEffect.BLOOD:
            await _play_blood()

    card_played.emit(card_data)
    queue_free()
```

