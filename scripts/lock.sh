#!/bin/sh
# Regenerates the committed .terraform.lock.hcl files. Run with OpenTofu (CI: .github/workflows/provider-lock.yaml).
set -eu
cd "$(dirname "$0")/.."

# The directories CI runs `tofu init` in (tofu-test.yaml, test-apply.yaml).
for dir in . examples/test modules/gluekube; do
  echo "== $dir"
  # Upgrade only when a pin no longer matches the lock, so unpinned providers don't drift.
  if ! out=$(tofu -chdir="$dir" init -backend=false -input=false -no-color 2>&1); then
    # tofu wraps long error lines.
    case "$(printf '%s' "$out" | tr '\n' ' ')" in
      *"does not match configured version constraint"*)
        echo "A provider pin changed; upgrading the lock file"
        tofu -chdir="$dir" init -upgrade -backend=false -input=false -no-color ;;
      *) printf '%s\n' "$out"; exit 1 ;;
    esac
  fi

  tofu -chdir="$dir" providers lock -no-color \
    -platform=linux_amd64 -platform=linux_arm64 -platform=linux_386 -platform=linux_arm \
    -platform=darwin_amd64 -platform=darwin_arm64 \
    -platform=windows_amd64 -platform=windows_386
done
