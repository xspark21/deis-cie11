.DEFAULT_GOAL := ayuda
.PHONY: ayuda instalar causas casos informe test formato todo

ayuda:
	@grep -hE '^[a-z]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-10s %s\n", $$1, $$2}'

instalar:  ## dependencias
	uv sync

causas:  ## construye causas.csv
	uv run build.py

casos:  ## atenciones por causa, desde data
	uv run casos.py

informe:  ## compila el PDF
	typst compile --root . docs/metodologia.typ

test:  ## pruebas
	uv run pytest -q

formato:  ## corrige estilo
	uv run ruff check --fix .
	uv run ruff format .

todo: test causas informe  ## pruebas, tabla e informe
