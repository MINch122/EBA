# CARES Mission Mode 구현 및 검증 기록

## 1. 구현 범위

기존 코드에서 실제 24시간 계산 경로는 `flag_scn = 99`의 `SC24HR`이다.
따라서 실행되지 않는 별도 legacy scenario를 확장하지 않고, `SC24HR`의 전체
시간축에 mission schedule mask를 겹치는 방식으로 구현했다. Mission phase가
활성화된 동안에는 기존 stand-by 채널과 문서의 aggregate subsystem 전력을
중복 합산하지 않고 상태를 **대체**한다.

상태 흐름은 다음과 같다.

```text
Stand-by/HK
  -> Sun-to-Nadir -> Nadir hold -> UHF schedule uplink
  -> Nadir-to-Target -> Target prep -> Strip scan
  -> Target-to-Sun -> L0-L2A processing -> AI inference
  -> Sun-to-GS -> GS hold -> S-band downlink -> GS-to-Sun
  -> Stand-by/HK
```

Emergency/Safe, 실제 geofence 판정, 탐지 결과에 따른 alert 분기는 전력 자료가
확정되지 않아 이번 버전의 고정 timeline에는 넣지 않았다.

## 2. 기본 운용 일정

535 km 궤도 전파기의 two-body 주기 5,720.365 s를 실행 기준으로 삼고,
14궤도 주기의 mission orbit을 1, 7, 8번으로 배치했다. 문서의 5,789.63 s는
검증 목표의 참조주기로 별도 보존한다. 이는 자료의
`1 mission - 5 generation - 2 mission - 6 generation` 패턴을 의미한다.

| # | Phase | 시간 (s) | 자세 | 추가/대체 전력 상태 |
|---:|---|---:|---|---|
| 1 | SUN_TO_NADIR | 250 | Slew | ADCS peak |
| 2 | NADIR_HOLD | 60 | Nadir | ADCS average |
| 3 | UHF_UPLINK | 90 | Nadir | UHF RX peak |
| 4 | NADIR_TO_TARGET | 130 | Slew | ADCS peak |
| 5 | TARGET_PREP | 97 | Target | ADCS average |
| 6 | STRIP_SCAN | 130 | Strip | HyperScout-2 12 W |
| 7 | TARGET_TO_SUN | 250 | Slew | ADCS peak |
| 8 | L0_L2A_PROCESSING | 255 | Sun | Payload processing 0.6 W |
| 9 | AI_INFERENCE | 131 | Sun | AI processor 5 W |
| 10 | SUN_TO_GS | 250 | Slew | ADCS peak |
| 11 | GS_HOLD | 134 | GS | ADCS average |
| 12 | SBAND_DOWNLINK | 480 | GS | S-band 33 dBm, 9 W |
| 13 | GS_TO_SUN | 370 | Slew | ADCS peak |

총 mission sequence는 2,627 s(43분 47초)이다. 문서 간 시간이 충돌하는 경우
전력 워크북의 worst-case 상세 timeline을 기본값으로 선택했다. 모든 값은
`cares_mission_config.m`에서 변경할 수 있다.

## 3. 전력 모델링 원칙

- Mission ADCS는 CubeADCS aggregate 3.7/12.2 W를 사용하며, 활성 구간의 기존
  Cubecomputer/sensor/wheel/torquer 채널을 0으로 대체해 이중 계상을 막는다.
- UHF uplink 90 s 동안 기존 UHF TX 3.3 W를 RX peak 0.396 W로 대체한다.
- HyperScout-2는 capture 12 W, L0-L2A processing 0.6 W를 사용한다.
- AI inference는 5 W, S-band downlink는 보수적으로 33 dBm/9 W를 사용한다.
- Battery heater 6 W 상태는 정의했지만 thermostat와 duty cycle이 없어 기본 OFF다.
- 기본 케이스는 mission orbit 전체의 발전을 0 W로 차단한다. 이는 물리적 예측이
  아니라 첨부 전력표의 worst-case 회귀 조건이다. `zero_generation... = false`로
  바꾸면 기존 자세/일식 기반 태양전지 계산을 유지한다.
