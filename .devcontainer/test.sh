#!/usr/bin/env bash
set -euo pipefail

cd /workspace
bun install --frozen-lockfile
bun run verify

# OpenCode 1.x waits for a background Arborist install of @opencode-ai/plugin
# into every config directory before loading external plugins. That install
# can stall indefinitely on registry fetches, hanging the smoke test even
# though the plugin under test is a local file. Pre-seed the config
# directories with a stub node_modules + package-lock declaring the plugin
# so V1's own dependency check skips the install (the bundled dist does not
# import @opencode-ai/plugin from the config directory at runtime).
seed_opencode_deps() {
  local dir="$1"
  local version="$2"
  mkdir -p "$dir/node_modules/@opencode-ai/plugin"
  printf '{"name":"opencode","dependencies":{"@opencode-ai/plugin":"%s"}}\n' "$version" > "$dir/package.json"
  printf '{"name":"opencode","lockfileVersion":3,"packages":{"":{"dependencies":{"@opencode-ai/plugin":"%s"}}}}\n' "$version" > "$dir/package-lock.json"
}

test_version() {
  local version="$1"
  local config="$2"
  local config_home="/tmp/opencode-${version}/config"
  local data_home="/tmp/opencode-${version}/data"
  local working_directory="/workspace"

  rm -rf "/tmp/opencode-${version}"
  mkdir -p "$config_home/opencode" "$data_home"

  if [[ "$version" != 2.* ]]; then
    seed_opencode_deps "$config_home/opencode" "$version"
    seed_opencode_deps "$HOME/.config/opencode" "$version"
    seed_opencode_deps "$HOME/.opencode" "$version"
    if [[ -d "$working_directory/.opencode" ]]; then
      seed_opencode_deps "$working_directory/.opencode" "$version"
    fi
  fi

  if [[ -n "${KILO_CODE_API_KEY:-}" ]]; then
    mkdir -p "$data_home/opencode"
    KILO_CODE_API_KEY="$KILO_CODE_API_KEY" \
      AUTH_FILE="$data_home/opencode/auth.json" \
      bun -e 'await Bun.write(process.env.AUTH_FILE, JSON.stringify({ "kilo-code": { type: "api", key: process.env.KILO_CODE_API_KEY } }))'
  fi

  if [[ "$version" == 2.* ]]; then
    local opencode_command="/opt/opencode-v2/node_modules/.bin/opencode2"
  else
    local opencode_command="$HOME/.opencode/bin/opencode"
    local models_args=(models kilo-code)
  fi

  if [[ "$version" == 2.* ]]; then
    cp "$config" "$config_home/opencode/opencode.json"
    working_directory="/tmp/opencode-${version}/project"
    local plugin_dir="$working_directory/.opencode/plugins/kilo-code"
    mkdir -p "$(dirname "$plugin_dir")"
    git -C "$working_directory" init --quiet
    ln -s /workspace "$plugin_dir"
    git -C "$working_directory" add .
    git -C "$working_directory" -c user.name="OpenCode Smoke" -c user.email="smoke@example.invalid" commit --quiet --allow-empty -m "Smoke test"
    git -C "$working_directory" remote add origin https://example.invalid/kilo-code-smoke.git
  else
    cp "$config" "$config_home/opencode/opencode.jsonc"
  fi

  echo "Testing OpenCode ${version}"
  "$opencode_command" --version
  if [[ "$version" != 2.* ]]; then
    models_output=$(
      XDG_CONFIG_HOME="$config_home" \
      XDG_DATA_HOME="$data_home" \
      timeout -k 10s 60s "$opencode_command" "${models_args[@]}" 2>&1
    )
    if [[ "$models_output" != *"kilo-code/"* ]]; then
      printf '%s\n' "$models_output"
      echo "Kilo Code provider was not loaded by OpenCode ${version}" >&2
      return 1
    fi
    echo "Kilo Code provider loaded."
  fi

  if [[ "$version" == 2.* ]]; then
    completion_output=$( \
      cd "$working_directory" && \
      XDG_CONFIG_HOME="$config_home" \
      XDG_DATA_HOME="$data_home" \
      timeout -k 10s 60s "$opencode_command" run --standalone "Reply with exactly OK." 2>&1
    )
    printf '%s\n' "$completion_output"
    if [[ "$completion_output" != *"OK"* ]]; then
      echo "Kilo Code completion failed in OpenCode ${version}" >&2
      return 1
    fi
    echo "Kilo Code model loaded and completed."
  fi

  if [[ -n "${KILO_CODE_API_KEY:-}" && "$version" != 2.* ]]; then
    completion_output=$(
      XDG_CONFIG_HOME="$config_home" \
      XDG_DATA_HOME="$data_home" \
      timeout -k 10s 60s "$opencode_command" run "Reply with exactly OK." 2>&1
    )
    printf '%s\n' "$completion_output"
    if [[ "$completion_output" != *"OK"* ]]; then
      echo "Kilo Code completion failed in OpenCode ${version}" >&2
      return 1
    fi
  elif [[ "$version" != 2.* ]]; then
    echo "Skipping live completion; set KILO_CODE_API_KEY to run it."
  fi
}

test_version "1.18.31" "/workspace/.devcontainer/opencode-v1.jsonc"
test_version "2.0.18" "/workspace/.devcontainer/opencode-v2.jsonc"
