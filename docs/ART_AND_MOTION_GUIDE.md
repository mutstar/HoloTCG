# HoloTCG — 도트 리소스 · 모션 · 이펙트 제작 참고 가이드

집에서 캐릭터 도트 교체, 프레임 애니메이션(모션), 스킬 이펙트(VFX) 작업을 이어갈 때 바로 참고할 수 있는 규격 및 추천 GitHub 스킬·MCP 모음입니다.

---

## 1. 현재 스프라이트 파일 경로 & 교체 규격

코드 수정 없이 아래 경로의 PNG 파일만 교체하면 게임에 즉시 반영됩니다 (`TEXTURE_FILTER_NEAREST`가 적용되어 저해상도 픽셀아트도 흐려지지 않고 선명하게 확대됩니다).

- **경로**: `assets/sprites/`
- **아군 캐릭터 (오른쪽 `→` 방향 시선 권장)**:
  - `pekora.png` — 우사다 페코라
  - `noel.png` — 시로가네 노엘
  - `marine.png` — 호쇼 마린
  - `flare.png` — 시라누이 후레아
- **적 캐릭터 (왼쪽 `←` 방향 시선 권장)**:
  - `fanbot.png` — 폭주 팬봇
  - `drone.png` — 노이즈 드론
  - `guardian.png` — 무대 가디언
  - `shadow.png` — 악성 댓글 쉐도우 *(현재 `drone.png` 임시 복사본)*
  - `neon_boss.png` — 10층 옥상 보스 「네온 오버로드」
- **권장 포맷**:
  - 배경 투명 **RGBA PNG**
  - 캐릭터 기준 **64×64 / 96×96 / 128×128** 등 정수 픽셀 격자 권장 (정사각형 또는 세로형, 발바닥을 하단 중앙에 정렬)

---

## 2. 프레임 모션(2D) & 3D 모델링(`.glb`) 자동 로더 규격

`StageUnitNode` (`scripts/ui/stage_unit_node.gd`)는 **2D 다중 포즈 모션**과 **3D `.glb` 모델링**을 모두 자동 인식합니다.

### A. 2D 프레임 모션 (`assets/sprites/anim/`)
아래 파일명으로 투명 PNG를 넣으면 대기/공격/피격/스킬 시 자동으로 포즈가 전환됩니다 (없으면 기본 이미지로 발 고정 숨쉬기·웅크림·돌진·피격 반동 애니메이션 작동).
- `assets/sprites/anim/<캐릭id>_idle2.png` — 대기 호흡 2프레임
- `assets/sprites/anim/<캐릭id>_attack.png` — 공격 타격 포즈
- `assets/sprites/anim/<캐릭id>_hit.png` — 피격 리액션 포즈
- `assets/sprites/anim/<캐릭id>_skill.png` — 스킬/승리 시전 포즈

### B. 3D 모델링 자동 전환 (`assets/models/`)
- `assets/models/refs/pekora_apose_3d_ref.png` 같은 **정면 A-포즈 시트**를 Meshy / Tripo3D 등에 넣어 리깅된 `.glb` 파일을 추출한 뒤,
- `assets/models/<캐릭id>.glb` (예: `assets/models/pekora.glb`) 경로에 넣으면 코드 수정 없이 **투명 SubViewport + 3점 스튜디오 조명 + AABB 자동 크기 맞춤 + `AnimationPlayer`(`idle`/`attack`/`hit`) 자동 재생**으로 즉시 3D 캐릭터가 무대에 등장합니다.

---

## 3. 추천 GitHub 스킬 · MCP · 툴 모음

### ① 스킬 이펙트 / VFX (폭발 · 화염 · 검기 · 조명 추락 · 힐) — *가장 추천*
- **[patch-gg/pixelfx](https://github.com/patch-gg/pixelfx)**
  - AI 이미지 생성 방식이 아니라 **코드 기반 픽셀 이펙트 200종+ 라이브러리 + 에이전트 스킬**입니다.
  - 폭발, 화염, 마법, 충격파, UI 이펙트를 원하는 팔레트 색으로 바꿔 **투명 PNG 스프라이트시트 + JSON**으로 추출합니다.
  - AI 특유의 지저분한 뭉개짐이 없어 TNT 폭발, 화상 기폭, 천장 조명 추락, 힐 파티클 등에 바로 투입하기 좋습니다.

### ② Aseprite 연동 도트 편집 & 모션 제작 *(Aseprite v1.3+ 보유 시)*
- **[willibrandon/pixel-plugin](https://github.com/willibrandon/pixel-plugin)** (`pixel-mcp` 포함)
  - Aseprite에 MCP로 연결해 레이어, 팔레트, 디더링, 애니메이션 태그(`idle`, `attack`, `hit`), 스프라이트시트 익스포트를 자연어로 제어합니다.
- **[Vollkorn-Games/aseprite-mcp](https://github.com/Vollkorn-Games/aseprite-mcp)**
  - 렌더링된 도트를 에이전트가 직접 이미지로 확인하며 실루엣·튀는 픽셀을 반복 수정하는 피드백 루프에 강합니다.
- *(Aseprite 없이 파이썬만 쓰는 경량 스킬)* **[Gamezxz/pixel-art-studio](https://github.com/Gamezxz/pixel-art-studio)**
  - 외부 툴 없이 Python Pillow로 픽셀 단위 생성 + 자체 검수 루프를 돌립니다. UI 아이콘·아이템·단순 몬스터에는 유용하지만 디테일한 애니풍 캐릭터 얼굴·의상 표현에는 한계가 있습니다.

### ③ 레퍼런스 기반 캐릭터 도트 & 모션 생성
- **PixelLab 공식 MCP** ([pixellab.ai](https://www.pixellab.ai)) / 에이전트 보조 스킬 **[Shilo/pixellab-pip](https://github.com/Shilo/pixellab-pip)**
  - 레퍼런스 이미지를 입력받아 **실제 픽셀 그리드에 딱 맞는 저해상도 캐릭터 도트 및 walk/idle/attack 애니메이션**을 생성합니다 *(유료 API 크레딧 기반, 소량 무료 체험 제공)*.

---

## 4. 추천 실전 제작 워크플로우

1. **캐릭터 베이스 1장 확정**: 홀로라이브 3기생 공식/팬아트 레퍼런스를 바탕으로 **Aseprite(64×64)**에서 직접 베이스를 잡거나 **PixelLab** 레퍼런스 기능으로 닮은 1장을 먼저 확정
2. **모션 프레임화**: 확정된 1장을 **Aseprite + `willibrandon/pixel-plugin`** (또는 PixelLab 애니 기능)으로 `idle / attack / hit` 가로 시트로 확장
3. **전투 이펙트 일괄 추출**: **[patch-gg/pixelfx](https://github.com/patch-gg/pixelfx)**로 TNT 폭발·화염·검기·조명 추락·힐 스프라이트시트를 팔레트 통일해 추출
4. **엔진 연결**: `assets/sprites/`에 파일 반영 후 `StageUnitNode` 애니메이션 및 이펙트 재생기 연결
