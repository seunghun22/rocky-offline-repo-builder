# Rocky Offline Repo Builder (Rocky 8/9)

폐쇄망(air-gapped) 환경에서 필요한 RPM을 온라인에서 수집하고,
USB로 옮겨 오프라인 서버에서 설치/검증할 수 있는 로컬 DNF/YUM repo를 생성합니다.

## Features
- Rocky Linux 8/9 지원
- 패키지 리스트 기반 RPM + 의존성 다운로드
- createrepo_c로 repodata 생성
- 오프라인 환경에서 로컬 repo만으로 설치 가능 여부 검증(기본 simulate)
- exclude 패턴 지원(예: Java 제외)

## Quickstart (Online)
```bash
chmod +x scripts/*.sh
./scripts/collect_rpms.sh -l packages/base.names -o out
./scripts/build_repo.sh -i out/rpms -o out/repo

Move via USB

out/repo/ 폴더를 USB로 복사 후 오프라인 서버로 이동합니다.

Quickstart (Offline)

USB가 /mnt/usb 에 마운트되었고 repo가 /mnt/usb/offline-repo 라고 가정:

sudo ./scripts/verify_repo.sh -r /mnt/usb/offline-repo -l packages/base.names
# 실제 설치:
sudo ./scripts/verify_repo.sh -r /mnt/usb/offline-repo -l packages/base.names --apply

Security Note

고객사 도메인/IP/라이선스/바이너리/원본 로그 등 민감 정보는 절대 업로드하지 않습니다.
이 레포는 스크립트/샘플 리스트/문서 템플릿만 포함합니다.

License

MIT

## Example Output
```text
Repo built: out/repo
RPM count: 191
Verification done. Local repo is installable for given list.
Log saved: /tmp/offline-verify.log
