#!/bin/bash
echo "=== Проверка OPA Gatekeeper ==="
echo ""

echo "--- ConstraintTemplates ---"
kubectl get constrainttemplates k8snoprivileged k8snohostpath k8srunasnonroot 2>/dev/null \
  && echo "✅ Все ConstraintTemplates установлены" \
  || echo "❌ Один или несколько ConstraintTemplates отсутствуют"

echo ""
echo "--- Constraints ---"
kubectl get k8snoprivileged deny-privileged-containers 2>/dev/null \
  && echo "✅ deny-privileged-containers активен" \
  || echo "❌ deny-privileged-containers не найден"

kubectl get k8snohostpath deny-hostpath-volumes 2>/dev/null \
  && echo "✅ deny-hostpath-volumes активен" \
  || echo "❌ deny-hostpath-volumes не найден"

kubectl get k8srunasnonroot deny-root-user 2>/dev/null \
  && echo "✅ deny-root-user активен" \
  || echo "❌ deny-root-user не найден"

echo ""
echo "--- Нарушения зафиксированные Gatekeeper ---"
kubectl get k8snoprivileged deny-privileged-containers -o jsonpath='{.status.totalViolations}' 2>/dev/null \
  | xargs -I{} echo "Privileged violations: {}"

kubectl get k8snohostpath deny-hostpath-volumes -o jsonpath='{.status.totalViolations}' 2>/dev/null \
  | xargs -I{} echo "HostPath violations: {}"

kubectl get k8srunasnonroot deny-root-user -o jsonpath='{.status.totalViolations}' 2>/dev/null \
  | xargs -I{} echo "RunAsRoot violations: {}"

echo ""
echo "=== Готово ==="
