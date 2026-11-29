# 구현 현황 (배수의 진)

- 기준 PRD: docs/PRD.md (v1.1, 2026-11-30)
- 제출용 증거: evidence/w12_analyze.png(정적 분석), evidence/w12_run.png(AC7 알림 도착), evidence/w12_skill.png(prd-check 스킬 경로와 절차 요약)
- 확인 대상: `R7` (`AC7`~`AC10`)
- 상태 구분: `미구현` / `구현·미검증` / `확인 완료` / `실패` / `미실행`

---

## 1. 요구사항별 구현 현황

| 요구사항 ID | 상태 | 코드 위치 | 확인 근거 |
| --- | --- | --- | --- |
| `R1`~`R5` | 확인 완료 | lib/main.dart | docs/first-screen.md의 기록 참고 (이번 작업에서 새로 확인하지 않음) |
| `R6` | 구현·미검증 | lib/main.dart | 11주차 확인 기록(docs/week11-dev-log.md)의 확인 완료 항목은 그 문서 기준이고, 같은 문서의 미실행 항목이 남아 있음. 이번 작업에서 새로 확인하지 않음 |
| `R7` | 구현·미검증 | lib/main.dart#L275-L349, lib/main.dart#L381-L489, lib/main.dart#L741-L748, pubspec.yaml#L37-L38, AndroidManifest.xml#L2-L3, AndroidManifest.xml#L35-L37, build.gradle.kts#L9-L54 | `AC7`~`AC9` 확인 완료, `AC10` 일부 확인, 미실행 항목 4건 남음 (상세 아래 참고) |

---

## 2. R7 (`AC7`~`AC10`) 코드 대조 및 확인 결과

### 2-1. 인수 조건별 상태와 확인 근거 (Android 17 에뮬레이터 직접 확인 결과 기준)

| 인수 조건 | 상태 | 코드 대조 위치 | 확인 근거 (직접 실행 결과) |
| --- | --- | --- | --- |
| `AC7` | 확인 완료 | `_PlayEndNotifier.scheduleAt` (lib/main.dart#L317-L339), `_schedulePlayEnd` (lib/main.dart#L418-L449), `_switchTo` (lib/main.dart#L479-L485) | 알림 권한 허용, 놀기 시작 후 홈 화면으로 나간 상태에서 예상 시각에 알림 1건 도착, 알림창에도 1건만 있음. 근거: evidence/w12_run.png |
| `AC8` | 확인 완료 | `_switchTo` (lib/main.dart#L459-L489), `다시 입력` 버튼 (lib/main.dart#L741-L748), `dispose` (lib/main.dart#L381-L387) | 놀기 시작 후 놀기 끝내기, 공부 시작, 다시 입력을 각각 눌렀을 때 5분 동안 알림 0건 (세 경로 모두 확인) |
| `AC9` | 확인 완료 | `_schedulePlayEnd` 권한 거부 분기 (lib/main.dart#L423-L426) | 권한 거부 후 놀기 시작 → 안내 막대 문구(`알림 권한이 거부되어 놀 시간 종료 알림을 예약할 수 없습니다.`) 확인, 앱 계속 동작, 놀기 끝내기·공부 시작 전환 정상 |
| `AC10` | 구현·미검증 | `_switchTo` (lib/main.dart#L480-L482), `_schedulePlayEnd` (lib/main.dart#L430-L434) | **일부 확인**: 안내 막대 `"남은 놀 시간이 이미 없습니다."` 문구만 확인함. 모드 칩과 알림 없음은 확인하지 않음 |

### 2-2. 코드 및 설정 변경 대조 상세

- lib/main.dart
  - `_PlayEndNotifier`(L275-L349): `flutter_local_notifications`와 `timezone`을 초기화하고, 알림 권한 확인·요청(`ensureNotificationPermission`), 고정 알림 ID(`1`) 1회 예약(`scheduleAt`, `AndroidScheduleMode.exactAllowWhileIdle`), 취소(`cancel`)를 처리함.
  - 알림 제목(`'놀 시간이 끝났습니다'`)과 내용(`'학점 $grade를 지키려면 지금 공부해야 합니다.'`)이 PRD `AC7` 문구와 일치함(L333-L334).
  - 권한 거부 시 안내 막대 문구(`'알림 권한이 거부되어 놀 시간 종료 알림을 예약할 수 없습니다.'`)가 PRD `AC9`와 일치하며(L424), 남은 놀 시간 `<= 0`일 때 안내 막대 문구(`'남은 놀 시간이 이미 없습니다.'`)가 PRD `AC10`과 일치함(L432, L482).
  - 비동기 권한 요청 중 상태가 바뀌는 경우를 `_scheduleToken`으로 무효화하고 취소함(L422, L442-L444).
- pubspec.yaml
  - `flutter_local_notifications: ^23.0.4`, `timezone: ^0.11.1` 추가(L37-L38).
- android/app/src/main/AndroidManifest.xml
  - `POST_NOTIFICATIONS`, `USE_EXACT_ALARM` 권한 추가(L2-L3) 및 `ScheduledNotificationReceiver` 등록(L35-L37).
- android/app/build.gradle.kts
  - `compileSdk = 37` 고정(L9): **AI가 바꿈, 이유 미확인**.
  - `isCoreLibraryDesugaringEnabled = true`(L13), `multiDexEnabled = true`(L25), `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")`(L54) 추가.

### 2-3. 정적 분석·테스트 및 미실행 항목

- **정적 분석**: flutter analyze 실행 → No issues found! (AI 실행). 같은 결과를 내가 직접 실행해 캡처함: evidence/w12_analyze.png
- **자동화 테스트**: `test/` 폴더에 테스트 파일 없음 → **테스트 없음**.
- **미실행 항목** (`미실행`):
  - 앱을 켜 둔 채 알림 도착
  - 화면을 끈 상태
  - 알림 탭 동작
  - 앱 강제 종료·재부팅 후

---

## 3. 남은 일

1. 사용자가 A안을 선택함. PRD 계산 줄은 R6의 식으로 고쳤고, R3 원문은 유지하며 변경 이력에 대체 사실을 적음.
2. **`AC10` 미확인 조건 검증**
   - 남은 놀 시간이 0일 때 놀기를 시작했을 때 모드 칩 표시 상태와 실제 알림이 오지 않음을 확인해야 함.
3. **`R7` 미실행 시나리오 검증**
   - 앱을 켜 둔 채 알림 도착, 화면을 끈 상태, 알림 탭 동작, 앱 강제 종료·재부팅 후 알림 동작 확인 필요 (`AndroidManifest.xml`에 재부팅 리시버/`RECEIVE_BOOT_COMPLETED` 미등록 포함 확인 필요).
4. **`compileSdk = 37` 변경 사유 확인**
   - android/app/build.gradle.kts#L9의 `compileSdk = 37` 고정 변경("AI가 바꿈, 이유 미확인") 유지 또는 복구 여부 판단 필요.
5. **테스트 작성**
   - 현재 `테스트 없음` 상태이므로 필요 시 단위·위젯 테스트 보강 필요.

---

## 4. 다음 작업

- 사용자가 A안을 선택함. PRD 계산 줄은 R6의 식으로 고쳤고, R3 원문은 유지하며 변경 이력에 대체 사실을 적음.
- Android 17 에뮬레이터에서 `AC10` 나머지 조건(모드 칩, 알림 없음)과 `R7` 미실행 항목 4건 실행 확인 후 이 문서 갱신.
- 15주차 목표(반복 알림, 알림을 보고 공부 시작 시 공부 모드 전환) 및 폰 안 저장 구현 범위 결정.
