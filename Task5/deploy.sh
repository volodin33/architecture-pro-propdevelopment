#!/bin/bash
set -e

NS=pd-sales

kubectl run front-end-app           --image=nginx --labels role=front-end           --expose --port 80 -n $NS
kubectl run back-end-api-app        --image=nginx --labels role=back-end-api        --expose --port 80 -n $NS
kubectl run admin-front-end-app     --image=nginx --labels role=admin-front-end     --expose --port 80 -n $NS
kubectl run admin-back-end-api-app  --image=nginx --labels role=admin-back-end-api  --expose --port 80 -n $NS

echo "✓ Поды развёрнуты в namespace $NS"
