#!/usr/bin/env bash
set -euo pipefail
umask 077

runtime=${1:?expected released Redeven binary}
document=${2:?expected staged Host template}
root=$(mktemp -d "${TMPDIR:-${RUNNER_TEMP:?temporary directory required}}/h.XXXXXX")
mkdir "$root/home"
version=$(jq -er '.recommended_version as $v | select(.spec.host.npm.version == $v) | .recommended_version' "$document")
HOME="$root/home" "$runtime" run --mode local --presentation machine --state-root "$root/state" --local-ui-bind 127.0.0.1:0 --local-ui-protocol http --permission-policy execute_read_write --startup-report-file "$root/ready.json" >"$root/runtime.log" 2>&1 &
runtime_pid=$!
service=''
api() {
  curl --silent --show-error --max-time 40 --header "Origin: $origin" --header 'Content-Type: application/json' "${@:2}" "$origin/_redeven_proxy/api/$1" | jq -e 'if .ok then .data else error(.error_code + ": " + .error) end'
}
settle() {
  local summary
  summary=$(curl --silent --show-error --fail --max-time 540 "$origin/_redeven_proxy/api/managed-web-service-operations/$1/events" | sed -n 's/^data: //p' | jq -nc 'reduce inputs as $op (null; $op | {state,error_code,stage})') || return 1
  printf '%s\n' "$summary" >&2
  jq -e '.state == "succeeded"' <<<"$summary" >/dev/null
}
cleanup() {
  local result=$?
  if [[ -n "$service" ]]; then
    local receipt
    receipt=$(api "managed-web-services/$service/operations" --data '{"request_id":"smoke-stop","action":"stop"}') && settle "$(jq -er '.operation_id' <<<"$receipt")" || result=1
  fi
  kill "$runtime_pid" 2>/dev/null || true
  wait "$runtime_pid" || true
  rm -rf "$root"
  exit "$result"
}
trap cleanup EXIT
for ((attempt=0; attempt<300; attempt++)); do
  kill -0 "$runtime_pid" || { echo 'Isolated runtime exited before admission' >&2; exit 1; }
  if jq -e '.status == "ready"' "$root/ready.json" >/dev/null 2>&1; then break; fi
  sleep 0.2
done
origin=$(jq -er '.local_ui_url | select(test("^http://127\\.0\\.0\\.1:[0-9]+/?$")) | rtrimstr("/")' "$root/ready.json")
template=$(jq -c '{request_id:"smoke-template",name:"Release qualification",spec}' "$document" | api managed-web-service-templates --data-binary @- | jq -er .template_id)
request=$(jq -nc --arg template "$template" '{request_id:"smoke-install",deployment:"host",template_id:$template}')
plan=$(api managed-web-services/install-plans --data "$request")
receipt=$(jq -c --argjson plan "$plan" '. + {plan_digest:$plan.plan_digest,workspace_path:$plan.workspace_path}' <<<"$request" | api managed-web-services --data-binary @-)
service=$(jq -er '.service.service_id' <<<"$receipt")
settle "$(jq -er '.operation.operation_id' <<<"$receipt")"
api managed-web-services | jq -e --arg version "$version" --arg id "$service" '.services[] | select(.service_id == $id) | .status == "running" and .release_status.current_release.version == $version' >/dev/null
printf 'Healthy Host release: %s\n' "$version"
