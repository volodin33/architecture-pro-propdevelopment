#!/bin/bash
set +e  

kubectl create ns secure-ops
kubectl config set-context --current --namespace=secure-ops

kubectl create sa monitoring
kubectl run attacker-pod --image=alpine --command -- sleep 3600

# --- Событие 1: попытка доступа к secrets от имени SA monitoring ---
kubectl create clusterrolebinding allow-impersonate --clusterrole=system:auth-delegator --user=kubernetes-admin
kubectl auth can-i get secrets --as=system:serviceaccount:secure-ops:monitoring
SECRET_NAME=$(kubectl get secrets -n kube-system --no-headers | head -n1 | awk '{print $1}')
kubectl get secret -n kube-system "$SECRET_NAME" --as=system:serviceaccount:secure-ops:monitoring

# --- Событие 2: создание привилегированного пода ---
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: privileged-pod
  namespace: secure-ops
spec:
  containers:
  - name: pwn
    image: alpine
    command: ["sleep", "3600"]
    securityContext:
      privileged: true
  restartPolicy: Never
EOF

# --- Событие 3: kubectl exec в чужой под ---
kubectl wait --for=condition=Ready pod -l k8s-app=kube-dns -n kube-system --timeout=60s
COREDNS=$(kubectl get pods -n kube-system -l k8s-app=kube-dns --no-headers | head -n1 | awk '{print $1}')
kubectl exec -n kube-system "$COREDNS" -- /bin/sh -c "cat /etc/resolv.conf" 2>/dev/null || \
kubectl exec -n kube-system "$COREDNS" -- /bin/echo "exec attempted"

# --- Событие 4: попытка удаления audit-policy ---
kubectl delete configmap audit-policy-config -n kube-system 2>/dev/null || echo "[simulated] attempted to delete audit-policy"

# --- Событие 5: создание RoleBinding с правами cluster-admin ---
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: escalate-binding
  namespace: secure-ops
subjects:
- kind: ServiceAccount
  name: monitoring
  namespace: secure-ops
roleRef:
  kind: ClusterRole
  name: cluster-admin
  apiGroup: rbac.authorization.k8s.io
EOF

echo ""
echo "=== simulate-incident.sh completed ==="