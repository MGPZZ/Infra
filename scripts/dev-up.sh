#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DEV_DIR="$REPO_ROOT/terraform/envs/dev"

AWS_REGION="${AWS_REGION:-ap-northeast-2}"
CLUSTER_NAME="${CLUSTER_NAME:-side-project-eks}"
GITOPS_REVISION="${GITOPS_REVISION:-}"
AUTO_APPROVE=false
WITH_CACHE=false

usage() {
  cat <<'EOF'
사용법: ./scripts/dev-up.sh [옵션]

개발 환경 Terraform 레이어(01-network ~ 05-argocd)를 순서대로 생성합니다.

옵션:
  -y, --auto-approve        확인 프롬프트를 생략하고 terraform apply -auto-approve 실행
  --gitops-revision <ref>   05-argocd의 gitops_target_revision 지정 (기본: Terraform default main)
  --with-cache              05-argocd 적용 후 선택 레이어 06-cache도 함께 생성
  -h, --help                도움말 출력

환경변수:
  AWS_PROFILE               사용할 AWS CLI 프로파일
  AWS_REGION                AWS 리전 (기본: ap-northeast-2)
  CLUSTER_NAME              EKS 클러스터 이름 (기본: side-project-eks)
  GITOPS_REVISION           --gitops-revision과 동일

예시:
  AWS_PROFILE=admin ./scripts/dev-up.sh
  AWS_PROFILE=admin ./scripts/dev-up.sh -y --gitops-revision refactor/app-of-apps
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    -y|--auto-approve)
      AUTO_APPROVE=true
      shift
      ;;
    --gitops-revision)
      if [ $# -lt 2 ] || [ -z "${2:-}" ]; then
        echo "[오류] --gitops-revision 뒤에 브랜치 또는 태그 이름을 입력해 주세요." >&2
        exit 1
      fi
      GITOPS_REVISION="$2"
      shift 2
      ;;
    --with-cache)
      WITH_CACHE=true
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
  echo "       common.tfvars.example을 복사해 값을 먼저 채워 주세요." >&2
  exit 1
fi

LAYERS=(
  "01-network"
  "02-eks"
  "03-iam-irsa"
  "04-cluster-addons"
  "05-argocd"
)

if [ "$WITH_CACHE" = true ]; then
  LAYERS+=("06-cache")
fi

CALLER="$(aws sts get-caller-identity --query '[Account,Arn]' --output text)"
ACCOUNT_ID="$(printf '%s' "$CALLER" | awk '{print $1}')"
CALLER_ARN="$(printf '%s' "$CALLER" | awk '{print $2}')"

echo "=== 개발 환경 인프라 생성 계획 ==="
echo "계정 ID       : $ACCOUNT_ID"
echo "호출 주체     : $CALLER_ARN"
echo "리전          : $AWS_REGION"
echo "프로파일      : ${AWS_PROFILE:-default}"
echo "클러스터 이름 : $CLUSTER_NAME"
echo "적용 레이어   : ${LAYERS[*]}"
echo "GitOps 리비전 : ${GITOPS_REVISION:-Terraform 기본값(main)}"
echo ""

if [ "$AUTO_APPROVE" = false ]; then
  read -r -p "계속 진행할까요? (y/N): " confirm
  case "$confirm" in
    y|Y)
      ;;
    *)
      echo "취소했습니다."
      exit 0
      ;;
  esac
fi

for layer in "${LAYERS[@]}"; do
  layer_dir="$DEV_DIR/$layer"

  if [ ! -d "$layer_dir" ]; then
    echo "[오류] 레이어 디렉토리를 찾을 수 없습니다: $layer_dir" >&2
    exit 1
  fi

  if [ ! -f "$layer_dir/backend.hcl" ]; then
    echo "[오류] $layer_dir/backend.hcl 파일이 없습니다." >&2
    echo "       backend.hcl.example을 복사해 값을 먼저 채워 주세요." >&2
    exit 1
  fi

  echo ""
  echo ">>> [$layer] 적용 시작"

  if [ ! -d "$layer_dir/.terraform" ]; then
    echo ">>> [$layer] .terraform 디렉토리가 없어 init을 실행합니다."
    (cd "$layer_dir" && terraform init -backend-config=backend.hcl)
  fi

  apply_args=(-var-file=../common.tfvars)
  if [ "$AUTO_APPROVE" = true ]; then
    apply_args+=(-auto-approve)
  fi
  if [ "$layer" = "05-argocd" ] && [ -n "$GITOPS_REVISION" ]; then
    apply_args+=(-var="gitops_target_revision=$GITOPS_REVISION")
  fi

  (cd "$layer_dir" && terraform apply "${apply_args[@]}")

  if [ "$layer" = "02-eks" ]; then
    echo ">>> [kubeconfig] $CLUSTER_NAME 컨텍스트를 갱신합니다."
    aws eks update-kubeconfig --region "$AWS_REGION" --name "$CLUSTER_NAME"
  fi
done

echo ""
echo "=== 개발 환경 인프라 생성 완료 ==="
echo "상태 확인 명령어:"
echo "  kubectl get nodes"
echo "  kubectl get applications -n argocd"
echo "  kubectl get externalsecret -A"
