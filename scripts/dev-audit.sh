#!/usr/bin/env bash
set -euo pipefail

AWS_REGION="${AWS_REGION:-ap-northeast-2}"
export AWS_REGION

if ! command -v aws >/dev/null 2>&1; then
  echo "[오류] aws CLI가 설치되어 있지 않습니다." >&2
  exit 1
fi

CALLER="$(aws sts get-caller-identity --query '[Account,Arn]' --output text)"
ACCOUNT_ID="$(printf '%s' "$CALLER" | awk '{print $1}')"
CALLER_ARN="$(printf '%s' "$CALLER" | awk '{print $2}')"

echo "=== AWS 잔여 과금 리소스 점검 ==="
echo "계정 ID : $ACCOUNT_ID"
echo "호출 주체: $CALLER_ARN"
echo "리전     : $AWS_REGION"
echo "프로파일 : ${AWS_PROFILE:-default}"
echo ""

print_section() {
  local title="$1"
  local output="$2"
  local count=0

  if [ -n "$output" ]; then
    count="$(printf '%s\n' "$output" | wc -l | tr -d ' ')"
  fi

  echo "[$title] ${count}개"
  if [ "$count" -gt 0 ]; then
    printf '%s\n' "$output" | sed 's/^/  - /'
  fi
}

EC2_OUT="$(aws ec2 describe-instances \
  --region "$AWS_REGION" \
  --filters "Name=instance-state-name,Values=pending,running,stopping,stopped" \
  --query "Reservations[].Instances[].[InstanceId,State.Name,InstanceType,Tags[?Key=='Name']|[0].Value]" \
  --output text)"
print_section "EC2 인스턴스" "$EC2_OUT"

EKS_OUT="$(aws eks list-clusters \
  --region "$AWS_REGION" \
  --query "clusters[]" \
  --output text | tr '\t' '\n' | sed '/^$/d')"
print_section "EKS 클러스터" "$EKS_OUT"

ALB_OUT="$(aws elbv2 describe-load-balancers \
  --region "$AWS_REGION" \
  --query "LoadBalancers[].[LoadBalancerName,State.Code,Type]" \
  --output text)"
print_section "ELBv2 로드밸런서" "$ALB_OUT"

NAT_OUT="$(aws ec2 describe-nat-gateways \
  --region "$AWS_REGION" \
  --filter "Name=state,Values=pending,available,deleting" \
  --query "NatGateways[].[NatGatewayId,State]" \
  --output text)"
print_section "NAT Gateway" "$NAT_OUT"

EIP_OUT="$(aws ec2 describe-addresses \
  --region "$AWS_REGION" \
  --query "Addresses[].[AllocationId,PublicIp,AssociationId]" \
  --output text)"
print_section "Elastic IP" "$EIP_OUT"

EBS_OUT="$(aws ec2 describe-volumes \
  --region "$AWS_REGION" \
  --query "Volumes[].[VolumeId,State,Size,Tags[?Key=='kubernetes.io/created-for/pvc/name']|[0].Value]" \
  --output text)"
print_section "EBS 볼륨" "$EBS_OUT"

echo ""
echo "점검을 완료했습니다."
