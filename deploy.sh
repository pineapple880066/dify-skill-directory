#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$ROOT_DIR/.env"
COMPOSE_FILE="$ROOT_DIR/docker-compose.yml"

docker_command() {
  if docker info >/dev/null 2>&1; then
    DOCKER=(docker)
    return
  fi
  if command -v sudo >/dev/null 2>&1 && sudo -n docker info >/dev/null 2>&1; then
    DOCKER=(sudo docker)
    return
  fi
  echo "ERROR: Cannot access the Docker daemon." >&2
  echo "Run 'sudo -v' first, or ask the administrator to add your account to the docker group." >&2
  exit 1
}

compose() {
  "${DOCKER[@]}" compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE" "$@"
}

detect_dify_network() {
  local api_id
  api_id="$("${DOCKER[@]}" ps --filter label=com.docker.compose.service=api -q | head -n 1)"
  if [[ -z "$api_id" ]]; then
    return 1
  fi
  "${DOCKER[@]}" inspect "$api_id" \
    --format '{{range $name, $_ := .NetworkSettings.Networks}}{{println $name}}{{end}}' | head -n 1
}

require_env() {
  if [[ ! -f "$ENV_FILE" ]]; then
    echo "ERROR: .env not found. Run './deploy.sh init [Dify network]' first." >&2
    exit 1
  fi
}

init() {
  if [[ -f "$ENV_FILE" ]]; then
    echo ".env already exists; it was not overwritten."
    exit 0
  fi

  local network="${1:-}"
  if [[ -z "$network" ]]; then
    network="$(detect_dify_network || true)"
  fi
  if [[ -z "$network" ]]; then
    echo "ERROR: Dify network was not detected." >&2
    echo "Run 'docker network ls', then use './deploy.sh init NETWORK_NAME'." >&2
    exit 1
  fi
  if ! "${DOCKER[@]}" network inspect "$network" >/dev/null 2>&1; then
    echo "ERROR: Docker network does not exist: $network" >&2
    exit 1
  fi
  if ! command -v openssl >/dev/null 2>&1; then
    echo "ERROR: openssl is required to generate the API key." >&2
    exit 1
  fi

  umask 077
  {
    printf 'DIFY_NETWORK=%s\n' "$network"
    printf 'SKILL_DIRECTORY_API_KEY=%s\n' "$(openssl rand -hex 32)"
    printf 'SKILLS_HOST_PATH=./examples/skills\n'
    printf 'LOG_LEVEL=INFO\n'
  } > "$ENV_FILE"
  echo "Created $ENV_FILE with mode 0600 and Dify network $network."
}

verify() {
  require_env
  compose ps
  "${DOCKER[@]}" exec dify-skill-directory python -c \
    'import json, os, urllib.request; r=urllib.request.Request("http://127.0.0.1:8080/v1/health", headers={"X-API-Key": os.environ["SKILL_DIRECTORY_API_KEY"]}); print(json.dumps(json.load(urllib.request.urlopen(r, timeout=10)), ensure_ascii=False, indent=2))'
}

show_key() {
  require_env
  local key
  key="$(sed -n 's/^SKILL_DIRECTORY_API_KEY=//p' "$ENV_FILE")"
  if [[ -z "$key" ]]; then
    echo "ERROR: SKILL_DIRECTORY_API_KEY is missing from .env." >&2
    exit 1
  fi
  printf '%s\n' "$key"
}

case "${1:-}" in
  init)
    docker_command
    init "${2:-}"
    ;;
  up)
    docker_command
    require_env
    compose up -d --build
    ;;
  verify)
    docker_command
    verify
    ;;
  logs)
    docker_command
    require_env
    compose logs --tail 200 -f skill-directory
    ;;
  show-key)
    show_key
    ;;
  down)
    docker_command
    require_env
    compose down
    ;;
  *)
    echo "Usage: $0 {init [network]|up|verify|show-key|logs|down}" >&2
    exit 2
    ;;
esac
