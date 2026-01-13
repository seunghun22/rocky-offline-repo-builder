# Troubleshooting

## dnf download fails (online)
- 온라인 서버의 repo/network 확인
- `dnf-plugins-core` 설치 여부 확인
- 패키지명이 enabled repo에 존재하는지 확인

```bash
sudo dnf -y install dnf-plugins-core
createrepo_c not found
bash
코드 복사
sudo dnf -y install createrepo_c
Offline install complains missing dependencies
online에서 dnf download --resolve --alldeps로 수집했는지 확인

verify 실행 시 어떤 패키지에서 실패하는지 확인

실패 패키지를 packages/*.names에 추가 후 다시 수집/빌드

