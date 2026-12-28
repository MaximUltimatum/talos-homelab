#!/usr/bin/env bash
# Pull a live Secret back to plaintext local files using a SealedSecret manifest
# for its name/namespace. Usage: export-sealed-secret.sh <sealed.yaml> [namespace]
set -euo pipefail

file=${1:?usage: $0 <sealed.yaml> [namespace]}

name=$(grep -m1 -E '^  name:' "$file" | awk '{print $2}')
ns=${2:-$(grep -m1 -E '^  namespace:' "$file" | awk '{print $2}' || true)}
ns=${ns:-default}

umask 077

kubectl get secret "$name" -n "$ns" \
  -o go-template='{{ range $k, $v := .data }}{{ $k }}={{ $v | base64decode }}{{ "\n" }}{{ end }}' \
  > "${name}.env"

kubectl get secret "$name" -n "$ns" -o yaml \
  | yq '.stringData = (.data | with_entries(.value |= @base64d))
       | del(.data, .metadata.resourceVersion, .metadata.uid, .metadata.creationTimestamp, .metadata.managedFields)' \
  > "${name}-secret.yaml"

echo "Wrote ${name}.env and ${name}-secret.yaml (secret: ${ns}/${name})"
