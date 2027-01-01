# TEKO — Resumen ejecutivo

> **Servicios que impulsan vidas.** Tecnología, oportunidades y confianza para un Paraguay más fuerte.

## En una página

**El problema.** Contratar a un técnico en Paraguay es una apuesta. No hay garantías, el trabajo es mayormente
informal y, cuando algo sale mal, nadie responde. Del otro lado, miles de trabajadores con oficio no consiguen
clientes estables, y muchas familias no tienen una primera oportunidad concreta para salir adelante.

**La propuesta.** TEKO es un ecosistema de servicios técnicos bajo demanda que une cuatro piezas:

- **TEKO Marketplace** — clientes y profesionales verificados, con presupuesto, contrato, pago y reputación en
  una sola plataforma. **Ya está construido.**
- **TEKO Enterprise** — divisiones especializadas (electricidad, plomería, climatización…) codirigidas con socios
  ingenieros, con técnicos empleados formalmente y garantía institucional.
- **TEKO Academy** — formación técnica con práctica real, en alianza con instituciones de formación.
- **Fundación TEKO** — becas y acompañamiento para familias vulnerables que se comprometen a progresar.

**Dónde estamos.** La plataforma funciona en web y en móvil, con pagos locales a través de Dinelco en su etapa
final de integración, y está validada con pruebas automatizadas de punta a punta.

**A dónde vamos.** Lanzar el Marketplace a producción, abrir la primera división Enterprise y, sobre esa base,
la Academy y la Fundación.

![El ecosistema TEKO](img/infographic-opportunities-progress.png)

## 1. El problema

| Para el cliente | Para el técnico | Para la sociedad |
|---|---|---|
| No sabe a quién contratar ni qué garantías tiene | Trabajo informal, sin estabilidad ni seguridad social | Falta mano de obra calificada y certificada |
| Las apps existentes se desentienden cuando hay daños | Sin un camino de crecimiento profesional | Familias atrapadas en la pobreza por falta de una primera oportunidad |

## 2. La propuesta: un ecosistema de cuatro piezas

Cada pieza alimenta a las demás: la Fundación acerca personas a la Academy; la Academy forma talento para el
Marketplace y para Enterprise; los mejores profesionales del Marketplace ascienden a Enterprise; y una parte de lo
que generan el Marketplace y Enterprise financia a la Fundación.

```mermaid
flowchart TB
    FUND["<b>Fundación TEKO</b><br/>becas y acompañamiento"]
    ACA["<b>TEKO Academy</b><br/>formación y pasantías"]
    MKT["<b>TEKO Marketplace</b><br/>HOY"]
    ENT["<b>TEKO Enterprise</b><br/>divisiones con socios"]

    FUND -- "becas" --> ACA
    ACA -- "talento certificado" --> MKT
    ACA -- "pasantías" --> ENT
    MKT -- "ascenso por rendimiento" --> ENT
    MKT -. "% de cada servicio" .-> FUND
    ENT -. "padrinazgo de empresas" .-> FUND
    ENT -- "empleo de egresados" --> ACA

    classDef hoy fill:#d1fae5,stroke:#059669,color:#064e3b
    classDef futuro fill:#e0e7ff,stroke:#4f46e5,color:#1e1b4b
    classDef social fill:#fef3c7,stroke:#d97706,color:#78350f
    class MKT hoy
    class ACA,ENT futuro
    class FUND social
```

**Propósito:** formalizar el trabajo técnico con tecnología, educación y responsabilidad compartida.

**Valores:** confianza, transparencia, calidad, oportunidad e impacto.

![Las cuatro piezas del ecosistema](img/ecosystem-layers.png)

## 3. TEKO Marketplace — disponible hoy

Una sola cuenta permite operar como cliente o como profesional, desde la web o la app móvil.

- **Profesionales verificados:** revisión de documentos, antecedentes y portafolio antes de ofrecer servicios.
- **Servicio de punta a punta:** solicitud → presupuestos con varias opciones → contrato firmado → bitácora de
  avance en tiempo real → pago seguro → calificación mutua.
- **Pagos locales:** cobro integrado en la app con Dinelco, sin salir de la plataforma.
- **Respaldo:** disputas con mediación, reembolsos y propinas.
- **Transparencia:** consentimientos legales versionados y registro de auditoría de cada operación.

**Cómo genera ingresos:** una comisión configurable por servicio, ajustable por categoría o por profesional.

