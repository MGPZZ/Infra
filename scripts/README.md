# 개발 환경 자동화 스크립트

| 스크립트 | 기능 |
|---|---|
| `dev-up.sh` | `01-network` ~ `05-argocd` 순차 생성 및 `kubeconfig` 갱신 |
| `dev-down.sh` | Argo CD·ALB 정리, 역순 삭제, 유휴 EBS 정리, 잔여 리소스 점검 |
| `dev-audit.sh` | 과금 대상 AWS 잔여 리소스 개수 점검 |

## 사용법
```bash
# 기본 생성 (레이어별 변경 계획 확인 후 yes 입력)
AWS_PROFILE=admin ./scripts/dev-up.sh

# 확인 없이 끝까지 생성 + GitOps 브랜치 지정 (PR #21 머지 전)
AWS_PROFILE=admin ./scripts/dev-up.sh -y --gitops-revision refactor/app-of-apps

# 대기실 캐시(06-cache)까지 함께 생성
AWS_PROFILE=admin ./scripts/dev-up.sh -y --with-cache

# 전체 삭제 + 유휴 EBS 정리 + 잔여 점검
AWS_PROFILE=admin ./scripts/dev-down.sh

# 잔여 AWS 리소스만 점검
AWS_PROFILE=admin ./scripts/dev-audit.sh
```

- `dev-down.sh`는 `00-bootstrap`(S3, ECR 이미지, 시크릿, SSM)을 건드리지 않으며, `06-cache`·`07-test-eks`가 켜져 있으면 자동으로 먼저 삭제합니다.
