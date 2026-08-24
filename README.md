# CARES SSO Link / SoC Simulation

CARES의 535 km SSO 에너지 밸런스 모델이다. 기존 `SC24HR` stand-by 부하를
유지하면서, 14궤도 운용 주기와 13단계 disaster mission timeline을 겹쳐서
payload, onboard processing, AI, UHF uplink, S-band downlink, ADCS 상태를
초 단위로 계산한다.

## 빠른 실행

MATLAB에서 이 디렉터리를 current folder로 선택한 뒤 실행한다.

```matlab
run('runcode_new.m')
```

기본값은 첨부 전력 워크북의 보수 조건과 같이 **미션 궤도 전체 발전량을
0 W로 처리**한다. 실제 자세 기반 발전을 유지하는 민감도 케이스는 다음과
같이 실행한다.

기존 stand-by 배치 스크립트에는 하위호환을 위해 미션 비활성 플래그를
명시해 두었다. 직접 `runcode_new.m`을 실행할 때는 이번 구현을 바로 검증할
수 있도록 mission mode가 기본 활성화된다.

```matlab
mission_config_external = struct();
mission_config_external.orbit.zero_generation_during_mission_orbit = false;
run('runcode_new.m')
```

stand-by 회귀 케이스:

```matlab
flag_mission_apply_external = false;
run('runcode_new.m')
```

빠른 계산에서 그림을 생략하려면 실행 전에 아래 값을 지정한다.

```matlab
flag_generate_plots_external = false;
```

결과는 `results/<timestamp>/` 아래에 MAT 파일, 궤도별 CSV, PNG 그래프로
저장된다. 폴더명은 `mission_nogen`, `mission_withgen`, `standby`를 구분한다.

## 주요 파일

- `cares_mission_config.m`: 일정, 전력 상태, DoD 기준 및 문서 목표값
- `build_cares_mission_schedule.m`: 14궤도 주기와 13개 phase의 초 단위 mask
- `scenario_24hr.m`: 기존 stand-by 위에 mission subsystem 상태를 대체 적용
- `analy_pw_new.m`: 자세/일식 발전 및 보수적인 mission-orbit 발전 차단
- `analyze_cares_mission.m`: 궤도별 Wh, SoC, DoD, 문서 목표 오차와 합격 판정
- `plot_mission_timeline.m`: phase, 부하/발전, SoC 및 DoD 기준선
- `MISSION_MODE_IMPLEMENTATION.md`: 근거, 설계 판단, 검증 결과와 TBD

## 시험

```matlab
run(fullfile('tests','run_cares_mission_tests.m'))
```

MATLAB R2025b에서 단위시험 및 24시간 통합 실행을 검증했다.

## Upstream orbit library

This repository includes companion routines derived from David Vallado's
[CelesTrak software collection](https://celestrak.org/software/vallado-sw.php).
