#!/usr/bin/env bash
set -euo pipefail
case "$TARGET" in dev|stage|prod) ;; *) exit 2 ;; esac
: "${STATE_KEY:?}" "${STATE_BUCKET:?}" "${TF_VAR_account_id:?}" "${TF_VAR_admin_arn:?}" "${TF_VAR_sns_key:?}" "${TF_VAR_flow_log_bucket_arn:?}" "${ECR_REPO:?}" "${AWS_REGION:?}"
[[ "$GITHUB_REF" == refs/heads/main && "$TF_VAR_account_id" =~ ^[0-9]{12}$ ]]
[[ "$ECR_REPO" == "$TF_VAR_account_id.dkr.ecr.$AWS_REGION.amazonaws.com/"* ]]
cluster="$(python - <<'PY'
import os
from tools.render import load
cfg=load(os.environ["TARGET"])
if cfg["account"]!=os.environ["TF_VAR_account_id"] or cfg["region"]!=os.environ["AWS_REGION"] or cfg["account"].startswith("111111"):
    raise SystemExit("Replace example identifiers and verify the protected account and region.")
print(cfg["name"])
PY
)"
export KUBECONFIG="$RUNNER_TEMP/kubeconfig"
export DOCKER_CONFIG="$RUNNER_TEMP/registry"
mkdir -p "$DOCKER_CONFIG"
python tools/render.py --check
image="$ECR_REPO:$GITHUB_SHA"
docker build --pull -t "$image" apps
trivy image --exit-code 1 --severity HIGH,CRITICAL "$image"
aws ecr get-login-password | docker login --username AWS --password-stdin "${ECR_REPO%%/*}"
docker push "$image"
digest="$(docker inspect --format='{{index .RepoDigests 0}}' "$image")"
[[ "$digest" == "$ECR_REPO@sha256:"* ]]
for stack in networking eks database addons; do
    root="environments/$TARGET/$stack"
    terraform -chdir="$root" init -input=false -lockfile=readonly -reconfigure \
        -backend-config="bucket=$STATE_BUCKET" -backend-config="region=$AWS_REGION" \
        -backend-config="key=$cluster/$AWS_REGION/$stack/terraform.tfstate" -backend-config="kms_key_id=$STATE_KEY"
    plan="$RUNNER_TEMP/$stack.plan"
    terraform -chdir="$root" plan -input=false -lock-timeout=5m -out="$plan"
    terraform -chdir="$root" show -json "$plan" | python -c 'import json,sys
changes=json.load(sys.stdin).get("resource_changes",[])
if any("delete" in c["change"]["actions"] for c in changes):sys.exit("Destructive change requires a separate review")'
    terraform -chdir="$root" apply -input=false -lock-timeout=5m "$plan"
done
aws eks update-kubeconfig --name "$cluster" --region "$AWS_REGION"
# Only the approved branch changes. Argo CD never tracks main.
(cd "gitops/overlays/$TARGET" && kustomize edit set image "platform-demo=$digest")
git add "gitops/overlays/$TARGET/kustomization.yaml"
ref="refs/heads/deploy/$TARGET"
parents=(-p "$GITHUB_SHA")
if git ls-remote --exit-code origin "$ref" >/dev/null; then
    git fetch origin "$ref"
    parents+=(-p "$(git rev-parse FETCH_HEAD)")
fi
revision="$(git -c user.name=github-actions -c 'user.email=41898282+github-actions[bot]@users.noreply.github.com' commit-tree "$(git write-tree)" "${parents[@]}" -m "deploy: $TARGET $GITHUB_SHA")"
git push origin "$revision:$ref"
kubectl apply -f "gitops/argocd/$TARGET.yaml"
kubectl -n argocd wait --for="jsonpath={.status.sync.revision}=$revision" "application/orders-$TARGET" --timeout=12m
kubectl -n argocd wait --for=jsonpath='{.status.sync.status}'=Synced "application/orders-$TARGET" --timeout=12m
kubectl -n argocd wait --for=jsonpath='{.status.health.status}'=Healthy "application/orders-$TARGET" --timeout=20m
