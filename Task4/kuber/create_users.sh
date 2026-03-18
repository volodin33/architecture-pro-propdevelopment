#!/bin/bash
set -e

kubectl create namespace pd-users --dry-run=client -o yaml | kubectl apply -f -

kubectl create serviceaccount admin     -n pd-users --dry-run=client -o yaml | kubectl apply -f -
kubectl create serviceaccount developer -n pd-users --dry-run=client -o yaml | kubectl apply -f -
kubectl create serviceaccount viewer    -n pd-users --dry-run=client -o yaml | kubectl apply -f -

echo "✓ ServiceAccount-ы созданы в namespace pd-users"