## 4. TEKO Enterprise — próxima etapa

Divisiones por rubro, cada una codirigida por un **socio industrial calificado** (por ejemplo, un ingeniero
matriculado para la división eléctrica).

| El socio aporta | TEKO aporta |
|---|---|
| Capital para equipamiento, liderazgo operativo y firma técnica | Plataforma, cobro, marketing y cartera de clientes |

- Técnicos **empleados formalmente**, con salario, bonos, herramientas y seguridad social.
- **Garantía institucional TEKO** y póliza de responsabilidad civil para el cliente.
- Tarifa premium, con el margen repartido entre TEKO y el socio según el acuerdo de cada división.
- Clientes residenciales y empresas (B2B).

## 5. TEKO Academy — formación con salida laboral

Formación técnica en oficios, con práctica real dentro de las divisiones Enterprise, dictada junto con
instituciones de formación y con los propios socios.

| Modalidad | Para quién |
|---|---|
| Pagada | Cualquier persona o empresa que capacita a su personal |
| Media beca | Personas de ingresos bajos con algo de capacidad de pago |
| Beca completa | Familias acompañadas por la Fundación y casos evaluados |
| Beca con devolución solidaria (opcional) | Quien la elige: devuelve sin interés solo si consigue empleo, y financia la beca del siguiente alumno |

```mermaid
flowchart TB
    A(["Alumno"]) --> C["Curso<br/>teoría + evaluación"]
    C --> P["Pasantía en<br/>una división"]
    P --> R{"Rendimiento"}
    R -- "Sobresaliente" --> E["Empleado Enterprise<br/>con seguridad social"]
    R -- "Aprobado" --> M["Profesional independiente<br/>en el Marketplace"]
    M -- "excelencia sostenida" --> E
```

## 6. Fundación TEKO — oportunidades con compromiso

Acompaña a personas y familias en situación vulnerable que **quieren salir adelante y se comprometen a hacerlo**.
No es asistencialismo: es un plan con metas claras y apoyo que crece a medida que se cumplen.

1. **Derivación o postulación** — desde programas sociales, municipios, ONGs o la propia persona.
2. **Evaluación profesional** — trabajador social matriculado, criterios públicos y decisión de un comité.
3. **Plan de compromiso familiar** — metas por cada miembro y el apoyo que recibe.
4. **Acompañamiento mensual** — cada meta cumplida habilita el siguiente nivel de apoyo.
5. **Egreso** — empleo formal en Enterprise o alta como profesional independiente, con seguimiento posterior.

**Un ejemplo.** Un padre que hoy limpia vidrios en la calle, con esposa y cinco hijos: recibe una beca completa en
electricidad y viático de transporte; al aprobar el primer módulo obtiene su kit de herramientas; tras la pasantía,
una oferta de empleo formal. Sus hijos reciben útiles y apoyo escolar mientras sostienen su asistencia a clases.

**Principios que no se negocian:**
- se ayuda a quien se esfuerza, con dignidad y sin exponer a las familias;
- ningún menor trabaja: el beneficio para los hijos es estudiar;
- las becas sociales nunca se convierten en deuda;
- el fondo social trabaja con un presupuesto anual cerrado y un reporte público de impacto.

## 7. Modelo de negocio y financiamiento social

| Fuente de ingreso | Pieza |
|---|---|
| Comisión por servicio | Marketplace |
| Tarifas premium y contratos corporativos | Enterprise |
| Matrículas, cursos y certificaciones | Academy |
| Membresías y planes para profesionales y clientes frecuentes | Marketplace |
| Alianzas y padrinazgos de empresas | Fundación |

**El fondo social** se alimenta de un porcentaje fijo y público de cada servicio (propuesta inicial: 1 %), del
redondeo solidario opcional del cliente, del padrinazgo de empresas, de convenios con instituciones y de
donaciones. Financia becas, kits de herramientas, apoyo escolar y el equipo de trabajo social.

**Por qué tiene sentido de negocio:** talento calificado y leal para Enterprise, menor costo de reclutamiento, una
marca con propósito verificable y acceso a alianzas institucionales.

## 8. TEKO frente a la competencia

