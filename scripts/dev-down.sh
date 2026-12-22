#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DEV_DIR="$REPO_ROOT/terraform/envs/dev"

AWS_REGION="${AWS_REGION:-ap-northeast-2}"
CLUSTER_NAME="${CLUSTER_NAME:-side-project-eks}"
ROOT_APP_NAME="${ROOT_APP_NAME:-side-project-root-dev}"
SKIP_CONFIRM=false
KEEP_EBS=false

usage() {
  cat <<'EOF'
사용법: ./scripts/dev-down.sh [옵션]

개발 환경 인프라를 안전하게 역순 삭제합니다.
00-bootstrap(S3 상태/백업 버킷, ECR 이미지, 시크릿, SSM)은 건드리지 않습니다.

삭제 순서:
  1. Kubernetes / Argo CD 앱, Gateway, Karpenter NodeClaim, ALB 정리
  2. 선택 레이어(리소스가 있을 때만): 07-test-eks -> 06-cache
  3. 기본 레이어: 05-argocd -> 04-cluster-addons -> 03-iam-irsa -> 02-eks -> 01-network
  4. 클러스터 소유 유휴(available) EBS 볼륨 정리
  5. 잔여 AWS 리소스 점검(./scripts/dev-audit.sh)

옵션:
  -y, --yes    삭제 확인 프롬프트 생략
  --keep-ebs   유휴 EBS 볼륨 삭제 생략
  -h, --help   도움말 출력

환경변수:
  AWS_PROFILE      사용할 AWS CLI 프로파일
  AWS_REGION       AWS 리전 (기본: ap-northeast-2)
  CLUSTER_NAME     EKS 클러스터 이름 (기본: side-project-eks)
  ROOT_APP_NAME    Argo CD Root Application 이름 (기본: side-project-root-dev)

예시:
  AWS_PROFILE=admin ./scripts/dev-down.sh
  AWS_PROFILE=admin ./scripts/dev-down.sh -y --keep-ebs
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    -y|--yes)
      SKIP_CONFIRM=true
      shift
      ;;
    --keep-ebs)
      KEEP_EBS=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "[오류] 알 수 없는 옵션입니다: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

export AWS_REGION

for cmd in terraform aws kubectl; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "[오류] 필수 명령어 '$cmd'가 설치되어 있지 않습니다." >&2
    exit 1
  fi
done

if [ ! -f "$DEV_DIR/common.tfvars" ]; then
  echo "[오류] $DEV_DIR/common.tfvars 파일이 없습니다." >&2
  exit 1
fi

CALLER="$(aws sts get-caller-identity --query '[Account,Arn]' --output text)"
ACCOUNT_ID="$(printf '%s' "$CALLER" | awk '{print $1}')"
CALLER_ARN="$(printf '%s' "$CALLER" | awk '{print $2}')"

echo "=== 개발 환경 인프라 삭제 계획 ==="
echo "계정 ID       : $ACCOUNT_ID"
echo "호출 주체     : $CALLER_ARN"
echo "리전          : $AWS_REGION"
echo "프로파일      : ${AWS_PROFILE:-default}"
echo "클러스터 이름 : $CLUSTER_NAME"
echo "삭제 대상     : 07-test-eks(존재 시), 06-cache(존재 시), 05-argocd ~ 01-network"
if [ "$KEEP_EBS" = true ]; then
  echo "EBS 정리      : 건너뜀 (--keep-ebs)"
else
  echo "EBS 정리      : kubernetes.io/cluster/${CLUSTER_NAME}=owned 유휴 볼륨 삭제"
fi
echo "보존 대상     : 00-bootstrap (S3 버킷, ECR 이미지, Secrets Manager, SSM)"
echo ""

if [ "$SKIP_CONFIRM" = false ]; then
  read -r -p "정말 삭제하려면 'destroy'를 입력하세요: " confirm
  if [ "$confirm" != "destroy" ]; then
    echo "취소했습니다."
    exit 0
  fi
fi

