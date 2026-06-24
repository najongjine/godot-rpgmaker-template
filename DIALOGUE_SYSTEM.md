# JSON Dialogue and Cutscene System

이 프로젝트의 대화와 컷신은 JSON 파일만 고쳐서 사용한다.

## 플레이 테스트

- 이동: `WASD` 또는 방향키
- 앞에 있는 NPC와 대화: `Z`, `Enter`, `Space`
- 대화 넘기기: `Z`, `Enter`, `Space`

현재 테스트 맵에는 NPC 두 명이 있다.

- `TestNpc`: 일반 대화 JSON 예제
- `TestCutsceneNpc`: 컷신 JSON 예제

## 일반 대화 JSON

예제:

```text
data/dialogues/test_npc_dialogue.json
```

형식:

```json
{
  "id": "my_dialogue",
  "lines": [
	{
	  "speaker": "NPC 이름",
	  "text": "대사 내용",
	  "face": "res://resources/chars/test1/test1_face.png",
	  "face_position": "left"
	}
  ]
}
```

필드 뜻:

- `speaker`: 이름칸에 나오는 이름
- `text`: 실제 대사
- `face`: 얼굴 이미지 경로. 비워도 된다.
- `face_position`: `left`, `right`, `none`

NPC 씬에서 `Interactable`의 `dialogue_json`에 JSON 경로를 넣으면 된다.

```text
data/dialogues/test_npc_dialogue.json
```

## 컷신 JSON

예제:

```text
data/cutscenes/test_cutscene.json
```

형식:

```json
{
  "id": "my_cutscene",
  "commands": [
	{
	  "command": "dialogue",
	  "path": "data/dialogues/test_npc_dialogue.json"
	},
	{
	  "command": "wait",
	  "seconds": 0.25
	},
	{
	  "command": "move_party",
	  "direction": "down",
	  "steps": 1
	}
  ]
}
```

현재 지원하는 컷신 명령:

- `dialogue`: 다른 대화 JSON을 재생한다. `path`에 대화 JSON 경로를 쓴다.
- `wait`: 잠깐 기다린다. `seconds`에 초를 쓴다.
- `move_party`: 파티를 이동시킨다. `direction`은 `up`, `down`, `left`, `right`, `steps`는 칸 수다.

NPC 씬에서 `Interactable`의 `cutscene_json`에 컷신 JSON 경로를 넣으면 된다.

```text
data/cutscenes/test_cutscene.json
```

## 새 NPC 만들기

1. `scenes/npcs/test_npc.tscn`을 복제한다.
2. 복제한 씬의 루트 노드 위치를 원하는 타일에 둔다.
3. 루트 노드가 `interactables` 그룹에 들어있는지 확인한다.
4. 루트 노드의 `Interactable` 속성 중 하나를 채운다.
   - 일반 대화면 `dialogue_json`
   - 컷신이면 `cutscene_json`
5. 맵 씬에 새 NPC 씬을 배치한다.

## 네가 주로 고칠 파일

- 일반 대화: `data/dialogues/*.json`
- 컷신: `data/cutscenes/*.json`
- NPC에 어떤 JSON을 연결할지: `scenes/npcs/*.tscn`의 `Interactable`

## 시스템 파일

보통 직접 고칠 필요 없다.

- `scripts/systems/dialogue_manager.gd`: 대화창 UI와 대화 JSON 재생
- `scripts/systems/cutscene_player.gd`: 컷신 JSON 명령 순차 실행
- `scripts/components/interactable.gd`: NPC 상호작용 컴포넌트
- `scripts/systems/party_controller.gd`: 앞 타일 NPC 탐색과 `Z` 상호작용
