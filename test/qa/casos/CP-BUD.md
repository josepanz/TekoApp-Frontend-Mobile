# CP-BUD — Presupuestos: ítems a elección, presupuestos adicionales y precio fijado (H-06)

Repo: Mobile (MOB). Trazabilidad: matriz S2 H-06; TekoApp-Backend #116 (el total lo calcula el servidor, DEF-BE-058).
Todos son automatizados (unitaria/widget, Dio mockeado). Sin emulador en este entorno: no hay flujo Maestro para estos casos.

| ID | Título | Tipo | Prio | Resultado esperado | Automatizado en |
|---|---|---|---|---|---|
| CP-MOB-BUD-101 | Una respuesta sin campos de selección se lee como ítem obligatorio y seleccionado | unitaria | P1 | `selectionType == required`, `isSelected == true` | `test/features/budgets/models/budget_selection_test.dart` |
| CP-MOB-BUD-102 | Selección inicial (primera alternativa) y estimado local | unitaria | P1 | referencias `['eco']`, estimado 120; con opcional y premium 210 | `budget_selection_test.dart` |
| CP-MOB-BUD-103 | El borrador valida grupos/opcionales, calcula el rango y manda el grupo solo en alternativas | unitaria | P1 | `groupRequired`, `groupTooSmall`, `onlyOptional`; rango 120–210 | `budget_selection_test.dart` |
| CP-MOB-BUD-104 | El cliente acepta parcialmente un adicional: solo viajan las referencias elegidas | widget | P0 | POST accept con `{selectedItemReferenceIds: ['prem']}`; aviso de precio fijado | `test/features/budgets/widgets/additional_budgets_test.dart` |
| CP-MOB-BUD-105 | Adicional aceptado: estado y total con texto, "No incluido" en lo no elegido, sin acciones | widget | P1 | "Aceptado", "Total aceptado: Gs. 100000", 3 "No incluido" | `additional_budgets_test.dart` |
| CP-MOB-BUD-106 | Modo profesional: ofrece enviar un adicional y no responde por el cliente; el armado manda el tipo de cada ítem y nunca un total | widget | P0 | botón de envío visible, sin aceptar; POST con `selectionType` y sin `totalPrice` | `additional_budgets_test.dart` |
| CP-MOB-BUD-107 | Elegir una opción con ítems a elección: hoja con radios por grupo y checkboxes, estimado y PATCH solo con referencias | widget | P0 | "Total estimado" 120000 → 180000; PATCH `{selectedItemReferenceIds: ['extra', 'orig']}` | `test/features/budgets/widgets/budget_comparison_screen_test.dart` · H-06 |
| CP-MOB-BUD-108 | Repositorio: select con selección, listado/aceptación/rechazo de adicionales y 409 tipado | unitaria | P0 | cuerpos exactos; rechazo sin selección; `BudgetConflictFailure` | `test/features/budgets/data/budgets_repository_test.dart` · grupo H-06 |
