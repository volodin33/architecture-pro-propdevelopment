#!/bin/bash

set -e
NS="audit-zone"
PASS=0
FAIL=0

echo "=== Проверка PodSecurity Admission ==="
echo ""

check_blocked() {
  local file=$1
  local name=$2
  if kubectl apply -f "$file" --dry-run=server 2>&1 | grep -q "violates PodSecurity"; then
    echo "✅ ЗАБЛОКИРОВАН: $name"
    PASS=$((PASS + 1))
  else
    echo "❌ НЕ ЗАБЛОКИРОВАН: $name (ожидалась блокировка!)"
    FAIL=$((FAIL + 1))
  fi
}

check_allowed() {
  local file=$1
  local name=$2
  if kubectl apply -f "$file" --dry-run=server 2>&1 | grep -q "created\|configured\|unchanged"; then
    echo "✅ РАЗРЕШЁН: $name"
    PASS=$((PASS + 1))
  else
    echo "❌ НЕ РАЗРЕШЁН: $name (должен проходить валидацию!)"
    FAIL=$((FAIL + 1))
  fi
}

echo "--- Небезопасные манифесты (должны быть заблокированы) ---"
check_blocked "../insecure-manifests/01-privileged-pod.yaml" "privileged pod"
check_blocked "../insecure-manifests/02-hostpath-pod.yaml"   "hostpath pod"
check_blocked "../insecure-manifests/03-root-user-pod.yaml"  "root user pod"

echo ""
echo "--- Безопасные манифесты (должны проходить) ---"
check_allowed "../secure-manifests/01-secure.yaml" "secure pod 01"
check_allowed "../secure-manifests/02-secure.yaml" "secure pod 02"
check_allowed "../secure-manifests/03-secure.yaml" "secure pod 03"

echo ""
echo "=== Результат: ✅ $PASS прошло, ❌ $FAIL упало ==="
