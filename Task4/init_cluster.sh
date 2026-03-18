#!/bin/bash
set -e

echo "==> Создаём кластер..."
kind create cluster --config "./kuber/kind-config.yaml"

echo "==> Применяем роли..."
kubectl apply -f "./kuber/roles.yaml"

echo "==> Создаём пользователей..."
bash "./kuber/create_users.sh"

echo "==> Привязываем роли..."
kubectl apply -f "./kuber/bindings.yaml"

echo ""
echo "✓ Кластер готов"
