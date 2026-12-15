# ccx Ollama 백엔드 사용 및 검증 기록

2026-12-15 기준 · Claude Code 2.1.347 · Ollama 0.40.22 · 메모리 64 GiB

## 실행과 전환

`ccx ollama`는 기본 프로필인 `code`로 Claude Code를 실행한다. 설치 후 대화형 세션에서도 정상 동작을 확인했다.

1. `ccx ollama list`로 지원하는 프로필을 확인한다. 실제 설치 목록은 `ollama list`로 확인한다.
2. ccx는 `127.0.0.1:11434`에서 `ollama list`와 `ollama show`로 서버와 모델을 확인한다. 서버가 꺼져 있으면 `ollama serve`로 시작하고 모델이 없으면 `ollama pull <모델명>`으로 설치한다.
3. 모델이 메모리에 없으면 Claude Code의 첫 추론 요청 때 Ollama가 로드한다. 다른 터미널에서 `ollama ps`로 로드 상태와 실제 컨텍스트 할당량을 확인할 수 있다.
4. 다른 모델을 쓰려면 세션을 종료하고 새 프로필로 실행한다. 예를 들어 `ccx ollama review -- -p "현재 변경에서 회귀 위험을 찾아줘"`를 사용할 수 있다. 자동 모델 전환이나 원격 폴백은 없다.

## 프로필과 측정값

| 명령 | ollama list의 정확한 모델명 | 추천 작업 | 로드(초) | 입력 / 생성(tok/s) | 최대 컨텍스트 |
|---|---|---|---:|---:|---:|
| `ccx ollama code` | `huihui_ai/Qwen3.6-abliterated:35b` | 일반 구현, 긴 패치 생성 | 39.5 | 51.7 / 45.93 | 262,144 |
| `ccx ollama review` | `orcarouter/Qwen4-35B-A3B-abliterated:latest` | 여러 파일의 차이 검토, 설계 검토 | 42.9 | 87.1 / 30.41 | 1,048,576 |
| `ccx ollama quick` | `goekdenizguelmez/JOSIEFIED-Qwen3:8b-q8_0` | 짧은 로그 분류, 소규모 요약 | 24.6 | 356.0 / 22.94 | 40,960 |
| `ccx ollama vision` | `orcarouter/Qwen3.8-27B-Uncensored:q6_K` | 스크린샷 분석, 짧은 비교 의견 | 46.7 | 34.4 / 5.02 | 262,144 |

속도는 로컬에서 측정한 참고값이다. 추천 용도는 처리 속도와 기능을 기준으로 정했으며 모델별 작업 품질을 비교한 결과는 아니다. 네 모델 모두 `ollama show`에 tools와 thinking이 표시되고, vision은 마지막 모델에만 표시된다.

## 연결과 권한

[Ollama의 Anthropic 호환 API](https://docs.ollama.com/api/anthropic-compatibility)를 사용한다. ccx는 자식 프로세스에 로컬 주소와 임시 인증 값을 설정하고 `claude --model <모델명>`을 실행한다. [모델 별칭](https://code.claude.com/docs/en/model-config)과 하위 에이전트에도 같은 모델을 지정한다. `--model`과 `--fallback-model`을 추가로 지정하면 오류로 종료한다.

Ollama 모드는 GLM 키 파일을 읽지 않고 Claude의 권한 설정을 유지한다. 연결 정보는 `/status`에서 확인할 수 있다. 웹 도구와 플러그인은 외부와 통신할 수 있다. 기존 `ccx glm`과 `ccx cc`는 권한 확인을 건너뛰므로 신뢰할 수 있는 디렉터리에서만 사용한다. 세 모드 모두 Claude 인자 앞의 첫 번째 `--`를 제거한다.

## 테스트 재실행

- `bash tests/ccx.sh`로 임시 환경에서 모델 선택, 인자 전달, 키 격리, 실패 처리와 기존 모드를 검사한다.
- `bash tests/ollama.sh code`로 실제 모델을 검사한다. jq와 실행 중인 Ollama 서버가 필요하다. 프로필을 생략하면 네 모델을 순서대로 검사하고 첫 실패에서 중단한다. 이미지 판독은 별도로 시험했다.

## 구현 및 검증 기록

- `ccx`, README, 오프라인 회귀 테스트와 실기 테스트를 추가·수정했다. 설치 전 기존 실행 파일을 백업했다. macOS Bash 3.2에서 구문 검사 및 오프라인 회귀 테스트를 통과했다.
- 실제 서버는 큰 세 모델에 262,144, quick에 40,960 토큰을 할당했다. 네 모델 모두 GPU 100%로 표시됐다. 서버 설정은 유지했다.
- code와 review의 Claude 응답에는 컨텍스트가 100만으로 기록됐다. 이에 따라 큰 모델에는 20만 자동 압축 창을 요청한다. quick은 최소 창 10만의 25%에서 압축을 요청하고 일반 파일 읽기 및 출력을 각각 8,192토큰으로 제한한다. 실제 장문 압축 시점은 검증하지 않았다.
- 임시 폴더에서 Claude Code의 Read와 Edit만 허용하고 고유 문자열의 OLD를 NEW로 바꾸게 한 뒤 원본과 비교했다. code(이미 로드된 상태에서 약 20초) 및 review(모델 전환 포함 약 60초)는 수정과 재확인에 성공했다. 두 수치는 서로 다른 로드 조건에서 얻은 단일 실행 결과다.
- quick은 처음에 가상의 경로로 요청했다. 이후 올바른 파일을 수정했고 실제 내용도 일치했지만 최종 확인 전 시험을 종료했다. 절대 경로를 준 별도 시도도 장시간 추론으로 중단했다. 파일 수정에는 code를 우선 권장한다.
- vision은 약 95초 만에 읽기·수정·재확인에 성공했다. 별도 PNG 시험에서도 이미지에 포함된 여섯 자리 숫자 763184를 정확히 반환했다.
- vision에서 기본 code로 복귀한 뒤 Qwen3.6의 응답과 `bash tests/ollama.sh code` 통과를 확인했다. 사용자 설정과 플러그인 영향을 줄이기 위해 실기 검사는 --bare 또는 --safe-mode로 진행했다. 하위 에이전트의 모델 지정은 환경 변수 단위로 검사했다. 실제 하위 에이전트 요청 및 전체 플러그인 환경은 검증 범위에 포함하지 않았다.
