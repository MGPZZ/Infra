# dev 환경 Terraform 수동 실행 가이드

## 사전 설정
`common.tfvars`와 각 레이어의 `backend.hcl`이 먼저 준비되어 있어야 합니다. 처음 실행하는 폴더에서는 `terraform init -backend-config=backend.hcl`을 한 번 실행하세요.

```bash
export AWS_PROFILE=admin
export AWS_REGION=ap-northeast-2
cd terraform/envs/dev
```

## 순차 생성 (apply)
```bash
# 1) VPC, 서브넷, NAT 인스턴스, VPC 엔드포인트
(cd 01-network && terraform apply -var-file=../common.tfvars)

# 2) EKS 클러스터, 노드그룹 4종 
(cd 02-eks && terraform apply -var-file=../common.tfvars)

# kubectl 컨텍스트 갱신
aws eks update-kubeconfig --region ap-northeast-2 --name side-project-eks

# 3) IRSA 역할/정책, Karpenter SQS
(cd 03-iam-irsa && terraform apply -var-file=../common.tfvars)

# 4) ALB 컨트롤러, ESO, Karpenter, CNPG, Gateway API 
(cd 04-cluster-addons && terraform apply -var-file=../common.tfvars)

# 5) Argo CD, Argo Rollouts, Root Application 
# GitOps PR #21 머지 전까지 gitops_target_revision 옵션 사용 (머지 후에는 생략)
(cd 05-argocd && terraform apply -var-file=../common.tfvars -var="gitops_target_revision=refactor/app-of-apps")
```

## 선택 레이어 (필요할 때만)
```bash
# 대기실 전용 ElastiCache Valkey Serverless + SSM 엔드포인트
(cd 06-cache && terraform apply -var-file=../common.tfvars)

# KRR 권장값 사전 검증용 임시 EKS 클러스터
(cd 07-test-eks && terraform apply -var-file=../common.tfvars)
```

## 역순 삭제 (destroy)
`00-bootstrap`은 제외합니다. `06-cache`나 `07-test-eks`를 띄워 둔 경우 먼저 삭제해야 `01-network`가 정상 삭제됩니다.

```bash
(cd 05-argocd && terraform destroy -var-file=../common.tfvars)
(cd 04-cluster-addons && terraform destroy -var-file=../common.tfvars)
(cd 03-iam-irsa && terraform destroy -var-file=../common.tfvars)
(cd 02-eks && terraform destroy -var-file=../common.tfvars)
(cd 01-network && terraform destroy -var-file=../common.tfvars)
```
