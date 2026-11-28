# Demo S.A.

Made up, for the tests.

## Empresa

```json
{
  "id": "demo",
  "name": "Demo S.A.",
  "initials": "DE",
  "tagline": "Una empresa de prueba",
  "subtitle": "Inventada para los tests.",
  "badge": "CUIT 00-00000000-0",
  "industry": "Agropecuaria",
  "hq": "Mendoza",
  "founded": 1980,
  "employees": 3,
  "stage": "Familiar",
  "website": "",
  "updated": "2026-09-23",
  "tags": ["Prueba"],
  "cuit": "00-00000000-0",
  "legalName": "DEMO S.A.",
  "address": "Calle Falsa 123",
  "cover": "archivos/campo.jpg"
}
```

## Entradas

### 1. A qué se dedican

```json
{
  "name": "A qué se dedican",
  "updated": "2026-03-04",
  "parts": [
    { "t": "text", "v": "Engorde de ganado." },
    { "t": "date", "v": [["4 mar 2026", "Primera visita"]] },
    { "t": "picture", "v": [["archivos/campo.jpg", "El campo"], "archivos/campo.jpg"] }
  ]
}
```

### 2. Papeles

```json
{
  "name": "Papeles",
  "kind": "Decisiones",
  "updated": "2026-05-01",
  "parts": [
    { "t": "doc", "v": [["archivos/acta.pdf", "Acta de asamblea"]] },
    { "t": "todo", "v": [[false, "Firmar el acta"], [true, "Pedir la copia"]] }
  ]
}
```