- 실제 가용 raw 발전과 보수 조건 적용 후 발전을 모두 저장하므로 차단된 발전량을
  결과 MAT에서 사후 확인할 수 있다.
- 발전 효율은 기존 worst-case 값 0.90 x 0.90 x 0.85 = 0.6885, 부하측 PCM 효율은
  0.90을 그대로 사용한다.

## 4. 검증 결과

MATLAB R2025b, 1 s step, 초기 SoC 80%, 24시간으로 검증했다.

| 지표 | Mission 발전 0 (기본) | Mission 발전 허용 (민감도) |
|---|---:|---:|
| 완결 mission sequence | 4/4 | 4/4 |
| 완결 mission orbit 평균 소비 | 19.566 Wh | 19.566 Wh |
| 문서주기 정규화 소비 | 19.803 Wh | 19.803 Wh |
| 문서 목표 19.976 Wh 대비 오차 | 0.87% (PASS, 5% 이내) | 0.87% |
| Mission orbit 평균 raw 발전 | 0 Wh | 23.279 Wh |
| 최저 SoC | 36.401% | 71.655% |
| 최종 SoC | 52.183% | 87.764% |
| 최대 absolute DoD (`100 - min SoC`) | 63.599% | 28.345% |
| 완결 mission 1회 최대 SoC 하강 | 24.911%p | 9.421%p |

기존 generation orbit의 평균 소비는 14.751 Wh이며 문서주기로 정규화하면
14.929 Wh다. 문서 목표 14.3415 Wh 대비 4.10% 차이(PASS)다. raw 발전은
32.298 Wh이며 정규화하면 32.689 Wh로, 문서 목표 38.715 Wh보다 15.56% 낮아
FAIL이다. 따라서 기본 보수 케이스는 20/35/40% DoD 기준을 모두
충족하지 못한다. 발전 허용 민감도 케이스는 absolute DoD 35% 설계값과 40%
요구 상한은 만족하지만 20% 수명 목표는 만족하지 못한다.

Stand-by-only 24시간 회귀의 핵심 수치는 평균 부하 9.285524 W, 최저 SoC
76.773980%, 최종 SoC 93.533082%다. 원래 모델 대비 미세한 차이는 GRX duty를
실제 궤도주기에 맞추고 battery cell/pack 저항의 이중 배율을 제거한 결과다.

## 5. 아직 확정해야 하는 입력

다음 항목은 문서 간 충돌 또는 누락이 있어 config/TBD로 남겼다.

- mission 중 발전을 0으로 둘지, 실제 panel attitude와 eclipse를 반영할지
- 87 Wh usable battery와 BPX 100 Wh 2 ea 표기의 관계 및 EOL capacity
- DoD 20%, 35%, 40% 중 운용 판정 기준과 초기 SoC/charge saturation 정책
- S-band RF 출력과 소비전력 상태, 실제 pass duration 및 지상국 access
- day VNIR+TIR / night TIR 분기, geofence와 목표 좌표
- OBC active 전력, payload/AI off 전력, heater thermostat/duty cycle
- DC/DC rail별 효율, 동시성 및 4.5 A 공급 제한
- alert packet과 raw-image downlink의 동일 pass/후속 pass 정책

현재 구현은 문서의 worst-case **에너지 회계 일정**이다. 촬영/통신 phase를
실제 geofence, 일조, 지상국 access로 gate하지 않으므로 운용 가능성 판단에는
아직 사용할 수 없다. 실제 조건을 만족하지 못한 이벤트의 skip/reschedule 로직이
다음 구현 단계다.

현재 결과에서 가장 큰 민감도는 mission 발전 가정이다. 실제 자세 프로파일과
태양전지 배치가 확정되면 `zero_generation... = false` 케이스를 기준으로 panel별
발전을 검증하고, 14궤도 종료 시 SoC가 주기적으로 회복되는지 다시 판정해야 한다.