# 1단계: EKS 클러스터가 살아 있으면 Argo CD / Gateway / NodeClaim / ALB를 먼저 정리
if aws eks describe-cluster --region "$AWS_REGION" --name "$CLUSTER_NAME" >/dev/null 2>&1; then
  echo ""
  echo ">>> [1/5] Kubernetes 및 Argo CD 리소스 정리 시작"
  aws eks update-kubeconfig --region "$AWS_REGION" --name "$CLUSTER_NAME"

  if kubectl get application "$ROOT_APP_NAME" -n argocd >/dev/null 2>&1; then
    echo ">>> $ROOT_APP_NAME 자동 동기화를 중지합니다."
    kubectl patch application "$ROOT_APP_NAME" -n argocd \
      --type=merge -p '{"spec":{"syncPolicy":{"automated":null}}}' || true
  fi

  if kubectl get crd applications.argoproj.io >/dev/null 2>&1; then
    CHILD_APPS="$(kubectl get applications -n argocd -o name 2>/dev/null | grep -v "/${ROOT_APP_NAME}$" || true)"
    if [ -n "$CHILD_APPS" ]; then
      echo ">>> 하위 Argo CD 앱을 삭제합니다."
      while IFS= read -r app; do
        [ -z "$app" ] && continue
        kubectl delete "$app" -n argocd --timeout=120s || true
      done <<< "$CHILD_APPS"

      STUCK_APPS="$(kubectl get applications -n argocd -o name 2>/dev/null | grep -v "/${ROOT_APP_NAME}$" || true)"
      if [ -n "$STUCK_APPS" ]; then
        echo ">>> finalizer에 걸린 하위 앱의 finalizer를 해제합니다."
        while IFS= read -r app; do
          [ -z "$app" ] && continue
          kubectl patch "$app" -n argocd --type=merge -p '{"metadata":{"finalizers":[]}}' || true
        done <<< "$STUCK_APPS"
      fi
    fi
  fi

  if kubectl get crd gateways.gateway.networking.k8s.io >/dev/null 2>&1; then
    echo ">>> my-gateway 삭제를 확인합니다."
    kubectl delete gateway my-gateway -n default --ignore-not-found --timeout=120s || true
  fi

  if kubectl get crd nodeclaims.karpenter.sh >/dev/null 2>&1; then
    echo ">>> Karpenter NodeClaim 삭제를 확인합니다."
    kubectl delete nodeclaims --all --ignore-not-found --timeout=120s || true
  fi

  echo ">>> side-project-* ELBv2 로드밸런서 삭제를 대기합니다."
  elb_cleared=false
  for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
    ELB_LEFT="$(aws elbv2 describe-load-balancers \
      --region "$AWS_REGION" \
      --query "LoadBalancers[?starts_with(LoadBalancerName, 'side-project-')].LoadBalancerName" \
      --output text)"
    if [ -z "$ELB_LEFT" ]; then
      echo ">>> ALB가 모두 정리되었습니다."
      elb_cleared=true
      break
    fi
    echo "    대기 중 (${i}/12): $ELB_LEFT"
    sleep 10
  done

  if [ "$elb_cleared" = false ]; then
    echo "[경고] 120초 후에도 남아 있는 ALB가 있습니다. 01-network 삭제가 지연되거나 실패할 수 있습니다." >&2
  fi
else
  echo ""
  echo ">>> [1/5] $CLUSTER_NAME 클러스터가 없어 Kubernetes 정리를 건너뜁니다."
fi

destroy_layer_if_present() {
  local layer="$1"
  local layer_dir="$DEV_DIR/$layer"

  if [ ! -d "$layer_dir" ]; then
    echo ">>> [$layer] 디렉토리가 없어 건너뜁니다."
    return 0
  fi

  if [ ! -f "$layer_dir/backend.hcl" ]; then
    echo ">>> [$layer] backend.hcl 파일이 없어 건너뜁니다."
    return 0
  fi

  if [ ! -d "$layer_dir/.terraform" ]; then
    echo ">>> [$layer] .terraform 디렉토리가 없어 init을 실행합니다."
    (cd "$layer_dir" && terraform init -backend-config=backend.hcl)
  fi

  local state_count
  state_count="$(cd "$layer_dir" && terraform state list 2>/dev/null | wc -l | tr -d ' ')"
  if [ "$state_count" -eq 0 ]; then
    echo ">>> [$layer] 상태에 남은 리소스가 없어 건너뜁니다."
    return 0
  fi

  echo ""
  echo ">>> [$layer] 삭제 시작 (리소스 ${state_count}개)"
  if ! (cd "$layer_dir" && terraform destroy -auto-approve -var-file=../common.tfvars); then
    if [ "$layer" = "05-argocd" ] && kubectl get application "$ROOT_APP_NAME" -n argocd >/dev/null 2>&1; then
      echo ">>> [05-argocd] $ROOT_APP_NAME finalizer를 해제하고 한 번 더 재시도합니다."
      kubectl patch application "$ROOT_APP_NAME" -n argocd --type=merge -p '{"metadata":{"finalizers":[]}}' || true
      (cd "$layer_dir" && terraform destroy -auto-approve -var-file=../common.tfvars)
    else
      return 1
    fi
  fi
}

# 2단계: 선택 레이어 (01-network VPC/서브넷 참조 해제)
echo ""
echo ">>> [2/5] 선택 레이어 확인 및 삭제"
for layer in 07-test-eks 06-cache; do
  destroy_layer_if_present "$layer"
done

# 3단계: 기본 레이어 역순 삭제
echo ""
echo ">>> [3/5] 기본 레이어 역순 삭제"
for layer in 05-argocd 04-cluster-addons 03-iam-irsa 02-eks 01-network; do
  destroy_layer_if_present "$layer"
done

# 4단계: 클러스터 소유 유휴 EBS 볼륨 정리
echo ""
if [ "$KEEP_EBS" = true ]; then
  echo ">>> [4/5] --keep-ebs 옵션으로 유휴 EBS 정리를 건너뜁니다."
else
  echo ">>> [4/5] 유휴(available) EBS 볼륨 정리"
  ORPHAN_VOLS="$(aws ec2 describe-volumes \
    --region "$AWS_REGION" \
    --filters \
      "Name=status,Values=available" \
      "Name=tag:kubernetes.io/cluster/${CLUSTER_NAME},Values=owned" \
    --query "Volumes[].VolumeId" \
    --output text | tr '\t' '\n' | sed '/^$/d')"

  if [ -z "$ORPHAN_VOLS" ]; then
    echo ">>> 삭제할 유휴 EBS 볼륨이 없습니다."
  else
    while IFS= read -r vol; do
      [ -z "$vol" ] && continue
      echo ">>> EBS 볼륨 삭제: $vol"
      aws ec2 delete-volume --region "$AWS_REGION" --volume-id "$vol"
    done <<< "$ORPHAN_VOLS"
  fi
fi

# 5단계: 잔여 리소스 최종 점검
echo ""
echo ">>> [5/5] AWS 잔여 리소스 최종 점검"
"$SCRIPT_DIR/dev-audit.sh"
