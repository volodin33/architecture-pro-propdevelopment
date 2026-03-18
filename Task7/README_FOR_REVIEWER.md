### 1. Установить Gatekeeper
```bash
kubectl apply -f https://raw.githubusercontent.com/open-policy-agent/gatekeeper/v3.14.0/deploy/gatekeeper.yaml
kubectl wait --for=condition=ready pod -l control-plane=controller-manager -n gatekeeper-system --timeout=90s
```

### 2. Создать namespace
```bash
kubectl apply -f 01-create-namespace.yaml
```

### 3. Применить ConstraintTemplates и Constraints
```bash
kubectl apply -f gatekeeper/constraint-templates/
kubectl apply -f gatekeeper/constraints/
```

### 4. Проверить что небезопасные поды блокируются
```bash
kubectl apply -f insecure-manifests/
# Ожидаемый результат: ошибки "violates PodSecurity policy" для всех трёх
```

### 5. Проверить что безопасные поды проходят
```bash
kubectl apply -f secure-manifests/
# Ожидаемый результат: pod/pod-secure-0X created
```

### 6. Запустить скрипты проверки
```bash
cd verify
bash verify-admission.sh
bash validate-security.sh
```