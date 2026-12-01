# gimme-water-ML

```bash
jupyter lab
```

식물 사진에서 잎을 분할하고 상추 병해를 분류하는 경량 비전 모델 프로젝트입니다.

## 핵심 성과

- **자동 라벨링과 경량화**: OWLv2 + SAM2.1로 이미지 14,403장을 처리해 12,745장의 잎 마스크를 사람의 라벨링 없이 생성하고, YOLOv8n-seg로 증류
- **모델 규모 약 1/62, 추론 약 33배 단축**: 201M → 3.26M 파라미터, 장당 약 935 ms → 28 ms (Apple M4 Max CPU)
- **상추 병해 3클래스 분류**: 1.44M 파라미터의 yolov8n-cls로 정확도 91.8%, Macro-F1 0.90 (train과의 회전·반전 중복을 제외한 test 98장)
- **증류 효과 검증**: 같은 구조를 증류 없이 학습한 baseline과 비교해, 이득이 확인되지 않은 증류 대신 baseline을 배포 모델로 채택
- **배포 포맷**: 두 모델을 ONNX, TFLite로 export (TFLite float16: seg 6.7 MB, cls 2.9 MB)

## 1. 잎 인스턴스 분할

| 단계 | 내용 |
|---|---|
| Teacher | OWLv2 base-patch16-ensemble(155M) 박스 → 중심점 → SAM2.1-small(46M) 마스크 |
| 데이터 | train 10,682 / val 1,340 / test 1,353 |
| Student | YOLOv8n-seg, 640px, 100 epochs, 단일 클래스 |

test 성능 (1,353장, 13,707개 인스턴스):

| | Precision | Recall | mAP50 | mAP50-95 |
|---|---|---|---|---|
| Box | 0.849 | 0.696 | 0.773 | 0.687 |
| Mask | 0.810 | 0.665 | 0.687 | 0.576 |

정답이 teacher가 만든 pseudo-label이므로 이 값은 **teacher와의 일치도**이며, 사람이 만든 정답 기준의 정확도가 아닙니다.
또한 연속 촬영 프레임과 같은 촬영 시리즈가 split 간에 섞여 있어, 새로운 식물·환경에서의 성능은 이보다 낮을 수 있습니다.

### 추론 속도

| 모델 | CPU 장당 중앙값 |
|---|---|
| OWLv2 | 약 551 ms |
| OWLv2 + SAM2 (teacher 전체) | 약 935 ms |
| **YOLOv8n-seg (student)** | **약 28 ms** |

Apple M4 Max, PyTorch, batch 1, test 이미지 40장씩 2회. 전·후처리를 포함하고 파일 디코딩은 제외했습니다.
MPS에서는 teacher 약 506 ms, student 25~48 ms(약 10~20배)로 student 측정의 편차가 컸습니다.

## 2. 상추 병해 분류

Bacterial / fungal / healthy, 입력 224×224. train 2,204 / val 264 / test 269.

| 모델 | 파라미터 | 전체 test (269) Acc / Macro-F1 | 중복 제외 test (98) Acc / Macro-F1 |
|---|---|---|---|
| EfficientNet-B3 (teacher) | 10.7M | 96.7% / 0.963 | 96.9% / 0.962 |
| yolov8n-cls + KD | 1.44M | 88.8% / 0.882 | 90.8% / 0.883 |
| **yolov8n-cls, KD 없음 (배포)** | **1.44M** | **92.2% / 0.915** | **91.8% / 0.898** |

배포 모델의 95% 신뢰구간(그룹 bootstrap): 전체 88.0~95.8%, 중복 제외 85.9~96.9%.

배포 모델 혼동행렬 (전체 test):

| 정답 \ 예측 | Bacterial | fungal | healthy | Recall |
|---|---|---|---|---|
| Bacterial | 82 | 4 | 3 | 0.92 |
| fungal | 9 | 60 | 3 | 0.83 |
| healthy | 1 | 1 | 106 | 0.98 |

- dHash 그룹 단위 split은 회전·반전된 증강본을 묶지 못해, test 269장 중 171장이 train과 거의 같은 이미지입니다(32×32 grayscale, 8방향 상관계수 > 0.95). "중복 제외"는 이 171장을 뺀 결과이며, 크롭 등 다른 변형의 중복은 남아 있을 수 있습니다.
- 주된 오류는 fungal을 Bacterial로 분류하는 경우입니다(72장 중 9장).
- 단일 학습 시드의 결과입니다.

## 한계

- 속도는 PyTorch 모델을 M4 Max에서 측정한 값이며, 모바일 기기와 ONNX/TFLite의 속도·정확도는 측정하지 않았습니다.
- 사람이 라벨링한 test set을 이용한 분할 평가는 수행하지 않았습니다.
