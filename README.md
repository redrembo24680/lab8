# ІС AutoValue — модель C4 (ЛР № 8, ПІС)

Архітектура інформаційної системи оцінки справедливої ринкової ціни (FMP) і ймовірності швидкого продажу (SVS) вживаних авто.

## Структура

- `workspace.dsl` — модель і подання (Structurizr DSL): контекст, контейнери, компоненти API, динамічна UC-02, розгортання Production
- `docs/adr/` — архітектурні рішення ADR-01…ADR-04
- `diagrams/` — експортовані діаграми
- `db/forward_en.sql` — скрипт БД (ЛР № 4) зі змінами ЛР № 7–8 (`valuation.history_status`, `ml_model.artifact_path`)

## Як відкрити

```
docker run -it --rm -p 8080:8080 -v ${PWD}:/usr/local/structurizr structurizr/structurizr local
```

Потім відкрити http://localhost:8080.

Автор: Чишинський Роман, гр. ОІ-22
