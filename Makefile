.PHONY: test lint metadata compose-config package scan check

PYTHON ?= python3

test:
	PYTHONPATH=service $(PYTHON) -m pytest service/tests

lint:
	$(PYTHON) -m ruff check service plugin tests

metadata:
	$(PYTHON) -m pytest tests

compose-config:
	DIFY_NETWORK=test-network SKILL_DIRECTORY_API_KEY=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa docker compose --env-file .env.example config --quiet

package:
	./scripts/package-plugin.sh

scan:
	./scripts/check-secrets.sh

check: test lint metadata scan
