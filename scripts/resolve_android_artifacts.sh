#!/usr/bin/env bash
set -euo pipefail

WORK_DIR="${workingDir:-.}"
INPUT_AAB="${1:-build/app/outputs/bundle/release/app-release.aab}"
INPUT_MAPPING="${2:-build/app/outputs/mapping/release/mapping.txt}"
INPUT_SYMBOLS="${3:-build/app/intermediates/merged_native_libs/release/out/lib}"

# 1. Resolve AAB (handles flavors / custom output paths)
RESOLVED_AAB=""
if [[ -f "${WORK_DIR}/${INPUT_AAB}" ]]; then
  RESOLVED_AAB="${WORK_DIR}/${INPUT_AAB}"
else
  RESOLVED_AAB=$(find "${WORK_DIR}/build/app/outputs/bundle" -type f -name "*.aab" 2>/dev/null | head -n 1 || true)
fi

if [[ -z "$RESOLVED_AAB" ]]; then
  echo "❌ Error: No .aab found under ${WORK_DIR}/build/app/outputs/bundle"
  exit 1
fi

# 2. Resolve mapping.txt (empty string if minifyEnabled is false)
RESOLVED_MAPPING=""
if [[ -f "${WORK_DIR}/${INPUT_MAPPING}" ]]; then
  RESOLVED_MAPPING="${WORK_DIR}/${INPUT_MAPPING}"
else
  RESOLVED_MAPPING=$(find "${WORK_DIR}/build/app/outputs/mapping" -type f -name "mapping.txt" 2>/dev/null | head -n 1 || true)
fi

# 3. Resolve native debug symbols dir (handles AGP <=8.2, AGP 8.3+/9.x merge*NativeLibs, and flavors)
RESOLVED_SYMBOLS=""
if [[ -e "${WORK_DIR}/${INPUT_SYMBOLS}" ]]; then
  RESOLVED_SYMBOLS="${WORK_DIR}/${INPUT_SYMBOLS}"
else
  while IFS= read -r candidate; do
    if find "$candidate" -type f -name "*.so" -print -quit 2>/dev/null | grep -q .; then
      RESOLVED_SYMBOLS="$candidate"
      break
    fi
  done < <(find "${WORK_DIR}/build/app/intermediates/merged_native_libs" -type d -path "*/out/lib" 2>/dev/null || true)
fi

echo "📦 Resolved Android artifacts:"
echo "   - AAB:          ${RESOLVED_AAB}"
echo "   - Mapping:      ${RESOLVED_MAPPING:-<none - skipping>}"
echo "   - DebugSymbols: ${RESOLVED_SYMBOLS:-<none - skipping>}"

if [[ -n "${GITHUB_ENV:-}" ]]; then
  {
    echo "RESOLVED_AAB=${RESOLVED_AAB}"
    echo "RESOLVED_MAPPING=${RESOLVED_MAPPING}"
    echo "RESOLVED_SYMBOLS=${RESOLVED_SYMBOLS}"
  } >> "$GITHUB_ENV"
fi