| Dimensión | Apps locales (Hand, Pimer) | Plataformas globales (TaskRabbit, Thumbtack) | TEKO |
|---|---|---|---|
| Responsabilidad | Deslindada en los términos | Seguro limitado | Garantía institucional en Enterprise |
| Relación con técnicos | Trabajo por encargo | Trabajo por encargo | Carrera: becado → independiente → empleado |
| Estructura | Intermediario | Red de subcontratistas | Divisiones con socios especialistas |
| Origen del talento | Captación abierta | Captación abierta | Verificación + cantera propia |
| Transparencia | Limitada | Limitada | Consentimientos, auditoría y trazabilidad |
| Impacto social | — | — | Fundación con metas y reporte público |

## 9. Estado actual de la plataforma

| Área | Estado |
|---|---|
| Aplicaciones | Portal web (clientes, profesionales y administración) y app móvil (Android/iOS) operativos |
| Flujo de servicio completo | Funcionando: solicitud, presupuestos, contrato, bitácora, pago, calificación y disputas |
| Pagos locales (Dinelco) | Integrado en la plataforma; pendiente la conexión productiva con credenciales propias |
| Calidad | Más de 3.000 pruebas automatizadas, incluidas pruebas de punta a punta contra el sistema real en cada entrega |
| Seguridad | Auditoría completa de accesos y privacidad; más de 60 mejoras aplicadas, incluida la protección de la ubicación de los profesionales |
| Experiencia de usuario | Rediseño del portal web con referencias de las apps mejor valoradas; accesibilidad verificada |

## 10. Hoja de ruta

Cada etapa arranca cuando se cumple la anterior.

```mermaid
flowchart TB
    F1["<b>Etapa 1</b><br/>Marketplace en producción"]
    F2["<b>Etapa 2</b><br/>Primera división Enterprise"]
    F3["<b>Etapa 3</b><br/>TEKO Academy"]
    F3b["<b>Etapa 3b</b><br/>Fundación + piloto<br/>con 5 familias"]
    F4["<b>Etapa 4</b><br/>Nuevas divisiones<br/>y escala regional"]
    F1 --> F2 --> F3 --> F4
    F2 --> F3b
    F3 --> F3b
    F3b --> F4
    classDef actual fill:#d1fae5,stroke:#059669,color:#064e3b
    class F1 actual
```

| Etapa | Hitos |
|---|---|
| **1. Marketplace en producción** (en curso) | Cerrar la validación integral, activar pagos con Dinelco, configuración fiscal, publicar en las tiendas y piloto en un rubro |
| **2. Primera división Enterprise** | Constituir la estructura societaria, sumar al socio de la división eléctrica, portal para empresas |
| **3. TEKO Academy** | Alianza con instituciones de formación para el primer oficio; cohortes con pasantías |
| **3b. Fundación TEKO** | Constituir la fundación, primer trabajador social, piloto de 6 meses con unas 5 familias y primer reporte de impacto |
| **4. Escala** | Nuevas divisiones según la demanda, expansión regional y crecimiento del programa social |

## 11. Alianzas a construir

| Institución | Qué se busca |
|---|---|
| SNPP y SINAFOCAL | Cursos certificados y habilitación de la Academy como institución de formación |
| MTESS | Inserción laboral formal y marco de pasantías |
| MDS | Derivación de familias de programas sociales como siguiente paso hacia el empleo |
| SNJ y MEC | Acompañamiento a jóvenes y seguimiento escolar de los hijos |
| Universidades (Trabajo Social) | Pasantías supervisadas en la Fundación |
| Empresas | Padrinazgo de becas y contratos Enterprise |

## 12. Riesgos y cómo los gestionamos

| Riesgo | Gestión |
|---|---|
| Sostenibilidad del programa social | Presupuesto anual cerrado; cupos según fondos disponibles; lista de espera en lugar de déficit |
| Datos sensibles de las familias | Consentimiento explícito, acceso restringido y separado de la plataforma comercial |
| Favoritismo en la asignación de ayuda | Criterios públicos, comité de varias personas y decisiones registradas |
| Encuadre legal y tributario | Estructura societaria, régimen de donaciones y pasantías validados con asesoría profesional antes de ejecutar |
| Dependencia de un proveedor de pagos | Plataforma preparada para sumar otros proveedores sin cambiar el negocio |

## 13. Próximos pasos

1. Completar la validación integral de la plataforma y activar los pagos con Dinelco.
2. Publicar las apps y lanzar el piloto del Marketplace en un rubro.
3. Definir la estructura societaria con asesoría legal y contable.
4. Sumar al primer socio industrial para la división eléctrica.
5. Iniciar conversaciones con instituciones de formación para la Academy.
